"""The campus clothes for the Stulo Pacil map, added to the model that
make_character.py builds: a faculty jacket, long trousers and sneakers. MERAH
wears the white jacket and BIRU the blue one.

The whole jacket has one material, "art": a painted sheet with its seams,
pockets, snaps and prints (client/models/jaket_white.png and jaket_blue.png,
painted by scripts/make_jacket_art.gd), each face laid on its panel. Trousers
and sneakers share "campus", which takes its colour from a place in the same
kind of five-colour strip as the school uniform: see CAMPUS in
client/scripts/kid.gd. They make two meshes, the jacket and everything below it
(which onlookers wear too), so a child on campus costs about as much to draw as
one in the kampung.
"""
import math

import bmesh
import bpy
from mathutils import Vector

import uniform

# Places in the colour strip (the first three are not used).
TROUSERS, SNEAKER = 3, 4
# Spots of the jacket's sheet painted one colour, for the collar: in the corner
# of the front panel, which no face of the body reaches (make_jacket_art.gd).
LINING_SPOT, TRIM_SPOT = (18, 18), (58, 18)  # pixels of the 1024 sheet


def inflate(obj, amount):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.normal_update()
    for v, move in [(v, v.normal * amount) for v in bm.verts]:
        v.co += move
    bm.to_mesh(obj.data)
    bm.free()


def plain(obj, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    for p in obj.data.polygons:
        p.material_index = 0
        p.use_smooth = True
    return obj


def lay(name, rig, surface, mat, corners, ray, off=0.006, steps=10):
    """A four-cornered piece thrown onto a surface along `ray`. corners are
    points in front of it: top left, top right, bottom left, bottom right as
    seen."""
    tl, tr, bl, br = [Vector(c) for c in corners]
    ray = Vector(ray).normalized()
    verts, weights = [], []
    for r in range(steps + 1):
        left, right = tl.lerp(bl, r / steps), tr.lerp(br, r / steps)
        for c in range(steps + 1):
            q = left.lerp(right, c / steps)
            hit = surface.tree.ray_cast(q - ray * 0.6, ray)[0]
            if hit is None:
                hit = surface.tree.find_nearest(q)[0]
            p = hit - ray * off
            verts.append(p)
            weights.append(surface.near(p))
    obj = uniform.mesh_object(name, rig, verts, uniform.grid_faces(steps + 1, steps + 1, False), mat, weights)
    bm = bmesh.new()  # face out, towards where it was thrown from
    bm.from_mesh(obj.data)
    bm.normal_update()
    wrong = [f for f in bm.faces if f.normal.dot(ray) > 0]
    bmesh.ops.reverse_faces(bm, faces=wrong)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def arm_point(rig, side, s):
    """A point s of the way (0 to 1) from shoulder to wrist."""
    a, b, c = [rig.data.bones[n + side].head_local.copy() for n in ("upperarm_", "lowerarm_", "hand_")]
    up, low = (b - a).length, (c - b).length
    d = s * (up + low)
    point = a.lerp(b, d / up) if d < up else b.lerp(c, (d - up) / low)
    return point, ((b - a) if d < up else (c - b)).normalized()


def make_legs(rig, body, shorts, mat):
    """Carries the shorts on down to the ankle."""
    skin, cloth = uniform.Surface(body, rig), uniform.Surface(shorts, rig)
    n, rows = 20, 14
    verts, weights, faces = [], [], []
    for side in ("l", "r"):
        knee = rig.data.bones["calf_" + side].head_local.copy()
        ankle = rig.data.bones["foot_" + side].head_local.copy()
        x_sign = 1 if side == "l" else -1
        mine = [p for p in skin.verts if p.x * x_sign > 0]
        theirs = [p for p in cloth.verts if p.x * x_sign > 0]
        top, end = knee.z + 0.045, ankle.z + 0.012
        cx0, cy0, wide = uniform.outline_ring(theirs, knee.z - 0.005, 0.018, n, 0.001)
        first = len(verts)
        for r in range(rows + 1):
            z = top + (end - top) * r / rows
            cx, cy, radii = uniform.outline_ring(mine, z, 0.018, n, 0.014)
            flare = max(0.0, 1 - (top - z) / 0.16)
            for k in range(n):
                a = 2 * math.pi * k / n
                radius = max(radii[k], 0.043)
                radius += max(0.0, wide[k] - radius) * flare
                x = cx + (cx0 - cx) * flare
                y = cy + (cy0 - cy) * flare
                p = Vector((x + math.sin(a) * radius, y - math.cos(a) * radius, z))
                verts.append(p)
                weights.append(skin.near(p) if r > 3 else cloth.near(p))
        faces += [tuple(i + first for i in f) for f in uniform.grid_faces(rows + 1, n)]
    return uniform.mesh_object("Legs", rig, verts, faces, mat, weights)


def make_stand(rig, body, mat):
    """The collar's stand round the neck."""
    surface = uniform.Surface(body, rig)
    neck = rig.data.bones["neck_01"].head_local.z
    pts = [p for p in surface.verts if abs(p.x) < 0.07]
    n = 36
    verts, weights = [], []
    for dz, grow in ((-0.012, 0.012), (0.002, 0.009), (0.016, 0.008)):
        cx, cy, radii = uniform.outline_ring(pts, neck + dz, 0.012, n, grow)
        for k in range(n):
            a = 2 * math.pi * k / n
            p = Vector((cx + math.sin(a) * radii[k], cy - math.cos(a) * radii[k], neck + dz))
            verts.append(p)
            weights.append(surface.near(p))
    return uniform.mesh_object("Stand", rig, verts, uniform.grid_faces(3, n), mat, weights)


HALF, ABOVE, BELOW = 0.17, 0.03, 0.02  # the panels' reach: see make_jacket_art.gd


def paint_panels(obj, rig, top, bottom, sleeve_only=False):
    """Lays each face on its panel of the sheet: front and back of the body
    seen flat, each sleeve unrolled from shoulder (top) to wrist."""
    mesh = obj.data
    layer = mesh.uv_layers[0] if mesh.uv_layers else mesh.uv_layers.new(name="UVMap")
    shoulder = rig.data.bones["upperarm_l"].head_local.x
    arms = {}
    for side in ("l", "r"):
        samples = [(i / 100, *arm_point(rig, side, i / 100)) for i in range(101)]
        arms[side] = samples

    def on_arm(p, side):
        t, c, axis = min(arms[side], key=lambda q: (p - q[1]).length_squared)
        out = Vector((1 if side == "l" else -1, 0, 0))
        out = (out - axis * out.dot(axis)).normalized()
        right = Vector((0, 1 if side == "l" else -1, 0))
        right = (right - axis * right.dot(axis) - out * right.dot(out)).normalized()
        d = p - c
        return 0.5 + math.atan2(d.dot(right), d.dot(out)) / (2 * math.pi), t

    for poly in mesh.polygons:
        x = poly.center.x
        loops = list(poly.loop_indices)
        points = [mesh.vertices[mesh.loops[i].vertex_index].co for i in loops]
        if sleeve_only or abs(x) > shoulder + 0.018:
            side = "l" if x > 0 else "r"
            uv = [on_arm(q, side) for q in points]
            if max(u for u, _ in uv) - min(u for u, _ in uv) > 0.5:  # round the inside of the arm
                uv = [(1.0 if u < 0.5 else u, v) for u, v in uv]
            x0 = 0.0 if side == "l" else 0.5
            for i, (u, v) in zip(loops, uv):
                layer.data[i].uv = (x0 + u * 0.5, 1 - (0.5 + v * 0.5))
        else:
            front = poly.normal.y < 0.0
            for i, q in zip(loops, points):
                u = (q.x + HALF) / (2 * HALF) if front else (HALF - q.x) / (2 * HALF)
                v = (top - q.z) / (top - bottom)
                u, v = min(max(u, 0.0), 1.0), min(max(v, 0.0), 1.0)
                layer.data[i].uv = ((0.0 if front else 0.5) + u * 0.5, 1 - v * 0.5)


def dab(obj, mat, spot):
    """Colours a whole piece from one spot of the jacket's sheet."""
    mesh = obj.data
    layer = mesh.uv_layers[0] if mesh.uv_layers else mesh.uv_layers.new(name="UVMap")
    for loop in layer.data:
        loop.uv = (spot[0] / 1024, 1 - spot[1] / 1024)
    mesh.materials.clear()
    mesh.materials.append(mat)
    for poly in mesh.polygons:
        poly.material_index = 0
    return obj


def edge(name, rig, surface, mat, a, b, wide, off):
    """A thin line stitched from a to b, (x, z) seen from the front."""
    d = Vector((b[0] - a[0], 0, b[1] - a[1])).normalized()
    n = Vector((-d.z, 0, d.x)) * wide / 2
    p, q = Vector((a[0], -0.3, a[1])), Vector((b[0], -0.3, b[1]))
    return lay(name, rig, surface, mat, [p + n, q + n, p - n, q - n], (0, 1, 0), off, 6)


def add(kit, body, rig, meshes):
    """Adds the campus clothes. kit is make_character.py's own namespace."""
    shirt, shorts = bpy.data.objects["Shirt"], bpy.data.objects["Shorts"]
    campus, art_mat = kit.material("campus"), kit.material("art", cutout=True)
    mats = {name: kit.material(name) for name in ("lining", "trim", "trousers", "sneaker")}
    neck = rig.data.bones["neck_01"].head_local.z
    waist = uniform.waist_height(shorts)
    top, bottom = neck + ABOVE, waist - 0.004 - BELOW

    body_part = uniform.copy_of(shirt, "JacketBody")
    inflate(body_part, 0.007)
    kit.cut_below(body_part, waist - 0.004)
    plain(body_part, art_mat)
    sleeves = uniform.make_sleeves(rig, body, shirt, art_mat)
    inflate(sleeves, 0.007)
    name = body_part.data.uv_layers[0].name
    sleeves.data.uv_layers.new(name=name)
    paint_panels(body_part, rig, top, bottom)
    paint_panels(sleeves, rig, top, bottom, True)
    jacket = kit.join([body_part, sleeves])
    jacket.name = "Jacket"

    band = uniform.make_belt("JacketBand", rig, jacket, shorts, art_mat)
    for v in band.data.vertices:  # deeper than a belt, and a touch lower
        v.co.z = (waist - 0.004) + (v.co.z - waist) * 2.1
    band.data.update()
    paint_panels(band, rig, top, bottom)

    front = (0, 1, 0)
    surface = uniform.Surface(jacket, rig)
    lining, trim = mats["lining"], mats["trim"]
    collar = [make_stand(rig, body, lining)]
    edges = []
    for i, side in enumerate((-1, 1)):
        a, b = (side * 0.044, neck + 0.004), (side * 0.012, neck - 0.008)
        c, d = (side * 0.060, neck - 0.038), (side * 0.020, neck - 0.058)
        corners = [(p[0], -0.3, p[1]) for p in ((a, b, c, d) if side < 0 else (b, a, d, c))]
        collar.append(lay("Flap_%d" % i, rig, surface, lining, corners, front, 0.011))
        for j, (p, q) in enumerate(((a, c), (c, d), (d, b))):
            edges.append(edge("FlapEdge_%d%d" % (i, j), rig, surface, trim, p, q, 0.0035, 0.0125))
    collar = kit.join(collar)
    collar.name = "Lining"
    edges = kit.join(edges)
    edges.name = "FlapEdges"

    trousers = uniform.copy_of(shorts, "TrousersTop")
    inflate(trousers, 0.004)
    plain(trousers, mats["trousers"])
    legs = make_legs(rig, body, trousers, mats["trousers"])
    legs.data.uv_layers.new(name=trousers.data.uv_layers[0].name)
    trousers = kit.join([trousers, legs])
    trousers.name = "Trousers"

    shoes, socks = uniform.make_shoes(kit, rig, body, mats["sneaker"], mats["sneaker"])
    shoes.name, socks.name = "Sneakers", "SneakerSocks"
    sneakers = kit.join([shoes, socks])

    dab(collar, art_mat, LINING_SPOT)
    dab(edges, art_mat, TRIM_SPOT)
    for piece, place in ((trousers, TROUSERS), (sneakers, SNEAKER)):
        uniform.paint(piece, campus, place)
    jacket = kit.join([jacket, band, collar, edges])
    jacket.name = "Jacket"
    slacks = kit.join([trousers, sneakers])
    slacks.name = "Slacks"
    for spare in mats.values():
        bpy.data.materials.remove(spare)
    return meshes + [jacket, slacks]
