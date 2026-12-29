"""The painted faces: every expression, for a boy and a girl. Each is a
transparent picture laid over the front of the head."""
import math

import numpy as np

from shapes import NOSE_Z

SKIN = (0.77, 0.54, 0.39)  # as in make_character.py: what bare paint shows
FACE_LEFT, FACE_BOTTOM, FACE_WIDTH, FACE_HEIGHT = -0.12, 1.04, 0.24, 0.30
# As MOODS in kid.gd has them. "kedip" is a blink.
MOODS = ("biasa", "semangat", "senang", "kaget", "aduh", "sedih", "kedip",
         "melet", "fokus", "panik", "kesal", "juara", "pusing")


def face_uv(x, z):
    return ((x - FACE_LEFT) / FACE_WIDTH, (z - FACE_BOTTOM) / FACE_HEIGHT)


class Painter:
    """Draws on a transparent canvas in head coordinates (metres)."""

    def __init__(self, width=512, scale=2):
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


def paint_face(girl, mood):
    """One expression: anime eyes with a light in them, and brows, a mouth and
    a few comic marks that say the rest. The boy has a plaster on one cheek."""
    p = Painter()
    line, white, lip = (0.09, 0.045, 0.04), (0.99, 0.98, 0.96), (0.38, 0.15, 0.12)
    shade, inside = (0.46, 0.19, 0.14), (0.34, 0.08, 0.09)
    cx0, cz, rx, rz = 0.0475, 1.170, 0.0285, 0.0270
    fired, joy = mood == 'semangat', mood == 'senang'
    shut, wide_eyed, hurt, low = mood == 'kedip', mood == 'kaget', mood == 'aduh', mood == 'sedih'
    tear = (0.70, 0.88, 1.0)
    for side in (1, -1):
        cx = side * cx0
        at = lambda u, v: (cx + side * u * rx, cz + v * rz)
        def top(u):
            if fired:
                return 0.66 + 0.38 * u - 0.16 * u * u
            if wide_eyed:
                return 1.22 - 0.30 * u * u
            if mood == 'panik':
                return 1.30 - 0.30 * u * u
            if mood == 'kesal':  # a heavy, level lid
                return 0.34 + 0.34 * u
            if mood == 'juara':
                return 1.14 - 0.32 * u * u
            if mood == 'fokus':
                return 0.55 + 0.28 * u - 0.12 * u * u
            if low:  # the lid droops at the outer corner
                return 0.60 - 0.30 * u - 0.14 * u * u
            return 0.96 - 0.34 * u * u + 0.10 * u
        us = np.linspace(-1, 1, 31)
        wink = mood == 'melet' and side == 1
        squint = mood == 'fokus' and side == 1
        if mood == 'pusing':  # spirals
            p.paint(p.disc(cx, cz, rx * 1.04, rz * 1.05), line)
            p.paint(p.disc(cx, cz, rx * 0.92, rz * 0.92), white)
            turns = np.linspace(0, 1, 110)
            p.stroke([(cx + side * np.cos(t * 17.0) * rx * 0.80 * t, cz + np.sin(t * 17.0) * rz * 0.80 * t) for t in turns], [0.0040] * 110, line)
        elif squint:  # all but shut, taking aim
            p.stroke([at(u, 0.10 - 0.12 * u * u + 0.10 * u) for u in us], [(0.0044 + 0.0046 * (u + 1) / 2) for u in us], line)
            p.paint(p.disc(cx, cz - 0.002, 0.012, 0.007), (0.20, 0.09, 0.06))
            p.stroke([at(u, -0.38 + 0.10 * u * u) for u in np.linspace(-0.7, 0.8, 9)], [0.0022] * 9, line)
        elif joy or wink:
            p.stroke([at(u, -0.05 + 0.42 * (1 - u * u)) for u in us], [0.0046 + 0.0038 * (1 - abs(u)) for u in us], line)
        elif shut:  # a resting lid
            rest = [at(u, -0.10 - 0.30 * (1 - u * u)) for u in us]
            p.stroke(rest, [0.0034 + 0.0034 * (1 - abs(u)) for u in us], line)
            if girl:
                for u0, du, dv in ((0.80, 0.34, -0.06), (0.60, 0.30, -0.30)):
                    p.stroke([at(u0, -0.10 - 0.30 * (1 - u0 * u0)), at(u0 + du, -0.10 - 0.30 * (1 - u0 * u0) + dv)], [0.0040, 0.0008], line)
        elif hurt:  # screwed shut: > <
            tip = at(-0.55, -0.02)
            p.stroke([at(0.85, 0.66), tip, at(0.85, -0.70)], [0.0060, 0.0090, 0.0060], line)
        else:
            u = (p.x - cx) * side / rx
            white_of = (np.abs(u) ** 3 + np.abs((p.z - cz) / (rz * 1.04)) ** 3 < 1) & (p.z < cz + rz * top(u)) & (p.z > cz - rz * (0.90 - 0.45 * u * u))
            p.paint(white_of, white)
            p.paint(white_of & (p.z > cz + rz * (top(u) - 0.20)), (0.72, 0.70, 0.74))  # the lid's shadow
            ix, iz, irx, irz = cx - side * 0.0016, cz - 0.0015, 0.0172, 0.0222
            if wide_eyed:  # the pupils shrink
                irx, irz = irx * 0.66, irz * 0.66
            if mood == 'panik':  # to pin points
                irx, irz = irx * 0.40, irz * 0.40
            if mood == 'juara':
                irx, irz = irx * 1.16, irz * 1.08
            iris = p.disc(ix, iz, irx, irz) & white_of
            p.paint(iris, (0.11, 0.05, 0.035))
            p.paint(p.disc(ix, iz, irx * 0.80, irz * 0.82) & white_of, (0.34, 0.18, 0.12))
            p.paint(p.disc(ix, iz - irz * 0.34, irx * 0.66, irz * 0.46) & white_of, (0.62, 0.40, 0.24))
            p.paint(p.disc(ix, iz + irz * 0.04, irx * 0.38, irz * 0.42) & white_of, (0.05, 0.02, 0.015))
            p.paint(p.disc(ix - 0.0062, iz + 0.0072, 0.0056, 0.0064) & white_of, (1, 1, 1))
            p.paint(p.disc(ix + 0.0062, iz - 0.0085, 0.0024, 0.0028) & white_of, (1, 1, 1))
            if mood == 'juara':  # stars in them
                for sx, sz, a in ((-0.0045, 0.0050, 0.0150), (0.0085, -0.0095, 0.0085)):
                    star = (np.abs(p.x - ix - sx) / a) ** 0.62 + (np.abs(p.z - iz - sz) / (a * 1.15)) ** 0.62 < 1
                    p.paint(star & white_of, (1.0, 0.97, 0.62))
            if low:  # brimming
                p.paint(white_of & (p.z < cz - rz * 0.50), tear, 0.75)
                p.paint(p.disc(cx + side * rx * 0.55, cz - rz * 1.25, 0.0052, 0.0088), (0.30, 0.55, 0.80))
                p.paint(p.disc(cx + side * rx * 0.55, cz - rz * 1.25, 0.0040, 0.0074), tear)
            lid = [at(u, top(u)) for u in us]
            p.stroke(lid, [(0.0040 + 0.0048 * (u + 1) / 2) * (1.15 if girl else 1.0) for u in us], line)
            if girl:  # lashes at the outer corner
                for u0, du, dv in ((0.74, 0.40, 0.24), (0.94, 0.42, 0.02)):
                    p.stroke([at(u0, top(u0)), at(u0 + du, top(u0) + dv)], [0.0050, 0.0008], line)
            p.stroke([lid[-1], at(1.20, top(1.0) - 0.20)], [0.0060, 0.0012], line)
            p.stroke([at(u, -(0.90 - 0.45 * u * u)) for u in np.linspace(0.05, 0.92, 9)], [0.0017] * 9, line)
            p.stroke([at(u, top(u) + 0.34) for u in np.linspace(-0.30, 0.72, 11)], [0.0012] * 11, shade, 0.7)
        inner, outer, arch = {'semangat': (1.1905, 1.2270, 0.000), 'senang': (1.2130, 1.2120, 0.009),
                              'kaget': (1.2300, 1.2270, 0.0080), 'aduh': (1.2240, 1.2020, -0.003),
                              'sedih': (1.2250, 1.1990, 0.0000), 'panik': (1.2360, 1.2100, -0.002),
                              'kesal': (1.1950, 1.2220, -0.002), 'juara': (1.2250, 1.2220, 0.0100),
                              'pusing': (1.2180, 1.2060, 0.0030),
                              'melet': (1.2020, 1.2060, 0.0040) if side == 1 else (1.2180, 1.2260, 0.0090),
                              'fokus': (1.1950, 1.2080, 0.0000) if side == 1 else (1.2120, 1.2260, 0.0070)
                              }.get(mood, (1.2080, 1.2140, 0.0050))
        brow = [(side * (0.014 + 0.068 * i / 16), inner + (outer - inner) * i / 16 + arch * math.sin(math.pi * i / 16))
                for i in range(17)]
        p.stroke(brow, [(0.0052 if girl else 0.0096) * (1.0 - 0.72 * i / 16) for i in range(17)], line)
        if girl:
            p.paint(p.disc(side * 0.060, 1.128, 0.020, 0.010), (0.93, 0.36, 0.30), 0.20)
        if fired:
            p.stroke([(side * 0.006, 1.200), (side * 0.010, 1.186)], [0.0018, 0.0008], shade, 0.9)
    # The nose: a small wedge of shade beside and under its tip.
    wedge = (p.z > NOSE_Z - 0.009) & (p.z < NOSE_Z + 0.014) & (p.x > 0.0) & (p.x < (NOSE_Z + 0.014 - p.z) * 0.50) \
        & (p.x < (p.z - NOSE_Z + 0.009) * 1.6)
    p.paint(wedge, shade, 0.55)
    p.stroke([(-0.0028, NOSE_Z - 0.0065), (0.0040, NOSE_Z - 0.0075)], [0.0012, 0.0016], line, 0.75)
    def drop(x, z, r):  # a bead of sweat
        shape = lambda grow: p.disc(x, z, r + grow, r + grow) | ((p.z >= z) & (p.z < z + 2.4 * r + 1.6 * grow) &
            (np.abs(p.x - x) < (r + grow) * (1 - (p.z - z) / (2.4 * r + 1.6 * grow))))
        p.paint(shape(0.0022), (0.20, 0.42, 0.70))
        p.paint(shape(0.0), (0.72, 0.90, 1.0))
        p.paint(p.disc(x - r * 0.35, z - r * 0.1, r * 0.25, r * 0.35), (1, 1, 1))

    pink, pink_dark = (0.95, 0.47, 0.47), (0.74, 0.24, 0.27)
    xs = np.linspace(-1, 1, 25)
    if mood == 'melet':  # "wek!"
        tongue = (np.abs(p.x - 0.008) < 0.0150) & (p.z < 1.096) & (p.z > 1.074 - 0.0150 * np.sqrt(np.clip(1 - ((p.x - 0.008) / 0.0150) ** 2, 0, 1)))
        rim = (np.abs(p.x - 0.008) < 0.0174) & (p.z < 1.096) & (p.z > 1.074 - 0.0174 * np.sqrt(np.clip(1 - ((p.x - 0.008) / 0.0174) ** 2, 0, 1)))
        p.paint(rim, line)
        p.paint(tongue, pink)
        p.stroke([(0.008, 1.094), (0.008, 1.071)], [0.0022, 0.0012], pink_dark)
        p.stroke([(a * 0.030, 1.0945 + 0.0090 * a * a) for a in xs], [0.0018 + 0.0030 * (1 - a * a) for a in xs], line)
    elif mood == 'fokus':  # the tip of the tongue at the corner
        p.paint(p.disc(0.017, 1.0890, 0.0105, 0.0105), line)
        p.paint(p.disc(0.017, 1.0890, 0.0082, 0.0082), pink)
        p.stroke([(a * 0.022, 1.0935 + 0.0040 * a + 0.0015 * a * a) for a in xs], [0.0016 + 0.0026 * (1 - a * a) for a in xs], line)
    elif mood == 'panik':
        wob = 0.0045 * np.sin(p.x * 390)
        edge = 1 - (p.x / 0.030) ** 2
        for grow, colour in ((0.0028, line), (0.0, inside)):
            p.paint((np.abs(p.x) < 0.030 + grow) & (p.z < 1.094 + wob + 0.008 * edge + grow) & (p.z > 1.090 + wob - 0.016 * edge - grow), colour)
        drop(0.081, 1.182, 0.0115)
        drop(-0.078, 1.130, 0.0072)
        for k in range(-3, 4):  # the colour draining from the face
            p.stroke([(k * 0.0105, 1.262), (k * 0.0105, 1.232 + 0.004 * (k % 2))], [0.0030, 0.0008], (0.24, 0.24, 0.50), 0.75)
    elif mood == 'kesal':  # puffed cheeks and a pout
        for side in (1, -1):
            p.paint(p.disc(side * 0.060, 1.116, 0.026, 0.018), (0.93, 0.30, 0.25), 0.38)
            p.stroke([(side * (0.060 + 0.027 * np.cos(a)), 1.116 + 0.019 * np.sin(a)) for a in np.linspace(3.9, 5.9, 12) ], [0.0022] * 12, shade, 0.75)
        p.stroke([(a * 0.0125, 1.0945 - 0.0070 * a * a) for a in xs], [0.0016 + 0.0036 * (1 - a * a) for a in xs], line)
        mx, mz = 0.052, 1.250  # the anger mark
        for qx, qz in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
            pts = [(mx + qx * x, mz + qz * z) for x, z in ((0.0045, 0.0165), (0.0058, 0.0072), (0.0165, 0.0048))]
            p.stroke(pts, [0.0052, 0.0060, 0.0040], (0.86, 0.08, 0.08))
    elif mood == 'juara':
        for side in (1, -1):
            p.paint(p.disc(side * 0.064, 1.128, 0.020, 0.010), (0.93, 0.36, 0.30), 0.35)
        wide, deep, mz = 0.035, 0.044, 1.112
        x = np.abs(p.x) / wide
        mouth = (x < 1) & (p.z < mz - 0.004 * x * x) & (p.z > mz - deep * (1 - x ** 2.2))
        rim = (np.abs(p.x) / (wide + 0.0026) < 1) & (p.z < mz + 0.0026) & (p.z > mz - (deep + 0.0026) * (1 - (np.abs(p.x) / (wide + 0.0026)) ** 2.2))
        p.paint(rim, line)
        p.paint(mouth, inside)
        p.paint(mouth & (p.z > mz - 0.0095), white)
        p.paint(mouth & p.disc(0.0, mz - deep, wide * 0.68, deep * 0.45), pink)
    elif mood == 'pusing':
        p.paint(p.disc(0.011, 1.079, 0.0110, 0.0135), line)
        p.paint(p.disc(0.011, 1.079, 0.0086, 0.0110), pink)
        p.stroke([(a * 0.028, 1.0915 + 0.0050 * np.sin(a * 9.0)) for a in xs], [0.0042] * 25, line)
    elif fired or joy:
        wide, deep, mz = (0.0235, 0.034, 1.107) if fired else (0.0285, 0.037, 1.108)
        x = np.abs(p.x) / wide
        upper = mz - (0.000 if fired else 0.004) * x * x + (0.0 if fired else 0.006) * x ** 4
        mouth = (x < 1) & (p.z < upper) & (p.z > mz - deep * (1 - x ** 2.2))
        rim = (np.abs(p.x) / (wide + 0.0024) < 1) & (p.z < upper + 0.0024) \
            & (p.z > mz - (deep + 0.0024) * (1 - (np.abs(p.x) / (wide + 0.0024)) ** 2.2))
        p.paint(rim, line)
        p.paint(mouth, inside)
        p.paint(mouth & (p.z > upper - 0.0085), white)
        p.paint(mouth & p.disc(0.0, mz - deep, wide * 0.66, deep * 0.44), (0.91, 0.45, 0.43))
        p.stroke([(-0.007, mz - deep - 0.008), (0.007, mz - deep - 0.008)], [0.0014, 0.0014], shade, 0.6)
    elif wide_eyed:  # a little round "o"
        p.paint(p.disc(0.0, 1.087, 0.0140, 0.0170), line)
        p.paint(p.disc(0.0, 1.087, 0.0112, 0.0142), inside)
    elif hurt:  # a wobbly yelp, and a tear
        wave = 1.099 + 0.0042 * np.sin(p.x * 430)
        mouth = p.disc(0.0, 1.089, 0.028, 0.019) & (p.z < wave)
        p.paint(p.disc(0.0, 1.089, 0.0305, 0.0215) & (p.z < wave + 0.0026), line)
        p.paint(mouth, inside)
        p.paint(mouth & p.disc(0.0, 1.069, 0.018, 0.010), (0.91, 0.45, 0.43))
        p.paint(p.disc(0.083, 1.158, 0.0070, 0.0115), (0.30, 0.55, 0.80))
        p.paint(p.disc(0.083, 1.158, 0.0054, 0.0097), tear)
    elif low:  # turned down
        xs = np.linspace(-1, 1, 13)
        p.stroke([(a * 0.0185, 1.0930 - 0.0075 * a * a) for a in xs], [0.0012 + 0.0028 * (1 - a * a) for a in xs], line)
        p.stroke([(-0.006, 1.0790), (0.006, 1.0790)], [0.0014, 0.0014], shade, 0.55)
    else:
        xs = np.linspace(-1, 1, 13)
        p.stroke([(a * 0.0175, 1.0945 + 0.0034 * a * a) for a in xs], [0.0010 + 0.0024 * (1 - a * a) for a in xs], (0.55, 0.14, 0.15) if girl else line)
        p.stroke([(-0.006, 1.0845), (0.006, 1.0845)], [0.0014, 0.0014], shade, 0.55)
    for k in range(0 if girl else 2):  # the plaster, our own child's mark
        turn = 0.5
        u = (p.x + 0.057) * math.cos(turn) + (p.z - 1.114) * math.sin(turn)
        v = -(p.x + 0.057) * math.sin(turn) + (p.z - 1.114) * math.cos(turn)
        p.paint((np.abs(u) < 0.012) & (np.abs(v) < 0.0052), (0.93, 0.76, 0.55))
        p.paint((np.abs(u) < 0.0048) & (np.abs(v) < 0.0052), (0.85, 0.64, 0.44))
    return p.result()
