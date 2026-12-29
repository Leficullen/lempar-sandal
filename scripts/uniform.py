"""The school uniform pieces of the children, added to the model that
make_character.py builds. MERAH wears them as primary school (SD) uniform and
BIRU as junior high (SMP); the game picks the colour.

The small pieces share one material, "uniform", and are joined into one mesh so
that a child in uniform costs about as much to draw as one without. Each piece
takes its colour from a place in a five-colour strip that the game paints: see
UNIFORM_SWATCHES in client/scripts/kid.gd.
"""
import math

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

import clothes

# Places in the colour strip.
TEAM, BLACK, COLLAR, GOLD, WHITE = range(5)
SWATCHES = 5


def paint(obj, mat, *places):
    """Gives a piece its colour: places[i] for faces of material i."""
    mesh = obj.data
    layer = mesh.uv_layers[0] if mesh.uv_layers else mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        u = (places[min(poly.material_index, len(places) - 1)] + 0.5) / SWATCHES
        for loop in poly.loop_indices:
            layer.data[loop].uv = (u, 0.5)
        poly.material_index = 0
    mesh.materials.clear()
    mesh.materials.append(mat)
    return obj


def copy_of(obj, name):
    out = obj.copy()
    out.data = obj.data.copy()
    out.name = name
    bpy.context.collection.objects.link(out)
    return out


def mesh_object(name, rig, verts, faces, mat, weights):
    """weights: one {bone: weight} per vertex."""
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(mat)
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    groups = {}
    for i, w in enumerate(weights):
        total = sum(w.values()) or 1.0
        for bone, value in w.items():
            if value <= 0:
                continue
            if bone not in groups:
                groups[bone] = obj.vertex_groups.new(name=bone)
            groups[bone].add([i], value / total, "REPLACE")
    obj.parent = rig
    obj.modifiers.new("rig", "ARMATURE").object = rig
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    return obj


def grid_faces(rows, n, closed=True):
    out = []
    for r in range(rows - 1):
        for k in range(n if closed else n - 1):
            a, b = r * n + k, r * n + (k + 1) % n
            out.append((a, b, b + n, a + n))
    return out


class Surface:
    """A source mesh to lay things on and to borrow bone weights from."""
    def __init__(self, obj, rig):
        self.verts = [v.co.copy() for v in obj.data.vertices]
        self.tree = BVHTree.FromPolygons(self.verts, [list(p.vertices) for p in obj.data.polygons])
        names = {g.index: g.name for g in obj.vertex_groups}
        self.weights = [{names[g.group]: g.weight for g in v.groups if names[g.group] in rig.data.bones}
                        for v in obj.data.vertices]
        self.kd = KDTree(len(self.verts))
        for i, co in enumerate(self.verts):
            self.kd.insert(co, i)
        self.kd.balance()

    def near(self, p):
        return dict(self.weights[self.kd.find(p)[1]])

    def front(self, x, z, off):
        hit = self.tree.ray_cast(Vector((x, -1.0, z)), Vector((0, 1, 0)))[0]
        if hit is None:
            hit = self.tree.find_nearest(Vector((x, -0.2, z)))[0]
        return Vector((x, hit.y - off, z))


def outline_ring(points, z, band, n, margin):
    """A ring at height z that encloses the points near that height."""
    near = [p for p in points if abs(p.z - z) < band] or sorted(points, key=lambda p: abs(p.z - z))[:40]
    cx = (min(p.x for p in near) + max(p.x for p in near)) / 2
    cy = (min(p.y for p in near) + max(p.y for p in near)) / 2
    radii = []
    for k in range(n):
        a = 2 * math.pi * k / n
        dx, dy = math.sin(a), -math.cos(a)
        radii.append(max((p.x - cx) * dx + (p.y - cy) * dy for p in near) + margin)
    return cx, cy, radii


def waist_height(shorts):
    return max(v.co.z for v in shorts.data.vertices) - 0.020


def make_skirt(rig, shorts, shirt, mat):
    """Over the tucked shirt, so its weights start as the shirt's."""
    pts = [v.co.copy() for v in shorts.data.vertices]
    cloth = [v.co.copy() for v in shirt.data.vertices if abs(v.co.x) < 0.17]  # not the sleeves
    surface = Surface(shirt, rig)
    top = waist_height(shorts)
    hem = rig.data.bones["calf_l"].head_local.z - 0.035
    n, rows = 48, 14
    verts, weights, previous = [], [], None
    for r in range(rows + 1):
        t = r / rows
        z = top + (hem - top) * t
        cx, cy, radii = outline_ring(pts, z, 0.03, n, 0.008 + 0.016 * t)
        if r < 3:
            _, _, over = outline_ring(cloth, z, 0.02, n, 0.004)
            radii = [max(a, b) for a, b in zip(radii, over)]
        if previous:  # a skirt only widens on the way down
            radii = [max(a, b) for a, b in zip(radii, previous)]
        previous = radii
        for k in range(n):
            a = 2 * math.pi * k / n
            fold = 1 + 0.045 * t * math.cos(12 * a)
            p = Vector((cx + math.sin(a) * radii[k] * fold, cy - math.cos(a) * radii[k] * fold, z))
            verts.append(p)
            swing = 0.9 * t ** 0.8
            left = max(0.0, min(1.0, 0.5 + p.x / 0.13))
            high = surface.near(p)
            total = sum(high.values()) or 1.0
            own = max(0.0, 1 - t * 4)  # the waist moves with the shirt
            w = {bone: value / total * own for bone, value in high.items()}
            w["pelvis"] = w.get("pelvis", 0) + (1 - own) * (1 - swing)
            w["thigh_l"] = w.get("thigh_l", 0) + (1 - own) * swing * left
            w["thigh_r"] = w.get("thigh_r", 0) + (1 - own) * swing * (1 - left)
            weights.append(w)
    return mesh_object("Skirt", rig, verts, grid_faces(rows + 1, n), mat, weights)


def make_belt(name, rig, shirt, under, mat):
    """A dark band round the waist, over the shirt and whatever is below it."""
    pts = [v.co.copy() for v in under.data.vertices]
    cloth = [v.co.copy() for v in shirt.data.vertices if abs(v.co.x) < 0.17]
    surface = Surface(shirt, rig)
    top = waist_height(bpy.data.objects["Shorts"])
    n = 48
    verts, weights = [], []
    for r, (dz, out) in enumerate(((0.011, 0.001), (0.008, 0.004), (-0.008, 0.004), (-0.011, 0.001))):
        z = top + dz
        cx, cy, radii = outline_ring(pts, top, 0.03, n, 0.008)
        _, _, over = outline_ring(cloth, top, 0.02, n, 0.004)
        for k in range(n):
            a = 2 * math.pi * k / n
            radius = max(radii[k], over[k]) + out
            p = Vector((cx + math.sin(a) * radius, cy - math.cos(a) * radius, z))
            verts.append(p)
            weights.append(surface.near(p))
    return mesh_object(name, rig, verts, grid_faces(4, n), mat, weights)


def make_tie(rig, shirt, mat):
    surface = Surface(shirt, rig)
    neck = rig.data.bones["neck_01"].head_local.z
    top, end = neck - 0.028, neck - 0.200
    verts, weights = [], []
    shape = ((0.00, 0.013), (0.07, 0.019), (0.15, 0.010), (0.45, 0.019), (0.78, 0.027), (0.90, 0.020), (1.00, 0.001))
    for t, half in shape:
        z = top + (end - top) * t
        for i in range(5):
            x = half * (i / 2 - 1)
            p = surface.front(x, z, 0.007 if t > 0.1 else 0.010)
            verts.append(p)
            weights.append(surface.near(p))
    return mesh_object("Tie", rig, verts, grid_faces(len(shape), 5, False), mat, weights)


def make_patch(name, rig, shirt, mat, corners, off=0.006, steps=4):
    """A four-cornered piece lying on the shirt's front: corners (x, z) go
    top left, top right, bottom left, bottom right."""
    surface = Surface(shirt, rig)
    tl, tr, bl, br = [Vector((x, 0, z)) for x, z in corners]
    verts, weights = [], []
    for r in range(steps + 1):
        left, right = tl.lerp(bl, r / steps), tr.lerp(br, r / steps)
        for c in range(steps + 1):
            q = left.lerp(right, c / steps)
            p = surface.front(q.x, q.z, off)
            verts.append(p)
            weights.append(surface.near(p))
    return mesh_object(name, rig, verts, grid_faces(steps + 1, steps + 1, False), mat, weights)


def make_shoes(kit, rig, body, shoe_mat, sock_mat):
    pts = {"l": [], "r": []}
    for v in body.data.vertices:
        pts["l" if v.co.x > 0 else "r"].append(v.co.copy())
    shoes, socks = [], []
    for side in ("l", "r"):
        ankle = rig.data.bones["foot_" + side].head_local.z
        ball = rig.data.bones["ball_" + side].head_local.y
        foot = [p for p in pts[side] if p.z < ankle + 0.005]
        lo = Vector([min(p[i] for p in foot) for i in range(3)])
        hi = Vector([max(p[i] for p in foot) for i in range(3)])
        c = (lo + hi) / 2
        h = (hi - lo) / 2 + Vector((0.009, 0.010, 0.006))
        c.z = lo.z + h.z - 0.006
        n, rows = 24, 12
        verts, weights = [], []
        for j in range(rows + 1):
            t = math.pi * j / rows
            for k in range(n):
                a = 2 * math.pi * k / n
                d = (math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t))
                e = [math.copysign(abs(v) ** 0.6, v) for v in d]  # boxier than an egg
                p = Vector((c.x + h.x * e[0], c.y + h.y * e[1], c.z + h.z * e[2]))
                p.z = max(p.z, lo.z - 0.004)  # a flat sole
                verts.append(p)
                toe = max(0.0, min(1.0, (ball + 0.02 - p.y) / 0.04))
                weights.append({"foot_" + side: 1 - toe, "ball_" + side: toe})
        shoes.append(mesh_object("Shoe_" + side, rig, verts, grid_faces(rows + 1, n), shoe_mat, weights))
        surface = Surface(body, rig)
        sv, sw = [], []
        legs = [p for p in pts[side] if p.z < ankle + 0.14]
        for r in range(5):
            z = ankle - 0.005 + 0.095 * r / 4
            cx, cy, radii = outline_ring(legs, z, 0.014, 20, 0.007)
            for k in range(20):
                a = 2 * math.pi * k / 20
                p = Vector((cx + math.sin(a) * radii[k], cy - math.cos(a) * radii[k], z))
                sv.append(p)
                sw.append(surface.near(p))
        socks.append(mesh_object("Sock_" + side, rig, sv, grid_faces(5, 20), sock_mat, sw))
    for group, name in ((shoes, "Shoes"), (socks, "Socks")):
        kit.join(group).name = name
    return [bpy.data.objects["Shoes"], bpy.data.objects["Socks"]]


def make_sleeves(rig, body, shirt, mat):
    """The jacket's sleeves: they start inside a T-shirt's short sleeve, as wide as
    its opening, and end at the wrist. They bend with the arm's own weights, so it
    does not show through."""
    skin, cloth = Surface(body, rig), Surface(shirt, rig)

    def of_arm(surface, side):
        names = ("upperarm_" + side, "lowerarm_" + side)
        return [co for co, w in zip(surface.verts, surface.weights) if w and max(w, key=w.get) in names]

    n, rows = 20, 22
    verts, weights, faces = [], [], []
    for side in ("l", "r"):
        joints = [rig.data.bones[b + side].head_local.copy() for b in ("upperarm_", "lowerarm_", "hand_")]
        upper = (joints[1] - joints[0]).length
        length = upper + (joints[2] - joints[1]).length

        def centre(s):
            a, b, t = (joints[0], joints[1], s / upper) if s < upper \
                else (joints[1], joints[2], (s - upper) / (length - upper))
            return a.lerp(b, t)

        def along(p):
            return min(range(101), key=lambda i: (p - centre(length * i / 100)).length_squared) * length / 100

        arm = [(along(p), p) for p in of_arm(skin, side)]
        sleeve = [(along(p), p) for p in of_arm(cloth, side)]
        opening = max(s for s, _ in sleeve)
        start, end = opening - 0.025, length - 0.012

        def ring(points, s, band):
            """Centre, frame and radius each way of the points round the arm at s."""
            forward = (centre(min(length, s + 0.02)) - centre(max(0.0, s - 0.02))).normalized()
            u = (Vector((0, -1, 0)) + forward * forward.y).normalized()  # towards the front
            v = forward.cross(u)
            near = [p for t, p in points if abs(t - s) < band]
            if len(near) < 6:
                near = [p for _, p in sorted(points, key=lambda q: abs(q[0] - s))[:12]]
            c = centre(s)
            du = [(p - c).dot(u) for p in near]
            dv = [(p - c).dot(v) for p in near]
            c = c + u * (min(du) + max(du)) / 2 + v * (min(dv) + max(dv)) / 2
            dirs = [u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n) for k in range(n)]
            return c, dirs, [max((p - c).dot(d) for p in near) for d in dirs]

        wide = ring(sleeve, opening - 0.008, 0.012)[2]
        first = len(verts)
        for r in range(rows + 1):
            s = start + (end - start) * r / rows
            c, dirs, radii = ring(arm, s, 0.022)
            flare = max(0.0, 1 - (s - start) / 0.11) ** 1.5
            cuff = 0.0015 if r >= rows - 1 else 0.0
            for k in range(n):
                base = radii[k] + 0.0065 + cuff
                p = c + dirs[k] * (base + max(0.0, wide[k] - 0.0015 - base) * flare)
                verts.append(p)
                top = max(0.0, 1 - (s - start) / 0.05)  # the top moves with the T-shirt
                own, over = skin.near(c + dirs[k] * radii[k]), cloth.near(p)
                total, other = sum(own.values()) or 1.0, sum(over.values()) or 1.0
                w = {bone: value / total * (1 - top) for bone, value in own.items()}
                for bone, value in over.items():
                    w[bone] = w.get(bone, 0) + value / other * top
                weights.append(w)
        faces += [tuple(i + first for i in f) for f in grid_faces(rows + 1, n)]
    return mesh_object("Sleeves", rig, verts, faces, mat, weights)


def make_cap(kit, rig, mat, badge_mat):
    """A plain cap with a round badge, not any real school's."""
    skull = kit.skull
    shape = kit.Shape()

    def brim(a):  # higher over the eyes than at the back
        return 0.80 - 0.10 * (1 - math.cos(math.radians(a))) / 2

    columns = []
    for k in range(73):
        angle = k * 5.0
        signed = angle if angle <= 180 else angle - 360
        low = brim(signed)
        column = []
        for r in range(13):
            t = r / 12
            f = low + (1 - low) * t
            p = skull(f, signed, 0.027)
            p.z += 0.018 * math.sin(math.pi * t / 2) ** 2
            column.append(p)
        columns.append(column)
    shape.grid([[c[r] for c in columns] for r in range(13)], 0)
    inner, outer = [], []
    for k in range(25):
        angle = -60 + 120 * k / 24
        p = skull(brim(angle), angle, 0.026)
        reach = 0.072 * max(0.0, math.cos(math.radians(angle * 1.45))) ** 0.8
        inner.append(p)
        outer.append(p + Vector((0, -reach, -0.012 * min(1.0, reach / 0.05))))
    shape.grid([inner, outer], 0, closed=False)
    front = skull(0.885, 0, 0.033)
    shape.blob(front + Vector((0, 0, 0.012)), (0.020, 0.005, 0.020), 1)
    shape.verts = [v + kit.HEAD_SHIFT for v in shape.verts]
    return kit.head_object("Cap", rig, shape.verts, shape.faces, [mat, badge_mat], shape.mats)


def make_jilbab(kit, rig, mat, shirt):
    skull, CHIN = kit.skull, kit.CHIN
    neck = rig.data.bones["neck_01"].head_local.z

    def face_edge(a):  # open over the face, closed under the chin and behind
        a = abs(a)
        return 0.80 * max(0.0, 1 - (a / 74.0) ** 2.6) ** 0.55

    n = 96
    verts, weights = [], []
    for r in range(17):
        for k in range(n):
            angle = k * 360 / n
            signed = angle if angle <= 180 else angle - 360
            low = face_edge(signed)
            f = low + (1 - low) * (r / 16) ** 1.2
            # close round the face, standing off over the hair behind it
            off = 0.006 + (0.020 + 0.006 * (1 - f)) * min(1.0, r / 16 * 3.0)
            verts.append(skull(f, signed, off) + kit.HEAD_SHIFT)
            weights.append({"head": 1.0})
    faces = grid_faces(17, n)
    start = len(verts)
    # The drape: from inside the head part out over the shoulders, chest and back.
    drape = ((CHIN + 0.062, 0.080, 0.020, 0.110, 1.0, 0.0), (CHIN + 0.020, 0.088, 0.052, 0.104, 0.7, 0.3),
             (neck - 0.005, 0.122, 0.110, 0.112, 0.15, 0.85), (neck - 0.030, 0.158, 0.122, 0.136, 0.0, 1.0),
             (neck - 0.055, 0.178, 0.128, 0.150, 0.0, 1.0),
             (neck - 0.105, 0.176, 0.134, 0.160, 0.0, 1.0))
    # It lies on the shirt and moves with it, so no shoulder comes through.
    under = Surface(shirt, rig)
    skin = BVHTree.FromPolygons([v.co.copy() for v in shirt.data.vertices], [list(p.vertices) for p in shirt.data.polygons])
    for i, (z, wide, before, behind, head, chest) in enumerate(drape):
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n
            dip = 0.035 * max(0.0, math.cos(a)) ** 3 if i == len(drape) - 1 else 0.0
            deep = before if math.cos(a) > 0 else behind
            p = Vector((wide * math.sin(a), -0.040 - deep * math.cos(a), z - dip))
            if i > 1:
                near, normal, _, _ = skin.find_nearest(p)
                if (p - near).dot(normal) < 0.019:
                    p = near + normal * 0.019
                own = under.near(p)
                total = sum(own.values()) or 1.0
                ring.append({bone: value / total for bone, value in own.items()})
            else:
                ring.append({"spine_03": 1.0})
            verts.append(p)
        for k in range(n):  # evened out round the ring, as cloth is stiffer than skin
            w = {"head": head}
            for step in range(-7, 8):
                for bone, value in ring[(k + step) % n].items():
                    w[bone] = w.get(bone, 0.0) + chest * value / 15
            weights.append(w)
    faces += [tuple(v + start for v in f) for f in grid_faces(len(drape), n)]
    obj = mesh_object("Hair_jilbab", rig, verts, faces, mat, weights)
    for v in obj.data.vertices[n * 5:n * 17]:  # fuller beside the cheeks
        if v.co.z < 1.24 and abs(v.co.x) > 0.075:
            v.co.x *= 1.0 + 0.085 * max(0.0, 1 - abs(v.co.z - 1.17) / 0.075)
    return obj


def add(kit, body, rig, meshes):
    """Returns `meshes` with the uniform pieces added. `kit` is the namespace of
    make_character.py."""
    shirt, shorts = bpy.data.objects["Shirt"], bpy.data.objects["Shorts"]
    colours = (("skirt", (0.75, 0.10, 0.08)), ("jilbab", (0.93, 0.93, 0.95)), ("uniform", (1, 1, 1)))
    mats = {name: kit.material(name, color=color) for name, color in colours}
    plain = mats["uniform"]  # repainted by paint() below
    neck = rig.data.bones["neck_01"].head_local.z
    pocket = neck - 0.078

    tucked = clothes.tuck(kit, rig, shirt, shorts, "ShirtTucked")  # the skirt and belts hug this, not the loose shirt
    skirt = make_skirt(rig, shorts, tucked, mats["skirt"])
    under = bpy.data.objects["FitShorts"]  # wide shorts would come through the skirt
    under.name = "ShortsUnder"
    kit.set_material(under, mats["skirt"])
    belts = {"boy": make_belt("Belt_boy", rig, tucked, shorts, plain),
             "girl": make_belt("Belt_girl", rig, tucked, skirt, plain)}
    small = [(make_tie(rig, shirt, plain), TEAM)]
    for i, corners in enumerate((
            ((-0.062, neck - 0.012), (-0.006, neck - 0.024), (-0.052, neck - 0.058), (-0.030, neck - 0.066)),
            ((0.006, neck - 0.024), (0.062, neck - 0.012), (0.030, neck - 0.066), (0.052, neck - 0.058)))):
        small.append((make_patch("Collar_%d" % i, rig, shirt, plain, corners, 0.008), COLLAR))
    small.append((make_patch("Pocket", rig, shirt, plain,
                             ((0.038, pocket), (0.092, pocket), (0.040, pocket - 0.055), (0.090, pocket - 0.055))), COLLAR))
    small.append((make_patch("Badge", rig, shirt, plain,
                             ((0.052, pocket - 0.006), (0.078, pocket - 0.006), (0.056, pocket - 0.030),
                              (0.074, pocket - 0.030)), 0.009), GOLD))
    shoes, socks = make_shoes(kit, rig, body, plain, plain)
    small += [(shoes, BLACK), (socks, WHITE)]
    for piece, place in small:
        paint(piece, plain, place)

    trims = []
    for who, belt in belts.items():
        parts = [paint(belt, plain, BLACK)] + [copy_of(piece, piece.name + "_" + who) for piece, _ in small]
        trim = kit.join(parts)
        trim.name = "Trim_" + who
        trims.append(trim)
    for piece, _ in small:
        bpy.data.objects.remove(piece)

    cap = paint(make_cap(kit, rig, plain, plain), plain, TEAM, GOLD)
    loose = bpy.data.objects["ShirtLong"]
    long = clothes.tuck(kit, rig, loose, shorts, "ShirtLongTucked")
    bpy.data.objects.remove(loose)
    long.name = "ShirtLong"
    jilbab = make_jilbab(kit, rig, mats["jilbab"], long)
    return meshes + [tucked, long, skirt, under] + trims + [cap, jilbab]
