"""The measures of the children's head and the small mesh builder that the head,
the hair, the caps and the veils are made with. "f" is the height from the chin
(0) to the top of the skull (1)."""
import math

import bmesh
import bpy
from mathutils import Vector

CHIN, CROWN = 1.052, 1.335
CENTRE_Y = -0.045
RINGS = (  # f, half width, depth to the front, depth to the back
    (0.00, 0.022, 0.080, 0.008), (0.06, 0.049, 0.095, 0.042), (0.14, 0.072, 0.103, 0.076),
    (0.24, 0.088, 0.106, 0.108), (0.36, 0.103, 0.106, 0.130), (0.50, 0.110, 0.110, 0.140),
    (0.64, 0.111, 0.113, 0.142), (0.76, 0.106, 0.107, 0.133), (0.86, 0.093, 0.092, 0.114),
    (0.93, 0.072, 0.071, 0.088), (0.98, 0.042, 0.040, 0.050), (1.00, 0.000, 0.000, 0.000))
NOSE_Z = 1.130
DARK, TIE, PECI, LIGHT = range(4)  # the hair's swatches (HAIR_SWATCHES in kid.gd)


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


def interpolate(keys, x):
    for (x0, y0), (x1, y1) in zip(keys, keys[1:]):
        if x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return keys[-1][1]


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


def ramp(f, a, b):
    t = max(0.0, min(1.0, (f - a) / (b - a)))
    return t * t * (3 - 2 * t)
