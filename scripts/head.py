"""The children's head: a rounded face with a small chin and nose, the ears, and
the neck with its shade under the jaw."""
import math

from mathutils import Matrix, Vector

from face import face_uv
from shapes import CENTRE_Y as CY, CHIN, NOSE_Z, Shape, head_object, ramp, skull


ROWS, ROUND = 52, 72  # enough for the nose, light enough for fourteen children


def make_head(rig, skin):
    """The head; its front carries flat UVs for the painted face."""
    shape = Shape()
    rows = []
    for j in range(ROWS):
        f = j / (ROWS - 1)
        row = []
        for k in range(ROUND):
            u = k / ROUND * 2 - 1  # closer together at the front, where the nose is
            p = skull(f, 180 * math.copysign(abs(u) ** 1.5, u))
            if p.y < CY:
                if NOSE_Z <= p.z < 1.166:
                    amp = 0.0150 * (1 - (p.z - NOSE_Z) / 0.036) ** 1.25
                elif NOSE_Z - 0.007 < p.z < NOSE_Z:
                    amp = 0.0150 * (1 - (NOSE_Z - p.z) / 0.007)
                else:
                    amp = 0.0
                wide = 0.0045 + 0.004 * max(0.0, (1.150 - p.z) / 0.02)
                p.y -= amp * math.exp(-(p.x / wide) ** 2)
            if p.y > CY:
                p.z += 0.026 * min(1.0, (p.y - CY) / 0.07) * (1 - ramp(f, 0.02, 0.36))
            row.append(p)
        rows.append(row)
    under = Vector((0, CY - 0.037, CHIN - 0.0005))
    rows.insert(0, [under.copy() for _ in range(ROUND)])
    shape.grid(rows)
    head = head_object("Head", rig, shape.verts, shape.faces, [skin])
    uv = head.data.uv_layers.new(name="face")
    for poly in head.data.polygons:
        front = poly.center.y < CY + 0.01
        for li in poly.loop_indices:
            co = head.data.vertices[head.data.loops[li].vertex_index].co
            uv.data[li].uv = face_uv(co.x, co.z) if front else (0.004, 0.004)
    return head


def make_ears(rig, skin, dark):
    shape = Shape()
    for side in (1, -1):
        turn = Matrix.Rotation(math.radians(-26 * side), 3, "Z")
        centre = Vector((0.106 * side, CY + 0.030, 1.150))
        shape.blob(centre, (0.012, 0.027, 0.036), 0, turn)
        shape.blob(centre + Vector((0.008 * side, -0.006, 0.0)), (0.0055, 0.013, 0.019), 1, turn)
    return head_object("Ears", rig, shape.verts, shape.faces, [skin, dark], shape.mats)


def make_neck(rig, skin, dark):
    """From inside the collar up into the head, its shade following the jaw up
    towards the ears."""
    shape = Shape()
    rings = ((1.000, -0.008, 0.074, 0.050), (1.022, -0.012, 0.059, 0.047), (1.040, -0.017, 0.045, 0.043),
             (1.052, -0.021, 0.0420, 0.0405), (1.064, -0.023, 0.0414, 0.040), (1.090, -0.027, 0.0414, 0.039),
             (1.130, -0.031, 0.0423, 0.039))
    rows = []
    for r, (z, y, rx, ry) in enumerate(rings):
        row = []
        for k in range(48):
            a = 2 * math.pi * k / 48
            h = z
            if r >= 4:  # the edge of the shade: low under the chin, gone by the nape
                edge = 1.062 - 0.007 * math.cos(a) + 0.062 * ramp(-math.cos(a), -0.35, 0.75)
                h = edge if r == 4 else max(z, edge + 0.006 * (r - 4))
            row.append(Vector((rx * math.sin(a), y - ry * math.cos(a), h)))
        rows.append(row)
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
