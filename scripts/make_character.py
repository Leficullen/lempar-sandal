"""Builds the Lempar Sandal child: body, clothes, skeleton and animations.

    blender -b --addons bl_ext.blender_org.mpfb -P scripts/make_character.py -- [--preview DIR]

Needs (see docs/assets.md):
  * the MPFB add-on with the "MakeHuman system assets" pack installed (CC0 assets)
  * assets-src/UAL1_Standard.glb, Quaternius' Universal Animation Library (CC0)

Writes client/models/anak.glb. The character faces -Y in Blender, which is +Z
in Godot.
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
OUT = os.path.join(ROOT, "client", "models", "anak.glb")
ANIMATIONS_GLB = os.path.join(ROOT, "assets-src", "UAL1_Standard.glb")
FPS = 30

SKIN_TINT = (0.98, 0.82, 0.67)  # multiplied onto the light skin texture
SHORTS_COLOR = (1.0, 0.96, 0.87)
SHIRT_COLOR = (0.75, 0.10, 0.08)  # the game overrides this with the team colour
PRINT_TEXT = "17 AGUSTUS"
HEAD_SCALE = 1.13  # children's heads are large for their bodies

# MakeHuman face targets (folder/name, weight) that make the face read as a child.
FACE = (("eyes/l-eye-scale-incr", 1.0), ("eyes/r-eye-scale-incr", 1.0),
        ("cheek/l-cheek-volume-incr", 0.5), ("cheek/r-cheek-volume-incr", 0.5),
        ("chin/chin-height-decr", 0.5), ("nose/nose-scale-vert-decr", 0.4),
        ("head/head-round", 0.4), ("mouth/mouth-angles-up", 1.0))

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


def add_catchlights(px):
    """A white glint on each iris (the two sit at fixed places in the texture)."""
    h, w = px.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    for u, v in ((0.289, 0.293), (0.705, 0.705)):
        glint = (x / w - (u - 0.042)) ** 2 + (y / h - (v + 0.045)) ** 2 < 0.032 ** 2
        px[..., :3][glint] = 1.0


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
    macro.update(gender=1.0, age=0.17, muscle=0.5, weight=0.45, height=0.5, proportions=0.6)
    macro["race"] = {"asian": 1.0, "caucasian": 0.0, "african": 0.0}
    body = HumanService.create_human(macro_detail_dict=macro)
    targets = LocationService.get_mpfb_data("targets")
    for target, weight in FACE:
        path = os.path.join(targets, target + ".target.gz")
        if not os.path.isfile(path):
            raise FileNotFoundError(path)
        TargetService.load_target(body, path, weight=weight, name=target.split("/")[1])
    rig = HumanService.add_builtin_rig(body, "game_engine")
    data = LocationService.get_user_data()

    def add(folder, name, kind):
        path = os.path.join(data, folder, name, name + ".mhclo")
        return HumanService.add_mhclo_asset(path, body, asset_type=kind, subdiv_levels=0,
                                            material_type="GAMEENGINE")

    parts = {
        "eyes": add("eyes", "low-poly", "Eyes"),
        "hair": add("hair", "short02", "Hair"),
        "brows": add("eyebrows", "eyebrow001", "Eyebrows"),
        "lashes": add("eyelashes", "eyelashes01", "Eyelashes"),
        "suit": add("clothes", "male_casualsuit06", "Clothes"),
    }
    return body, rig, parts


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
    """Keeps only skin that can be seen: drops helper geometry and everything
    the shirt and shorts cover."""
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
        main = max(bones, key=bones.get)
        if main in torso:
            return True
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

    for o in pieces:
        print("piece", len(o.data.vertices), round(bottom(o), 3), round(top(o), 3))
    shirt_parts = [o for o in pieces if top(o) > waist and bottom(o) > knee]
    pant_parts = [o for o in pieces if o not in shirt_parts]
    shirt, shorts = join(shirt_parts), join(pant_parts)
    shirt.name, shorts.name = "Shirt", "Shorts"
    cut_below(shorts, knee - 0.02)

    for obj, base, flare in ((shirt, 0.010, 0.013), (shorts, 0.005, 0.014)):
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
    print("shirt hem", round(bottom(shirt), 3), "knee", round(knee, 3))
    return shirt, shorts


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
    width, height = 0.42, 0.21  # the canvas; the text is 0.2 wide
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
    for v, move in [(v, v.normal * 0.004) for v in bm.verts]:
        v.co += move
    uv = bm.loops.layers.uv.verify()
    for face in bm.faces:
        for loop in face.loops:
            co = loop.vert.co
            loop[uv].uv = ((co.x + width / 2) / width, (co.z - z + height / 2) / height)
    print("print faces", len(bm.faces))
    bm.to_mesh(copy.data)
    bm.free()
    image = new_image("print", load_pixels(render_text(PRINT_TEXT, folder, 0.2 / width), 1024), folder)
    set_material(copy, material("print", image, cutout=True, clamp=True))
    return copy


def enlarge_head(objects, rig):
    pivot = rig.data.bones["head"].head_local
    for obj in objects:
        group = obj.vertex_groups.get("head")
        if not group:
            continue
        for v in obj.data.vertices:
            weight = next((g.weight for g in v.groups if g.group == group.index), 0.0)
            v.co += (v.co - pivot) * (HEAD_SCALE - 1) * min(weight, 1.0)


def dress(body, rig, parts, folder):
    data = LocationService.get_user_data()
    bake_shape(body)
    trim_body(body, rig)

    skin = load_pixels(os.path.join(data, "skins/young_asian_male/young_lightskinned_male_diffuse3.png"), 1024)
    # Flatten blotches and pores; cartoon skin is close to one colour.
    tone = np.median(skin[..., :3].reshape(-1, 3), axis=0)
    skin[..., :3] = tone + (skin[..., :3] - tone) * 0.6
    skin[..., :3] *= np.array(SKIN_TINT, dtype=np.float32)
    set_material(body, material("skin", new_image("skin", skin, folder)))

    def original(obj, size):
        for node in obj.material_slots[0].material.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image and "normal" not in node.image.name:
                return load_pixels(bpy.path.abspath(node.image.filepath), size)
        raise RuntimeError("no texture on " + obj.name)

    for key, name, tint, cutout, size in (
            ("eyes", "eyes", 1.0, False, 256), ("hair", "hair", 0.36, True, 512),
            ("brows", "brows", 0.5, True, 256), ("lashes", "lashes", 0.4, True, 256)):
        obj = parts[key]
        bake_shape(obj)
        px = original(obj, size)
        px[..., :3] *= tint
        if key == "eyes":
            px[..., :3][px[..., :3].max(axis=-1) < 0.55] *= 0.6
            add_catchlights(px)
        set_material(obj, material(name, new_image(name, px, folder), cutout=cutout))

    eye_level = sum(v.co.z for v in parts["eyes"].data.vertices) / len(parts["eyes"].data.vertices)
    delete_verts(parts["lashes"], lambda v, w: v.co.z < eye_level)
    head = [body, parts["eyes"], parts["hair"], parts["brows"], parts["lashes"]]
    enlarge_head(head, rig)

    cloth = paint_out_logos(original(parts["suit"], 1024))
    shirt, shorts = make_clothes(parts["suit"], rig)
    set_material(shirt, material("shirt", new_image("shirt_folds", fold_shading(cloth, 0.35), folder), SHIRT_COLOR))
    set_material(shorts, material("shorts", new_image("shorts_folds", fold_shading(cloth, 0.14), folder), SHORTS_COLOR))
    printed = make_print(shirt, rig, folder)
    meshes = [body, parts["eyes"], parts["hair"], parts["brows"], parts["lashes"], shirt, shorts, printed]
    for obj in meshes:
        for mod in list(obj.modifiers):
            if mod.type != "ARMATURE":
                obj.modifiers.remove(mod)
    return meshes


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


# --- preview ---------------------------------------------------------------

def preview(rig, lengths, folder):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 480, 600
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.47, 0.6, 0.75, 1)
    bg.inputs["Strength"].default_value = 0.85
    scene.view_settings.view_transform = "Standard"
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.4
    sun.data.color = (1.0, 0.9, 0.76)
    sun.rotation_euler = (math.radians(48), math.radians(-28), 0)
    scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=8)
    ground = bpy.data.materials.new("ground")
    ground.use_nodes = True
    ground.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.3, 0.17, 0.08, 1)
    bpy.context.object.data.materials.append(ground)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 70
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shoot(label, azimuth, elevation, clip, at, distance=3.6, height=0.68):
        # azimuth 0 looks at the face; positive moves round to its left side
        a, e = math.radians(azimuth - 90), math.radians(elevation)
        focus = Vector((0, 0, height))
        cam.location = focus + Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e))) * distance
        cam.rotation_euler = (focus - cam.location).to_track_quat("-Z", "Y").to_euler()
        for track in rig.animation_data.nla_tracks:
            track.mute = track.name != clip
        reset_pose(rig)
        scene.frame_set(round(lengths.get(clip, 0) * at))
        scene.render.filepath = os.path.join(folder, label + ".png")
        bpy.ops.render.render(write_still=True)

    shoot("01", 0, 5, "idle", 0)
    shoot("02", 40, 8, "idle", 0)
    shoot("03", 12, 2, "idle", 0, 1.15, 1.2)
    shoot("04", 180, 12, "idle", 0)
    shoot("05", 75, 8, "run", 0.1)
    shoot("06", 75, 8, "run", 0.6)
    shoot("07", 60, 10, "hold", 0)
    shoot("08", 60, 10, "throw", 0.15)
    shoot("09", 60, 10, "throw", 0.45)
    shoot("10", 55, 12, "pickup", 0.5)
    shoot("11", 45, 15, "build", 0.3)
    shoot("12", 55, 15, "hit", 0.2)
    shoot("13", 55, 18, "hit", 1.0)
    shoot("14", 35, 15, "sit", 0)
    shoot("15", 15, 8, "cheer", 0.45)
    shoot("16", 35, 45, "idle", 0, 4.4)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    folder = tempfile.mkdtemp(prefix="anak-")
    body, rig, parts = make_child()
    meshes = dress(body, rig, parts, folder)
    lengths = animate(rig)
    for track in rig.animation_data.nla_tracks:
        track.mute = False
    reset_pose(rig)
    select_only(rig)
    for obj in meshes:
        obj.select_set(True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True,
                              export_animation_mode="NLA_TRACKS", export_morph=False)
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    print("verts", sum(len(o.data.vertices) for o in meshes),
          "height", round(max(v.co.z for v in parts["hair"].data.vertices), 3))
    print("clips", lengths)
    print("wrote", OUT, os.path.getsize(OUT), "bytes")
    if "--preview" in args:
        out = args[args.index("--preview") + 1]
        os.makedirs(out, exist_ok=True)
        preview(rig, lengths, out)


main()
