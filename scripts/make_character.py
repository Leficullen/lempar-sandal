"""Builds the Lempar Sandal children: body, clothes, cartoon head, hair, skeleton
and animations.

    blender -b --addons bl_ext.blender_org.mpfb -P scripts/make_character.py

Needs (see docs/assets.md):
  * the MPFB add-on with the "MakeHuman system assets" pack installed (CC0 assets)
  * assets-src/UAL1_Standard.glb, Quaternius' Universal Animation Library (CC0)

Writes client/models/anak.glb, one body and skeleton with every hair style and
the school uniform (scripts/uniform.py) and campus (scripts/jacket.py) pieces, and
the painted faces client/models/face_boy_*.png and face_girl_*.png, one for each
expression. The game picks a hair style, face and colours for each child. The character faces -Y in
Blender, which is +Z in Godot.
"""
import math
import os
import sys
import tempfile
import types

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.locationservice import LocationService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import jacket  # noqa: E402  (the campus clothes, beside this file)
import uniform  # noqa: E402  (the school clothes)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MODELS = os.path.join(ROOT, "client", "models")
OUT = os.path.join(MODELS, "anak.glb")
ANIMATIONS_GLB = os.path.join(ROOT, "assets-src", "UAL1_Standard.glb")
FPS = 30

SKIN = (0.77, 0.54, 0.39)  # the game tints this per child
SKIN_DARK = (0.68, 0.45, 0.32)
HAIR = (0.060, 0.045, 0.050)
SHORTS_COLOR = (1.0, 0.96, 0.87)
SHIRT_COLOR = (0.75, 0.10, 0.08)  # the game overrides this with the team colour
PRINT_TEXT = "17 AGUSTUS"
HEAD_LIFT = 11.0  # degrees

# How much of each body part's thickness to keep (1 = unchanged).
SLIM = {"pelvis": 0.85, "spine_01": 0.81, "spine_02": 0.81, "spine_03": 0.84, "neck_01": 0.90,
        "upperarm": 0.79, "lowerarm": 0.80, "thigh": 0.80, "calf": 0.82}

# Lettering baked into the pack's outfit texture, as (left, top, right, bottom)
# fractions of the image.
TEXTURE_LOGOS = ((0.19, 0.11, 0.30, 0.17), (0.44, 0.12, 0.63, 0.21), (0.72, 0.15, 0.76, 0.18))


# --- textures and materials ------------------------------------------------

def load_pixels(path, size):
    image = bpy.data.images.load(path, check_existing=False)
    if max(image.size) > size:
        image.scale(size, size)
    w, h = image.size
    px = np.empty(w * h * 4, dtype=np.float32)
    image.pixels.foreach_get(px)
    bpy.data.images.remove(image)
    return px.reshape(h, w, 4)


def new_image(name, px, folder):
    """px rows run bottom to top, as Blender stores them."""
    h, w = px.shape[:2]
    image = bpy.data.images.new(name, w, h, alpha=True)
    image.pixels.foreach_set(np.clip(px, 0, 1).astype(np.float32).ravel())
    image.filepath_raw = os.path.join(folder, name + ".png")
    image.file_format = "PNG"
    image.save()
    image.pack()
    return image


def material(name, image=None, color=(1, 1, 1), cutout=False, clamp=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.85
    shader.inputs["Specular IOR Level"].default_value = 0.1
    linear = tuple((c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in color)
    shader.inputs["Base Color"].default_value = linear + (1.0,)
    if image:
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = image
        if clamp:
            tex.extension = "EXTEND"  # do not tile
        if tuple(color) == (1, 1, 1):
            links.new(tex.outputs["Color"], shader.inputs["Base Color"])
        else:
            mix = nodes.new("ShaderNodeMix")
            mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            links.new(tex.outputs["Color"], mix.inputs[6])
            mix.inputs[7].default_value = linear + (1.0,)
            links.new(mix.outputs[2], shader.inputs["Base Color"])
        if cutout:
            # "Alpha > threshold" exports to glTF as an alpha-mask material.
            clip = nodes.new("ShaderNodeMath")
            clip.operation = "GREATER_THAN"
            clip.inputs[1].default_value = 0.4
            links.new(tex.outputs["Alpha"], clip.inputs[0])
            links.new(clip.outputs[0], shader.inputs["Alpha"])
    return mat


def paint_out_logos(px):
    h, w = px.shape[:2]
    plain = np.median(px[int(h * 0.65):, :, :3], axis=(0, 1))
    for left, top, right, bottom in TEXTURE_LOGOS:
        # Blender stores images bottom row first.
        px[int((1 - bottom) * h):int((1 - top) * h), int(left * w):int(right * w), :3] = plain
    return px


def fold_shading(px, strength):
    """Turns a clothing texture into near-white with only its folds and seams,
    so that it can be tinted any colour."""
    lum = px[..., :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    covered = lum[lum > 0.03]
    mid = float(np.median(covered)) if covered.size else 0.5
    shade = np.clip(1.0 + (lum - mid) / max(mid, 0.1) * strength, 0.55, 1.08)
    out = np.ones_like(px)
    out[..., :3] = shade[..., None]
    return out


def set_material(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.material_index = 0
        poly.use_smooth = True


# --- body and clothes ------------------------------------------------------

def make_child():
    macro = TargetService.get_default_macro_info_dict()
    macro.update(gender=1.0, age=0.17, muscle=0.5, weight=0.32, height=0.5, proportions=0.6)
    macro["race"] = {"asian": 1.0, "caucasian": 0.0, "african": 0.0}
    body = HumanService.create_human(macro_detail_dict=macro)
    rig = HumanService.add_builtin_rig(body, "game_engine")
    path = os.path.join(LocationService.get_user_data(), "clothes", "male_casualsuit06",
                        "male_casualsuit06.mhclo")
    suit = HumanService.add_mhclo_asset(path, body, asset_type="Clothes", subdiv_levels=0,
                                        material_type="GAMEENGINE")
    return body, rig, suit


def select_only(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def bake_shape(obj):
    select_only(obj)
    if obj.data.shape_keys:
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
    for mod in list(obj.modifiers):
        if mod.type == "MASK":
            obj.modifiers.remove(mod)


def delete_verts(obj, predicate):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    deform = bm.verts.layers.deform.active
    doomed = [v for v in bm.verts if predicate(v, dict(v[deform]) if deform else {})]
    bmesh.ops.delete(bm, geom=doomed, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()


def trim_body(body, rig):
    """Keeps only skin that can be seen: drops helper geometry, the MakeHuman
    head (replaced by our own) and everything the shirt and shorts cover."""
    groups = {g.index: g.name for g in body.vertex_groups}
    body_group = body.vertex_groups["body"].index
    knee = rig.data.bones["calf_l"].head_local.z
    torso = {"pelvis", "spine_01", "spine_02", "spine_03"}

    def hidden(v, weights):
        if body_group not in weights:
            return True
        bones = {groups[i]: w for i, w in weights.items() if groups[i] in rig.data.bones}
        if not bones:
            return False
        head = bones.get("head", 0.0)
        if head > 0.5 or v.co.z > 1.125 or (v.co.y < -0.088 and v.co.z > 1.03):
            return True
        main = max(bones, key=bones.get)
        if main in torso:
            return v.co.z < rig.data.bones["neck_01"].head_local.z - 0.035
        return main.startswith("thigh") and v.co.z > knee + 0.07

    delete_verts(body, hidden)


def split_loose(obj):
    select_only(obj)
    before = set(bpy.data.objects)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return [obj] + [o for o in bpy.data.objects if o not in before]


def join(objects):
    select_only(objects[0])
    for o in objects[1:]:
        o.select_set(True)
    if len(objects) > 1:
        bpy.ops.object.join()
    return objects[0]


def cut_below(obj, z):
    """Cuts a straight hem, splitting faces so that the edge is not ragged."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:],
                           plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=True)
    bm.to_mesh(obj.data)
    bm.free()


def make_clothes(suit, rig):
    """Splits the bundled outfit into a loose shirt and knee-length shorts."""
    bake_shape(suit)
    pieces = split_loose(suit)
    waist = rig.data.bones["spine_02"].head_local.z
    knee = rig.data.bones["calf_l"].head_local.z

    def top(o):
        return max(v.co.z for v in o.data.vertices)

    def bottom(o):
        return min(v.co.z for v in o.data.vertices)

    shirt_parts = [o for o in pieces if top(o) > waist and bottom(o) > knee]
    pant_parts = [o for o in pieces if o not in shirt_parts]
    shirt, shorts = join(shirt_parts), join(pant_parts)
    shirt.name, shorts.name = "Shirt", "Shorts"
    cut_below(shorts, knee - 0.02)

    for obj, base, flare in ((shirt, 0.008, 0.012), (shorts, 0.005, 0.014)):
        low, high = bottom(obj), top(obj)
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bm.normal_update()
        moves = []
        for v in bm.verts:
            drop = max(0.0, min(1.0, 1 - (v.co.z - low) / (high - low)))
            moves.append(v.normal * (base + flare * drop ** 2))
        for v, move in zip(bm.verts, moves):
            v.co += move
        bm.to_mesh(obj.data)
        bm.free()
    return shirt, shorts


def slim(objects, rig):
    """Pulls the torso and limbs in toward their bones."""
    bones = {}
    for bone in rig.data.bones:
        keep = SLIM.get(bone.name) or SLIM.get(bone.name.rsplit("_", 1)[0])
        if keep:
            bones[bone.name] = (bone.head_local.copy(), bone.tail_local - bone.head_local, keep)
    for obj in objects:
        names = {g.index: g.name for g in obj.vertex_groups}
        for v in obj.data.vertices:
            weights = [(names[g.group], g.weight) for g in v.groups if names[g.group] in rig.data.bones]
            total = sum(w for _, w in weights)
            if total <= 0:
                continue
            move = Vector()
            for name, weight in weights:
                if name in bones:
                    head, axis, keep = bones[name]
                    along = max(0.0, min(1.0, (v.co - head).dot(axis) / axis.length_squared))
                    move += (head + axis * along - v.co) * (1 - keep) * weight / total
            v.co += move


def render_text(text, folder, fill):
    """Renders white lettering on a transparent background."""
    scene = bpy.data.scenes.new("print")
    curve = bpy.data.curves.new("t", "FONT")
    curve.body, curve.size = text, 1.0
    curve.align_x, curve.align_y = "CENTER", "CENTER"
    curve.offset = 0.022  # heavier strokes
    obj = bpy.data.objects.new("t", curve)
    white = bpy.data.materials.new("ink")
    white.use_nodes = True
    nodes = white.node_tree.nodes
    emit = nodes.new("ShaderNodeEmission")
    white.node_tree.links.new(emit.outputs[0], nodes["Material Output"].inputs[0])
    curve.materials.append(white)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    scene.collection.objects.link(obj)
    text_width = max(v.co.x for v in bpy.data.meshes.new_from_object(obj).vertices) * 2
    cam.data.type, cam.data.ortho_scale = "ORTHO", text_width / fill
    cam.location = (0, 0, 5)
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1024, 512
    scene.render.filepath = os.path.join(folder, "lettering.png")
    bpy.ops.render.render(write_still=True, scene=scene.name)
    path = scene.render.filepath
    bpy.data.scenes.remove(scene)
    return path


def make_print(shirt, rig, folder):
    """A thin copy of the chest faces carrying the lettering."""
    z = rig.data.bones["spine_03"].head_local.z + 0.055
    width, height = 0.42, 0.21  # the canvas; the text is 0.135 wide
    copy = shirt.copy()
    copy.data = shirt.data.copy()
    copy.name = "Print"
    bpy.context.collection.objects.link(copy)
    bm = bmesh.new()
    bm.from_mesh(copy.data)
    bm.normal_update()

    def on_chest(face):
        c = face.calc_center_median()
        return face.normal.y < -0.25 and c.y < 0 and abs(c.x) < 0.15 and abs(c.z - z) < 0.055

    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not on_chest(f)], context="FACES")
    bm.normal_update()
    for v, move in [(v, v.normal * 0.005) for v in bm.verts]:
        v.co += move
    uv = bm.loops.layers.uv.verify()
    for face in bm.faces:
        for loop in face.loops:
            co = loop.vert.co
            loop[uv].uv = ((co.x + width / 2) / width, (co.z - z + height / 2) / height)
    bm.to_mesh(copy.data)
    bm.free()
    image = new_image("print", load_pixels(render_text(PRINT_TEXT, folder, 0.135 / width), 1024), folder)
    set_material(copy, material("print", image, cutout=True, clamp=True))
    return copy


def dress(body, rig, suit, folder):
    bake_shape(body)
    trim_body(body, rig)
    set_material(body, material("skin", color=SKIN))

    cloth = None
    for node in suit.material_slots[0].material.node_tree.nodes:
        if node.type == "TEX_IMAGE" and node.image and "normal" not in node.image.name:
            cloth = paint_out_logos(load_pixels(bpy.path.abspath(node.image.filepath), 1024))
    shirt, shorts = make_clothes(suit, rig)
    set_material(shirt, material("shirt", new_image("shirt_folds", fold_shading(cloth, 0.35), folder), SHIRT_COLOR))
    set_material(shorts, material("shorts", new_image("shorts_folds", fold_shading(cloth, 0.14), folder), SHORTS_COLOR))
    slim([body, shirt, shorts], rig)
    printed = make_print(shirt, rig, folder)
    meshes = [body, shirt, shorts, printed]
    for obj in meshes:
        for mod in list(obj.modifiers):
            if mod.type != "ARMATURE":
                obj.modifiers.remove(mod)
    return meshes


def make_singlet(rig, shirt):
    """The T-shirt without its sleeves, for the boys of the fishing village. The
    arm's skin is already there under the sleeve."""
    out = shirt.copy()
    out.data = shirt.data.copy()
    out.name = "Singlet"
    bpy.context.collection.objects.link(out)
    for side in ("l", "r"):
        bone = rig.data.bones["upperarm_" + side]
        axis = (bone.tail_local - bone.head_local).normalized()
        at = bone.head_local + axis * 0.012
        # Tipped so that it cuts deeper over the shoulder than under the arm,
        # where there is no skin to show.
        slant = (axis + Vector((0, 0, 0.8))).normalized()
        arm = [g.index for g in out.vertex_groups if g.name in ("upperarm_" + side, "lowerarm_" + side)]
        bm = bmesh.new()
        bm.from_mesh(out.data)
        deform = bm.verts.layers.deform.active

        def of_arm(face):
            return sum(v[deform].get(i, 0.0) for v in face.verts for i in arm) / len(face.verts)

        # Only what moves with the arm: the same plane would cut the hip as well.
        geom = set()
        for f in [f for f in bm.faces if of_arm(f) > 0.45]:
            geom.add(f)
            geom.update(f.verts)
            geom.update(f.edges)
        bmesh.ops.bisect_plane(bm, geom=list(geom), plane_co=at, plane_no=slant, clear_outer=True)
        bm.to_mesh(out.data)
        bm.free()
    return out


# --- head ------------------------------------------------------------------
# A smooth round head described by cross-sections. "f" is the height from the
# chin (0) to the top of the skull (1).

CHIN, CROWN = 1.052, 1.335
CENTRE_Y = -0.045
RINGS = (  # f, half width, depth to the front, depth to the back
    (0.00, 0.040, 0.062, 0.012), (0.06, 0.075, 0.090, 0.050), (0.14, 0.098, 0.105, 0.078),
    (0.24, 0.113, 0.113, 0.098), (0.36, 0.120, 0.113, 0.112), (0.50, 0.121, 0.114, 0.120),
    (0.64, 0.119, 0.113, 0.123), (0.76, 0.112, 0.104, 0.117), (0.86, 0.097, 0.088, 0.102),
    (0.93, 0.074, 0.066, 0.079), (0.98, 0.042, 0.037, 0.046), (1.00, 0.000, 0.000, 0.000))
NOSE_Z = 1.123


def spline(f, column):
    """Catmull-Rom through the rings."""
    f = max(RINGS[0][0], min(1.0, f))
    i = next(i for i in range(len(RINGS) - 1) if f <= RINGS[i + 1][0])
    p = [RINGS[max(0, min(len(RINGS) - 1, i + k))] for k in (-1, 0, 1, 2)]
    t = (f - p[1][0]) / (p[2][0] - p[1][0])
    h = p[2][0] - p[1][0]
    m1 = (p[2][column] - p[0][column]) / (p[2][0] - p[0][0]) * h
    m2 = (p[3][column] - p[1][column]) / (p[3][0] - p[1][0]) * h
    t2, t3 = t * t, t * t * t
    return ((2 * t3 - 3 * t2 + 1) * p[1][column] + (t3 - 2 * t2 + t) * m1
            + (-2 * t3 + 3 * t2) * p[2][column] + (t3 - t2) * m2)


def skull(f, angle, grow=0.0):
    """A point on the head; angle 0 faces forward, positive goes to its left."""
    a = math.radians(angle)
    s, c = math.sin(a), math.cos(a)
    width = spline(f, 1)
    depth = spline(f, 2) if c >= 0 else spline(f, 3)
    if f < 1.0:
        width, depth = width + grow, depth + grow
    else:
        width = depth = 0.0
    power = 2.0 / (2.2 if c >= 0 else 2.0)  # a flatter face than a circle
    x = width * math.copysign(abs(s) ** power, s)
    y = CENTRE_Y - depth * math.copysign(abs(c) ** power, c)
    z = CHIN + f * (CROWN - CHIN) + grow * f * f
    return Vector((x, y, z))


def head_object(name, rig, verts, faces, mats, face_mats=None):
    """A mesh that follows the head bone rigidly."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    for m in mats:
        mesh.materials.append(m)
    for i, poly in enumerate(mesh.polygons):
        poly.use_smooth = True
        if face_mats:
            poly.material_index = face_mats[i]
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.vertex_groups.new(name="head").add(range(len(mesh.vertices)), 1.0, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("rig", "ARMATURE").object = rig
    return obj


class Shape:
    """Collects vertices and faces for head parts."""

    def __init__(self):
        self.verts, self.faces, self.mats = [], [], []

    def grid(self, rows, mat=0, closed=True):
        """Joins rows of equally many points."""
        start, n = len(self.verts), len(rows[0])
        for row in rows:
            self.verts.extend(row)
        for r in range(len(rows) - 1):
            for k in range(n if closed else n - 1):
                a, b = start + r * n + k, start + r * n + (k + 1) % n
                self.faces.append((a, b, b + n, a + n))
                self.mats.append(mat)

    def blob(self, centre, radii, mat=0, turn=None, seg=14, rings=9):
        rows = []
        for j in range(rings + 1):
            t = math.pi * j / rings
            row = []
            for k in range(seg):
                a = 2 * math.pi * k / seg
                p = Vector((radii[0] * math.sin(t) * math.cos(a), radii[1] * math.sin(t) * math.sin(a),
                            radii[2] * math.cos(t)))
                row.append(Vector(centre) + (turn @ p if turn else p))
            rows.append(row)
        self.grid(rows, mat)


def make_head(rig, skin):
    """The head; its front carries flat UVs for the painted face."""
    shape = Shape()
    rows = []
    for j in range(45):
        f = j / 44
        row = []
        for k in range(64):
            p = skull(f, k * 360 / 64)
            if p.y < CENTRE_Y:  # a small pointed nose
                p.y -= 0.009 * math.exp(-(p.x / 0.010) ** 2 - ((p.z - NOSE_Z - 0.004) / 0.010) ** 2)
            row.append(p)
        rows.append(row)
    under = Vector((0, CENTRE_Y - 0.020, CHIN - 0.004))
    rows.insert(0, [under.copy() for _ in range(64)])  # closed under the chin
    shape.grid(rows)
    head = head_object("Head", rig, shape.verts, shape.faces, [skin])
    uv = head.data.uv_layers.new(name="face")
    for poly in head.data.polygons:
        front = poly.center.y < CENTRE_Y + 0.01
        for li in poly.loop_indices:
            co = head.data.vertices[head.data.loops[li].vertex_index].co
            uv.data[li].uv = face_uv(co.x, co.z) if front else (0.004, 0.004)
    return head


# The head's numbers put it in front of the body's own neck. Everything on it is
# moved back over the shoulders, and up, once it is made.
HEAD_SHIFT = Vector((0, 0.018, 0.026))


def make_neck(rig, skin, dark):
    """From inside the collar up into the head, in shade under the chin."""
    shape = Shape()
    rings = ((1.000, -0.008, 0.074, 0.050), (1.022, -0.012, 0.059, 0.047), (1.040, -0.017, 0.050, 0.045),
             (1.058, -0.021, 0.0465, 0.0435), (1.066, -0.023, 0.046, 0.043), (1.090, -0.027, 0.046, 0.043),
             (1.130, -0.031, 0.047, 0.044))
    rows = [[Vector((rx * math.sin(a), y - ry * math.cos(a), z - (0.010 * math.cos(a) if 1.05 < z < 1.07 else 0.0)))
             for a in (2 * math.pi * k / 32 for k in range(32))] for z, y, rx, ry in rings]
    for r in range(len(rows) - 1):
        shape.grid(rows[r:r + 2], 1 if r >= 4 else 0)
    neck = head_object("Neck", rig, shape.verts, shape.faces, [skin, dark], shape.mats)
    neck.vertex_groups.clear()
    groups = {name: neck.vertex_groups.new(name=name) for name in ("spine_03", "neck_01", "head")}
    for v in neck.data.vertices:
        low = max(0.0, min(1.0, (1.045 - v.co.z) / 0.035))
        high = max(0.0, min(1.0, (v.co.z - 1.065) / 0.045))
        for name, weight in (("spine_03", low), ("head", high), ("neck_01", 1 - low - high)):
            if weight > 0:
                groups[name].add([v.index], weight, "REPLACE")
    return neck


def make_ears(rig, skin, dark):
    shape = Shape()
    for side in (1, -1):
        turn = Matrix.Rotation(math.radians(-30 * side), 3, "Z")
        centre = Vector((0.122 * side, CENTRE_Y + 0.020, 1.150))
        shape.blob(centre, (0.012, 0.028, 0.038), 0, turn)
        shape.blob(centre + Vector((0.008 * side, -0.006, 0.0)), (0.0055, 0.013, 0.020), 1, turn)
    return head_object("Ears", rig, shape.verts, shape.faces, [skin, dark], shape.mats)


# --- hair ------------------------------------------------------------------
# Every style is one mesh of one material. Its UVs point into a strip of colours
# (HAIR_SWATCHES in kid.gd): the hair, hair ties, the peci and the lighter streaks.
DARK, TIE, PECI, LIGHT = range(4)


def interpolate(keys, x):
    for (x0, y0), (x1, y1) in zip(keys, keys[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return keys[-1][1]


def teeth(angle, period, depth):
    """A zigzag along the fringe: 0 at the roots, -depth at the tips."""
    phase = (angle / period) % 1.0
    return -depth * (1 - abs(2 * phase - 1))


def smooth(points, steps=4):
    """A curve through the points (Catmull-Rom)."""
    out = []
    for i in range(len(points) - 1):
        a, b = points[max(i - 1, 0)], points[i]
        c, d = points[i + 1], points[min(i + 2, len(points) - 1)]
        for k in range(steps):
            t = k / steps
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                              + (3 * b - a - 3 * c + d) * t * t * t))
    out.append(points[-1])
    return out


def lock(shape, points, width, thick=0.55, mat=DARK, root=0.6, tip=1.0):
    """A thick clump of hair, fattest a third along and ending in a point."""
    path = smooth(points)
    centre = Vector((0, CENTRE_Y, 1.19))
    rows = []
    for i, at in enumerate(path):
        t = i / (len(path) - 1)
        w = width * min(1.0, root + t * 2.0) * max(0.0, 1 - t ** 2.0) ** (0.7 * tip)
        w = max(w, 0.0004)
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        out = (at - centre).normalized()
        side = along.cross(out).normalized()
        up = side.cross(along).normalized()
        if up.dot(out) < 0:
            up = -up
        rows.append([at + side * (w * math.cos(a)) + up * (w * thick * math.sin(a) * (1.0 if math.sin(a) > 0 else 0.6))
                     for a in (2 * math.pi * k / 8 for k in range(8))])
    shape.grid(rows, mat)


def on_head(*spots):
    """(f, angle, height off the skull) for each."""
    return [skull(max(f, 0.0), angle, grow) for f, angle, grow in spots]


def mass(shape, line, puff, rows=14, hem=0.2):
    """The body of a hairstyle: a thick shell down to line(angle), its edge
    rounded back to the head so that it looks solid."""
    columns = []
    for k in range(96):
        angle = k * 3.75
        signed = angle if angle <= 180 else angle - 360
        low = line(signed)
        column = []
        for r in range(rows + 1):
            t = r / rows
            f = 1 - (1 - low) * t
            g = puff(signed, f)
            if t > 1 - hem:
                u = (t - (1 - hem)) / hem
                g = 0.002 + (g - 0.002) * math.sqrt(max(0.0, 1 - u * u))
            p = skull(max(f, 0.0), signed, g)
            if f < 0.0:
                p.z = CHIN + f * (CROWN - CHIN)
            column.append(p)
        columns.append(column)
    shape.grid([[c[r] for c in columns] for r in range(rows + 1)])


def ramp(f, a, b):
    t = max(0.0, min(1.0, (f - a) / (b - a)))
    return t * t * (3 - 2 * t)


def shine(shape, points, width=0.0055):
    """A lighter streak lying on the hair."""
    lock(shape, points, width, 0.5, LIGHT, 0.2)


def swoop(shape, spots, width, thick=0.55, streak=True):
    """A lock over the head with its streak."""
    lock(shape, on_head(*spots), width, thick)
    if streak:
        inner = [(f, a, g + width * thick * 0.92) for f, a, g in spots]
        path = smooth(on_head(*inner), 6)
        lock(shape, path[len(path) // 7:len(path) * 2 // 3:3], width * 0.17, 0.5, LIGHT, 0.25)


# Above the ears and down to the nape: what short styles share.
SHORT_SIDES = ((55, 0.76), (70, 0.62), (80, 0.44), (86, 0.58), (100, 0.62), (112, 0.42),
               (130, 0.26), (180, 0.20))


def short_line(front):
    def line(a):
        side = abs(a)
        if side <= 55:
            return front(a)
        return interpolate(SHORT_SIDES, side) + (teeth(a, 17, 0.07) if side > 130 else 0.0)
    return line


def side_sweep(shape):
    mass(shape, short_line(lambda a: 0.80), lambda a, f: 0.013 + 0.024 * ramp(f, 0.55, 0.95))
    part = (0.975, 40, 0.030)
    for angle, low, w in ((-58, 0.64, 0.036), (-36, 0.69, 0.042), (-12, 0.74, 0.042)):
        swoop(shape, (part, (0.965, (angle + 30) / 2, 0.048), (0.86, angle * 0.7 + 4, 0.042),
                      (low, angle, 0.020)), w)
    swoop(shape, (part, (0.90, 58, 0.036), (0.76, 62, 0.020)), 0.030)
    for angle, low in ((-110, 0.46), (110, 0.46), (-150, 0.30), (150, 0.30), (180, 0.28)):
        swoop(shape, ((0.98, angle * 0.6, 0.026), (0.80, angle, 0.030), (low, angle - 6, 0.014)), 0.034,
              0.4, False)


def quiff(shape):
    mass(shape, short_line(lambda a: 0.84), lambda a, f: 0.010 + 0.020 * ramp(f, 0.70, 0.96))
    for angle, height, w in ((-34, 0.050, 0.036), (-6, 0.072, 0.046), (24, 0.062, 0.042), (46, 0.038, 0.030)):
        spots = ((0.80, angle + 8, 0.010), (0.90, angle, height), (0.99, angle - 26, height + 0.012),
                 (0.97, -150 + angle * 0.3, 0.028), (0.88, 180 + angle * 0.6, 0.014))
        swoop(shape, spots, w, 0.6)


def spikes(shape):
    mass(shape, short_line(lambda a: 0.81 + teeth(a, 16, 0.05)), lambda a, f: 0.012 + 0.012 * ramp(f, 0.7, 0.95))
    forward, up = Vector((0, -1, 0)), Vector((0, 0, 1))
    for f, angle, size in ((0.89, -38, 0.85), (0.90, -13, 1.05), (0.90, 13, 1.10), (0.89, 38, 0.90),
                           (0.97, -55, 0.95), (0.99, 0, 1.20), (0.97, 55, 0.95), (0.93, 100, 0.80),
                           (0.93, -100, 0.80), (0.97, 140, 0.90), (0.97, -140, 0.90), (0.92, 180, 0.80)):
        base = skull(f, angle, 0.004)
        out = (base - Vector((0, CENTRE_Y, 1.17))).normalized()
        lean = (out + up * 0.75 + forward * 0.30).normalized()
        points = [base + lean * (0.080 * size * t) + forward * (0.022 * size * t * t) for t in (0.0, 0.4, 0.75, 1.0)]
        lock(shape, points, 0.036 * size, 0.8, DARK, 1.0, 1.4)
        if abs(angle) < 60:
            shine(shape, [q + forward * 0.017 * size * (1 - i / 3) for i, q in enumerate(points[:3])], 0.006)


def under_peci(shape):
    mass(shape, short_line(lambda a: 0.80 + teeth(a, 20, 0.04)), lambda a, f: 0.009)


def under_cap(shape):
    """Flat on top, with a fringe that shows under the peak."""
    mass(shape, short_line(lambda a: 0.75 + teeth(a, 16, 0.05)), lambda a, f: 0.010)


def bob_under_cap(shape):
    def line(a):
        side = abs(a)
        if side <= 58:
            return 0.73 + teeth(a, 14.5, 0.05)
        return interpolate(((58, 0.50), (70, 0.12), (90, 0.04), (125, 0.02), (180, 0.06)), side)

    mass(shape, line, lambda a, f: bell(a, f, 0.010, 0.30, 0.66), 18, 0.16)


def bell(a, f, base, low, high):
    """How far a bob stands off the head: it hangs straight at the sides and
    back, not following the jaw in, and lies at `base` above the height `high`."""
    if abs(a) <= 55:
        return base
    round_out = 0.158 * math.sqrt(max(0.1, 1 - ((f - 0.40) / 0.74) ** 2))
    full = max(base, round_out - spline(max(f, 0.0), 1))
    return base + (full - base) * ramp(abs(a), 55, 72) * (1 - ramp(f, low, high))


def bob_cut(shape):
    def line(a):
        side = abs(a)
        if side <= 58:  # parted on one side, sweeping down across the other
            return interpolate(((-58, 0.60), (-30, 0.68), (0, 0.76), (26, 0.86), (40, 0.77), (58, 0.62)), a)
        return interpolate(((58, 0.50), (70, 0.12), (90, 0.04), (125, 0.02), (180, 0.06)), side)

    def puff(a, f):
        return bell(a, f, 0.020 + 0.012 * ramp(f, 0.6, 0.95), 0.45, 0.85)

    mass(shape, line, puff, 18, 0.16)
    part = (0.975, 30, 0.026)
    swoop(shape, (part, (0.93, -8, 0.044), (0.80, -34, 0.036), (0.62, -60, 0.022)), 0.042)
    swoop(shape, (part, (0.90, 6, 0.040), (0.78, -12, 0.030), (0.70, -30, 0.018)), 0.030)
    swoop(shape, (part, (0.90, 46, 0.036), (0.74, 58, 0.026), (0.52, 66, 0.020)), 0.030)
    for side in (1, -1):
        for angle, w in ((84, 0.0065), (112, 0.0050), (145, 0.0065)):
            shine(shape, on_head((0.92, angle * side, puff(angle, 0.92) + 0.002),
                                 (0.66, angle * side, puff(angle, 0.66) + 0.002),
                                 (0.36, (angle + 3) * side, puff(angle, 0.36) + 0.001)), w)


def parted_line(a):
    """A middle parting, the hair drawn down to each side."""
    side = abs(a)
    if side <= 55:
        return interpolate(((0, 0.87), (14, 0.80), (34, 0.74), (55, 0.64)), side)
    low = interpolate(((55, 0.60), (72, 0.36), (100, 0.34), (125, 0.22), (180, 0.18)), side)
    return low + (teeth(a, 17, 0.06) if side > 130 else 0.0)


def parted(shape, puff):
    mass(shape, parted_line, puff)
    for side in (1, -1):
        swoop(shape, ((0.985, 0, 0.022), (0.90, 26 * side, 0.034), (0.76, 52 * side, 0.026),
                      (0.55, 68 * side, 0.016)), 0.034)
        swoop(shape, ((0.99, 180, 0.020), (0.93, 90 * side, 0.030), (0.70, 92 * side, 0.026),
                      (0.48, 108 * side, 0.016)), 0.030, 0.4)


def braids(shape):
    parted(shape, lambda a, f: 0.016 + 0.014 * ramp(f, 0.6, 0.95))
    for side in (1, -1):
        path = smooth([skull(0.30, 108 * side, 0.020), Vector((0.128 * side, -0.050, 1.085)),
                       Vector((0.128 * side, -0.092, 1.035)), Vector((0.112 * side, -0.108, 0.975))], 6)
        steps = [path[int(i * (len(path) - 1) / 8)] for i in range(9)]
        for i, at in enumerate(steps):
            size = 1.0 - 0.045 * i
            for half in (1, -1):  # two strands crossing
                turn = Matrix.Rotation(math.radians(38 * half), 3, "Y")
                shape.blob(at + Vector((0.009 * half * size, 0, -0.005 * half)),
                           (0.015 * size, 0.020 * size, 0.026 * size), LIGHT if (i + (half > 0)) % 4 == 0 else DARK, turn, 8, 6)
        end = steps[-1] + Vector((-0.002 * side, -0.003, -0.022))
        shape.blob(end, (0.017, 0.017, 0.010), TIE, None, 10, 6)
        lock(shape, [end, end + Vector((0, 0, -0.026)), end + Vector((0.004 * side, -0.002, -0.050))], 0.018, 0.8)


def buns(shape):
    parted(shape, lambda a, f: 0.014 + 0.008 * ramp(f, 0.6, 0.95))
    for side in (1, -1):
        base = skull(0.90, 62 * side, 0.010)
        out = (base - Vector((0, CENTRE_Y, 1.17))).normalized()
        centre = base + out * 0.050
        shape.blob(centre, (0.056, 0.056, 0.053), DARK, None, 16, 10)
        for k in range(3):  # the twist
            turn = Matrix.Rotation(k * 1.05, 3, out)
            u = out.orthogonal().normalized()
            v = out.cross(u)
            ring = [centre + turn @ ((u * math.cos(a) + v * math.sin(a) * 0.55 + out * math.sin(a) * 0.83) * 0.0565)
                    for a in [i * 0.42 - 0.3 for i in range(7)]]
            lock(shape, ring, 0.0065, 0.5, LIGHT, 0.2)
        shape.blob(base + out * 0.008, (0.034, 0.034, 0.018), TIE,
                   out.to_track_quat("Z", "Y").to_matrix())


STYLES = {"crop": side_sweep, "side": quiff, "spike": spikes, "peci": under_peci, "bob": bob_cut,
          "twin": braids, "pony": buns, "cap": under_cap, "capbob": bob_under_cap}


def hair_style(name, rig, mat):
    shape = Shape()
    STYLES[name](shape)
    if name == "peci":
        rows = []
        for z, scale, lift in ((0.77, 1.00, 0.000), (0.90, 0.99, 0.010), (1.00, 0.90, 0.016),
                               (1.00, 0.50, 0.026), (1.00, 0.00, 0.028)):
            row = []
            for k in range(48):
                a = 2 * math.pi * k / 48
                wide, long = 0.130 * scale, 0.137 * scale
                row.append(Vector((wide * math.sin(a), CENTRE_Y + 0.010 - long * math.cos(a),
                                   CHIN + z * (CROWN - CHIN) + lift + 0.012 * scale * math.cos(a) * (z - 0.77))))
            rows.append(row)
        shape.grid(rows, PECI)
    hair = head_object("Hair_" + name, rig, shape.verts, shape.faces, [mat] * 4, shape.mats)
    uv = hair.data.uv_layers.new(name="UVMap")
    for poly in hair.data.polygons:
        for li in poly.loop_indices:
            uv.data[li].uv = ((poly.material_index + 0.5) / 4, 0.5)
        poly.material_index = 0
    while len(hair.data.materials) > 1:
        hair.data.materials.pop()
    return hair


# --- painted face ----------------------------------------------------------

FACE_LEFT, FACE_BOTTOM, FACE_WIDTH, FACE_HEIGHT = -0.12, 1.04, 0.24, 0.30


def face_uv(x, z):
    return ((x - FACE_LEFT) / FACE_WIDTH, (z - FACE_BOTTOM) / FACE_HEIGHT)


class Painter:
    """Draws on a transparent canvas in head coordinates (metres)."""

    def __init__(self, width=512, scale=2):
        self.scale = scale
        self.w, self.h = width * scale, int(width * FACE_HEIGHT / FACE_WIDTH) * scale
        self.px = np.zeros((self.h, self.w, 4), dtype=np.float32)
        self.px[..., :3] = SKIN
        xs = FACE_LEFT + (np.arange(self.w) + 0.5) / self.w * FACE_WIDTH
        zs = FACE_BOTTOM + (np.arange(self.h) + 0.5) / self.h * FACE_HEIGHT
        self.x, self.z = np.meshgrid(xs.astype(np.float32), zs.astype(np.float32))

    def paint(self, mask, color, alpha=1.0):
        under = self.px[mask]
        a = under[:, 3:4]
        out = alpha + a * (1 - alpha)
        under[:, :3] = (np.array(color, dtype=np.float32) * alpha + under[:, :3] * a * (1 - alpha)) / out
        under[:, 3:4] = out
        self.px[mask] = under

    def disc(self, cx, cz, rx, rz):
        return ((self.x - cx) / rx) ** 2 + ((self.z - cz) / rz) ** 2 < 1.0

    def stroke(self, points, widths, color, alpha=1.0):
        """A line through points whose thickness varies."""
        mask = np.zeros(self.x.shape, dtype=bool)
        for (ax, az), (bx, bz), wa, wb in zip(points, points[1:], widths, widths[1:]):
            dx, dz = bx - ax, bz - az
            length = dx * dx + dz * dz or 1e-9
            t = np.clip(((self.x - ax) * dx + (self.z - az) * dz) / length, 0, 1)
            d = np.hypot(self.x - ax - t * dx, self.z - az - t * dz)
            mask |= d < (wa + (wb - wa) * t) / 2
        self.paint(mask, color, alpha)

    def result(self):
        s = self.scale
        h, w = self.h // s, self.w // s
        # Average the supersamples, weighting colour by coverage.
        weighted = self.px.copy()
        weighted[..., :3] *= weighted[..., 3:4]
        small = weighted.reshape(h, s, w, s, 4).mean(axis=(1, 3))
        alpha = small[..., 3:4]
        rgb = np.where(alpha > 1e-4, small[..., :3] / np.maximum(alpha, 1e-4), np.array(SKIN, dtype=np.float32))
        return np.concatenate([rgb, alpha], axis=-1)


# As MOODS in kid.gd has them. "kedip" is a blink.
MOODS = ("biasa", "semangat", "senang", "kaget", "aduh", "sedih", "kedip")


def paint_face(girl, mood):
    """One expression: big dark eyes with a light in them, and brows and a mouth
    that say the rest."""
    line, dark, white = (0.12, 0.065, 0.050), (0.14, 0.075, 0.055), (0.98, 0.96, 0.93)
    glow, crease, lip = (0.36, 0.18, 0.09), (0.43, 0.24, 0.17), (0.34, 0.14, 0.11)
    inside_mouth, tongue, tooth = (0.28, 0.07, 0.07), (0.86, 0.40, 0.38), (0.99, 0.97, 0.93)
    blush, tear = (0.93, 0.36, 0.30), (0.72, 0.88, 1.0)
    p = Painter()
    centre_x, centre_z, half = 0.052, 1.160, 0.0345
    steps = [i / 24 * 2 - 1 for i in range(25)]  # -1 inner corner, 1 outer

    def curve(points, widths, color=line, alpha=1.0):
        p.stroke(points, widths, color, alpha)

    for side in (1, -1):
        def at(v, z):
            return (side * (centre_x + v * half), z)

        # Rosy cheeks, always.
        for grow, alpha in ((1.0, 0.16), (0.62, 0.16)):
            p.paint(p.disc(side * 0.062, 1.128, 0.022 * grow, 0.011 * grow), blush, alpha)
        for k in (-1, 0, 1):
            curve([(side * (0.062 + k * 0.009) - 0.002, 1.124), (side * (0.062 + k * 0.009) + 0.002, 1.133)],
                  [0.0014, 0.0014], blush, 0.55)

        if mood in ("senang", "kedip"):  # closed: a smiling arch, or a resting line
            lift = 0.013 if mood == "senang" else -0.004
            pts = [at(v * 0.92, centre_z - 0.004 + lift * (1 - v * v)) for v in steps]
            curve(pts, [0.0034 + 0.0028 * (1 - abs(v)) for v in steps])
            if girl:
                curve([at(0.92, centre_z - 0.004), at(1.20, centre_z + 0.001)], [0.0030, 0.0006])
        elif mood == "aduh":  # > <
            tip = at(-0.45, centre_z - 0.002)
            curve([at(0.70, centre_z + 0.017), tip, at(0.70, centre_z - 0.019)], [0.0052, 0.0064, 0.0052])
        else:
            cx, cz = side * centre_x, centre_z - 0.002
            u = (p.x * side - centre_x) / 0.019
            if mood == "kaget":
                p.paint(p.disc(cx, cz, 0.025, 0.029), dark)
                p.paint(p.disc(cx, cz, 0.0215, 0.0255), white)
                p.paint(p.disc(cx, cz, 0.0095, 0.0110), dark)
                p.paint(p.disc(cx - 0.0030, cz + 0.0040, 0.0032, 0.0032), (1, 1, 1))
            else:
                slope = {"semangat": 0.0090, "sedih": -0.0080}.get(mood)
                open_to = p.z < (cz + 0.030 if slope is None else cz + 0.011 + slope * u)
                p.paint(p.disc(cx, cz, 0.0185, 0.0240) & open_to, dark)
                p.paint(p.disc(cx, cz - 0.006, 0.0140, 0.0150) & open_to, glow, 0.8)
                p.paint(p.disc(cx - 0.0060, cz + 0.0075, 0.0072, 0.0078) & open_to, (1, 1, 1))
                p.paint(p.disc(cx + 0.0070, cz - 0.0095, 0.0034, 0.0034), (1, 1, 1), 0.9)
                if slope is not None:
                    curve([at(v, centre_z + 0.009 + slope * v * 0.6) for v in (-0.62, 0.0, 0.62)],
                          [0.0042, 0.0052, 0.0042])
                elif girl:
                    for v, z in ((0.42, 0.020), (0.62, 0.012)):
                        curve([at(v, centre_z + z), at(v + 0.24, centre_z + z + 0.008)], [0.0042, 0.0008])

        # Brows do half the talking.
        inner, outer, arch = {"biasa": (1.2065, 1.2055, 0.0045), "semangat": (1.1925, 1.2125, 0.0015),
                              "senang": (1.2100, 1.2070, 0.0065), "kaget": (1.2190, 1.2170, 0.0060),
                              "aduh": (1.2140, 1.1975, 0.0000), "sedih": (1.2120, 1.1945, 0.0010),
                              "kedip": (1.2065, 1.2055, 0.0045)}[mood]
        width = 0.0051 if girl else 0.0084
        brow = [(side * (0.022 + 0.060 * i / 12), inner + (outer - inner) * i / 12 + arch * math.sin(math.pi * i / 12))
                for i in range(13)]
        curve(brow, [width * (1.0 - 0.6 * i / 12) for i in range(13)])

    curve([(0.0050, NOSE_Z + 0.0065), (0.0012, NOSE_Z)], [0.0006, 0.0026], crease)

    if mood in ("biasa", "kedip"):  # a small smile
        curve([(-0.020, 1.0975), (-0.010, 1.0925), (0.0, 1.0912), (0.010, 1.0925), (0.020, 1.0975)],
              [0.0012, 0.0028, 0.0030, 0.0028, 0.0012], lip)
    elif mood in ("senang", "semangat"):  # wide open
        rx, rz, top_z = (0.026, 0.028, 1.104) if mood == "senang" else (0.021, 0.020, 1.101)
        mouth = p.disc(0.0, top_z, rx, rz) & (p.z < top_z)
        p.paint(p.disc(0.0, top_z, rx + 0.0022, rz + 0.0022) & (p.z < top_z + 0.0022), lip)
        p.paint(mouth, inside_mouth)
        p.paint(mouth & (p.z > top_z - 0.0062), tooth)
        p.paint(mouth & p.disc(0.0, top_z - rz, rx * 0.66, rz * 0.45), tongue)
    elif mood == "kaget":
        p.paint(p.disc(0.0, 1.091, 0.0112, 0.0138), lip)
        p.paint(p.disc(0.0, 1.091, 0.0090, 0.0116), inside_mouth)
    elif mood == "aduh":  # a wobbly yelp
        mouth = p.disc(0.0, 1.090, 0.022, 0.0135) & (p.z < 1.094 + 0.004 * np.sin(p.x * 520))
        p.paint(mouth, inside_mouth)
        p.paint(mouth & p.disc(0.0, 1.078, 0.012, 0.006), tongue)
        curve([(x, 1.094 + 0.004 * math.sin(x * 520)) for x in [i * 0.0044 - 0.022 for i in range(11)]],
              [0.0026] * 11, lip)
        p.paint(p.disc(0.090, 1.150, 0.0060, 0.0105), tear)
    elif mood == "sedih":
        curve([(-0.017, 1.0885), (-0.008, 1.0935), (0.0, 1.0945), (0.008, 1.0935), (0.017, 1.0885)],
              [0.0012, 0.0028, 0.0030, 0.0028, 0.0012], lip)
        for x, z, rx, rz in ((0.066, 1.137, 0.0050, 0.0085), (0.069, 1.118, 0.0036, 0.0058)):
            p.paint(p.disc(x, z, rx, rz), tear)

    if not girl:  # a plaster on the cheek, from some other game
        for k in range(2):
            turn = 0.5
            u = (p.x + 0.060) * math.cos(turn) + (p.z - 1.112) * math.sin(turn)
            v = -(p.x + 0.060) * math.sin(turn) + (p.z - 1.112) * math.cos(turn)
            p.paint((np.abs(u) < 0.016) & (np.abs(v) < 0.0065), (0.93, 0.76, 0.55))
            p.paint((np.abs(u) < 0.0058) & (np.abs(v) < 0.0065), (0.85, 0.64, 0.44))
    return p.result()


def make_heads(rig, folder):
    skin, dark = material("face", color=SKIN), material("skin_dark", color=SKIN_DARK)
    body_skin = bpy.data.materials["skin"]
    hair = material("hair", color=HAIR)
    head, ears = make_head(rig, skin), make_ears(rig, body_skin, dark)
    styles = [hair_style(name, rig, hair) for name in STYLES]
    for part in [head, ears] + styles:
        for v in part.data.vertices:
            v.co += HEAD_SHIFT
    neck = join([make_neck(rig, body_skin, dark), ears])
    neck.name = "Neck"  # and the ears
    for name, girl in (("face_boy", False), ("face_girl", True)):
        for mood in MOODS:
            image = new_image(name + "_" + mood, paint_face(girl, mood), folder)
            image.filepath_raw = os.path.join(MODELS, name + "_" + mood + ".png")
            image.save()
    return [head, neck] + styles


# --- animation -------------------------------------------------------------
# Poses are stored as "deltas": the armature-space rotation of each bone away
# from its rest orientation.

LEG_ARM = ("upperarm", "lowerarm", "hand", "index", "middle", "pinky", "ring", "thumb",
           "thigh", "calf")
FINGERS = ("index", "middle", "pinky", "ring", "thumb")


def ordered(rig):
    out = []

    def walk(bone):
        out.append(bone)
        for child in bone.children:
            walk(child)

    for bone in rig.data.bones:
        if not bone.parent:
            walk(bone)
    return out


def direction(bone):
    return (bone.tail_local - bone.head_local).normalized()


class Target:
    def __init__(self, rig):
        self.rig = rig
        self.bones = ordered(rig)
        self.rest = {b.name: b.matrix_local.to_quaternion() for b in self.bones}
        self.head = {b.name: b.head_local.copy() for b in self.bones}
        self.dir = {b.name: direction(b) for b in self.bones}
        self.previous = {}
        for pose_bone in rig.pose.bones:
            pose_bone.rotation_mode = "QUATERNION"

    def positions(self, deltas, offset):
        """Joint positions for a pose, by forward kinematics."""
        pos = {}
        for bone in self.bones:
            n = bone.name
            if not bone.parent:
                pos[n] = self.head[n].copy()
                continue
            p = bone.parent.name
            pos[n] = pos[p] + deltas[p] @ (self.head[n] - self.head[p])
            if n == "pelvis":
                pos[n] += offset
        return pos

    def ground(self, deltas, offset):
        """Lifts or lowers the hips so the lower foot touches the ground."""
        joints = ("foot_l", "foot_r", "ball_l", "ball_r")
        pos = self.positions(deltas, offset)
        error = min(self.head[j].z for j in joints) - min(pos[j].z for j in joints)
        return offset + Vector((0, 0, error))

    def key(self, frame, deltas, offset):
        # A big head looks sullen with the chin down, so it is carried higher.
        deltas = dict(deltas, head=deltas["head"] @ turn(lean=-HEAD_LIFT))
        for bone in self.bones:
            n = bone.name
            parent = deltas[bone.parent.name] if bone.parent else Quaternion()
            r = self.rest[n]
            q = r.inverted() @ parent.inverted() @ deltas[n] @ r
            if n in self.previous:
                q.make_compatible(self.previous[n])
            self.previous[n] = q
            pose_bone = self.rig.pose.bones[n]
            pose_bone.rotation_quaternion = q
            pose_bone.keyframe_insert("rotation_quaternion", frame=frame)
            if n == "pelvis":
                pose_bone.location = r.inverted() @ parent.inverted() @ offset
                pose_bone.keyframe_insert("location", frame=frame)


def new_track(rig, name, fill):
    action = bpy.data.actions.new(name)
    rig.animation_data.action = action
    fill()
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, 0, action)
    strip.name = name
    track.mute = True
    rig.animation_data.action = None


def import_library():
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ANIMATIONS_GLB)
    added = [o for o in bpy.data.objects if o not in before]
    source = next(o for o in added if o.type == "ARMATURE")
    return source, added


def retarget(target, source, clip):
    """Samples a library clip as a list of (deltas, hips offset) per frame."""
    names = {b.name.lower(): b.name for b in source.data.bones}
    rest = {b.name: b.matrix_local.to_quaternion() for b in source.data.bones}
    action = bpy.data.actions[clip]
    source.animation_data_create()
    for track in source.animation_data.nla_tracks:
        track.mute = True
    source.animation_data.action = action
    if not source.animation_data.action_slot:
        source.animation_data.action_slot = action.slots[0]
    scale = target.head["pelvis"].z / source.data.bones["pelvis"].head_local.z
    align = {}
    for bone in target.bones:
        src = names.get(bone.name.lower())
        if src and bone.name.startswith(LEG_ARM):
            align[bone.name] = target.dir[bone.name].rotation_difference(direction(source.data.bones[src]))
        else:
            align[bone.name] = Quaternion()
    first, last = (int(round(v)) for v in action.frame_range)
    frames = []
    for frame in range(first, last + 1):
        bpy.context.scene.frame_set(frame)
        deltas = {}
        for bone in target.bones:
            n = bone.name
            src = names.get(n.lower())
            if src and n != "Root":
                world = source.pose.bones[src].matrix.to_quaternion()
                deltas[n] = world @ rest[src].inverted() @ align[n]
            else:
                deltas[n] = deltas[bone.parent.name] if bone.parent else Quaternion()
        hips = source.pose.bones["pelvis"]
        offset = (hips.head - source.data.bones["pelvis"].head_local) * scale
        frames.append((deltas, offset))
    return frames


def heading(forward, left, up):
    """A direction in the character's own terms (it faces -Y, its left is +X)."""
    return Vector((left, -forward, up)).normalized()


def turn(yaw=0.0, lean=0.0):
    """yaw: positive turns to its left. lean: positive bends forward."""
    return (Matrix.Rotation(math.radians(yaw), 4, "Z") @ Matrix.Rotation(math.radians(lean), 4, "X")).to_quaternion()


def posed(target, spec, fingers):
    """Builds deltas from a readable pose: torso angles plus limb directions."""
    yaw, lean = spec.get("yaw", 0.0), spec.get("lean", 0.0)
    share = {"pelvis": 0.3, "spine_01": 0.5, "spine_02": 0.75, "spine_03": 1.0}
    deltas = {}
    for bone in target.bones:
        n = bone.name
        parent = deltas[bone.parent.name] if bone.parent else Quaternion()
        if n in share:
            deltas[n] = turn(yaw * share[n], lean * share[n] + spec.get("hips_lean", 0.0))
        elif n in ("neck_01", "head"):
            deltas[n] = turn(yaw * 0.3 + spec.get("look", 0.0), lean * 0.4 + spec.get("nod", 0.0))
        elif n in spec:
            deltas[n] = target.dir[n].rotation_difference(heading(*spec[n]))
        elif n.startswith("foot") or n.startswith("ball"):
            deltas[n] = turn(spec.get("toe_" + n[-1], 0.0), spec.get("heel_" + n[-1], 0.0))
        elif n.startswith(FINGERS):
            r = target.rest[n]
            deltas[n] = parent @ r @ fingers[n] @ r.inverted()
        else:
            deltas[n] = parent
    offset = Vector((0, -spec.get("shift", 0.0), 0))
    offset = target.ground(deltas, offset)
    sit = spec.get("sit", 0.0)  # 0 = standing on the feet, 1 = seated at "hips"
    if sit > 0.0:
        offset.z += (spec["hips"] - target.head["pelvis"].z - offset.z) * sit
        # Halfway into a fall the legs could otherwise pass through the floor.
        offset.z = max(offset.z, target.ground(deltas, offset).z)
    offset.z += spec.get("lift", 0.0)
    return deltas, offset


def blend(a, b, t):
    t = t * t * (3 - 2 * t)
    out = {}
    for key in set(a) | set(b):
        x, y = a.get(key, b.get(key)), b.get(key, a.get(key))
        if key == "hips":  # a height only seated poses name; "sit" fades it in
            out[key] = x + (y - x) * t
        elif isinstance(x, tuple):
            out[key] = tuple(i + (j - i) * t for i, j in zip(x, y))
        else:
            x, y = a.get(key, 0.0), b.get(key, 0.0)
            out[key] = x + (y - x) * t
    return out


def sample(keys, seconds):
    for (t0, a), (t1, b) in zip(keys, keys[1:]):
        if seconds <= t1:
            return blend(a, b, max(0.0, (seconds - t0) / (t1 - t0)))
    return keys[-1][1]


def wave(t, phase=0.0):
    return math.sin(2 * math.pi * (t + phase))


STANCE = {  # left foot forward, right foot back
    "thigh_l": (0.34, 0.14, -0.93), "calf_l": (0.00, 0.06, -1.0),
    "thigh_r": (-0.24, -0.20, -0.95), "calf_r": (-0.46, -0.14, -0.88),
    "toe_r": -35.0, "toe_l": 5.0,
}


def pose(**kw):
    return {**STANCE, **kw}


WIND_UP = pose(yaw=-38, lean=-7, look=32, shift=-0.03,
               upperarm_r=(-0.72, -0.62, 0.16), lowerarm_r=(-0.12, -0.20, 0.97), hand_r=(0.10, -0.1, 0.99),
               upperarm_l=(0.86, 0.46, 0.04), lowerarm_l=(0.94, 0.10, 0.20), hand_l=(0.98, 0.0, 0.2))
COCKED = pose(yaw=-52, lean=-13, look=44, shift=-0.07, heel_l=-8,
              upperarm_r=(-0.90, -0.42, 0.14), lowerarm_r=(-0.55, -0.12, 0.83), hand_r=(-0.3, -0.1, 0.95),
              upperarm_l=(0.90, 0.38, 0.14), lowerarm_l=(0.95, 0.00, 0.30), hand_l=(0.96, 0.0, 0.28))
RELEASE = pose(yaw=10, lean=16, look=-6, shift=0.07, heel_r=25,
               upperarm_r=(0.30, -0.66, 0.69), lowerarm_r=(0.90, -0.14, 0.42), hand_r=(0.98, -0.05, 0.1),
               upperarm_l=(0.30, 0.78, -0.55), lowerarm_l=(0.20, 0.30, -0.93), hand_l=(0.2, 0.2, -0.96))
FOLLOW = pose(yaw=42, lean=34, look=-30, shift=0.11, heel_r=55,
              thigh_r=(-0.34, -0.10, -0.93), calf_r=(-0.82, -0.05, -0.57),
              upperarm_r=(0.72, 0.18, -0.66), lowerarm_r=(0.34, 0.76, -0.55), hand_r=(0.1, 0.8, -0.6),
              upperarm_l=(-0.45, 0.75, -0.48), lowerarm_l=(-0.70, 0.35, -0.62), hand_l=(-0.7, 0.3, -0.65))
RELAXED = {"thigh_l": (0.02, 0.07, -1.0), "calf_l": (-0.02, 0.04, -1.0),
           "thigh_r": (0.02, -0.07, -1.0), "calf_r": (-0.02, -0.04, -1.0),
           "upperarm_l": (0.0, 0.30, -0.95), "lowerarm_l": (0.14, 0.14, -0.98), "hand_l": (0.16, 0.08, -0.98),
           "upperarm_r": (0.0, -0.30, -0.95), "lowerarm_r": (0.14, -0.14, -0.98), "hand_r": (0.16, -0.08, -0.98)}

PICKUP = {"lean": 62, "nod": -30, "shift": -0.04,
          "thigh_l": (0.90, 0.16, -0.40), "calf_l": (-0.34, 0.06, -0.94),
          "thigh_r": (0.62, -0.24, -0.75), "calf_r": (-0.78, -0.10, -0.62), "heel_r": 50,
          "upperarm_r": (0.55, -0.18, -0.82), "lowerarm_r": (0.45, 0.02, -0.89), "hand_r": (0.4, 0.0, -0.92),
          "upperarm_l": (-0.15, 0.55, -0.82), "lowerarm_l": (0.55, 0.20, -0.81), "hand_l": (0.6, 0.1, -0.8)}

SIT = {"sit": 1.0, "hips": 0.17, "lean": 8, "hips_lean": -12,
       "thigh_l": (0.80, 0.28, 0.53), "calf_l": (0.52, -0.02, -0.85), "toe_l": 12.0,
       "thigh_r": (0.80, -0.28, 0.53), "calf_r": (0.52, 0.02, -0.85), "toe_r": -12.0,
       "upperarm_l": (0.34, 0.34, -0.88), "lowerarm_l": (0.90, -0.04, -0.14), "hand_l": (0.9, -0.2, -0.3),
       "upperarm_r": (0.34, -0.34, -0.88), "lowerarm_r": (0.90, 0.04, -0.14), "hand_r": (0.9, 0.2, -0.3)}

FLUNG = {"lean": -30, "nod": 18, "shift": -0.10,
         "thigh_l": (0.62, 0.20, -0.76), "calf_l": (0.20, 0.10, -0.97), "heel_l": -25,
         "thigh_r": (-0.05, -0.20, -0.98), "calf_r": (-0.35, -0.10, -0.93),
         "upperarm_l": (0.30, 0.90, 0.32), "lowerarm_l": (0.45, 0.45, 0.77), "hand_l": (0.5, 0.3, 0.8),
         "upperarm_r": (0.30, -0.90, 0.32), "lowerarm_r": (0.45, -0.45, 0.77), "hand_r": (0.5, -0.3, 0.8)}
LANDED = {"sit": 1.0, "hips": 0.16, "lean": -22, "hips_lean": -20, "nod": 24,
          "thigh_l": (0.88, 0.30, 0.36), "calf_l": (0.80, 0.14, -0.58),
          "thigh_r": (0.94, -0.28, 0.18), "calf_r": (0.90, -0.14, -0.40),
          "upperarm_l": (-0.62, 0.45, -0.64), "lowerarm_l": (-0.20, 0.20, -0.96), "hand_l": (0.0, 0.5, -0.87),
          "upperarm_r": (-0.62, -0.45, -0.64), "lowerarm_r": (-0.20, -0.20, -0.96), "hand_r": (0.0, -0.5, -0.87)}

CHEER_CROUCH = {**RELAXED, "lean": 10, "thigh_l": (0.45, 0.14, -0.88), "calf_l": (-0.36, 0.06, -0.93),
                "thigh_r": (0.45, -0.14, -0.88), "calf_r": (-0.36, -0.06, -0.93),
                "upperarm_l": (0.35, 0.60, -0.72), "lowerarm_l": (0.55, 0.20, 0.81), "hand_l": (0.3, 0.1, 0.95),
                "upperarm_r": (0.35, -0.60, -0.72), "lowerarm_r": (0.55, -0.20, 0.81), "hand_r": (0.3, -0.1, 0.95)}
CHEER_UP = {"lean": -8, "nod": -10, "lift": 0.20,
            "thigh_l": (0.05, 0.16, -0.99), "calf_l": (-0.50, 0.08, -0.86), "heel_l": 30,
            "thigh_r": (0.30, -0.16, -0.94), "calf_r": (-0.30, -0.08, -0.95), "heel_r": 30,
            "upperarm_l": (0.10, 0.62, 0.78), "lowerarm_l": (0.10, 0.28, 0.96), "hand_l": (0.1, 0.2, 0.97),
            "upperarm_r": (0.10, -0.62, 0.78), "lowerarm_r": (0.10, -0.28, 0.96), "hand_r": (0.1, -0.2, 0.97)}


# --- throwing, passing, moving ---------------------------------------------
ARMS = {k: v for k, v in RELAXED.items() if "arm" in k or "hand" in k}

# Charging a throw: from a light wind-up to the whole body coiled, front knee up.
EASY = pose(yaw=-30, lean=-4, look=26,
            upperarm_r=(-0.60, -0.70, -0.10), lowerarm_r=(-0.30, -0.30, 0.90), hand_r=(0.0, -0.1, 1.0),
            upperarm_l=(0.80, 0.45, -0.30), lowerarm_l=(0.95, 0.10, 0.10), hand_l=(1.0, 0.0, 0.1))
COILED = pose(yaw=-66, lean=-24, look=58, shift=-0.14,
              thigh_l=(0.86, 0.10, -0.42), calf_l=(0.05, 0.02, -1.0), toe_l=0.0,
              thigh_r=(-0.10, -0.18, -0.98), calf_r=(-0.34, -0.12, -0.93),
              upperarm_r=(-0.98, -0.20, 0.0), lowerarm_r=(-0.72, -0.10, 0.68), hand_r=(-0.5, -0.1, 0.86),
              upperarm_l=(0.82, 0.30, 0.48), lowerarm_l=(0.86, 0.0, 0.50), hand_l=(0.9, 0.0, 0.44))
# The whip: front foot slams down, body over it, back leg kicks up behind.
WHIP = pose(yaw=20, lean=26, look=-12, shift=0.16,
            thigh_l=(0.62, 0.14, -0.77), calf_l=(0.0, 0.05, -1.0),
            thigh_r=(-0.55, -0.20, -0.80), calf_r=(-0.82, -0.12, -0.56), heel_r=40,
            upperarm_r=(0.45, -0.55, 0.70), lowerarm_r=(0.96, -0.10, 0.25), hand_r=(1.0, -0.05, -0.1),
            upperarm_l=(-0.20, 0.80, -0.56), lowerarm_l=(-0.30, 0.40, -0.87), hand_l=(-0.3, 0.3, -0.9))
FLOURISH = pose(yaw=58, lean=52, look=-46, shift=0.20,
                thigh_l=(0.55, 0.12, -0.82), calf_l=(-0.18, 0.05, -0.98),
                thigh_r=(-0.88, -0.14, -0.45), calf_r=(-0.60, -0.05, 0.80), heel_r=70,
                upperarm_r=(0.45, 0.45, -0.77), lowerarm_r=(-0.10, 0.90, -0.42), hand_r=(-0.3, 0.9, -0.3),
                upperarm_l=(-0.80, 0.55, 0.22), lowerarm_l=(-0.85, 0.15, 0.50), hand_l=(-0.8, 0.1, 0.6))
SKIP = {**pose(**ARMS), "lean": -6, "lift": 0.10,
        "thigh_l": (0.30, 0.14, -0.94), "calf_l": (-0.30, 0.06, -0.95),
        "thigh_r": (0.55, -0.16, -0.82), "calf_r": (-0.45, -0.10, -0.89), "heel_r": 25}

# A pass is a soft underarm toss, so that it never looks like an attack.
BACK = pose(yaw=-18, lean=18, look=14, shift=-0.04,
            thigh_l=(0.50, 0.16, -0.85), calf_l=(-0.20, 0.08, -0.98),
            upperarm_r=(-0.70, -0.35, -0.62), lowerarm_r=(-0.78, -0.20, -0.59), hand_r=(-0.8, -0.1, -0.6),
            upperarm_l=(0.55, 0.65, -0.52), lowerarm_l=(0.85, 0.30, -0.43), hand_l=(0.9, 0.2, -0.3))
TOSS = pose(yaw=8, lean=12, look=-6, shift=0.08,
            thigh_l=(0.52, 0.14, -0.84), calf_l=(-0.05, 0.05, -1.0),
            upperarm_r=(0.62, -0.30, -0.72), lowerarm_r=(0.90, -0.16, -0.40), hand_r=(0.98, -0.1, -0.1),
            upperarm_l=(-0.10, 0.75, -0.65), lowerarm_l=(0.10, 0.45, -0.89), hand_l=(0.1, 0.4, -0.9))
LOB = pose(yaw=14, lean=-8, look=-10, shift=0.10, lift=0.06,
           upperarm_r=(0.70, -0.22, 0.68), lowerarm_r=(0.55, -0.10, 0.83), hand_r=(0.4, -0.05, 0.92),
           upperarm_l=(-0.35, 0.70, -0.62), lowerarm_l=(-0.30, 0.40, -0.87), hand_l=(-0.3, 0.3, -0.9))

# A hop-dive: gather, fly flat with arms out, land low and spring up.
GATHER = {**RELAXED, "lean": 34, "nod": -20,
          "thigh_l": (0.72, 0.18, -0.67), "calf_l": (-0.55, 0.08, -0.83),
          "thigh_r": (0.60, -0.18, -0.78), "calf_r": (-0.68, -0.08, -0.73), "heel_r": 30,
          "upperarm_l": (-0.60, 0.45, -0.66), "lowerarm_l": (-0.50, 0.20, -0.84),
          "upperarm_r": (-0.60, -0.45, -0.66), "lowerarm_r": (-0.50, -0.20, -0.84)}
DIVE = {**RELAXED, "lean": 62, "nod": -46, "lift": 0.34,
        "thigh_l": (-0.62, 0.22, -0.75), "calf_l": (-0.92, 0.10, -0.38), "heel_l": 50,
        "thigh_r": (-0.20, -0.20, -0.96), "calf_r": (-0.80, -0.10, -0.59), "heel_r": 50,
        "upperarm_l": (0.86, 0.45, 0.24), "lowerarm_l": (0.96, 0.10, 0.26), "hand_l": (0.97, 0.0, 0.24),
        "upperarm_r": (0.86, -0.45, 0.24), "lowerarm_r": (0.96, -0.10, 0.26), "hand_r": (0.97, 0.0, 0.24)}
SLIDE = {**RELAXED, "lean": 30, "nod": -26,
         "thigh_l": (0.86, 0.24, -0.45), "calf_l": (-0.40, 0.10, -0.91),
         "thigh_r": (-0.10, -0.30, -0.95), "calf_r": (-0.88, -0.10, -0.46), "heel_r": 55,
         "upperarm_l": (0.20, 0.92, -0.34), "lowerarm_l": (0.50, 0.70, -0.51),
         "upperarm_r": (0.20, -0.92, -0.34), "lowerarm_r": (0.50, -0.70, -0.51)}

# Skidding to a stop: weight back, front leg braced, arms out for balance.
BRAKE = {**RELAXED, "lean": -26, "nod": 16, "shift": -0.08,
         "thigh_l": (0.68, 0.14, -0.72), "calf_l": (0.45, 0.05, -0.89), "heel_l": -30,
         "thigh_r": (0.05, -0.20, -0.98), "calf_r": (-0.62, -0.10, -0.78), "heel_r": 30,
         "upperarm_l": (0.45, 0.88, 0.10), "lowerarm_l": (0.70, 0.55, 0.46),
         "upperarm_r": (0.45, -0.88, 0.10), "lowerarm_r": (0.70, -0.55, 0.46)}


def keys(seconds, *steps):
    return (seconds, lambda t: sample(list(steps), t * seconds))


def both(upper, lower, hand):
    """The same arm on both sides, mirrored."""
    out = {}
    for name, (f, l, u) in (("upperarm", upper), ("lowerarm", lower), ("hand", hand)):
        out[name + "_l"] = (f, l, u)
        out[name + "_r"] = (f, -l, u)
    return out


# Catching: up off the ground to meet it, hug it in, then show it to everyone.
MEET = {**RELAXED, "lean": -6, "nod": -12, "lift": 0.24,
        "thigh_l": (0.55, 0.16, -0.82), "calf_l": (-0.55, 0.08, -0.83), "heel_l": 30,
        "thigh_r": (0.30, -0.16, -0.94), "calf_r": (-0.70, -0.08, -0.71), "heel_r": 30,
        **both((0.66, 0.34, 0.66), (0.62, -0.10, 0.78), (0.6, -0.2, 0.77))}
ABSORB = {**RELAXED, "lean": 30, "nod": -14,
          "thigh_l": (0.70, 0.22, -0.68), "calf_l": (-0.50, 0.10, -0.86),
          "thigh_r": (0.70, -0.22, -0.68), "calf_r": (-0.50, -0.10, -0.86),
          **both((0.10, 0.45, -0.89), (0.86, -0.45, 0.24), (0.7, -0.6, 0.35))}
TADA = {**RELAXED, "lean": -10, "nod": -10, "lift": 0.10,
        "thigh_l": (0.06, 0.18, -0.98), "calf_l": (-0.04, 0.06, -1.0),
        "thigh_r": (0.34, -0.14, -0.93), "calf_r": (-0.80, -0.08, -0.59), "heel_r": 45,
        "upperarm_r": (0.16, -0.36, 0.92), "lowerarm_r": (0.10, -0.12, 0.99), "hand_r": (0.1, -0.05, 0.99),
        "upperarm_l": (0.30, 0.62, -0.72), "lowerarm_l": (0.66, 0.10, 0.74), "hand_l": (0.5, 0.0, 0.86)}
# The friend who passed it claps.
APART = {**RELAXED, "lean": 4, "nod": -8, **both((0.45, 0.62, -0.64), (0.80, 0.14, 0.58), (0.8, -0.1, 0.6))}
CLAP = {**RELAXED, "lean": 10, "nod": -6, "lift": 0.07,
        **both((0.62, 0.30, -0.72), (0.70, -0.62, 0.35), (0.6, -0.55, 0.58))}
# A team mate sees it happen: hands to the head.
ADUH = {**RELAXED, "lean": -16, "nod": -6, "shift": -0.04,
        "thigh_l": (0.30, 0.20, -0.93), "calf_l": (-0.22, 0.08, -0.97),
        "thigh_r": (0.20, -0.22, -0.95), "calf_r": (-0.30, -0.10, -0.95),
        **both((0.26, 0.82, 0.50), (-0.05, -0.78, 0.62), (-0.2, -0.9, 0.4))}
BOW = {**RELAXED, "lean": 26, "nod": 24, **both((0.18, 0.22, -0.96), (0.22, 0.08, -0.97), (0.2, 0.0, -0.98))}

# --- doing nothing ---------------------------------------------------------
# Waiting for a turn: call for the ball, warm up, egg the thrower on.
def arms(right=None, left=None):
    """Each arm as (upper, lower) in the right arm's terms; left is mirrored."""
    out = {}
    for side, pair in (("r", right), ("l", left)):
        if pair:
            for name, (f, l, u) in zip(("upperarm", "lowerarm", "hand"), (pair[0], pair[1], pair[1])):
                out[name + "_" + side] = (f, l if side == "r" else -l, u)
    return out


KNEES = {"thigh_l": (0.42, 0.20, -0.89), "calf_l": (-0.30, 0.08, -0.95),
         "thigh_r": (0.42, -0.20, -0.89), "calf_r": (-0.30, -0.08, -0.95)}
WAVE_OUT = {**RELAXED, "lean": -6, "nod": -8,
            **arms(((0.20, -0.72, 0.66), (0.20, -0.62, 0.76)), ((0.20, -0.72, 0.66), (0.20, -0.62, 0.76)))}
WAVE_IN = {**RELAXED, **KNEES, "lean": -2, "nod": -8, "lift": 0.0,
           **arms(((0.20, -0.66, 0.72), (0.25, 0.20, 0.95)), ((0.20, -0.66, 0.72), (0.25, 0.20, 0.95)))}
CROUCH = {**RELAXED, **KNEES, "lean": 14,
          **arms(((0.05, -0.45, -0.89), (0.55, -0.20, -0.81)), ((0.05, -0.45, -0.89), (0.55, -0.20, -0.81)))}
SPRING = {**RELAXED, "lean": -2, "lift": 0.17, "heel_l": 35, "heel_r": 35,
          "thigh_l": (0.10, 0.12, -0.99), "calf_l": (-0.30, 0.06, -0.95),
          "thigh_r": (0.10, -0.12, -0.99), "calf_r": (-0.30, -0.06, -0.95),
          **arms(((0.30, -0.70, -0.65), (0.75, -0.40, 0.53)), ((0.30, -0.70, -0.65), (0.75, -0.40, 0.53)))}
FIST_LOW = {**RELAXED, "lean": 24, "nod": -26,
            "thigh_l": (0.55, 0.18, -0.82), "calf_l": (-0.35, 0.08, -0.93),
            "thigh_r": (0.05, -0.20, -0.98), "calf_r": (-0.45, -0.10, -0.89),
            **arms(((0.25, -0.40, -0.88), (0.75, -0.05, 0.66)), ((0.10, -0.45, -0.89), (0.60, -0.20, -0.77)))}
FIST_UP = {**FIST_LOW, "lean": -4, "nod": -12, "lift": 0.06,
           **arms(((0.45, -0.45, 0.77), (0.15, 0.0, 0.99)), ((0.10, -0.45, -0.89), (0.60, -0.20, -0.77)))}

# Guarding: low, wide, shifting from foot to foot.
READY = {"lean": 34, "nod": -36,
         "thigh_l": (0.55, 0.46, -0.70), "calf_l": (-0.42, 0.10, -0.90),
         "thigh_r": (0.55, -0.46, -0.70), "calf_r": (-0.42, -0.10, -0.90),
         **arms(((0.25, -0.86, -0.45), (0.80, -0.55, -0.24)), ((0.25, -0.86, -0.45), (0.80, -0.55, -0.24)))}
ON_KNEES = {"lean": 46, "nod": -44,
            "thigh_l": (0.56, 0.24, -0.79), "calf_l": (-0.36, 0.08, -0.93),
            "thigh_r": (0.56, -0.24, -0.79), "calf_r": (-0.36, -0.08, -0.93),
            **arms(((0.34, -0.34, -0.88), (0.30, 0.10, -0.95)), ((0.34, -0.34, -0.88), (0.30, 0.10, -0.95)))}

# Bored.
SCRATCH = {**RELAXED, "lean": 4, "nod": 12, "look": -10,
           **arms(((0.40, -0.72, 0.56), (-0.22, 0.66, 0.72)))}
REACH_UP = {**RELAXED, "lean": -18, "nod": -18, "lift": 0.07, "heel_l": 30, "heel_r": 30,
            **arms(((0.0, -0.74, 0.67), (0.0, -0.45, 0.89)), ((0.0, -0.74, 0.67), (0.0, -0.45, 0.89)))}
SIDE_REACH = {**REACH_UP, "yaw": 18, "lean": -6, "lift": 0.0, "heel_l": 0, "heel_r": 0}
WIPE_A = {**RELAXED, "nod": 6, **arms(((0.62, -0.55, 0.56), (0.15, 0.80, 0.58)))}
WIPE_B = {**RELAXED, "nod": 2, **arms(((0.55, -0.75, 0.37), (0.45, -0.10, 0.89)))}
FLICK = {**RELAXED, "lean": -4, "nod": 4, **arms(((0.40, -0.60, -0.70), (0.90, -0.20, -0.39)),
                                                  ((0.15, -0.55, -0.82), (0.45, -0.20, -0.87)))}
AIMLOW = {**RELAXED, "lean": 8, "nod": 14, "shift": -0.03,
          "thigh_r": (-0.50, -0.14, -0.85), "calf_r": (-0.88, -0.08, -0.47), "heel_r": 30,
          **arms(((-0.35, -0.60, -0.72), (-0.20, -0.45, -0.87)), ((0.45, -0.70, -0.55), (0.70, -0.50, -0.51)))}
KICKED = {**RELAXED, "lean": -10, "nod": 6, "shift": 0.04,
          "thigh_r": (0.66, -0.10, -0.74), "calf_r": (0.62, -0.04, -0.78), "heel_r": -25,
          **arms(((0.45, -0.70, -0.55), (0.75, -0.45, -0.48)), ((-0.35, -0.65, -0.67), (-0.20, -0.50, -0.84)))}
TOSS_DOWN = {**RELAXED, "nod": 18, "lean": 8,
             **arms(((0.20, -0.35, -0.92), (0.88, -0.10, -0.46)))}
TOSS_UP = {**RELAXED, "nod": -22, "lean": -6, "lift": 0.03,
           **arms(((0.55, -0.35, -0.76), (0.80, -0.08, 0.60)))}

# Knocked out. From the front: off both feet and onto the back, legs in the air.
SMACK = {**RELAXED, "lean": -26, "nod": -34, "shift": -0.06,
         **both((0.55, 0.78, 0.28), (0.80, 0.35, 0.49), (0.8, 0.2, 0.57))}
AIR_BACK = {"lean": -24, "hips_lean": -34, "nod": -36, "lift": 0.46,
            "thigh_l": (0.86, 0.30, 0.42), "calf_l": (0.62, 0.10, 0.78),
            "thigh_r": (0.62, -0.30, -0.72), "calf_r": (0.20, -0.10, -0.97),
            **both((-0.20, 0.82, 0.54), (-0.50, 0.40, 0.77), (-0.6, 0.3, 0.74))}
LEGS_UP = {"sit": 1.0, "hips": 0.14, "lean": -4, "hips_lean": -82, "nod": -74,
           "thigh_l": (0.34, 0.34, 0.88), "calf_l": (0.62, 0.18, 0.76),
           "thigh_r": (0.66, -0.30, 0.69), "calf_r": (0.20, -0.14, 0.97),
           **both((-0.30, 0.95, 0.06), (-0.55, 0.83, 0.05), (-0.6, 0.8, 0.0))}
FLAT_BACK = {"sit": 1.0, "hips": 0.11, "lean": 0, "hips_lean": -86, "nod": -80,
             "thigh_l": (0.95, 0.32, 0.0), "calf_l": (0.90, 0.20, -0.12),
             "thigh_r": (0.82, -0.30, 0.49), "calf_r": (0.72, -0.14, -0.68),
             **both((-0.22, 0.97, 0.0), (-0.40, 0.91, 0.02), (-0.4, 0.91, 0.0))}
# From behind: windmill forward and land on the front, feet kicking up.
STUMBLE = {**RELAXED, "lean": 34, "nod": -40, "shift": 0.14,
           "thigh_l": (0.66, 0.16, -0.73), "calf_l": (0.05, 0.06, -1.0),
           "thigh_r": (-0.55, -0.20, -0.81), "calf_r": (-0.90, -0.10, -0.42),
           "upperarm_l": (0.50, 0.55, 0.67), "lowerarm_l": (0.75, 0.30, 0.59), "hand_l": (0.8, 0.2, 0.57),
           "upperarm_r": (-0.60, -0.55, 0.58), "lowerarm_r": (-0.30, -0.30, 0.90), "hand_r": (-0.2, -0.2, 0.96)}
AIR_FRONT = {"lean": 16, "hips_lean": 58, "nod": 20, "lift": 0.30,
             "thigh_l": (-0.72, 0.30, -0.62), "calf_l": (-0.95, 0.10, 0.30),
             "thigh_r": (-0.30, -0.30, -0.90), "calf_r": (-0.90, -0.14, -0.40),
             **both((0.80, 0.55, 0.24), (0.95, 0.20, 0.24), (0.97, 0.1, 0.2))}
PRONE_KICK = {"sit": 1.0, "hips": 0.13, "lean": -6, "hips_lean": 86, "nod": 52,
              "thigh_l": (-0.96, 0.28, 0.06), "calf_l": (-0.20, 0.12, 0.97),
              "thigh_r": (-0.95, -0.28, 0.12), "calf_r": (-0.62, -0.12, 0.77),
              **both((0.62, 0.78, -0.04), (0.90, -0.42, 0.02), (0.9, -0.4, 0.0))}
PRONE = {**PRONE_KICK, "calf_l": (-0.99, 0.12, 0.05), "calf_r": (-0.86, -0.12, 0.50)}
# Dazed, rubbing the head, then up with shoulders hanging.
DAZED = {**SIT, "lean": 18, "nod": 16}
RUB = {**SIT, "lean": 14, "nod": 20,
       "upperarm_r": (0.42, -0.70, 0.58), "lowerarm_r": (-0.20, 0.62, 0.76), "hand_r": (-0.4, 0.8, 0.45)}
RISE = {**BOW, "lean": 48, "nod": -6, "thigh_l": (0.80, 0.20, -0.56), "calf_l": (-0.45, 0.08, -0.89),
        "thigh_r": (0.55, -0.20, -0.81), "calf_r": (-0.70, -0.10, -0.71), "heel_r": 40}


# name: (seconds, pose as a function of 0..1)
CUSTOM = {
    "charge": keys(1.0, (0, EASY), (1.0, COILED)),
    # Starts coiled: the game releases the sandal the moment this begins.
    "throw": keys(0.72, (0, COILED), (0.09, WHIP), (0.24, FLOURISH), (0.40, FLOURISH), (0.56, SKIP),
                      (0.72, pose(**ARMS))),
    "pass": keys(0.52, (0, BACK), (0.09, TOSS), (0.22, LOB), (0.34, LOB), (0.52, pose(**ARMS))),
    "dodge": keys(0.52, (0, GATHER), (0.07, DIVE), (0.22, DIVE), (0.32, SLIDE), (0.52, RELAXED)),
    "catch": keys(0.86, (0, MEET), (0.10, MEET), (0.24, ABSORB), (0.42, TADA), (0.66, TADA), (0.86, WIND_UP)),
    "clap": keys(0.8, (0, APART), (0.13, CLAP), (0.26, APART), (0.39, CLAP), (0.52, APART), (0.65, CLAP),
                  (0.8, RELAXED)),
    "dismay": keys(1.5, (0, RELAXED), (0.14, ADUH), (0.8, {**ADUH, "nod": 8, "lean": -8}), (1.2, BOW), (1.5, RELAXED)),
    "fall_back": keys(0.8, (0, SMACK), (0.16, AIR_BACK), (0.34, AIR_BACK), (0.46, LEGS_UP), (0.62, LEGS_UP),
                       (0.8, FLAT_BACK)),
    "fall_front": keys(0.8, (0, STUMBLE), (0.20, STUMBLE), (0.34, AIR_FRONT), (0.48, PRONE_KICK),
                          (0.62, PRONE_KICK), (0.8, PRONE)),
    "get_up": keys(1.45, (0, DAZED), (0.22, {**DAZED, "look": 24}), (0.44, {**DAZED, "look": -24}),
                   (0.66, RUB), (0.82, {**RUB, "nod": 8, "look": 10}), (0.98, RUB), (1.22, RISE), (1.45, BOW)),
    "call": keys(0.7, (0, WAVE_OUT), (0.35, WAVE_IN), (0.7, WAVE_OUT)),
    "warmup": keys(0.62, (0, CROUCH), (0.24, SPRING), (0.36, SPRING), (0.62, CROUCH)),
    "fist": keys(0.66, (0, FIST_LOW), (0.2, FIST_UP), (0.34, FIST_UP), (0.66, FIST_LOW)),
    "ready": (1.1, lambda t: {**READY, "yaw": 9 * wave(t), "lean": 34 + 3 * wave(t, 0.25),
                              "thigh_l": (0.55, 0.46, -0.70 - 0.08 * wave(t)),
                              "thigh_r": (0.55, -0.46, -0.70 + 0.08 * wave(t))}),
    "knees": (2.4, lambda t: {**ON_KNEES, "lean": 46 + 4 * wave(t), "look": 14 * wave(t, 0.1)}),
    "scratch": keys(1.8, (0, RELAXED), (0.3, SCRATCH), (0.5, {**SCRATCH, "nod": 6, "hand_r": (0.1, 0.9, 0.4)}),
                  (0.7, SCRATCH), (0.9, {**SCRATCH, "nod": 6, "hand_r": (0.1, 0.9, 0.4)}), (1.1, SCRATCH),
                  (1.4, SCRATCH), (1.8, RELAXED)),
    "stretch": keys(2.0, (0, RELAXED), (0.45, REACH_UP), (0.9, REACH_UP), (1.2, SIDE_REACH),
                   (1.5, {**SIDE_REACH, "yaw": -18}), (2.0, RELAXED)),
    "wipe": keys(1.5, (0, RELAXED), (0.3, WIPE_A), (0.55, WIPE_A), (0.85, WIPE_B), (1.1, FLICK),
                     (1.5, RELAXED)),
    "kick": keys(1.4, (0, RELAXED), (0.4, AIMLOW), (0.62, AIMLOW), (0.76, KICKED), (0.95, KICKED),
                    (1.4, RELAXED)),
    "toss": keys(1.1, (0, TOSS_UP), (0.14, TOSS_DOWN), (0.3, TOSS_UP), (0.55, TOSS_UP),
                    (0.88, TOSS_DOWN), (1.1, TOSS_UP)),
    "skid": keys(0.5, (0, BRAKE), (0.30, BRAKE), (0.5, RELAXED)),
    "hold": (1.4, lambda t: blend(WIND_UP, COCKED, 0.12 + 0.12 * wave(t))),
    "pickup": (0.5, lambda t: sample([(0, RELAXED), (0.2, PICKUP), (0.3, PICKUP), (0.5, WIND_UP)], t * 0.5)),
    "sit": (2.6, lambda t: {**SIT, "lean": 8 + 2 * wave(t), "look": 16 * wave(t, 0.1)}),
    "cheer": (0.8, lambda t: sample([(0, CHEER_CROUCH), (0.35, CHEER_UP), (0.5, CHEER_UP), (0.8, CHEER_CROUCH)],
                                    t * 0.8)),
}

# game name: library clip
LIBRARY = {"idle": "Idle_Loop", "run": "Sprint_Loop", "build": "Fixing_Kneeling"}


def animate(rig):
    bpy.context.scene.render.fps = FPS
    target = Target(rig)
    source, added = import_library()
    clips = {name: retarget(target, source, clip) for name, clip in LIBRARY.items()}

    # Finger curl for the hand-made poses comes from the library's idle.
    deltas = clips["idle"][0][0]
    fingers = {}
    for bone in target.bones:
        if bone.name.startswith(FINGERS):
            r = target.rest[bone.name]
            fingers[bone.name] = r.inverted() @ deltas[bone.parent.name].inverted() @ deltas[bone.name] @ r

    # Hands hang open; only the throwing hand keeps a grip.
    grip = fingers
    fingers = {n: Quaternion().slerp(q, 0.45) for n, q in fingers.items()}
    holding = {n: (grip[n] if n.endswith("_r") else q) for n, q in fingers.items()}
    for deltas, _ in clips["idle"]:
        for bone in target.bones:
            n = bone.name
            if n in fingers:
                r = target.rest[n]
                deltas[n] = deltas[bone.parent.name] @ r @ fingers[n] @ r.inverted()

    walk = retarget(target, source, "Walk_Loop")
    bend = {"pelvis": 5.0, "spine_01": 10.0, "spine_02": 16.0, "spine_03": 22.0, "neck_01": 30.0, "head": 36.0}
    hang = both((0.14, 0.20, -0.97), (0.20, 0.08, -0.98), (0.2, 0.0, -0.98))
    clips["trudge"] = []
    for i, (d, o) in enumerate(walk):
        d = dict(d)
        for n, angle in bend.items():
            d[n] = turn(lean=angle) @ d[n]
        swing = 0.18 * wave(i / (len(walk) - 1))
        for bone in target.bones:
            n = bone.name
            if n in hang:
                f, l, u = hang[n]
                d[n] = target.dir[n].rotation_difference(heading(f + (swing if n[-1] == "l" else -swing), l, u))
            elif n.startswith(FINGERS):
                r = target.rest[n]
                d[n] = d[bone.parent.name] @ r @ r.inverted() @ walk[i][0][bone.parent.name].inverted() @ walk[i][0][n]
        clips["trudge"].append((d, Vector((0.0, 0.0, o.z))))

    for obj in added:
        bpy.data.objects.remove(obj, do_unlink=True)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    rig.animation_data_create()

    lengths = {}
    for name, frames in clips.items():
        def fill(frames=frames):
            target.previous = {}
            for i, (d, offset) in enumerate(frames):
                target.key(i, d, offset)
        new_track(rig, name, fill)
        lengths[name] = len(frames) - 1
    for name, (seconds, fn) in CUSTOM.items():
        count = round(seconds * FPS)

        hands = holding if name in ("hold", "throw", "pickup", "charge", "pass", "catch", "toss") else fingers

        def fill(fn=fn, count=count, hands=hands):
            target.previous = {}
            for i in range(count + 1):
                target.key(i, *posed(target, fn(i / count), hands))
        new_track(rig, name, fill)
        lengths[name] = count
    return lengths


def reset_pose(rig):
    for bone in rig.pose.bones:
        bone.rotation_quaternion = Quaternion()
        bone.location = Vector()


def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    folder = tempfile.mkdtemp(prefix="anak-")
    os.makedirs(MODELS, exist_ok=True)
    body, rig, suit = make_child()
    meshes = dress(body, rig, suit, folder) + make_heads(rig, folder)
    meshes = uniform.add(types.SimpleNamespace(**globals()), body, rig, meshes)
    meshes = jacket.add(types.SimpleNamespace(**globals()), body, rig, meshes)
    meshes.append(make_singlet(rig, next(m for m in meshes if m.name == "Shirt")))
    lengths = animate(rig)
    for track in rig.animation_data.nla_tracks:
        track.mute = False
    reset_pose(rig)
    select_only(rig)
    for obj in meshes:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_morph=False)
    print("verts", {o.name: len(o.data.vertices) for o in meshes})
    print("clips", lengths)
    print("wrote", OUT, os.path.getsize(OUT), "bytes")


main()
