"""The children's everyday clothes: a loose T-shirt (short or long sleeved) and
loose shorts or trousers, for the model that make_character.py builds.

Each garment is sewn from tubes that are wider than the body, joined into one
skin, cut open at its edges and then hung on the body with Blender's cloth
physics, so the gap to the body and the folds are those of real cloth. Its edges
are turned in to look thick, and its seams, hems and the shade in its folds are
painted.
"""
import math

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import uniform

TORSO = ("pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "neck_01")
FRAMES = 45  # of cloth physics; by then it hangs still


# --- sewing ----------------------------------------------------------------

def tube(bm, rings):
    """A closed tube through rings of equally many points."""
    rows = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rows[0])
    for a, b in zip(rows, rows[1:]):
        for k in range(n):
            bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])


def around(centre, axis, radii, n=28):
    """A ring round `axis`; radii are to the front (or back) and to the side."""
    axis = axis.normalized()
    front = (Vector((0, -1, 0)) - axis * -axis.y).normalized()
    side = axis.cross(front)
    return [centre + front * (radii[0] * math.cos(2 * math.pi * k / n)) + side * (radii[1] * math.sin(2 * math.pi * k / n))
            for k in range(n)]


def one_skin(name, tubes, voxel, rounds):
    """Joins overlapping tubes into one even mesh."""
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    whole = bmesh.new()
    for rings in tubes:
        tube(whole, rings)
    bmesh.ops.recalc_face_normals(whole, faces=whole.faces)
    whole.to_mesh(mesh)
    whole.free()
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    mesh.remesh_voxel_size = voxel
    mesh.remesh_voxel_adaptivity = 0.0
    bpy.ops.object.voxel_remesh()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for _ in range(rounds):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return obj


def cut(obj, at, normal, where=lambda p: True):
    """Opens the garment: drops what lies beyond a plane, on the part `where`."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    faces = [f for f in bm.faces if where(f.calc_center_median())]
    geom = set(faces)
    for f in faces:
        geom.update(f.verts)
        geom.update(f.edges)
    normal = Vector(normal).normalized()
    bmesh.ops.bisect_plane(bm, geom=list(geom), dist=0.0015, plane_co=at, plane_no=normal, clear_outer=True)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    # Slivers along the cut would crumple.
    edge = [e for e in bm.edges if e.is_boundary and e.calc_length() < 0.005]
    bmesh.ops.collapse(bm, edges=edge)
    bm.to_mesh(obj.data)
    bm.free()
    smooth_rims(obj)


def smooth_rims(obj, times=6):
    """Spaces an open edge evenly, so that it neither zigzags nor pinches."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    rim = {v: [e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bm.verts if v.is_boundary}
    for _ in range(times):
        to = {v: v.co * 0.5 + (n[0].co + n[1].co) * 0.25 for v, n in rim.items() if len(n) == 2}
        for v, co in to.items():
            v.co = co
    bm.to_mesh(obj.data)
    bm.free()


def cut_neck(obj):
    """Opens the neck along a curve: flattened out by how far each place is from
    it, cut straight, and put back."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    true = bm.verts.layers.float_vector.new("true")
    for v in bm.verts:
        v[true] = v.co
        v.co = Vector((v.co.x, v.co.y, to_neck(*v.co) if v.co.z > 0.90 else 1.0))
    geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=geom, dist=0.0015, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
    for v in bm.verts:
        v.co = v[true]
    bm.verts.layers.float_vector.remove(true)
    bmesh.ops.collapse(bm, edges=[e for e in bm.edges if e.is_boundary and e.calc_length() < 0.005])
    bm.to_mesh(obj.data)
    bm.free()
    smooth_rims(obj)


def places(obj):
    return np.array([v.co[:] for v in obj.data.vertices])


def neighbours(obj, edges_apart=False):
    """Which vertices touch. With `edges_apart` an open edge only knows itself, so
    that evening it out does not draw it in."""
    a = np.array([e.vertices[:] for e in obj.data.edges])
    if edges_apart:
        uses = {}
        for p in obj.data.polygons:
            for key in p.edge_keys:
                uses[key] = uses.get(key, 0) + 1
        rim = np.array([uses.get(tuple(sorted(e)), 0) == 1 for e in a.tolist()])
        on_rim = np.zeros(len(obj.data.vertices), dtype=bool)
        on_rim[a[rim].ravel()] = True
        a = a[rim | ~(on_rim[a[:, 0]] | on_rim[a[:, 1]])]
        inside = np.array([e.vertices[:] for e in obj.data.edges])
        mixed = on_rim[inside[:, 0]] != on_rim[inside[:, 1]]
        # The row next to the edge still follows it.
        return a, inside[mixed], on_rim
    count = np.zeros(len(obj.data.vertices))
    np.add.at(count, a.ravel(), 1)
    return a, np.maximum(count, 1)[:, None]


def even_out(values, links, times):
    """The same for a garment's shape: see `edges_apart`."""
    a, mixed, on_rim = links
    one, two = mixed[:, 0], mixed[:, 1]
    inner = np.where(on_rim[one], two, one)
    outer = np.where(on_rim[one], one, two)
    count = np.zeros(len(values))
    np.add.at(count, a.ravel(), 1)
    np.add.at(count, inner, 1)
    count = np.maximum(count, 1)[:, None]
    for _ in range(times):
        total = np.zeros_like(values)
        np.add.at(total, a[:, 0], values[a[:, 1]])
        np.add.at(total, a[:, 1], values[a[:, 0]])
        np.add.at(total, inner, values[outer])
        values = (values + total / count) / 2
    return values


def even(values, links, times, keep=0.5):
    """Averages each vertex's values with its neighbours'."""
    a, count = links
    for _ in range(times):
        total = np.zeros_like(values)
        np.add.at(total, a[:, 0], values[a[:, 1]])
        np.add.at(total, a[:, 1], values[a[:, 0]])
        values = values * keep + total / count * (1 - keep)
    return values


def solid(obj, on):
    """Whether cloth lies on this."""
    if on:
        obj.modifiers.new("solid", "COLLISION")
        obj.collision.thickness_outer = 0.003
        obj.collision.cloth_friction = 1
    else:
        obj.modifiers.remove(obj.modifiers["solid"])


def hang(obj, under, pinned, stiff, rounds=7):
    """Lets gravity and the body shape the cloth, and keeps its larger folds."""
    scene = bpy.context.scene
    for o in under:
        solid(o, True)
    group = obj.vertex_groups.new(name="pin")
    for i, weight in enumerate(pinned):
        if weight > 0:
            group.add([i], float(weight), "REPLACE")
    mod = obj.modifiers.new("cloth", "CLOTH")
    s, c = mod.settings, mod.collision_settings
    s.quality = 8
    s.mass = 0.12
    s.tension_stiffness = s.compression_stiffness = 30
    s.shear_stiffness = 15
    s.bending_stiffness = stiff
    s.air_damping = 2.0
    s.tension_damping = s.compression_damping = 12
    s.vertex_group_mass = "pin"
    s.pin_stiffness = 1.0
    c.collision_quality = 4
    c.distance_min = 0.006
    c.use_self_collision = True
    c.self_distance_min = 0.004
    mod.point_cache.frame_start, mod.point_cache.frame_end = 1, FRAMES
    scene.frame_start, scene.frame_end = 1, FRAMES
    for frame in range(1, FRAMES + 1):
        scene.frame_set(frame)
    done = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    moved = np.array([v.co[:] for v in done.data.vertices])
    obj.modifiers.remove(mod)
    for o in under:
        solid(o, False)
    obj.vertex_groups.remove(group)
    scene.frame_set(1)
    for v, p in zip(obj.data.vertices, moved):
        v.co = p
    moved = even_out(moved, neighbours(obj, True), rounds)
    trees = [BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices], [list(p.vertices) for p in o.data.polygons])
             for o in under[:1]]
    for v, p in zip(obj.data.vertices, moved):  # never inside the body
        p = Vector(p)
        for tree in trees:
            near, normal, _, _ = tree.find_nearest(p, 0.05)
            if near and (p - near).dot(normal) < 0.005:
                p = near + normal * 0.005
        v.co = p
    for v, p in zip(obj.data.vertices, even_out(places(obj), neighbours(obj, True), 3)):
        v.co = p
    smooth_rims(obj, 4)


def follow(obj, stand, rig, change=None):
    """Bone weights from the nearest skin, evened out as cloth would."""
    surface = uniform.Surface(stand, rig)
    names = [b.name for b in rig.data.bones]
    column = {n: i for i, n in enumerate(names)}
    table = np.zeros((len(obj.data.vertices), len(names)))
    for v in obj.data.vertices:
        w = surface.near(v.co)
        if change:
            w = change(v.co, w)
        for bone, value in w.items():
            table[v.index, column[bone]] += value
    table = even(table, neighbours(obj), 10)
    keep = np.argsort(-table, axis=1)[:, :4]  # glTF carries four
    obj.vertex_groups.clear()
    groups = {}
    for i, row in enumerate(keep):
        total = table[i, row].sum()
        for j in row:
            value = table[i, j] / total
            if value > 0.005:
                if j not in groups:
                    groups[j] = obj.vertex_groups.new(name=names[j])
                groups[j].add([i], float(value), "REPLACE")
    obj.parent = rig
    obj.modifiers.new("rig", "ARMATURE").object = rig


def thin(obj, first, keep):
    """Drops the points that the hung cloth can do without: a phone has to move
    each of them, for every child. The places before hanging come along as an
    attribute, for the painting."""
    layer = obj.data.attributes.new("first", "FLOAT_VECTOR", "POINT")
    layer.data.foreach_set("vector", np.asarray(first, dtype=np.float32).ravel())
    mod = obj.modifiers.new("thin", "DECIMATE")
    mod.ratio = keep
    done = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    obj.modifiers.remove(mod)
    old, obj.data = obj.data, done
    bpy.data.meshes.remove(old)


def turn_in(obj, deep=0.014, thick=0.005):
    """Turns the open edges in, so that the cloth has a thickness to see."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.normal_update()
    edges = [e for e in bm.edges if e.is_boundary]
    inward = {}
    for v in {v for e in edges for v in e.verts}:
        into = Vector()
        for f in v.link_faces:
            into += f.calc_center_median() - v.co
        into -= v.normal * into.dot(v.normal)
        inward[v] = (into.normalized() if into.length > 1e-6 else Vector(), v.normal.copy(), v.co.copy())
    for step in ((0.0, thick), (deep, thick * 1.3)):
        made = bmesh.ops.extrude_edge_only(bm, edges=edges)["geom"]
        new = [v for v in made if isinstance(v, bmesh.types.BMVert)]
        source = {}
        for v in new:
            for e in v.link_edges:
                other = e.other_vert(v)
                if other in inward and other not in new:
                    source[v] = inward[other]
        for v, (into, normal, base) in source.items():
            v.co = base + into * step[0] - normal * step[1]
            inward[v] = source[v]
        edges = [e for e in made if isinstance(e, bmesh.types.BMEdge)]
    bm.normal_update()
    bm.to_mesh(obj.data)
    bm.free()


def finish(obj, first, rig, stand, change=None):
    thin(obj, first, 0.5)
    follow(obj, stand, rig, change)
    turn_in(obj)
    for p in obj.data.polygons:
        p.use_smooth = True
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(70), island_margin=0.012)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


# --- the garments ----------------------------------------------------------

def points_of(stand, rig, wanted):
    surface = uniform.Surface(stand, rig)
    return [p for p, w in zip(surface.verts, surface.weights) if w and max(w, key=w.get) in wanted]


HEM = 0.572


def to_neck(x, y, z):
    """Metres outwards from the edge of the round collar, seen from above
    at the back and more from the front at the chest, which is so steep that it
    would draw the collar out to a point."""
    lean = np.radians(np.interp(-y, (-0.040, -0.010, 0.020), (-28, 0, 48)))
    along = (y + 0.008) * np.cos(lean) + (z - 1.030) * np.sin(lean)
    return (np.hypot(x / 0.080, along / 0.062) - 1) * 0.070


def ramp(value, low, high):
    """0 below `low`, 1 above `high`, smoothly between."""
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def sewn(first, hems, hold=0.35):
    """A sewn hem keeps its shape better than the cloth above it. Each has a place,
    the way out of it and the side it is on (0 for both)."""
    out = np.zeros(len(first))
    for at, way, sign in hems:
        near = np.abs((first - np.array(at)) @ np.array(way.normalized())) < 0.02
        out[near & (first[:, 0] * sign >= 0)] = hold
    return out


def make_shirt(name, rig, stand, shorts, long=False):
    trunk = points_of(stand, rig, TORSO + ("thigh_l", "thigh_r"))
    below = [v.co.copy() for v in shorts.data.vertices]
    n, rings, last = 40, [], None
    for r in range(29):  # from the neck down; it never narrows below the chest
        z = 1.070 - r * 0.0215
        cx, cy, radii = uniform.outline_ring(trunk, z, 0.016, n, 0.0)
        down = min(1.0, max(0.0, (0.99 - z) / 0.40))
        radii = [q + 0.010 + 0.022 * down for q in radii]
        waves = [down ** 2 * (0.006 * math.sin(5 * a + 0.6) + 0.004 * math.sin(8 * a + 2.0))
                 for a in (2 * math.pi * k / n for k in range(n))]  # it falls in soft pleats
        if z < 0.73:  # clear of the shorts
            sx, sy, over = uniform.outline_ring(below, max(z, 0.60), 0.016, n, 0.012)
            radii = [max(q, p) for q, p in zip(radii, over)]
        if last and z < 0.93:
            radii = [max(q, p * 1.004) for q, p in zip(radii, last)]
        last = radii
        rings.append([Vector((cx + math.sin(a) * q, cy - math.cos(a) * q, z))
                      for a, q in ((2 * math.pi * k / n, q + waves[k]) for k, q in enumerate(radii))])
    tubes = [rings]
    ends = []
    for side in ("l", "r"):
        shoulder, elbow, wrist = [rig.data.bones[b + side].head_local.copy() for b in ("upperarm_", "lowerarm_", "hand_")]
        axis = (elbow - shoulder).normalized()
        path = [(shoulder - axis * 0.045, 0.052), (shoulder, 0.062), (shoulder.lerp(elbow, 0.35), 0.064),
                (shoulder.lerp(elbow, 0.75), 0.064)]
        if long:
            low = (wrist - elbow).normalized()
            path += [(elbow, 0.055), (elbow.lerp(wrist, 0.35), 0.050), (elbow.lerp(wrist, 0.80), 0.043),
                     (wrist + low * 0.02, 0.040)]
            ends.append((wrist - low * 0.010, low, side))
        else:
            path.append((elbow + axis * 0.03, 0.066))
            ends.append((shoulder.lerp(elbow, 0.82), axis, side))
        arm = []
        for i, (at, radius) in enumerate(path):
            way = path[min(i + 1, len(path) - 1)][0] - path[max(i - 1, 0)][0]
            arm.append(around(at, way, (radius, radius * 1.02)))
        tubes.append(arm)
    obj = one_skin(name, tubes, 0.0135, 6)
    cut_neck(obj)
    cut(obj, Vector((0, 0, HEM)), (0, 0, -1))
    for at, way, side in ends:
        sign = 1 if side == "l" else -1
        cut(obj, at, way, lambda p, at=at, sign=sign: p.x * sign > 0.15 and (p - at).length < 0.12)
    first = places(obj)
    pinned = np.clip(1.4 - to_neck(*first.T) / 0.05, 0, 1) * (first[:, 2] > 0.93)
    hems = [(Vector((0, 0, HEM)), Vector((0, 0, -1)), 0)] + [(at, way, 1 if side == "l" else -1) for at, way, side in ends]
    hang(obj, [stand, shorts], np.maximum(pinned, sewn(first, hems)), 6.0)

    def close(p, w):  # only the sleeve lifts with the arm, or a raised arm grows a wing
        side = "l" if p.x > 0 else "r"
        shoulder, elbow = [rig.data.bones[b + side].head_local for b in ("upperarm_", "lowerarm_")]
        axis = (elbow - shoulder).normalized()
        along = (p - shoulder).dot(axis)
        off = (p - shoulder - axis * along).length
        # Far from the arm's line, or above the joint, is the body of the shirt.
        body = max(ramp(off, 0.052, 0.090), 0.7 * ramp(-along, -0.015, 0.035))
        out = dict(w)
        moved = out.pop("upperarm_" + side, 0.0) * body
        out["upperarm_" + side] = w.get("upperarm_" + side, 0.0) - moved
        out["spine_03"] = out.get("spine_03", 0.0) + moved * 0.45
        out["clavicle_" + side] = out.get("clavicle_" + side, 0.0) + moved * 0.55
        return out

    return finish(obj, first, rig, stand, close)


def make_bottoms(name, rig, stand, long=False):
    """Shorts to just above the knee, or trousers to the ankle."""
    hips = points_of(stand, rig, ("pelvis", "spine_01", "spine_02", "thigh_l", "thigh_r"))
    n, rings = 40, []
    for r in range(8):
        z = 0.735 - r * 0.019
        cx, cy, radii = uniform.outline_ring(hips, z, 0.014, n, 0.0)
        loose = min(1.0, max(0.0, (0.700 - z) / 0.05))
        rings.append([Vector((cx + math.sin(a) * q, cy - math.cos(a) * q, z))
                      for a, q in ((2 * math.pi * k / n, q + 0.006 + 0.012 * loose) for k, q in enumerate(radii))])
    tubes, ends = [rings], []
    for side in ("l", "r"):
        sign = 1 if side == "l" else -1
        hip, knee, ankle = [rig.data.bones[b + side].head_local.copy() for b in ("thigh_", "calf_", "foot_")]
        axis = (knee - hip).normalized()
        path = [(hip + axis * -0.010 + Vector((0.000 * sign, 0.010, 0)), 0.082, 0.070),
                (hip.lerp(knee, 0.30) + Vector((0.004 * sign, 0.004, 0)), 0.082, 0.074),
                (hip.lerp(knee, 0.65) + Vector((0.006 * sign, 0, 0)), 0.083, 0.079)]
        if long:
            path += [(knee + Vector((0.004 * sign, -0.006, 0)), 0.088, 0.078), (knee.lerp(ankle, 0.5), 0.068, 0.062),
                     (ankle + Vector((0, 0.004, -0.02)), 0.060, 0.056)]
            ends.append((ankle + Vector((0, 0, 0.012)), Vector((0, 0, -1)), sign))
        else:
            path.append((knee + axis * 0.03 + Vector((0.008 * sign, 0, 0)), 0.086, 0.083))
            ends.append((hip.lerp(knee, 0.885), axis, sign))
        leg = []
        for i, (at, deep, wide) in enumerate(path):
            way = path[min(i + 1, len(path) - 1)][0] - path[max(i - 1, 0)][0]
            leg.append(around(at, way, (deep, wide)))
        tubes.append(leg)
    obj = one_skin(name, tubes, 0.0145, 5)
    cut(obj, Vector((0, 0, 0.700)), (0, 0, 1))
    for at, way, sign in ends:
        cut(obj, at, way, lambda p, at=at, sign=sign: p.x * sign > 0 and p.z < at.z + 0.10)
    first = places(obj)
    pinned = np.clip((first[:, 2] - 0.670) / 0.02, 0, 1)
    hang(obj, [stand], np.maximum(pinned, sewn(first, ends)), 8.0)

    def loose(p, w):  # the leg of the shorts goes with the thigh, not the shin
        if long:
            return w
        out = {}
        for bone, value in w.items():
            bone = bone.replace("calf", "thigh")
            out[bone] = out.get(bone, 0) + value
        return out

    return finish(obj, first, rig, stand, loose)


def tuck(kit, rig, shirt, shorts, name):
    """The shirt tucked in: gathered into the waistband and blousing over it."""
    out = uniform.copy_of(shirt, name)
    waist = uniform.waist_height(shorts)
    kit.cut_below(out, waist - 0.012)
    cx, cy, band = uniform.outline_ring([v.co.copy() for v in shorts.data.vertices], waist, 0.02, 48, 0.003)
    for v in out.data.vertices:
        if abs(v.co.x) > 0.19 or v.co.z > waist + 0.075:
            continue
        t = max(0.0, min(1.0, (v.co.z - waist) / 0.075))
        pull = 1 - t * t * (3 - 2 * t)
        d = Vector((v.co.x - cx, v.co.y - cy))
        a = math.atan2(d.x, -d.y) % (2 * math.pi) / (2 * math.pi) * 48
        want = band[int(a) % 48] * (1 - a % 1) + band[(int(a) + 1) % 48] * (a % 1)
        want += 0.003 * math.sin(a * math.pi / 48 * 2 * 16) * min(1.0, t * 3)
        scale = 1 + (want / max(d.length, 1e-4) - 1) * pull
        v.co.x, v.co.y = cx + d.x * scale, cy + d.y * scale
    out.data.update()
    return out


# --- painting --------------------------------------------------------------

def spread(obj, size, values):
    """Lays values given for each vertex out on the picture the UVs point into.
    Returns them and where the picture is covered; rows run bottom to top."""
    mesh = obj.data
    mesh.calc_loop_triangles()
    uv = np.empty(len(mesh.loops) * 2, dtype=np.float32)
    mesh.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2) * size - 0.5
    out = np.zeros((size, size, values.shape[1]), dtype=np.float32)
    covered = np.zeros((size, size), dtype=bool)
    for tri in mesh.loop_triangles:
        p = uv[list(tri.loops)]
        low = np.maximum(np.floor(p.min(axis=0)).astype(int) - 1, 0)
        high = np.minimum(np.ceil(p.max(axis=0)).astype(int) + 2, size)
        if (high <= low).any():
            continue
        d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
        if abs(d) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(low[0], high[0]), np.arange(low[1], high[1]))
        a = ((p[1, 1] - p[2, 1]) * (x - p[2, 0]) + (p[2, 0] - p[1, 0]) * (y - p[2, 1])) / d
        b = ((p[2, 1] - p[0, 1]) * (x - p[2, 0]) + (p[0, 0] - p[2, 0]) * (y - p[2, 1])) / d
        near = 0.75 / max(math.sqrt(abs(d)), 1.0)
        inside = (a >= -near) & (b >= -near) & (a + b <= 1 + near)
        weights = np.stack([a, b, 1 - a - b], axis=-1)[inside]
        out[y[inside], x[inside]] = weights @ values[list(tri.vertices)]
        covered[y[inside], x[inside]] = True
    return out, covered


def bleed(px, covered, times=10):
    """Runs the colours on past the edge of each piece, or its seams would show."""
    px, covered = px.copy(), covered.copy()
    for _ in range(times):
        total, count = np.zeros_like(px), np.zeros(covered.shape, dtype=np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            total += np.roll(px * covered[..., None], (dy, dx), (0, 1))
            count += np.roll(covered, (dy, dx), (0, 1))
        new = ~covered & (count > 0)
        px[new] = total[new] / count[new][:, None]
        covered |= new
    return px


def bump(x, at, wide):
    return np.exp(-((x - at) / wide) ** 2)


def hollows(obj):
    """How deep each vertex lies in a fold: 0 on the flat, 1 in a sharp one."""
    links = neighbours(obj)
    p = places(obj)
    normals = np.array([v.normal[:] for v in obj.data.vertices])
    sunk = ((even(p, links, 6, 0.3) - p) * normals).sum(axis=1)
    return even(sunk[:, None], links, 2)


def paint_cloth(kit, obj, size, folder, marks):
    """A near white picture, tinted by the game: the shade in the folds and the
    lines that `marks(first)` returns, each a darkness between 0 and 1."""
    layer = obj.data.attributes["first"]
    first = np.empty(len(obj.data.vertices) * 3, dtype=np.float32)
    layer.data.foreach_get("vector", first)
    values = np.concatenate([first.reshape(-1, 3), hollows(obj)], axis=1)
    laid, covered = spread(obj, size, values)
    fold = np.clip(laid[..., 3] / 0.0035, -1, 1)
    shade = 1.0 - 0.11 * np.clip(fold, 0, 1) + 0.035 * np.clip(-fold, 0, 1)
    dark = np.clip(marks(laid[..., 0], laid[..., 1], laid[..., 2]), 0, 1)
    shade = np.where(covered, shade * (1 - dark), 0.96)
    px = bleed(np.repeat(shade[..., None], 3, axis=2), covered)
    px = np.concatenate([px * 0.96, np.ones((size, size, 1), dtype=np.float32)], axis=2)
    obj.data.attributes.remove(layer)
    return kit.new_image(obj.name.lower() + "_cloth", px, folder)


def stitches(edge, at, along):
    """A line of thread `at` metres from an edge, and the ridge beside it."""
    thread = bump(edge, at, 0.0011) * (np.sin(along * 900) > -0.35)
    return 0.34 * thread + 0.12 * bump(edge, at + 0.0025, 0.0020)


def shirt_marks(rig, long):
    arms = []
    for side in ("l", "r"):
        shoulder, elbow, wrist = [rig.data.bones[b + side].head_local.copy() for b in ("upperarm_", "lowerarm_", "hand_")]
        low = (wrist - elbow).normalized()
        end, way = (wrist - low * 0.010, low) if long else (shoulder.lerp(elbow, 0.82), (elbow - shoulder).normalized())
        arms.append((1 if side == "l" else -1, shoulder, (elbow - shoulder).normalized(), end, way))

    def marks(x, y, z):
        turn = np.arctan2(x, -(y + 0.015))
        neck = np.where(z > 0.90, to_neck(x, y, z), 1.0)
        # The ribbed collar and the seam it is sewn on with.
        ribs = 0.10 * (neck < 0.016) * (0.55 + 0.45 * np.sin(turn * 95)) + 0.10 * (neck < 0.016)
        out = ribs + 0.42 * bump(neck, 0.0170, 0.0013) + stitches(neck, 0.0215, turn * 0.09)
        out = out + stitches(z - HEM, 0.016, turn * 0.15)
        for sign, shoulder, axis, end, way in arms:
            mine = x * sign > 0
            sleeve = -((x - end.x) * way.x + (y - end.y) * way.y + (z - end.z) * way.z)
            on_arm = mine & (x * sign > shoulder.x * sign + 0.004)
            out = out + on_arm * (stitches(sleeve, 0.013, turn * 0.6) if not long else
                                  0.36 * bump(sleeve, 0.028, 0.0014) + 0.10 * (sleeve < 0.028))
            # Where the sleeve is set in.
            seam = (x - shoulder.x) * sign * 0.97 - (z - shoulder.z) * 0.22
            out = out + mine * np.clip((z - 0.875) / 0.02, 0, 1) * (0.30 * bump(seam, 0.012, 0.0013) + 0.10 * bump(seam, 0.0155, 0.0030))
            # Down the side, below the arm.
            out = out + mine * (z < 0.86) * 0.24 * bump(y, -0.012, 0.0014) * (np.abs(x) > 0.08)
        return out

    return marks


def bottoms_marks(rig, long):
    legs = []
    for side in ("l", "r"):
        hip, knee, ankle = [rig.data.bones[b + side].head_local.copy() for b in ("thigh_", "calf_", "foot_")]
        end, way = (ankle + Vector((0, 0, 0.012)), Vector((0, 0, -1))) if long else \
            (hip.lerp(knee, 0.885), (knee - hip).normalized())
        legs.append((1 if side == "l" else -1, end, way))

    def marks(x, y, z):
        out = np.zeros_like(x)
        for sign, end, way in legs:
            mine = x * sign > 0
            hem = -((x - end.x) * way.x + (y - end.y) * way.y + (z - end.z) * way.z)
            turn = np.arctan2(x - end.x, -(y - end.y))
            out = out + mine * stitches(hem, 0.020, turn * 0.08)
            middle = end.y + (0.0 - end.y) * np.clip((z - end.z) / (0.65 - end.z), 0, 1)
            out = out + mine * (np.abs(x) > np.abs(end.x) + 0.02) * 0.30 * bump(y, middle, 0.0015)  # the side seam
            # A slanted pocket opening at the front, with its two rows of thread.
            slant = (x * sign - 0.088) * 0.80 + (z - 0.625) * 0.60
            pocket = mine * (y < -0.01) * (z < 0.672) * (z > 0.590)
            out = out + pocket * (0.45 * bump(slant, 0.0, 0.0016) + 0.22 * bump(slant, -0.007, 0.0010))
        out = out + (y < 0.0) * (z > 0.575) * 0.28 * bump(x, 0.0, 0.0014)  # the front seam
        out = out + (y > 0.0) * (z > 0.570) * 0.28 * bump(x, 0.0, 0.0014)
        return out

    return marks
