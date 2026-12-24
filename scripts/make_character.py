"""Builds the Lempar Sandal child character: mesh, skeleton and animations.

    blender -b --factory-startup -P scripts/make_character.py -- [--preview DIR]

Writes client/models/anak.glb. Everything is original and generated here.
The character stands on the origin, faces +X and uses Z up (Blender), which
glTF export turns into Godot's Y up while keeping +X forward.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "client", "models", "anak.glb")
FPS = 30

# sRGB colours. "shirt" is the team colour and is overridden by the game.
COLORS = {
    "skin": "c08257", "shirt": "d8432f", "trim": "f4ead2", "shorts": "26355c",
    "hair": "1c1310", "peci": "15151a", "white": "fbf8f0", "iris": "2a1a12",
    "mouth": "7a2e2a", "blush": "c96a55", "sandal": "f0c43a", "strap": "2566b0",
}
MATS = list(COLORS)


# --- mesh building ---------------------------------------------------------

class Builder:
    def __init__(self):
        self.verts, self.weights, self.faces, self.face_mats = [], [], [], []

    def add(self, points, weights):
        start = len(self.verts)
        for p, w in zip(points, weights):
            self.verts.append(Vector(p))
            self.weights.append(w)
        return start

    def face(self, idx, mat):
        self.faces.append(idx)
        self.face_mats.append(MATS.index(mat))

    def loft(self, rings, mat, seg=14, caps=True):
        """A tube through rings of (center, rx, ry, weights). rx is depth (X)."""
        centers = [Vector(r[0]) for r in rings]
        starts = []
        for i, (_, rx, ry, w) in enumerate(rings):
            d = (centers[min(i + 1, len(rings) - 1)] - centers[max(i - 1, 0)]).normalized()
            ref = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 0, 1))
            u = (ref - d * ref.dot(d)).normalized()
            v = d.cross(u)
            pts = [centers[i] + u * (rx * math.cos(a)) + v * (ry * math.sin(a))
                   for a in (2 * math.pi * k / seg for k in range(seg))]
            starts.append(self.add(pts, [w] * seg))
        for a, b in zip(starts, starts[1:]):
            for k in range(seg):
                n = (k + 1) % seg
                self.face([a + k, a + n, b + n, b + k], mat)
        if caps:
            self.face([starts[0] + k for k in range(seg)][::-1], mat)
            self.face([starts[-1] + k for k in range(seg)], mat)

    def ball(self, center, radii, mat, weights, seg=16, rings=10, shape=None):
        c = Vector(center)
        grid = []
        for j in range(rings + 1):
            t = math.pi * j / rings
            row = []
            for k in range(seg):
                a = 2 * math.pi * k / seg
                p = c + Vector((radii[0] * math.sin(t) * math.cos(a),
                                radii[1] * math.sin(t) * math.sin(a),
                                radii[2] * math.cos(t)))
                row.append(shape(p) if shape else p)
            grid.append(self.add(row, [weights] * seg))
        for a, b in zip(grid, grid[1:]):
            for k in range(seg):
                n = (k + 1) % seg
                self.face([a + k, b + k, b + n, a + n], mat)

    def tube(self, points, radius, mat, weights, seg=6):
        rings = []
        for i, p in enumerate(points):
            taper = 0.6 if i in (0, len(points) - 1) else 1.0
            rings.append((p, radius * taper, radius * taper, weights))
        self.loft(rings, mat, seg)


def one(bone):
    return {bone: 1.0}


def mix(a, b, t):
    return {a: 1.0 - t, b: t}


HEAD_C = Vector((0.0, 0.0, 1.27))
HEAD_R = (0.235, 0.25, 0.245)


def face_x(y, z, lift=0.0):
    """Depth of the front of the head at (y, z)."""
    s = 1 - (y / HEAD_R[1]) ** 2 - ((z - HEAD_C.z) / HEAD_R[2]) ** 2
    return HEAD_R[0] * math.sqrt(max(s, 0.0)) + lift


def hairline(angle):
    """Lowest hair height by angle around the head (0 = front, 180 = back)."""
    keys = [(0, 1.425), (48, 1.405), (68, 1.335), (100, 1.31), (125, 1.19), (180, 1.165)]
    for (a0, z0), (a1, z1) in zip(keys, keys[1:]):
        if angle <= a1:
            return z0 + (z1 - z0) * (angle - a0) / (a1 - a0)
    return keys[-1][1]


def build_body():
    b = Builder()
    # Shirt with a collar and a hem stripe.
    b.loft([((0, 0, 0.565), 0.128, 0.170, one("hips")),
            ((0, 0, 0.64), 0.118, 0.155, mix("hips", "spine", 0.4)),
            ((0, 0, 0.73), 0.115, 0.152, one("spine")),
            ((0, 0, 0.82), 0.124, 0.168, mix("spine", "chest", 0.6)),
            ((0, 0, 0.91), 0.128, 0.186, one("chest")),
            ((0, 0, 0.965), 0.108, 0.172, one("chest")),
            ((0, 0, 1.005), 0.072, 0.095, mix("chest", "neck", 0.4))], "shirt", 18)
    b.loft([((0, 0, 0.565), 0.133, 0.175, one("hips")),
            ((0, 0, 0.60), 0.128, 0.168, one("hips"))], "trim", 18, caps=False)
    b.loft([((0.004, 0, 0.99), 0.078, 0.098, one("chest")),
            ((0.004, 0, 1.018), 0.066, 0.078, one("neck"))], "trim", 18, caps=False)
    b.loft([((0, 0, 0.97), 0.055, 0.058, one("chest")),
            ((0, 0, 1.07), 0.058, 0.062, one("neck"))], "skin", 12)
    # Shorts.
    b.loft([((0, 0, 0.47), 0.092, 0.135, one("hips")),
            ((0, 0, 0.53), 0.120, 0.162, one("hips")),
            ((0, 0, 0.60), 0.122, 0.163, one("hips"))], "shorts", 18)
    for side, s in ((1, "L"), (-1, "R")):
        y = side
        thigh, shin, foot = "thigh." + s, "shin." + s, "foot." + s
        b.loft([((0, 0.088 * y, 0.56), 0.092, 0.090, mix("hips", thigh, 0.5)),
                ((0, 0.096 * y, 0.48), 0.086, 0.084, one(thigh)),
                ((0, 0.100 * y, 0.37), 0.080, 0.078, one(thigh))], "shorts", 14)
        b.loft([((0, 0.096 * y, 0.46), 0.062, 0.062, one(thigh)),
                ((0, 0.100 * y, 0.37), 0.057, 0.056, one(thigh)),
                ((0, 0.100 * y, 0.33), 0.052, 0.052, mix(thigh, shin, 0.25)),
                ((0, 0.101 * y, 0.31), 0.052, 0.052, mix(thigh, shin, 0.5)),
                ((0, 0.101 * y, 0.29), 0.052, 0.052, mix(thigh, shin, 0.75)),
                ((-0.006, 0.102 * y, 0.23), 0.056, 0.052, one(shin)),
                ((-0.002, 0.104 * y, 0.14), 0.043, 0.042, one(shin)),
                ((0, 0.105 * y, 0.075), 0.035, 0.036, mix(shin, foot, 0.5))], "skin", 12)
        # Foot on a sandal jepit.
        b.ball((0.045, 0.105 * y, 0.057), (0.100, 0.056, 0.042), "skin", one(foot), 14, 8)
        b.ball((0.050, 0.105 * y, 0.022), (0.138, 0.074, 0.024), "sandal", one(foot), 18, 8)
        toe = (0.125, 0.100 * y, 0.092)
        for edge in (0.062, -0.062):
            b.tube([(0.150, 0.098 * y, 0.040), toe,
                    (0.070, 0.105 * y + edge * 0.6, 0.096),
                    (0.030, 0.105 * y + edge, 0.035)], 0.010, "strap", one(foot))
        # Arm: skin underneath a short sleeve.
        upper, fore, hand = "upper_arm." + s, "forearm." + s, "hand." + s
        b.ball((0, 0.178 * y, 0.925), (0.070, 0.066, 0.066), "shirt", mix("chest", upper, 0.5), 14, 10)
        b.loft([((0, 0.160 * y, 0.935), 0.060, 0.058, mix("chest", upper, 0.4)),
                ((0, 0.196 * y, 0.915), 0.068, 0.064, mix("chest", upper, 0.7)),
                ((0, 0.240 * y, 0.815), 0.057, 0.056, one(upper))], "shirt", 14)
        b.loft([((0, 0.205 * y, 0.895), 0.046, 0.046, one(upper)),
                ((0, 0.252 * y, 0.780), 0.042, 0.042, one(upper)),
                ((0, 0.265 * y, 0.745), 0.040, 0.040, mix(upper, fore, 0.25)),
                ((0, 0.270 * y, 0.730), 0.040, 0.040, mix(upper, fore, 0.5)),
                ((0, 0.276 * y, 0.715), 0.040, 0.040, mix(upper, fore, 0.75)),
                ((0.004, 0.290 * y, 0.670), 0.042, 0.042, one(fore)),
                ((0.010, 0.320 * y, 0.560), 0.030, 0.031, mix(fore, hand, 0.4))], "skin", 12)
        b.ball((0.012, 0.330 * y, 0.512), (0.034, 0.040, 0.056), "skin", one(hand), 12, 8)
        b.ball((0.043, 0.313 * y, 0.535), (0.019, 0.019, 0.032), "skin", one(hand), 8, 6)

    # Head and face.
    head = one("head")
    b.ball(HEAD_C, HEAD_R, "skin", head, 28, 20)
    for y in (1, -1):
        b.ball((0.0, 0.247 * y, 1.245), (0.036, 0.028, 0.058), "skin", head, 10, 8)
        b.ball((face_x(0.085 * y, 1.265, -0.016), 0.085 * y, 1.265), (0.030, 0.046, 0.058), "white", head, 14, 10)
        b.ball((face_x(0.085 * y, 1.265, 0.011), 0.081 * y, 1.260), (0.012, 0.029, 0.039), "iris", head, 12, 8)
        b.ball((face_x(0.085 * y, 1.265, 0.022), 0.070 * y, 1.278), (0.006, 0.010, 0.012), "white", head, 8, 6)
        b.tube([(face_x(v * y, z, 0.008), v * y, z) for v, z in
                ((0.038, 1.338), (0.074, 1.356), (0.110, 1.353), (0.140, 1.334))], 0.013, "hair", head)
        b.ball((face_x(0.145 * y, 1.19, -0.007), 0.145 * y, 1.19), (0.012, 0.034, 0.020), "blush", head, 10, 6)
    b.ball((face_x(0, 1.212, -0.004), 0, 1.212), (0.026, 0.030, 0.024), "skin", head, 12, 8)
    b.tube([(face_x(v, z, 0.004), v, z) for v, z in
            ((-0.062, 1.167), (-0.033, 1.145), (0.0, 1.137), (0.033, 1.145), (0.062, 1.167))],
           0.009, "mouth", head)

    # Hair: a shell around the head, pulled up to the hairline over the face.
    center, radii = Vector((-0.006, 0.0, 1.283)), (0.252, 0.266, 0.254)

    def trim_to_hairline(p):
        low = hairline(abs(math.degrees(math.atan2(p.y, p.x - center.x))))
        if p.z >= low:
            return p
        def width(z):
            return math.sqrt(max(1 - ((z - center.z) / radii[2]) ** 2, 1e-4))
        k = width(low) / width(p.z)
        return Vector((center.x + (p.x - center.x) * k, p.y * k, low))

    b.ball(center, radii, "hair", head, 36, 24, trim_to_hairline)

    # Black peci, sitting slightly back, with a thin trim.
    b.loft([((0.000, 0, 1.445), 0.212, 0.196, head),
            ((-0.012, 0, 1.520), 0.205, 0.172, head),
            ((-0.020, 0, 1.575), 0.185, 0.130, head),
            ((-0.022, 0, 1.590), 0.120, 0.060, head)], "peci", 22)
    b.loft([((0.000, 0, 1.452), 0.215, 0.199, head),
            ((-0.002, 0, 1.468), 0.214, 0.195, head)], "trim", 22, caps=False)
    return b


# --- scene, skeleton -------------------------------------------------------

BONES = {  # name: (head, tail, parent)
    "root": ((0, 0, 0), (0, 0, 0.12), None),
    "hips": ((0, 0, 0.55), (0, 0, 0.66), "root"),
    "spine": ((0, 0, 0.66), (0, 0, 0.81), "hips"),
    "chest": ((0, 0, 0.81), (0, 0, 0.99), "spine"),
    "neck": ((0, 0, 0.99), (0, 0, 1.06), "chest"),
    "head": ((0, 0, 1.06), (0, 0, 1.50), "neck"),
}
for _side, _s in ((1, "L"), (-1, "R")):
    BONES.update({
        "upper_arm." + _s: ((0, 0.180 * _side, 0.935), (0, 0.270 * _side, 0.730), "chest"),
        "forearm." + _s: ((0, 0.270 * _side, 0.730), (0.010, 0.322 * _side, 0.555), "upper_arm." + _s),
        "hand." + _s: ((0.010, 0.322 * _side, 0.555), (0.015, 0.338 * _side, 0.460), "forearm." + _s),
        "thigh." + _s: ((0, 0.094 * _side, 0.55), (0, 0.101 * _side, 0.31), "hips"),
        "shin." + _s: ((0, 0.101 * _side, 0.31), (0, 0.105 * _side, 0.075), "thigh." + _s),
        "foot." + _s: ((0, 0.105 * _side, 0.075), (0.15, 0.105 * _side, 0.03), "shin." + _s),
    })


def linear(hex_color):
    def channel(v):
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    return [channel(int(hex_color[i:i + 2], 16) / 255) for i in (0, 2, 4)] + [1.0]


def create_materials():
    out = []
    for name, color in COLORS.items():
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        shader = mat.node_tree.nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = linear(color)
        shader.inputs["Roughness"].default_value = 0.35 if name in ("iris", "white") else 0.82
        out.append(mat)
    return out


def create_armature():
    data = bpy.data.armatures.new("rig")
    rig = bpy.data.objects.new("Rig", data)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail, parent) in BONES.items():
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def create_mesh(builder, rig):
    mesh = bpy.data.meshes.new("body")
    mesh.from_pydata(builder.verts, [], builder.faces)
    for mat in create_materials():
        mesh.materials.append(mat)
    for poly, mat_index in zip(mesh.polygons, builder.face_mats):
        poly.material_index = mat_index
        poly.use_smooth = True
    obj = bpy.data.objects.new("Body", mesh)
    bpy.context.collection.objects.link(obj)
    for name in BONES:
        obj.vertex_groups.new(name=name)
    for i, weights in enumerate(builder.weights):
        for bone, value in weights.items():
            obj.vertex_groups[bone].add([i], value, "REPLACE")
    # Weld collapsed hairline points and make all normals face outward.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj.parent = rig
    obj.modifiers.new("rig", "ARMATURE").object = rig
    return obj


# --- animation -------------------------------------------------------------
# Rotations are (x, y, z) degrees about the character's own axes. For limbs that
# hang down, negative y swings forward; for the spine, positive y leans forward.
# Positive x raises the left arm outward, negative x the right.

def wave(t, phase=0.0):
    return math.sin(2 * math.pi * (t + phase))


def lerp_keys(t, keys):
    for (t0, v0), (t1, v1) in zip(keys, keys[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0)
            k = k * k * (3 - 2 * k)
            return v0 + (v1 - v0) * k
    return keys[-1][1]


def relaxed():
    return {"upper_arm.L": (4, 0, 0), "upper_arm.R": (-4, 0, 0),
            "forearm.L": (0, -10, 0), "forearm.R": (0, -10, 0)}


def idle(t):
    p = relaxed()
    p["chest"] = (0, 2 + 1.5 * wave(t), 0)
    p["head"] = (0, -1.5 * wave(t), 6 * wave(t, 0.25))
    p["upper_arm.L"] = (6 + 2 * wave(t), 0, 0)
    p["upper_arm.R"] = (-6 - 2 * wave(t), 0, 0)
    return p, (0, 0, 0.008 * wave(t))


def run(t):
    p = {"spine": (0, 10, 0), "chest": (0, 6, 7 * wave(t)), "head": (0, -10, -5 * wave(t))}
    for s, phase, side in (("L", 0.0, 1), ("R", 0.5, -1)):
        swing = wave(t, phase)
        lift = max(0.0, wave(t, phase + 0.25))  # knee folds while coming forward
        p["thigh." + s] = (0, -46 * swing - 8, 0)
        p["shin." + s] = (0, 14 + 82 * lift, 0)
        p["foot." + s] = (0, 12 * swing, 0)
        p["upper_arm." + s] = (10 * side, 48 * swing, 0)
        p["forearm." + s] = (0, -70 + 15 * swing, 0)
    return p, (0, 0, 0.045 * abs(wave(t, 0.25)) - 0.025)


def stance():
    return {"thigh.L": (6, -22, 0), "shin.L": (0, 16, 0), "thigh.R": (-6, 16, 0), "shin.R": (0, 14, 0)}


def hold(t):
    p = stance()
    p.update({"chest": (0, -4, -24), "head": (0, 0, 22),
              "upper_arm.R": (34, 132 + 4 * wave(t), 0), "forearm.R": (0, -82, 0),
              "upper_arm.L": (14, -78, 0), "forearm.L": (0, -18, 0)})
    return p, (0, 0, -0.035 + 0.006 * wave(t))


def throw(t):
    p = stance()
    arm = lerp_keys(t, [(0, 138), (0.2, 160), (0.55, 285), (1.0, 325)])
    p.update({"chest": (0, lerp_keys(t, [(0, -6), (0.55, 24), (1, 14)]),
                        lerp_keys(t, [(0, -26), (0.55, 24), (1, 6)])),
              "head": (0, 0, lerp_keys(t, [(0, 22), (0.55, -18), (1, -4)])),
              "upper_arm.R": (lerp_keys(t, [(0, 32), (0.55, 4), (1, -10)]), arm, 0),
              "forearm.R": (0, lerp_keys(t, [(0, -85), (0.55, -8), (1, -25)]), 0),
              "upper_arm.L": (14, lerp_keys(t, [(0, -80), (1, 20)]), 0),
              "forearm.L": (0, -30, 0)})
    return p, (0, 0, -0.04)


def build(t):
    p = {"spine": (0, 24, 0), "chest": (0, 18, 0), "head": (0, -18, 0)}
    for s, phase, side in (("L", 0.0, 1), ("R", 0.5, -1)):
        p["thigh." + s] = (14 * side, -92, 0)
        p["shin." + s] = (0, 122, 0)
        p["foot." + s] = (0, -30, 0)
        p["upper_arm." + s] = (8 * side, -58 - 18 * wave(t, phase), 0)
        p["forearm." + s] = (0, -26 - 16 * wave(t, phase), 0)
    return p, (-0.05, 0, -0.235)


def hit(t):
    k = lerp_keys(t, [(0, 0), (0.6, 1.0), (0.8, 0.92), (1.0, 1.0)])
    p = {"hips": (0, -86 * k, 0), "spine": (0, -4 * k, 0), "head": (0, 26 * k, 0),
         "upper_arm.L": (100 * k, -20 * k, 0), "upper_arm.R": (-100 * k, -20 * k, 0),
         "forearm.L": (0, -30, 0), "forearm.R": (0, -30, 0),
         "thigh.L": (8 * k, -16 * k, 0), "thigh.R": (-8 * k, -2 * k, 0),
         "shin.L": (0, 28 * k, 0), "shin.R": (0, 10 * k, 0)}
    return p, (-0.2 * k, 0, -0.40 * k)


def sit(t):
    p = {"spine": (0, 4 + 1.5 * wave(t), 0), "head": (0, 3, 14 * wave(t, 0.1))}
    for s, side in (("L", 1), ("R", -1)):
        p["thigh." + s] = (14 * side, -96, 0)
        p["shin." + s] = (0, 34, 0)
        p["upper_arm." + s] = (12 * side, -36, 0)
        p["forearm." + s] = (0, -34, 0)
    return p, (0, 0, -0.43)


def cheer(t):
    air = max(0.0, wave(t))
    crouch = max(0.0, -wave(t))
    p = {"chest": (0, -6, 0), "head": (0, -12, 0)}
    for s, side in (("L", 1), ("R", -1)):
        p["upper_arm." + s] = (-52 * side, -158 + 10 * wave(t), 0)
        p["forearm." + s] = (0, -14 - 26 * crouch, 0)
        p["thigh." + s] = (5 * side, -34 * crouch - 12 * air, 0)
        p["shin." + s] = (0, 62 * crouch + 30 * air, 0)
    return p, (0, 0, 0.17 * air - 0.07 * crouch)


ANIMATIONS = {  # name: (pose function, seconds, loops)
    "idle": (idle, 2.0, True), "run": (run, 0.56, True), "hold": (hold, 1.2, True),
    "throw": (throw, 0.36, False), "build": (build, 0.6, True), "hit": (hit, 0.55, False),
    "sit": (sit, 2.4, True), "cheer": (cheer, 0.7, True),
}


def bake(rig):
    rig.animation_data_create()
    rest = {b.name: b.matrix_local.to_quaternion() for b in rig.data.bones}
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    for name, (pose, seconds, _loops) in ANIMATIONS.items():
        action = bpy.data.actions.new(name)
        rig.animation_data.action = action
        frames = round(seconds * FPS)
        previous = {}
        for frame in range(frames + 1):
            rotations, offset = pose(frame / frames)
            for bone in rig.pose.bones:
                x, y, z = (math.radians(v) for v in rotations.get(bone.name, (0, 0, 0)))
                turn = (Matrix.Rotation(z, 4, "Z") @ Matrix.Rotation(x, 4, "X")
                        @ Matrix.Rotation(y, 4, "Y")).to_quaternion()
                m = rest[bone.name]
                q = m.inverted() @ turn @ m
                if bone.name in previous:
                    q.make_compatible(previous[bone.name])
                previous[bone.name] = q
                bone.rotation_quaternion = q
                bone.keyframe_insert("rotation_quaternion", frame=frame)
                if bone.name == "hips":
                    bone.location = m.inverted() @ Vector(offset)
                    bone.keyframe_insert("location", frame=frame)
        track = rig.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 0, action)
        track.mute = True
        rig.animation_data.action = None


def reset_pose(rig):
    for bone in rig.pose.bones:
        bone.rotation_quaternion = Quaternion()
        bone.location = Vector()


# --- preview ---------------------------------------------------------------

def preview(rig, folder):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x, scene.render.resolution_y = 480, 560
    scene.world = bpy.data.worlds.new("w")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = linear("b9cbe0")
    bg.inputs["Strength"].default_value = 0.75
    scene.view_settings.view_transform = "Standard"
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 2.2
    sun.data.color = (1.0, 0.91, 0.76)
    sun.rotation_euler = (math.radians(38), math.radians(32), 0)
    scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=8)
    ground = bpy.data.materials.new("ground")
    ground.use_nodes = True
    ground.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = linear("c89a66")
    bpy.context.object.data.materials.append(ground)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = 70
    scene.collection.objects.link(cam)
    scene.camera = cam

    def shoot(label, azimuth, elevation, animation=None, at=0.0, distance=4.2):
        a, e = math.radians(azimuth), math.radians(elevation)
        target = Vector((0, 0, 0.78))
        cam.location = target + Vector((math.cos(e) * math.cos(a), math.cos(e) * math.sin(a), math.sin(e))) * distance
        cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
        for track in rig.animation_data.nla_tracks:
            track.mute = track.name != animation
        reset_pose(rig)
        if animation:
            seconds = ANIMATIONS[animation][1]
            scene.frame_set(round(seconds * FPS * at))
        else:
            scene.frame_set(0)
        scene.render.filepath = os.path.join(folder, label + ".png")
        bpy.ops.render.render(write_still=True)

    shoot("01", 0, 8)
    shoot("02", -38, 12)
    shoot("03", -90, 8)
    shoot("04", 180, 15)
    shoot("05", -50, 14, "run", 0.12)
    shoot("06", -60, 14, "hold", 0.0)
    shoot("07", -60, 14, "throw", 0.6)
    shoot("08", -50, 18, "build", 0.25)
    shoot("09", -70, 22, "hit", 1.0)
    shoot("10", -40, 16, "sit", 0.0)
    shoot("11", -30, 10, "cheer", 0.25)
    shoot("12", -30, 48, None, 0.0, 5.0)


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    builder = build_body()
    rig = create_armature()
    body = create_mesh(builder, rig)
    bake(rig)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    for track in rig.animation_data.nla_tracks:
        track.mute = False
    reset_pose(rig)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB",
                              export_animation_mode="NLA_TRACKS")
    for track in rig.animation_data.nla_tracks:
        track.mute = True
    print("verts", len(body.data.vertices), "faces", len(body.data.polygons))
    print("wrote", OUT, os.path.getsize(OUT), "bytes")
    if "--preview" in args:
        folder = args[args.index("--preview") + 1]
        os.makedirs(folder, exist_ok=True)
        preview(rig, folder)


main()
