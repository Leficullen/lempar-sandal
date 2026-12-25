"""The campus clothes for the Stulo Pacil map, added to the model that
make_character.py builds: a faculty jacket, long trousers and sneakers. MERAH
wears the white jacket and BIRU the blue one; the game picks the colours and the
sheet of patches (client/models/jaket_white.png and jaket_blue.png, painted by
scripts/make_jacket_art.gd).

The cloth shares one material, "campus", which takes its colour from a place in
the same kind of five-colour strip as the school uniform: see CAMPUS in
client/scripts/kid.gd. It is joined into two meshes, the jacket and everything
below it (which onlookers wear too), and the patches into a third, so a child
on campus costs about as much to draw as one in the kampung.
"""
import math

import bmesh
import bpy
from mathutils import Vector

import uniform

# Places in the colour strip.
JACKET, LINING, TRIM, TROUSERS, SNEAKER = range(5)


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


def lay(name, rig, surface, mat, corners, rect, ray, off=0.006, steps=10):
    """A four-cornered piece thrown onto a surface along `ray`. corners are
    points in front of it: top left, top right, bottom left, bottom right as
    seen; rect (x, y, w, h) is where its picture sits in the art sheet."""
    tl, tr, bl, br = [Vector(c) for c in corners]
    ray = Vector(ray).normalized()
    verts, weights, uvs = [], [], []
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
            x, y, w, h = rect
            uvs.append(((x + w * c / steps) / 1024, 1 - (y + h * r / steps) / 1024))
    obj = uniform.mesh_object(name, rig, verts, uniform.grid_faces(steps + 1, steps + 1, False), mat, weights)
    layer = obj.data.uv_layers.new(name="UVMap")
    for poly in obj.data.polygons:
        for loop in poly.loop_indices:
            layer.data[loop].uv = uvs[obj.data.loops[loop].vertex_index]
        # face out, towards where it was thrown from
    bm = bmesh.new()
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


def on_sleeve(name, rig, surface, mat, side, s0, s1, wide, rect, off=0.005, forward=0.25):
    """A piece on the outside of an arm, from s0 to s1 down it."""
    out = Vector((1 if side == "l" else -1, -forward, 0)).normalized()
    ends = []
    for s in (s0, s1):
        c, axis = arm_point(rig, side, s)
        away = (out - axis * out.dot(axis)).normalized()
        across = axis.cross(away).normalized()
        if across.y > 0:  # left edge of the picture towards the back for one arm, the front for the other
            across = -across
        if side == "r":
            across = -across
        ends.append((c + away * 0.2, across, away))
    corners = [ends[0][0] + ends[0][1] * wide, ends[0][0] - ends[0][1] * wide,
               ends[1][0] + ends[1][1] * wide, ends[1][0] - ends[1][1] * wide]
    return lay(name, rig, surface, mat, corners, rect, -ends[0][2], off, 8)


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


def add(kit, body, rig, meshes):
    """Adds the campus clothes. kit is make_character.py's own namespace."""
    shirt, shorts = bpy.data.objects["Shirt"], bpy.data.objects["Shorts"]
    campus, art_mat = kit.material("campus"), kit.material("art", cutout=True)
    mats = {name: kit.material(name) for name in ("jacket", "lining", "trim", "trousers", "sneaker")}
    mats["art"] = art_mat
    neck = rig.data.bones["neck_01"].head_local.z
    waist = uniform.waist_height(shorts)

    # The jacket: the shirt, looser and ending at the hips, with long sleeves.
    body_part = uniform.copy_of(shirt, "JacketBody")
    inflate(body_part, 0.007)
    kit.cut_below(body_part, waist - 0.004)
    plain(body_part, mats["jacket"])
    sleeves = uniform.make_sleeves(rig, body, shirt, mats["jacket"])
    inflate(sleeves, 0.007)
    name = body_part.data.uv_layers[0].name
    sleeves.data.uv_layers.new(name=name)
    jacket = kit.join([body_part, sleeves])
    jacket.name = "Jacket"

    band = uniform.make_belt("JacketBand", rig, jacket, shorts, mats["trim"])
    for v in band.data.vertices:  # deeper than a belt, and a touch lower
        v.co.z = (waist - 0.004) + (v.co.z - waist) * 2.1

    front = (0, 1, 0)
    surface = uniform.Surface(jacket, rig)

    def quad(x0, x1, z0, z1, y=-0.3):
        return [(x0, y, z0), (x1, y, z0), (x0, y, z1), (x1, y, z1)]

    SOLID = (980, 980, 20, 20)  # a white spot of the sheet, tinted by nothing
    lining, trim = mats["lining"], mats["trim"]
    collar = [make_stand(rig, body, lining)]
    # The open neck showing the lining, then the two points of the collar.
    collar.append(lay("Vee", rig, surface, lining,
                      [(-0.026, -0.3, neck - 0.006), (0.026, -0.3, neck - 0.006),
                       (-0.002, -0.3, neck - 0.085), (0.002, -0.3, neck - 0.085)], SOLID, front, 0.004))
    for i, c in enumerate((
            [(-0.046, -0.3, neck + 0.002), (-0.018, -0.3, neck - 0.006), (-0.056, -0.3, neck - 0.040), (-0.010, -0.3, neck - 0.066)],
            [(0.018, -0.3, neck - 0.006), (0.046, -0.3, neck + 0.002), (0.010, -0.3, neck - 0.066), (0.056, -0.3, neck - 0.040)])):
        collar.append(lay("Flap_%d" % i, rig, surface, lining, c, SOLID, front, 0.010))
    collar = kit.join(collar)
    collar.name = "Lining"

    trims = [band, lay("Placket", rig, surface, trim, quad(-0.010, 0.010, neck - 0.082, waist), SOLID, front, 0.008)]
    for x in (-0.070, 0.070):
        trims.append(lay("Pocket", rig, surface, trim, quad(x - 0.034, x + 0.034, waist + 0.088, waist + 0.070),
                         SOLID, front, 0.008, 6))
    trims = kit.join(trims)
    trims.name = "JacketTrim"

    art = []
    for k in range(4):  # snaps down the front
        z = neck - 0.135 - k * (neck - 0.135 - waist - 0.012) / 3
        art.append(lay("Snap_%d" % k, rig, surface, mats["art"], quad(-0.009, 0.009, z + 0.009, z - 0.009),
                       (960, 620, 48, 48), front, 0.011, 3))
    for x in (-0.070, 0.070):
        art.append(lay("PocketSnap", rig, surface, mats["art"], quad(x - 0.009, x + 0.009, waist + 0.088, waist + 0.070),
                       (960, 620, 48, 48), front, 0.011, 3))
    # Chest: the racing stripes over the wearer's right shoulder, a name on that
    # side and a patch on the other.
    art.append(lay("Stripes", rig, surface, mats["art"], quad(-0.098, -0.056, neck + 0.004, neck - 0.064),
                   (640, 620, 96, 128), front, 0.007))
    art.append(lay("Name", rig, surface, mats["art"], quad(-0.108, -0.018, neck - 0.066, neck - 0.102),
                   (0, 620, 320, 120), front, 0.009))
    art.append(lay("Patch", rig, surface, mats["art"], quad(0.022, 0.098, neck - 0.066, neck - 0.102),
                   (320, 620, 256, 120), front, 0.009))
    art.append(lay("BackArt", rig, surface, mats["art"], quad(0.112, -0.112, neck - 0.014, waist + 0.040, 0.3),
                   (0, 0, 1024, 600), (0, -1, 0), 0.007, 16))
    art.append(on_sleeve("Number", rig, surface, mats["art"], "r", 0.18, 0.44, 0.044, (0, 760, 256, 256), forward=0.9))
    art.append(on_sleeve("Badge", rig, surface, mats["art"], "l", 0.14, 0.34, 0.040, (256, 760, 256, 256), forward=0.55))
    art.append(on_sleeve("Bands", rig, surface, mats["art"], "l", 0.42, 0.62, 0.046, (512, 760, 256, 256)))
    art.append(on_sleeve("Star", rig, surface, mats["art"], "l", 0.83, 0.94, 0.028, (768, 760, 192, 192)))
    art = kit.join(art)
    art.name = "Art"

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

    # Every piece of cloth takes its place in the strip, then they are joined.
    for piece, place in ((jacket, JACKET), (collar, LINING), (trims, TRIM), (trousers, TROUSERS),
                         (sneakers, SNEAKER)):
        uniform.paint(piece, campus, place)
    top = kit.join([jacket, collar, trims])
    top.name = "Jacket"
    slacks = kit.join([trousers, sneakers])
    slacks.name = "Slacks"
    for spare in mats.values():
        if spare != art_mat:
            bpy.data.materials.remove(spare)
    return meshes + [top, art, slacks]
