"""The hairstyles of the children, built from broad strands laid over the head
(scripts/shapes.py). Each is one mesh of one material whose UVs point into a
strip of colours (HAIR_SWATCHES in kid.gd): the hair, hair ties, the peci, the
lighter streaks, and a fade from hair to skin for the short sides."""
import math

from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

from shapes import (CENTRE_Y as CY, CHIN, CROWN, DARK, LIGHT, PECI, TIE, Shape, head_object, interpolate, ramp,
                    skull, smooth)

MIDDLE = Vector((0, CY, 1.19))
FADE = 4  # this swatch and the four after it run from hair colour to skin
SWATCHES = 9


def strand(shape, spots, width, lift, tip='blunt', bulge=0.0085, rows=24, shine=True):
    """A broad rounded ribbon lying on the head. spots: (angle, height, off the skull)."""
    path = smooth([Vector(s) for s in spots], 10)
    pts = [skull(min(max(p.y, 0.0), 0.999), p.x, p.z + lift) for p in path]
    far = [0.0]
    for i in range(1, len(pts)):
        far.append(far[-1] + (pts[i] - pts[i - 1]).length)
    def at(t):
        d = t * far[-1]
        for i in range(1, len(far)):
            if far[i] >= d:
                return pts[i - 1].lerp(pts[i], (d - far[i - 1]) / max(far[i] - far[i - 1], 1e-9))
        return pts[-1].copy()
    ring, top = (7, 5)
    rows = max(9, round(rows * 0.5))
    start = len(shape.verts)
    heights = []
    for r in range(rows):
        t = r / (rows - 1)
        p = at(t)
        along = (at(min(1.0, t + 0.03)) - at(max(0.0, t - 0.03))).normalized()
        out = (p - MIDDLE).normalized()
        side = along.cross(out).normalized()
        up = side.cross(along).normalized()
        if up.dot(out) < 0:
            up = -up
        root = 0.25 + 0.75 * ramp(t, 0.0, 0.30)
        if tip == 'point':
            w = width * root * max(0.0, 1 - max(0.0, (t - 0.45) / 0.55) ** 1.7) + 0.0006
            h = bulge * (1 - 0.8 * t ** 3)
        else:  # rounded off at the end
            end = max(0.0, (t - 0.88) / 0.12)
            w = width * root * (1 - 0.28 * end ** 3)
            h = bulge * (1 - 0.5 * end ** 2)
        for k in range(ring):
            over = k < top
            u = -1 + 2 * k / (top - 1) if over else 1 - 2 * (k - top + 1) / (ring - top + 1)
            rise = h * max(0.0, 1 - u * u) ** 0.55 if over else -0.0025 * (1 - u * u)
            shape.verts.append(p + side * (u * w) + up * rise)
        heights.append(p.z)
    for r in range(rows - 1):
        for k in range(ring):
            i, j = start + r * ring + k, start + r * ring + (k + 1) % ring
            shape.faces.append((i, j, j + ring, i + ring))
            shape.mats.append(DARK)
    for first, flip in ((start, True), (start + (rows - 1) * ring, False)):
        face = tuple(first + k for k in range(ring))
        shape.faces.append(face[::-1] if flip else face)
        shape.mats.append(DARK)
    if shine:
        glint(shape, start, ring, top, rows, 9)

GLINT = [1.312, 1.297]

def glint(shape, start, ring, top, rows, columns=13):
    """A band of light across one strand, narrower towards its sides."""
    grid = [[shape.verts[start + r * ring + k] for k in range(top)] for r in range(rows)]
    picked = []
    for c in range(columns):
        v = c / (columns - 1) * (top - 1)
        u = -1 + 2 * v / (top - 1)
        if abs(u) > 0.62:
            continue
        k = min(int(v), top - 2)
        line = [grid[r][k].lerp(grid[r][k + 1], v - k) for r in range(rows)]
        ends = []
        for level in (GLINT[0] - 0.016 * (u / 0.62) ** 2, GLINT[1] + 0.003 * (u / 0.62) ** 2):
            for r in range(rows - 1):
                a, b = line[r], line[r + 1]
                if a.z >= level > b.z:
                    ends.append(a.lerp(b, (a.z - level) / (a.z - b.z)))
                    break
        if len(ends) == 2 and ends[0].z > ends[1].z:
            picked.append([ends[0].lerp(ends[1], i / 3) for i in range(4)])
    if len(picked) < 2:
        return
    base = len(shape.verts)
    for column in picked:
        shape.verts.extend(p + (p - MIDDLE).normalized() * 0.0012 for p in column)
    for c in range(len(picked) - 1):
        for i in range(3):
            a = base + 4 * c + i
            face = (a, a + 1, a + 5, a + 4)
            va, vb, vc = shape.verts[face[0]], shape.verts[face[1]], shape.verts[face[3]]
            if (vb - va).cross(vc - va).dot(va - MIDDLE) < 0:
                face = face[::-1]
            shape.faces.append(face)
            shape.mats.append(LIGHT)

def under(shape):
    """The short hair underneath, close to the head."""
    columns, rows = (40, 8)
    hem = lambda a: interpolate(((0, 0.91), (17, 0.86), (33, 0.77), (46, 0.68), (56, 0.64), (66, 0.52), (80, 0.55),
                                       (96, 0.55), (112, 0.33), (140, 0.22), (180, 0.17)), abs(a)) \
        - 0.022 * abs(((a / 15.0) % 1.0) * 2 - 1) * ramp(abs(a), 105, 130)
    grid = []
    for r in range(rows + 2):
        t = min(1.0, r / rows)
        row = []
        for k in range(columns):
            a = -180 + k * 360 / columns
            f = 1 - (1 - hem(a)) * t
            off = 0.012 - 0.011 * ramp(t, 0.55, 1.0) if r <= rows else -0.0015
            row.append(skull(f, a, off))
        grid.append(row)
    shape.grid(grid, DARK)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)

def parted(shape):
    under(shape)
    for s in (1, -1):
        # the curtains: out of the parting, arching away from the forehead
        strand(shape, ((s * 1, 0.895, 0.004), (s * 16, 0.865, 0.013), (s * 30, 0.770, 0.020), (s * 43, 0.60, 0.017), (s * 43, 0.40, 0.008)),
               0.019, 0.000, 'point')
        strand(shape, ((s * 1, 0.935, 0.005), (s * 22, 0.940, 0.016), (s * 44, 0.825, 0.020), (s * 55, 0.63, 0.019), (s * 54, 0.44, 0.010)),
               0.022, 0.001, 'point')
        strand(shape, ((s * 1, 0.975, 0.006), (s * 34, 0.965, 0.018), (s * 60, 0.825, 0.021), (s * 70, 0.65, 0.021), (s * 69, 0.49, 0.013)),
               0.025, 0.000)
        # sideburns: small points in front of the ear
        strand(shape, ((s * 64, 0.60, 0.006), (s * 68, 0.48, 0.008), (s * 66, 0.33, 0.004)), 0.0085, 0.0, 'point', 0.004, 12, False)
        strand(shape, ((s * 74, 0.58, 0.006), (s * 79, 0.50, 0.008), (s * 77, 0.40, 0.004)), 0.0075, 0.0, 'point', 0.004, 12, False)
    # round the sides and back: even strands from the crown, ending in one line
    for i, a in enumerate((84, 101, 118, 135, 152, 169, -174, -157, -140, -123, -106, -89)):
        end = interpolate(((80, 0.50), (120, 0.47), (180, 0.43)), abs(a))
        lift = 0.0022 * (i % 2)
        strand(shape, ((a - 26 * math.sin(math.radians(a)), 0.990, 0.006), (a - 9 * math.sin(math.radians(a)), 0.900, 0.021), (a, 0.720, 0.022), (a, end, 0.015)),
               0.0246, lift, bulge=0.0072)

# --- every other hairstyle, from the same broad strands ---------------------------
def pt(a, f, off=0.0):
    return skull(min(max(f, 0.0), 0.999), a, off)

def along_head(spots, steps=5):
    """Points over the head through (angle, height, off the skull)."""
    return [pt(p.x, p.y, p.z) for p in smooth([Vector(s) for s in spots], steps)]

def free(x, y, z):
    return Vector((x, CY + y, z))

def ribbon(shape, pts, width, tip='blunt', bulge=0.0085, rows=24, shine=True, hang=False, root0=0.25, belly=0.0):
    pts = smooth(pts, 4)
    far = [0.0]
    for i in range(1, len(pts)):
        far.append(far[-1] + (pts[i] - pts[i - 1]).length)
    def at(t):
        d = t * far[-1]
        for i in range(1, len(far)):
            if far[i] >= d:
                return pts[i - 1].lerp(pts[i], (d - far[i - 1]) / max(far[i] - far[i - 1], 1e-9))
        return pts[-1].copy()
    ring, top = (7, 5)
    rows = max(9, round(rows * 0.5))
    start = len(shape.verts)
    for r in range(rows):
        t = r / (rows - 1)
        p = at(t)
        ahead = (at(min(1.0, t + 0.03)) - at(max(0.0, t - 0.03))).normalized()
        out = (p - Vector((0, CY, min(1.19, p.z) if hang else 1.19))).normalized()
        side = ahead.cross(out).normalized()
        up = side.cross(ahead).normalized()
        if up.dot(out) < 0:
            up = -up
        root = root0 + (1 - root0) * ramp(t, 0.0, 0.25)
        if tip == 'lock':
            e = max(0.0, (t - 0.84) / 0.16)
            grow = (0.05 + 0.95 * ramp(t, 0.0, 0.60)) * max(0.14, math.sqrt(max(0.0, 1 - e * e)))
            w, h = width * grow, bulge * grow
        elif tip == 'point':
            w = width * root * max(0.0, 1 - max(0.0, (t - 0.40) / 0.60) ** 1.6) + 0.0006
            h = bulge * (1 - 0.8 * t ** 3)
        elif tip == 'gather':  # drawn together towards a knot
            w, h = width * root * (1 - 0.6 * t ** 1.5), bulge * (1 - 0.5 * t)
        else:
            end = max(0.0, (t - 0.88) / 0.12)
            w = width * root * (1 - 0.28 * end ** 3)
            h = bulge * (1 - 0.5 * end ** 2)
        for k in range(ring):
            over = k < top
            u = -1 + 2 * k / (top - 1) if over else 1 - 2 * (k - top + 1) / (ring - top + 1)
            rise = h * max(0.0, 1 - u * u) ** 0.55 if over else -max(0.0025, belly * h) * max(0.0, 1 - u * u) ** 0.55
            shape.verts.append(p + side * (u * w) + up * rise)
    for r in range(rows - 1):
        for k in range(ring):
            i, j = start + r * ring + k, start + r * ring + (k + 1) % ring
            shape.faces.append((i, j, j + ring, i + ring))
            shape.mats.append(DARK)
    for first, flip in ((start, True), (start + (rows - 1) * ring, False)):
        face = tuple(first + k for k in range(ring))
        shape.faces.append(face[::-1] if flip else face)
        shape.mats.append(DARK)
    if shine:
        glint(shape, start, ring, top, rows)

def base(shape, keys, high=0.012, low=0.001, jag=0.0, jag_from=105, around=48):
    """The close layer under the strands; keys: (angle, lowest height)."""
    columns, rows = (around), 12
    hem = lambda a: interpolate(keys, abs(a)) - jag * abs(((a / 15.0) % 1.0) * 2 - 1) * ramp(abs(a), jag_from, jag_from + 25)
    grid = []
    for r in range(rows + 2):
        t = min(1.0, r / rows)
        row = []
        for k in range(columns):
            a = -180 + k * 360 / columns
            f = 1 - (1 - hem(a)) * t
            off = high - (high - low) * ramp(t, 0.55, 1.0) if r <= rows else -0.0015
            row.append(skull(f, a, off))
        grid.append(row)
    shape.grid(grid, DARK)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)

def crown(shape, ring, mat, rise=0.0015):
    """Closes the hole that a shell's top ring leaves at the very crown."""
    apex = sum(ring, Vector()) / len(ring) + Vector((0, 0, rise))
    shape.grid([[apex] * len(ring), ring], mat)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(mat)

def skull_shell():
    rows = [[pt(k * 4, 0.05 + 0.945 * j / 48) for k in range(90)] for j in range(49)]
    verts = [p for row in rows for p in row]
    faces = [(r * 90 + k, r * 90 + (k + 1) % 90, (r + 1) * 90 + (k + 1) % 90, (r + 1) * 90 + k)
             for r in range(48) for k in range(90)]
    return BVHTree.FromPolygons(verts, faces)

# CEPOL: one twisted bun, everything drawn up to it, two long locks by the face.
def knot(shape, centre, axis, wide, deep):
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    seg, rings = (26, 14)
    grid = []
    for j in range(rings + 1):
        t = math.pi * j / rings
        row = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            r = 1 + 0.17 * (abs(math.sin(3.0 * a + 3.4 * t)) ** 0.55 - 0.6) * min(1.0, 3 * math.sin(t))
            row.append(centre + (u * math.cos(a) + v * math.sin(a)) * (wide * math.sin(t) * r)
                       + axis * (deep * math.cos(t) * r))
        grid.append(row)
    shape.grid(grid, DARK)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)
    flat = [p for row in grid for p in row]
    tree = BVHTree.FromPolygons(flat, [(r * seg + k, r * seg + (k + 1) % seg, (r + 1) * seg + (k + 1) % seg, (r + 1) * seg + k)
                                       for r in range(rings) for k in range(seg)])
    for lo, hi in ((-118, -84), (-56, -18), (6, 48), (78, 112)):
        rows = []
        for r in range(3):
            row = []
            for i in range(14):
                t = i / 13
                phi = math.radians(lo + (hi - lo) * t)
                el = math.radians(44 + (r - 1) * 7.0 * math.sin(math.pi * t) ** 0.7)
                d = Vector((math.cos(el) * math.sin(phi), -math.cos(el) * math.cos(phi), math.sin(el)))
                row.append(tree.ray_cast(centre, d)[0] + d * 0.0016)
            rows.append(row)
        shape.grid(rows, LIGHT, closed=False)
        while len(shape.mats) < len(shape.faces):
            shape.mats.append(LIGHT)

def bun(shape):
    tree = skull_shell()
    hem = ((0, 0.905), (17, 0.855), (33, 0.76), (50, 0.64), (66, 0.52), (80, 0.55), (96, 0.50),
           (112, 0.30), (135, 0.19), (180, 0.15))
    base(shape, hem, 0.010, 0.001, around=36)
    bun_at = (pt(180, 0.90) - MIDDLE).normalized()
    centre = pt(180, 0.90) + bun_at * 0.036
    goal = bun_at
    for i, a in enumerate((14, -14, 42, -42, 70, -70, 98, -98, 128, -128, 156, -156, 180)):
        d0 = (pt(a, interpolate(hem, abs(a)) + 0.035) - MIDDLE).normalized()
        pts = []
        for n in range(9):
            t = n / 8
            d = d0.slerp(goal, t)
            hit = tree.ray_cast(MIDDLE, d)[0]
            reach = (hit - MIDDLE).length if hit else 0.13
            pts.append(MIDDLE + d * (reach + 0.007 + 0.009 * math.sin(math.pi * t) + 0.002 * (i % 2)))
        ribbon(shape, pts, 0.030, 'gather', 0.0058, 20, abs(a) < 100)
    knot(shape, centre, bun_at, 0.068, 0.056)
    for s in (1, -1):
        ribbon(shape, along_head(((s * 1, 0.91, 0.004), (s * 18, 0.885, 0.016), (s * 38, 0.79, 0.022), (s * 52, 0.64, 0.024)))
               + [free(s * 0.114, -0.070, 1.160), free(s * 0.108, -0.074, 1.105), free(s * 0.092, -0.080, 1.052)],
               0.018, 'point', 0.008, 30, True, True)
        ribbon(shape, along_head(((s * 2, 0.945, 0.006), (s * 30, 0.91, 0.016), (s * 54, 0.76, 0.021), (s * 66, 0.57, 0.020)))
               + [free(s * 0.117, -0.042, 1.140), free(s * 0.108, -0.046, 1.092)],
               0.012, 'point', 0.006, 26, True, True)
        ribbon(shape, along_head(((s * 68, 0.60, 0.004), (s * 74, 0.45, 0.008), (s * 72, 0.29, 0.004))),
               0.0065, 'point', 0.004, 14, False)

# KEPANG: parted in the middle, two braids over the shoulders.
def braided(shape):
    hem = ((0, 0.905), (17, 0.855), (33, 0.76), (50, 0.64), (66, 0.50), (80, 0.52), (96, 0.45),
           (112, 0.28), (135, 0.19), (180, 0.16))
    base(shape, hem, 0.010, 0.001, around=36)
    for s in (1, -1):
        ribbon(shape, along_head(((s * 1, 0.91, 0.004), (s * 18, 0.885, 0.016), (s * 40, 0.76, 0.022), (s * 58, 0.58, 0.022),
                                  (s * 72, 0.46, 0.018), (s * 92, 0.36, 0.014))), 0.022, 'point', 0.008, 30)
        ribbon(shape, along_head(((s * 1, 0.95, 0.005), (s * 34, 0.93, 0.018), (s * 62, 0.76, 0.022), (s * 80, 0.57, 0.022),
                                  (s * 104, 0.34, 0.014))), 0.026, 'gather', 0.008, 30)
        for i, a in enumerate((62, 114, 168)):
            ribbon(shape, along_head(((s * a * 0.35, 0.99, 0.006), (s * min(a * 0.9, a * 0.4 + 66), 0.88, 0.017),
                                      (s * (a * 0.4 + 70), 0.62, 0.022), (s * (a * 0.15 + 92), 0.32, 0.013))),
                   0.033, 'gather', 0.0075, 24, a < 110)
        path = smooth([pt(s * 104, 0.33, 0.012), free(s * 0.122, 0.010, 1.085), free(s * 0.130, -0.045, 1.035),
                       free(s * 0.112, -0.066, 0.975)], 8)
        count = 7
        for i in range(count):
            at = path[int(i * (len(path) - 1) / (count - 1))]
            size = 1.14 - 0.064 * i
            for half in (1, -1):  # strands crossing over one another
                turn = Matrix.Rotation(math.radians(42 * half), 3, "Y")
                shape.blob(at + Vector((0.0085 * half * size, 0, -0.006 * (half > 0))),
                           (0.0135 * size, 0.019 * size, 0.027 * size), DARK, turn, 9, 6)
        end = path[-1] + Vector((0, -0.002, -0.022))
        shape.blob(end, (0.016, 0.017, 0.010), TIE, None, 9, 5)
        for dx in (-0.010, 0.0, 0.010):
            ribbon(shape, [end, end + Vector((dx * 0.7, -0.002, -0.028)), end + Vector((dx * 1.5, -0.004, -0.058))],
                   0.0085, 'point', 0.005, 12, False, True)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)

# Short sides and back that the boys' styles share.
SHORT = ((0, 0.86), (22, 0.85), (44, 0.76), (58, 0.62), (68, 0.48), (80, 0.55), (96, 0.55),
         (112, 0.34), (140, 0.22), (180, 0.18))

def sideburns(shape):
    for s in (1, -1):
        ribbon(shape, along_head(((s * 64, 0.62, 0.005), (s * 69, 0.48, 0.007), (s * 67, 0.34, 0.003))), 0.009, 'point', 0.004, 12, False)

def short_round(shape, off, ends, width=0.024, angles=(70, 92, 114, 136, 158, 180, -158, -136, -114, -92, -70), top=0.985):
    for i, a in enumerate(angles):
        end = interpolate(ends, abs(a))
        ribbon(shape, along_head(((a * 0.55 if top > 0.9 else a * 0.95, top, 0.002), (a * 0.96, top - 0.08, off + 0.002 * (i % 2)),
                                  (a, (end + top - 0.10) / 2, off), (a, end, 0.005))), width, 'point', 0.0058, 22, abs(a) < 120)

# PECI and the school cap: only what shows under them.
def under_hat(shape, fringe):
    base(shape, SHORT, 0.004, 0.001, 0.022)
    short_round(shape, 0.004, ((70, 0.55), (100, 0.50), (130, 0.32), (180, 0.27)), 0.025, top=0.82)
    for a, low in fringe:
        ribbon(shape, along_head(((a * 0.8 + 4, 0.84, 0.001), (a * 0.9 + 2, 0.77, 0.008), (a, low, 0.005))),
               0.017, 'point', 0.006, 18, False)
    sideburns(shape)

# BOB: one smooth round shape that curls under at the chin, drawn first as a surface.
def bob(shape, capped=False):
    mid, high, low = 1.205, 0.162, 1.054
    top = 1.300 if capped else mid + high - 0.0005
    def swell(z):  # how wide the shape is at this height
        if z >= mid:
            return max(0.0, 1 - ((z - mid) / high) ** 2.1) ** (1 / 2.1)
        t = (mid - z) / (mid - low)
        return 1 - 0.21 * t ** 2.4 + 0.015 * math.sin(math.pi * t)
    def bp(a, z, off=0.0):
        r = math.radians(a)
        deep = 0.124 + 0.033 * (1 - math.cos(r)) / 2
        w = swell(z)
        return Vector(((0.134 + off) * math.sin(r) * w, CY - (deep + off) * math.cos(r) * w, z))
    def heights(end, n):  # evenly round the dome, not bunched at the bottom
        first = math.asin(min(1.0, (top - mid) / high)) if top > mid else 0.0
        upper = [mid + high * math.sin(first * (1 - i / n)) for i in range(n + 1)]
        return upper + [mid - (mid - end) * i / n for i in range(1, n + 1)]
    # the surface under the strands: open over the face
    columns = 48
    grid = []
    for r in range(15):
        row = []
        for k in range(columns):
            a = -180 + k * 360 / columns
            end = interpolate(((0, 1.262), (50, 1.252), (66, 1.180), (78, low + 0.010), (180, low + 0.012)), abs(a))
            z = top - (top - end) * r / 14
            row.append(bp(a, z, -0.006))
        grid.append(row)
    shape.grid(grid, DARK)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)
    if not capped:
        crown(shape, grid[0], DARK)
    # sides and back
    for s in (1, -1):  # the lock beside each cheek, pointing in towards the chin
        pts = [bp(s * (77 - 17 * ramp(mid + 0.02 - z, 0.0, 0.14)), z, 0.0015) for z in heights(low - 0.004, 5)]
        ribbon(shape, pts, 0.0185, 'point', 0.0058, 28, True, True)
    for i, a in enumerate((88, 104, 120, 136, 152, 166, 178)):
        for s in (1, -1):
            end = low + 0.004 * (a > 100)
            pts = [bp(s * a, z, 0.0022 * (i % 2)) for z in heights(end, 5)]
            ribbon(shape, pts, 0.024, 'blunt', 0.0058, 28, True, True)
    # the fringe, a soft curve that leaves the brows showing
    for i, (a, end) in enumerate(((-50, 1.224), (-33, 1.234), (-16, 1.240), (0, 1.236), (16, 1.240), (33, 1.234), (50, 1.222), (-63, 1.206), (63, 1.206))):
        pts = [bp(a * 0.9 if z > mid + high * 0.8 else a, z, 0.001 * (i % 2)) for z in heights(end, 6)[:7]]
        pts = [bp(a, top - (top - end) * n / 7, 0.001 * (i % 2)) if top <= mid + 0.1 else p for n, p in enumerate(pts)]
        if not capped:
            first = math.asin((top - mid) / high)
            low_angle = math.asin((end - mid) / high) if end > mid else 0.0
            pts = [bp(a, mid + high * math.sin(first + (low_angle - first) * n / 7), 0.001 * (i % 2)) for n in range(8)]
        ribbon(shape, pts, 0.0195, 'point', 0.0055, 24, True, True)

# JAMBUL: one clean roll swept up and back, the sides combed flat.
def jambul(shape):
    base(shape, SHORT, 0.007, 0.001)
    line = ((-0.089, 1.268), (-0.121, 1.322), (-0.112, 1.362), (-0.066, 1.382), (0.000, 1.374), (0.064, 1.350),
            (0.112, 1.306))  # (front to back, height) down the middle of the roll
    def roll(x, lift=0.0, sweep=0.014):
        k = min(1.0, abs(x) / 0.090)
        pts = []
        for n, (y, z) in enumerate(line):
            t = n / (len(line) - 1)
            drop = 0.014 * k ** 2 + 0.048 * k ** 4
            pts.append(free(x + sweep * math.sin(math.pi * t * 0.85), y * (1 - 0.20 * k * k) - lift * (n < 3),
                            z - drop * (1 - 0.35 * t) + lift))
        return pts
    lanes = [-0.090 + 0.0075 * i for i in range(25)]
    rows = [smooth(roll(x, 0.0035), 4) for x in lanes]
    shape.grid([[rows[c][r] for c in range(len(lanes))] for r in range(len(rows[0]))], DARK, closed=False)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)
    for x in (-0.040, 0.0, 0.040):
        ribbon(shape, roll(x, 0.0030)[1:], 0.0215, 'point', 0.0050, 30, False, False, 0.2)
    band = []
    for r in (-1, 0, 1):
        row = []
        for c in range(25):
            u = -1 + c / 12
            crest = smooth(roll(u * 0.056, 0.0035), 8)
            at = int(round(19 + r * 1.9 * max(0.0, 1 - u * u) ** 0.7))
            along = (crest[at + 1] - crest[at - 1]).normalized()
            out = Vector((1, 0, 0)).cross(along).normalized()
            if out.y - out.z > 0:
                out = -out
            row.append(crest[at] + out * 0.0064)
        band.append(row)
    shape.grid(band, LIGHT, closed=False)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(LIGHT)
    for s in (1, -1):
        for i, spots in enumerate((((54, 0.855, -0.002), (80, 0.875, 0.008), (124, 0.84, 0.010), (170, 0.70, 0.004)),
                                   ((66, 0.770, -0.002), (90, 0.750, 0.006), (126, 0.66, 0.009), (170, 0.50, 0.003)),
                                   ((74, 0.650, -0.002), (98, 0.630, 0.008), (132, 0.47, 0.009), (170, 0.32, 0.002)),
                                   ((110, 0.450, 0.002), (138, 0.32, 0.007), (172, 0.20, 0.001)))):
            ribbon(shape, along_head(tuple((s * a, f, off) for a, f, off in spots)), 0.0215, 'point', 0.0048, 28, False, False, 0.15)
        ribbon(shape, along_head(((s * 63, 0.66, 0.004), (s * 68, 0.52, 0.006), (s * 66, 0.40, 0.002))), 0.0085, 'point', 0.0035, 12, False)
    ribbon(shape, along_head(((180, 0.975, 0.004), (180, 0.82, 0.009), (180, 0.55, 0.008), (180, 0.22, 0.001))),
           0.022, 'point', 0.0048, 26, False, False, 0.7)

# --- built from the user's four clay models --------------------------------------
def flow(shape, spots, width, tip='point', bulge=0.0085, rows=24, **more):
    ribbon(shape, along_head(spots), width, tip, bulge, rows, **more)

def mirrored(spots, s):
    return [(s * a, f, off) for a, f, off in spots]

# KLIMIS: everything combed straight back from the hairline, close and glossy.
def slick(shape):
    tree = skull_shell()
    def comb(spots, width, bulge=0.0016, rows=32, root=0.35):
        dirs = smooth([(pt(a, f, 0.0) - MIDDLE).normalized() for a, f, _ in spots], 6)
        offs = smooth([Vector((off, 0, 0)) for _, _, off in spots], 6)
        pts, reach = [], 0.13
        for d, off in zip(dirs, offs):
            d = d.normalized()
            hit = tree.ray_cast(MIDDLE, d)[0]
            reach = (hit - MIDDLE).length if hit else reach
            pts.append(MIDDLE + d * (reach + off.x))
        ribbon(shape, pts, width, 'point', bulge, rows, False, False, root)
    base(shape, ((0, 0.862), (15, 0.852), (30, 0.820), (46, 0.745), (60, 0.600), (70, 0.460), (80, 0.545), (96, 0.545),
                 (112, 0.345), (140, 0.215), (180, 0.170)), 0.010, 0.001)
    comb(((0, 0.862, 0.000), (0, 0.930, 0.015), (0, 0.995, 0.019), (180, 0.92, 0.014), (180, 0.60, 0.009),
          (180, 0.20, 0.002)), 0.032)
    for s in (1, -1):
        for lane in (((15, 0.853, 0.000), (24, 0.925, 0.015), (70, 0.975, 0.018), (138, 0.93, 0.013), (164, 0.62, 0.009), (170, 0.22, 0.002)),
                     ((30, 0.822, 0.000), (40, 0.900, 0.013), (70, 0.935, 0.016), (112, 0.89, 0.013), (146, 0.60, 0.009), (154, 0.22, 0.002)),
                     ((44, 0.755, 0.000), (56, 0.840, 0.011), (80, 0.870, 0.012), (112, 0.79, 0.011), (134, 0.52, 0.008), (138, 0.22, 0.002)),
                     ((56, 0.630, 0.000), (70, 0.725, 0.007), (94, 0.710, 0.009), (114, 0.60, 0.009), (128, 0.40, 0.006), (124, 0.23, 0.002))):
            comb(mirrored(lane, s), 0.031)
        comb(mirrored(((63, 0.62, 0.004), (68, 0.49, 0.006), (66, 0.36, 0.002)), s), 0.009, 0.0035, 14, 0.8)
        for a in (152, 172):  # the ends lifting at the nape
            flow(shape, mirrored(((a, 0.30, 0.004), (a, 0.20, 0.009), (a, 0.11, 0.022)), s), 0.013, rows=14, shine=False)
    built = BVHTree.FromPolygons(list(shape.verts), list(shape.faces))
    band = []
    for r in (-1, 0, 1):  # one long band of shine across the front of the crown
        row = []
        for c in range(33):
            u = -1 + c / 16
            phi = math.radians(u * 66)
            el = math.radians(58 - 6 * u * u + r * 3.2 * max(0.0, 1 - u * u) ** 0.6)
            d = Vector((math.cos(el) * math.sin(phi), -math.cos(el) * math.cos(phi), math.sin(el)))
            row.append(built.ray_cast(MIDDLE + d * 0.4, -d)[0] + d * 0.0024)
        band.append(row)
    shape.grid(band, LIGHT, closed=False)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(LIGHT)

def hair_u(shape, mat, co):
    if mat != FADE:
        return (mat + 0.5) / 9
    tree, amounts = shape.fade
    return (4.5 + 4 * amounts[tree.find(co)[1]]) / 9

def short_mullet(shape):
    hem = lambda a: interpolate(((0, 0.820), (28, 0.815), (44, 0.775), (56, 0.700), (80, 0.680), (102, 0.665),
                                      (115, 0.560), (127, 0.330), (145, 0.205), (180, 0.170)), abs(a))
    seeds = []
    for i in range(130):  # where the curls sit, spread evenly over a ball
        z = 1 - 2 * (i + 0.5) / 130
        r, t = math.sqrt(1 - z * z), i * 2.39996
        seeds.append(Vector((r * math.cos(t), r * math.sin(t), z)))
    lumps = KDTree(len(seeds))
    for i, d in enumerate(seeds):
        lumps.insert(d, i)
    lumps.balance()
    def surface(a, f):
        low, up = hem(a), max(0.0, f - hem(a))
        side = ramp(abs(a), 36, 56) * (1 - ramp(abs(a), 112, 136))
        full = 0.019 + 0.009 * ramp(f, 0.80, 0.97) * (1 - ramp(abs(a), 60, 130))
        rise = ramp(up, 0.0, 0.10 + 0.14 * side)
        off = 0.0026 * side + 0.010 * (1 - side) + (full - 0.010) * rise
        d = (pt(a, f) - MIDDLE).normalized()
        near = lumps.find(d)[2]
        bump = math.sqrt(max(0.0, 1 - (near / 0.26) ** 2))
        return off + 0.0085 * bump * ramp(up, 0.0, 0.07 + 0.10 * side) * (1 - ramp(f, 0.975, 0.999))
    columns, rows = (52, 14)
    grid = []
    for r in range(rows + 2):
        row = []
        for k in range(columns):
            a = -180 + k * 360 / columns
            low = hem(a) - 0.022 * abs(math.sin(math.radians(a * 11))) * (1 - ramp(abs(a), 30, 46) + ramp(abs(a), 125, 145))
            if r > rows:
                row.append(skull(low, a, -0.0015))
                continue
            f = low + (0.999 - low) * (1 - r / rows)
            row.append(skull(f, a, surface(a, f)))
        grid.append(row)
    shape.grid(grid[:rows + 1], DARK)
    crown(shape, grid[0], DARK, 0.004)
    shape.grid([grid[rows], grid[rows + 1]], DARK)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)

    # the fade: close to the skin over and behind the ear, from hair colour to none
    bottom = lambda a: interpolate(((38, 0.775), (52, 0.660), (62, 0.470), (70, 0.455), (77, 0.565),
                                         (100, 0.560), (112, 0.430), (124, 0.270), (140, 0.200), (150, 0.190)), a)
    points, amounts = [], []
    for s in (1, -1):
        band = []
        for r in range(5):
            row = []
            for k in range(19):
                a = 38 + k * 112 / 18
                top, low = hem(a) + 0.035, bottom(a)
                f = top + (low - top) * r / 4
                row.append(skull(f, s * a, 0.0016))
                points.append(row[-1])
                amounts.append(ramp((hem(a) + 0.004 - f) / max(hem(a) + 0.004 - low, 0.02), 0.0, 1.0))
            band.append(row)
        shape.grid(band, FADE, closed=False)
        while len(shape.mats) < len(shape.faces):
            shape.mats.append(FADE)
    tree = KDTree(len(points))
    for i, p in enumerate(points):
        tree.insert(p, i)
    tree.balance()
    shape.fade = (tree, amounts)

    skin_shell = skull_shell()
    def lying(a, f, lift):
        d = (pt(a, f) - MIDDLE).normalized()
        hit = skin_shell.ray_cast(MIDDLE, d)[0]
        return MIDDLE + d * ((hit - MIDDLE).length + surface(math.degrees(math.atan2(d.x, -d.y)), f) + lift)
    def curl(path, width=0.0112, lift=0.0018, mat=None):  # one wavy lock lying on the mass
        pts = [lying(a, f, lift) for a, f in path]
        first = len(shape.faces)
        ribbon(shape, pts, width, 'point', 0.0060, 14, False, False, 0.35)
        if mat is not None:
            shape.mats[first:] = [mat] * (len(shape.faces) - first)
    # behind: rows of short waves, each row over the tips of the one above, all the same way
    for row, (f, angles) in enumerate(((0.74, (140, 180)), (0.52, (156,)), (0.34, (142, 180)))):
        for a in angles:
            for s in (1, -1):
                if a == 180 and s < 0:
                    continue
                wave = 1 if row % 2 else -1
                curl(((s * (a - 4), f + 0.12), (s * a + 11 * wave, f + 0.04), (s * a - 5 * wave, f - 0.04),
                      (s * a + 4 * wave, f - 0.08)))
    # on top and along the upper sides: the same waves, running back to front
    for s in (1, -1):
        curl(((s * 128, 0.90), (s * 104, 0.875), (s * 84, 0.900), (s * 66, 0.865)), 0.0108)
        curl(((s * 150, 0.955), (s * 112, 0.945), (s * 80, 0.965), (s * 48, 0.930)), 0.0115)
    for n, a in enumerate((-24, 0, 24)):
        curl(((a * 2.2, 0.975), (a * 1.3 + 9, 0.955), (a - 7, 0.915), (a + 4, 0.870)), 0.0125, 0.0025)
    for n, a in enumerate((-34, -17, 0, 17, 34)):  # short curls over the forehead
        s = 1 if n % 2 else -1
        ribbon(shape, along_head(((a, 0.925, 0.022), (a + 4, 0.860, 0.026), (a + 9 * s, 0.808, 0.018),
                                  (a + 2 * s, 0.792, 0.009))), 0.0125, 'point', 0.0075, 14, False, False, 0.5)
    for s in (1, -1):  # the longer back, ending in curls
        for a, z, wide in ((180, 1.052, 0.0175), (159, 1.060, 0.0165), (138, 1.078, 0.0145)):
            if a == 180 and s < 0:
                continue
            x, y = math.sin(math.radians(a)) * s, -math.cos(math.radians(a))
            ribbon(shape, [pt(s * a, 0.40, 0.010), pt(s * (a + 4), 0.24, 0.018), pt(s * (a - 3), 0.14, 0.017),
                           free(x * 0.084 + 0.008 * s, y * 0.102, z + 0.020), free(x * 0.090 - 0.006 * s, y * 0.108, z),
                           free(x * 0.098, y * 0.120, z + 0.008)], wide, 'point', 0.008, 18, False, False, 0.6)
    for a, f in ((-30, 0.930), (32, 0.925)):
        curl(((a - 9, f + 0.015), (a, f + 0.006), (a + 9, f - 0.012)), 0.0035, 0.0125, LIGHT)

def filled(shape, mat):
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(mat)

def curtain(mid, high, low, flare, deeper):
    """A surface hanging round the head: points by (angle, height, off)."""
    def swell(z):
        if z >= mid:
            return max(0.0, 1 - ((z - mid) / high) ** 2.1) ** (1 / 2.1)
        t = (mid - z) / (mid - low)
        return 1 + flare * t ** 2
    def bp(a, z, off=0.0):
        r = math.radians(a)
        back = (1 - math.cos(r)) / 2
        deep = 0.124 + 0.033 * back + deeper * back * ramp(mid - z, 0.04, 0.16)
        w = swell(z)
        return Vector(((0.134 + off) * math.sin(r) * w, CY - (deep + off) * math.cos(r) * w, z))
    return bp

# LURUS: parted in the middle, falling straight past the shoulders.
def straight(shape):
    mid, high, low = 1.205, 0.162, 0.955
    top = mid + high - 0.0005
    bp = curtain(mid, high, low, 0.07, 0.030)
    end = lambda a: interpolate(((0, 1.300), (20, 1.292), (44, 1.266), (66, 1.230), (78, 1.170), (92, 0.995),
                                      (120, 0.980), (180, low)), abs(a))
    def heights(to, n):
        first = math.asin(min(1.0, (top - mid) / high))
        upper = [mid + high * math.sin(first * (1 - i / n)) for i in range(n + 1)]
        return upper + [mid - (mid - to) * i / n for i in range(1, n + 1)] if to < mid else \
               [mid + high * math.sin(first + (math.asin((to - mid) / high) - first) * i / n) for i in range(n + 1)]
    columns = 48
    grid = []
    for r in range(17):
        row = []
        for k in range(columns):
            a = -180 + k * 360 / columns
            to = end(a)
            zs = heights(to, 8)
            z = zs[round(r / 16 * (len(zs) - 1))]
            row.append(bp(a, z, -0.006))
        grid.append(row)
    shape.grid(grid, DARK)
    filled(shape, DARK)
    crown(shape, grid[0], DARK)
    for s in (1, -1):
        # from the parting down beside the face
        pts = [bp(s * a, z, 0.002) for a, z in ((4, top), (24, 1.327), (52, 1.276), (72, 1.218), (83, 1.140),
                                                (90, 1.060), (93, 0.992))]
        ribbon(shape, pts, 0.0215, 'point', 0.0058, 30, False, False, 0.4)
        for i, a in enumerate((102, 119, 137, 155, 172)):
            pts = [bp(s * a, z, 0.0022 * (i % 2)) for z in heights(low - 0.004 + 0.034 * max(0, 160 - a) / 64, 5)]
            ribbon(shape, pts, 0.029, 'blunt', 0.0050, 28, True, True)
        for a in (30, 60):  # over the top, to the back of the crown
            pts = [bp(s * a, z, 0.0018) for z in heights(end(a) + 0.004, 4)]
            ribbon(shape, pts, 0.019, 'point', 0.0048, 20, True, True)

# KERITING: a soft full shape, ringlets hanging round it.
def curly(shape):
    mid, high, low = 1.205, 0.170, 1.085
    top = mid + high - 0.0005
    bp = curtain(mid, high, low, -0.02, 0.012)
    seeds = []
    for i in range(130):
        z = 1 - 2 * (i + 0.5) / 130
        r, t = math.sqrt(1 - z * z), i * 2.39996
        seeds.append(Vector((r * math.cos(t), r * math.sin(t), z)))
    lumps = KDTree(len(seeds))
    for i, d in enumerate(seeds):
        lumps.insert(d, i)
    lumps.balance()
    def lumpy(p, amount):
        d = (p - MIDDLE).normalized()
        near = lumps.find(d)[2]
        return p + d * (amount * math.sqrt(max(0.0, 1 - (near / 0.26) ** 2)))
    end = lambda a: interpolate(((-180, low), (-80, low), (-62, 1.130), (-50, 1.235), (-25, 1.268), (8, 1.292),
                                      (30, 1.270), (50, 1.230), (64, 1.130), (80, low), (180, low)), a)
    columns, rows = (48, 13)
    grid = []
    for r in range(rows + 1):
        row = []
        for k in range(columns):
            a = -180 + k * 360 / columns
            z = top - (top - end(a)) * (r / rows) ** 1.25
            row.append(lumpy(bp(a, z, 0.004), 0.011 * ramp(r / rows, 0.0, 0.15)))
        grid.append(row)
    shape.grid(grid, DARK)
    filled(shape, DARK)
    crown(shape, grid[0], DARK)

    def ringlet(a, z0, z1, off, radius, turns, thick, phase, mat):
        count, ring = 15, 5
        def at(t):
            z = z0 + (z1 - z0) * t
            centre = bp(a, z, off + 0.012 * t)
            out = Vector((centre.x, centre.y - CY, 0)).normalized()
            across = Vector((-out.y, out.x, 0))
            w = phase + 2 * math.pi * turns * t
            r = radius * min(1.0, 0.4 + 2 * t)
            return centre + (across * math.cos(w) + out * math.sin(w)) * r
        start = len(shape.verts)
        for i in range(count):
            t = i / (count - 1)
            p = at(t)
            ahead = (at(min(1.0, t + 0.02)) - at(max(0.0, t - 0.02))).normalized()
            u = ahead.orthogonal().normalized() if i == 0 else (u - ahead * u.dot(ahead)).normalized()
            v = ahead.cross(u)
            wide = thick * (1 - 0.75 * t ** 3)
            for k in range(ring):
                q = 2 * math.pi * k / ring
                shape.verts.append(p + (u * math.cos(q) + v * math.sin(q)) * wide)
        for i in range(count - 1):
            for k in range(ring):
                m, n = start + i * ring + k, start + i * ring + (k + 1) % ring
                shape.faces.append((m, n, n + ring, m + ring))
        shape.faces.append(tuple(range(start, start + ring))[::-1])
        shape.faces.append(tuple(range(start + (count - 1) * ring, start + count * ring)))
        filled(shape, mat)
    for s in (1, -1):
        for n, a in enumerate((74, 104, 137, 170)):
            ringlet(s * a, 1.175 + 0.012 * (n % 2), 1.035 + 0.022 * (n % 2), 0.008, 0.0180, 2.0, 0.0150,
                    n * 1.9 + s, DARK)
        for n, a in enumerate((89, 121, 154)):
            ringlet(s * a, 1.245, 1.115 + 0.015 * (n % 2), 0.010, 0.0155, 1.8, 0.0130, n * 2.3 - s, DARK)
    skin_shell = skull_shell()
    def wave(path, width, off, mat=None):  # a wavy lock lying on the mass
        pts = [lumpy(bp(a, z, off), 0.007) for a, z in path]
        first = len(shape.faces)
        ribbon(shape, pts, width, 'point', 0.0070, 15, False, False, 0.3)
        if mat is not None:
            shape.mats[first:] = [mat] * (len(shape.faces) - first)
    wave(((6, 1.368), (-14, 1.350), (-32, 1.315), (-28, 1.285), (-48, 1.245), (-60, 1.195)), 0.020, 0.012)
    wave(((12, 1.366), (32, 1.345), (44, 1.305), (58, 1.280), (60, 1.230), (72, 1.190)), 0.018, 0.012)
    wave(((-5, 1.370), (-45, 1.350), (-70, 1.305), (-66, 1.265), (-84, 1.215)), 0.017, 0.012)
    for s in (1, -1):
        for a, z in ((112, 1.347), (164, 1.353)):
            wave(((s * (a - 8), z), (s * (a + 10), z - 0.032), (s * (a - 6), z - 0.068), (s * (a + 8), z - 0.105),
                  (s * (a - 4), z - 0.140)), 0.0150, 0.011)
    for a in (-30, 40):
        wave(((a - 14, 1.335), (a, 1.343), (a + 14, 1.330)), 0.0040, 0.0185, LIGHT)

# CEPAK: a buzz cut, one close cap, shading off towards its edges.
def buzz(shape):
    hem = lambda a: interpolate(((0, 0.830), (30, 0.832), (44, 0.805), (54, 0.700), (64, 0.610), (71, 0.450),
                                      (78, 0.585), (98, 0.595), (112, 0.450), (128, 0.300), (150, 0.210), (180, 0.190)), abs(a))
    columns, rows = (64, 14)
    grid, amounts, points = [], [], []
    for r in range(rows + 1):
        row = []
        t = r / rows
        for k in range(columns):
            a = -180 + k * 360 / columns
            f = 0.999 - (0.999 - hem(a)) * t
            row.append(skull(f, a, 0.0052 - 0.0038 * ramp(t, 0.55, 1.0)))
            points.append(row[-1])
            side = ramp(abs(a), 40, 70)
            amounts.append(min(1.0, 0.10 + 0.10 * side * ramp(t, 0.3, 0.7) + (0.45 + 0.25 * side) * ramp(t, 0.68, 1.0)))
        grid.append(row)
    shape.grid(grid, FADE)
    filled(shape, FADE)
    crown(shape, grid[0], FADE)
    tree = KDTree(len(points))
    for i, p in enumerate(points):
        tree.insert(p, i)
    tree.balance()
    shape.fade = (tree, amounts)

STYLES = {"crop": parted, "spike": short_mullet, "side": jambul, "peci": lambda shape: under_hat(shape, ((-40, 0.66), (-24, 0.70))),
          "pony": bun, "bob": bob, "twin": braided, "slick": slick, "straight": straight, "curly": curly, "buzz": buzz,
          # flat enough to go under the school cap
          "cap": lambda shape: under_hat(shape, ((-42, 0.64), (-22, 0.62), (-3, 0.68), (16, 0.64), (36, 0.66))),
          "capbob": lambda shape: bob(shape, True)}


# One style as a mesh; the peci itself sits over its hair, creased along the top.
def hair_style(name, rig, mat):
    shape = Shape()
    STYLES[name](shape)
    while len(shape.mats) < len(shape.faces):
        shape.mats.append(DARK)
    if name == "peci":
        tall = CROWN - CHIN
        rows = []
        for z, scale, pinch, peak in ((0.775, 1.00, 1.00, 0.000), (0.80, 1.010, 1.00, 0.000), (0.91, 0.975, 0.95, 0.005),
                                      (1.005, 0.925, 0.86, 0.012), (1.045, 0.84, 0.72, 0.016), (1.052, 0.60, 0.50, 0.010),
                                      (1.040, 0.0, 0.50, 0.000)):
            row = []
            for k in range(64):
                a = 2 * math.pi * k / 64
                p = Vector((0.119 * scale * pinch * math.sin(a), CY + 0.013 - 0.138 * scale * math.cos(a), CHIN + z * tall))
                p.z += peak * abs(math.cos(a)) ** 4 - 0.008 * (z < 0.85) * (1 - math.cos(a)) / 2
                if 0.1 < scale < 0.9:
                    p.z -= 0.006 * (1 - abs(math.sin(a))) * (1 - abs(math.cos(a)) ** 6)  # the crease
                row.append(p)
            rows.append(row)
        shape.grid(rows, PECI)
        while len(shape.mats) < len(shape.faces):
            shape.mats.append(PECI)
    hair = head_object("Hair_" + name, rig, shape.verts, shape.faces, [mat] * SWATCHES, shape.mats)
    uv = hair.data.uv_layers.new(name="UVMap")
    for poly in hair.data.polygons:
        for li in poly.loop_indices:
            uv.data[li].uv = (hair_u(shape, poly.material_index, hair.data.vertices[hair.data.loops[li].vertex_index].co), 0.5)
        poly.material_index = 0
    while len(hair.data.materials) > 1:
        hair.data.materials.pop()
    return hair
