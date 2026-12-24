"""Builds the Lempar Sandal children: body, clothes, anime head, hair, skeleton
and animations.

    blender -b --addons bl_ext.blender_org.mpfb -P scripts/make_character.py

Needs (see docs/assets.md):
  * the MPFB add-on with the "MakeHuman system assets" pack installed (CC0 assets)
  * assets-src/UAL1_Standard.glb, Quaternius' Universal Animation Library (CC0)

Writes client/models/anak.glb, one body and skeleton with every hair style, and
the painted faces client/models/face_boy.png and face_girl.png. The game picks
a hair style, face and colours for each child. The character faces -Y in
Blender, which is +Z in Godot.
"""
import math
import os
import sys
import tempfile

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

from bl_ext.blender_org.mpfb.services.humanservice import HumanService
from bl_ext.blender_org.mpfb.services.locationservice import LocationService
from bl_ext.blender_org.mpfb.services.targetservice import TargetService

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


# --- head ------------------------------------------------------------------
# A smooth anime head described by cross-sections. "f" is the height from the
# chin (0) to the top of the skull (1).

CHIN, CROWN = 1.052, 1.335
CENTRE_Y = -0.045
RINGS = (  # f, half width, depth to the front, depth to the back
    (0.00, 0.019, 0.090, -0.066), (0.06, 0.045, 0.104, -0.018), (0.14, 0.069, 0.112, 0.038),
    (0.24, 0.085, 0.115, 0.076), (0.36, 0.099, 0.111, 0.100), (0.50, 0.108, 0.113, 0.114),
    (0.64, 0.111, 0.112, 0.119), (0.76, 0.105, 0.102, 0.113), (0.86, 0.091, 0.086, 0.099),
    (0.93, 0.070, 0.065, 0.077), (0.98, 0.040, 0.037, 0.045), (1.00, 0.000, 0.000, 0.000))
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
    power = 2.0 / (2.35 if c >= 0 else 2.0)  # a flatter face than a circle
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

    def tube(self, points, radii, mat=0, seg=10):
        rows = []
        for i, p in enumerate(points):
            d = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            u = d.orthogonal().normalized()
            v = d.cross(u)
            rows.append([p + (u * math.cos(a) + v * math.sin(a)) * radii[i]
                         for a in (2 * math.pi * k / seg for k in range(seg))])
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
    shape.grid(rows)
    head = head_object("Head", rig, shape.verts, shape.faces, [skin])
    uv = head.data.uv_layers.new(name="face")
    for poly in head.data.polygons:
        front = poly.center.y < CENTRE_Y + 0.01
        for li in poly.loop_indices:
            co = head.data.vertices[head.data.loops[li].vertex_index].co
            uv.data[li].uv = face_uv(co.x, co.z) if front else (0.004, 0.004)
    return head


def make_ears(rig, skin, dark):
    shape = Shape()
    for side in (1, -1):
        turn = Matrix.Rotation(math.radians(-14 * side), 3, "Z")
        centre = Vector((0.101 * side, CENTRE_Y + 0.022, 1.160))
        shape.blob(centre, (0.011, 0.022, 0.034), 0, turn)
        shape.blob(centre + Vector((0.008 * side, -0.003, 0.0)), (0.0055, 0.009, 0.017), 1, turn)
    return head_object("Ears", rig, shape.verts, shape.faces, [skin, dark], shape.mats)


# --- hair ------------------------------------------------------------------

def interpolate(keys, x):
    for (x0, y0), (x1, y1) in zip(keys, keys[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return keys[-1][1]


def teeth(angle, period, depth):
    """A zigzag along the fringe: 0 at the roots, -depth at the tips."""
    phase = (angle / period) % 1.0
    return -depth * (1 - abs(2 * phase - 1))


# An uneven fringe, as (angle, height): the low points are the tips of locks.
CROP_FRINGE = ((-55, 0.71), (-50, 0.645), (-42.5, 0.74), (-35, 0.665), (-27.5, 0.755), (-17.5, 0.65),
               (-10, 0.765), (-2.5, 0.685), (5, 0.775), (12.5, 0.645), (20, 0.75), (30, 0.68),
               (35, 0.755), (45, 0.64), (50, 0.73), (55, 0.70))


def cap(shape, line, grow=0.011, crown=0.008, flare=0.0, rows=18):
    """Hair covering the skull down to line(angle), a height fraction."""
    columns = []
    for k in range(144):
        angle = k * 2.5
        signed = angle if angle <= 180 else angle - 360
        low = line(signed)
        column = []
        for r in range(rows + 1):
            t = (r / rows) ** 1.3  # more rows where the crown curves
            f = 1 - (1 - low) * t
            g = grow + crown * max(0.0, f - 0.6) / 0.4 + flare * t ** 3
            p = skull(max(f, 0.0), signed, g)
            if f < 0.0:
                p.z = CHIN + f * (CROWN - CHIN)
            column.append(p)
        columns.append(column)
    shape.grid([[c[r] for c in columns] for r in range(rows + 1)])


def crop_line(a):
    """Short boy's cut: jagged fringe, sideburn points, short nape."""
    side = abs(a)
    if side <= 55:
        return interpolate(CROP_FRINGE, a)
    return interpolate(((55, 0.70), (66, 0.66), (74, 0.40), (82, 0.53), (98, 0.52),
                        (120, 0.30), (145, 0.19), (180, 0.16)), side)


def side_line(a):
    """Longer fringe swept to one side."""
    side = abs(a)
    if side <= 56:
        return interpolate(((-56, 0.58), (-10, 0.64), (30, 0.74), (56, 0.77)), a) + teeth(a, 22.5, 0.085) * (1.0 + 0.45 * math.sin(a * 0.11))
    edge = 0.58 if a < 0 else 0.70
    return interpolate(((56, edge), (70, 0.58), (76, 0.38), (86, 0.52), (100, 0.48),
                        (125, 0.26), (180, 0.14)), side)


def bangs_line(bottom):
    """A girl's straight jagged bangs; the sides fall to "bottom"."""
    def line(a):
        side = abs(a)
        if side <= 57.5:
            return (0.69 + teeth(a, 11.5, 0.07) * (1.0 + 0.45 * math.sin(a * 0.17))
                    + 0.02 * math.cos(math.radians(a * 2.5)))
        return interpolate(((57.5, 0.66), (70, bottom), (180, bottom - 0.02)), side)
    return line


def hair_style(name, rig, mats):
    shape = Shape()
    if name == "crop":
        cap(shape, crop_line, grow=0.011, crown=0.010)
    elif name == "side":
        cap(shape, side_line, grow=0.014, crown=0.016)
    elif name == "spike":
        cap(shape, crop_line, grow=0.011)
        for f, angle, size in ((0.99, 0, 1.0), (0.93, 35, 0.9), (0.93, -35, 0.9), (0.95, 110, 1.0),
                               (0.95, -110, 1.0), (0.93, 180, 0.9), (0.86, 0, 0.8), (0.83, 70, 0.7),
                               (0.83, -70, 0.7), (0.80, 145, 0.8), (0.80, -145, 0.8)):
            base = skull(f, angle, 0.0)
            out = (base - Vector((0, CENTRE_Y, 1.18))).normalized()
            lean = (out + Vector((0, -0.45, 0.35))).normalized()
            points = [base + lean * (0.050 * size * t) for t in (0.0, 0.35, 0.7, 1.0)]
            shape.tube(points, [0.030 * size, 0.022 * size, 0.012 * size, 0.0005])
    elif name == "bob":
        cap(shape, bangs_line(0.02), grow=0.015, crown=0.008, flare=0.020)
    elif name == "pony":
        cap(shape, bangs_line(0.34), grow=0.013)
        root = skull(0.80, 180, 0.012)
        points = [root + Vector(p) for p in ((0, -0.005, 0), (0, 0.045, 0.012), (0, 0.075, -0.035),
                                             (0, 0.080, -0.100), (0, 0.068, -0.160), (0, 0.055, -0.200))]
        shape.tube(points, [0.026, 0.040, 0.043, 0.036, 0.024, 0.001], 0, 14)
        shape.blob(root + Vector((0, 0.022, 0.006)), (0.032, 0.014, 0.032), 1)
    elif name == "twin":
        cap(shape, bangs_line(0.34), grow=0.013)
        for side in (1, -1):
            root = skull(0.56, 112 * side, 0.012)
            points = [root + Vector((x * side, y, z)) for x, y, z in (
                (0, 0, 0), (0.040, 0.006, -0.004), (0.060, 0.010, -0.050), (0.062, 0.012, -0.110),
                (0.052, 0.012, -0.160))]
            shape.tube(points, [0.020, 0.034, 0.032, 0.022, 0.001], 0, 12)
            shape.blob(root + Vector((0.012 * side, 0.003, 0)), (0.013, 0.026, 0.026), 1)
    elif name == "peci":
        cap(shape, crop_line, grow=0.008, crown=0.0)
        rows = []
        for z, scale, lift in ((0.77, 1.00, 0.000), (0.90, 0.99, 0.010), (1.00, 0.90, 0.016),
                               (1.00, 0.50, 0.026), (1.00, 0.00, 0.028)):
            row = []
            for k in range(48):
                a = 2 * math.pi * k / 48
                wide, long = 0.116 * scale, 0.128 * scale
                row.append(Vector((wide * math.sin(a), CENTRE_Y + 0.012 - long * math.cos(a),
                                   CHIN + z * (CROWN - CHIN) + lift + 0.012 * scale * math.cos(a) * (z - 0.77))))
            rows.append(row)
        shape.grid(rows, 2)
    else:
        raise ValueError(name)
    return head_object("Hair_" + name, rig, shape.verts, shape.faces, mats, shape.mats)


HAIR_STYLES = ("crop", "side", "spike", "peci", "bob", "pony", "twin")


# --- painted face ----------------------------------------------------------

FACE_LEFT, FACE_BOTTOM, FACE_WIDTH, FACE_HEIGHT = -0.12, 1.04, 0.24, 0.30


def face_uv(x, z):
    return ((x - FACE_LEFT) / FACE_WIDTH, (z - FACE_BOTTOM) / FACE_HEIGHT)


class Painter:
    """Draws on a transparent canvas in head coordinates (metres)."""

    def __init__(self, width=1024, scale=2):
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


def paint_face(girl):
    """Large half-lidded anime eyes, thin brows, a flat mouth."""
    line, white, shade = (0.12, 0.065, 0.050), (0.97, 0.94, 0.91), (0.74, 0.66, 0.64)
    iris, rim, pupil = (0.42, 0.22, 0.11), (0.19, 0.09, 0.05), (0.07, 0.035, 0.025)
    crease = (0.43, 0.24, 0.17)
    p = Painter()
    half, centre_x, centre_z = 0.0325, 0.050, 1.165
    steps = [i / 24 * 2 - 1 for i in range(25)]  # -1 inner corner, 1 outer

    def upper(s):
        return centre_z + 0.0128 * max(0.0, 1 - abs(s) ** 4.0) ** 0.6 + 0.0024 * s

    def lower(s):
        return centre_z - 0.0185 * max(0.0, 1 - abs(s) ** 2.2) ** 0.8 + 0.0030 * s

    for side in (1, -1):
        s = (p.x * side - centre_x) / half
        inside = (np.abs(s) < 1)
        top = centre_z + 0.0128 * np.clip(1 - np.abs(s) ** 4.0, 0, 1) ** 0.6 + 0.0024 * s
        bottom = centre_z - 0.0185 * np.clip(1 - np.abs(s) ** 2.2, 0, 1) ** 0.8 + 0.0030 * s
        eye = inside & (p.z < top) & (p.z > bottom)
        p.paint(eye, white)
        p.paint(eye & (p.z > top - 0.0075), shade)
        cx, cz = side * (centre_x - 0.002), centre_z - 0.0010
        p.paint(eye & p.disc(cx, cz, 0.0183, 0.0200), rim)
        p.paint(eye & p.disc(cx, cz, 0.0158, 0.0175), iris)
        p.paint(eye & p.disc(cx, cz + 0.0090, 0.0158, 0.0110), rim, 0.75)
        p.paint(eye & p.disc(cx, cz, 0.0078, 0.0092), pupil)
        p.paint(eye & p.disc(cx - 0.0068, cz + 0.0050, 0.0046, 0.0046), (1, 1, 1))
        p.paint(eye & p.disc(cx + 0.0062, cz - 0.0078, 0.0022, 0.0022), (1, 1, 1), 0.85)

        def at(v, z):
            return (side * (centre_x + v * half), z)

        lid = [at(v, upper(v)) for v in steps]
        thick = [0.0028 + 0.0036 * min(1.0, (v + 1) / 1.5) for v in steps]
        flick = 0.0085 if girl else 0.0052
        lid.append(at(1.0 + flick / half, upper(1.0) + flick * 0.75))
        thick.append(0.0012)
        p.stroke(lid, thick, line)
        if girl:  # two extra lashes
            for v in (0.62, 0.86):
                p.stroke([at(v, upper(v)), at(v + 0.20, upper(v) + 0.0085)], [0.0030, 0.0006], line)
        p.stroke([at(v, lower(v)) for v in steps[13:]], [0.0006 + 0.0016 * (v + 0.1) for v in steps[13:]], line, 0.85)
        p.stroke([at(v, upper(v) + 0.0100) for v in steps[4:22]], [0.0014] * 18, crease, 0.75)
        brow_w = 0.0028 if girl else 0.0042
        brow = [(side * (0.024 + 0.060 * i / 12), 1.2045 + 0.0032 * math.sin(math.pi * i / 12))
                for i in range(13)]
        p.stroke(brow, [brow_w * (1.0 - 0.7 * i / 12) for i in range(13)], line)

    p.stroke([(0.0050, NOSE_Z + 0.0065), (0.0012, NOSE_Z)], [0.0006, 0.0024], crease)
    p.stroke([(-0.0190, 1.0943), (-0.007, 1.0947), (0.007, 1.0947), (0.0190, 1.0943)],
             [0.0010, 0.0027, 0.0027, 0.0010], (0.34, 0.15, 0.12))
    p.stroke([(-0.006, 1.0865), (0.006, 1.0865)], [0.0022, 0.0022], (0.64, 0.38, 0.29), 0.7)
    return p.result()


def make_heads(rig, folder):
    skin, dark = material("face", color=SKIN), material("skin_dark", color=SKIN_DARK)
    body_skin = bpy.data.materials["skin"]
    hair = material("hair", color=HAIR)
    tie = material("tie", color=(0.86, 0.20, 0.30))
    peci = material("peci", color=(0.10, 0.10, 0.13))
    parts = [make_head(rig, skin), make_ears(rig, body_skin, dark)]
    parts += [hair_style(name, rig, [hair, tie, peci]) for name in HAIR_STYLES]
    for name, girl in (("face_boy", False), ("face_girl", True)):
        image = new_image(name, paint_face(girl), folder)
        image.filepath_raw = os.path.join(MODELS, name + ".png")
        image.save()
    return parts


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


# name: (seconds, pose as a function of 0..1)
CUSTOM = {
    "hold": (1.4, lambda t: blend(WIND_UP, COCKED, 0.12 + 0.12 * wave(t))),
    # Starts cocked: the game releases the sandal the moment this begins.
    "throw": (0.62, lambda t: sample([(0, COCKED), (0.09, RELEASE), (0.25, FOLLOW), (0.42, FOLLOW),
                                      (0.62, pose(**{k: v for k, v in RELAXED.items() if "arm" in k or "hand" in k}))],
                                     t * 0.62)),
    "pickup": (0.5, lambda t: sample([(0, RELAXED), (0.2, PICKUP), (0.3, PICKUP), (0.5, WIND_UP)], t * 0.5)),
    "hit": (0.7, lambda t: sample([(0, RELAXED), (0.1, FLUNG), (0.22, FLUNG), (0.45, LANDED),
                                   (0.55, {**LANDED, "lean": -10, "nod": 4}), (0.7, LANDED)], t * 0.7)),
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

        hands = holding if name in ("hold", "throw", "pickup") else fingers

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
