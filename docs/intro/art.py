"""The opening film's own artwork, as SVG: its children, their sandals and the
kampung. Everything is drawn from shapes here, so the same pieces can be
moved about when the film is animated."""

import math

INK = "#2a1a12"
CREAM = "#fff3d6"
RED = "#d8432f"
BLUE = "#2f66b5"
NAVY = "#2b3a66"
YELLOW = "#ffd23f"
WHITE = "#fbf8f1"
HAIR = "#1d1517"
SHINE = "#564348"
SKINS = {"a": ("#c98b5f", "#a96f48"), "b": ("#b4764d", "#955d3b"),
         "c": ("#d79e72", "#b87f55"), "d": ("#a4683f", "#854f2d")}


def P(points):
    return " ".join(f"{x:.1f},{y:.1f}" for x, y in points)


def path(d, fill="none", stroke=INK, width=8, extra=""):
    return (f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{width:.1f}" '
            f'stroke-linejoin="round" stroke-linecap="round" {extra}/>')


def ellipse(cx, cy, rx, ry, fill, stroke="none", width=0, extra=""):
    return (f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}" '
            f'stroke="{stroke}" stroke-width="{width:.1f}" {extra}/>')


def limb(points, width, colour, ink):
    """A rounded tube through the points, outlined."""
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in points)
    return path(d, "none", INK, width + ink * 2) + path(d, "none", colour, width)


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


# ---------------------------------------------------------------- the head

FACE = ("M 0 -100 C 58 -100 96 -68 97 -12 C 100 22 92 52 70 70 C 50 88 24 99 0 99 "
        "C -24 99 -50 88 -70 70 C -92 52 -100 22 -97 -12 C -96 -68 -58 -100 0 -100 Z")


def hair_back(style, ink):
    f = HAIR
    if style == "cepol":
        return (ellipse(4, -128, 46, 42, f, INK, ink)
                + path("M -24 -146 C -6 -164 26 -160 38 -142", stroke=SHINE, width=9)
                + path("M -22 -96 C -4 -108 20 -108 34 -96", stroke=RED, width=14))
    if style == "lurus":
        return path("M -96 -40 C -116 30 -104 96 -110 142 C -86 156 -62 150 -50 134 L 50 134 "
                    "C 62 150 86 156 110 142 C 104 96 116 30 96 -40 Z", f, width=ink)
    if style == "kepang":
        out = ""
        for side in (-1, 1):
            for i in range(5):
                out += ellipse(side * (84 + i * 7), 52 + i * 31, 27 - i * 1.6, 23, f, INK, ink,
                               f'transform="rotate({side * -18} {side * (84 + i * 7)} {52 + i * 31})"')
            out += path(f"M {side * 108} 196 L {side * 128} 196", stroke=YELLOW, width=14)
        return out
    if style == "bob":
        return path("M -108 -30 C -126 30 -122 78 -98 96 C -70 104 -50 90 -40 80 L 40 80 "
                    "C 50 90 70 104 98 96 C 122 78 126 30 108 -30 Z", f, width=ink)
    if style == "mullet":
        return path("M -92 0 C -112 50 -108 92 -122 122 C -96 120 -82 116 -72 104 C -66 122 -50 126 -36 118 "
                    "L 36 118 C 50 126 66 122 72 104 C 82 116 96 120 122 122 C 108 92 112 50 92 0 Z", f, width=ink)
    return ""


def hair_front(style, ink):
    f = HAIR
    if style == "pendek":
        return (path("M -101 6 C -112 -64 -88 -106 -46 -116 C -42 -128 -26 -130 -16 -122 C -4 -136 20 -134 28 -122 "
                     "C 46 -132 66 -122 70 -108 C 100 -98 116 -60 101 6 L 88 -6 C 90 -24 84 -34 76 -42 "
                     "L 68 -20 C 60 -34 54 -48 46 -54 L 30 -26 C 24 -40 16 -52 8 -56 L -18 -30 C -20 -42 -26 -52 -36 -58 "
                     "L -56 -34 C -60 -42 -66 -46 -74 -46 C -82 -34 -88 -18 -88 -4 Z", f, width=ink)
                + path("M -58 -88 C -30 -108 6 -112 34 -100", stroke=SHINE, width=11)
                + path("M 46 -96 C 62 -88 74 -76 80 -62", stroke=SHINE, width=9))
    if style == "cepol":
        return (path("M -100 22 C -116 -70 -62 -112 0 -112 C 62 -112 116 -70 100 22 L 90 44 C 84 14 86 -16 70 -40 "
                     "C 44 -28 12 -34 -6 -62 C -22 -36 -46 -26 -70 -30 C -84 -8 -82 20 -90 46 Z", f, width=ink)
                + path("M -62 -76 C -40 -96 -12 -102 12 -96", stroke=SHINE, width=10))
    if style == "jambul":
        return (path("M -99 6 C -110 -52 -92 -96 -58 -106 C -40 -150 30 -168 86 -138 C 70 -134 66 -126 68 -118 "
                     "C 96 -108 112 -62 100 4 L 86 -18 C 84 -38 74 -52 62 -58 C 30 -44 -10 -52 -30 -70 "
                     "C -46 -52 -74 -44 -82 -20 L -88 4 Z", f, width=ink)
                + path("M -36 -112 C -6 -136 34 -142 62 -132", stroke=SHINE, width=11)
                + path("M -52 -88 C -20 -104 20 -102 50 -92", stroke=SHINE, width=8))
    if style == "cepak":
        dots = "".join(ellipse(x, y, 3.5, 3.5, SHINE) for x, y in
                       [(-52, -78), (-24, -90), (6, -84), (36, -88), (60, -72), (-38, -68), (20, -68), (-68, -56), (72, -50)])
        return path("M -98 -6 C -102 -70 -62 -105 0 -105 C 62 -105 102 -70 98 -6 L 86 -20 C 80 -46 66 -56 48 -56 "
                    "L -48 -56 C -66 -56 -80 -46 -86 -20 Z", f, width=ink) + dots
    if style == "mullet":
        bumps = [(-76, -60, 26), (-52, -86, 29), (-16, -101, 32), (24, -99, 32), (58, -82, 29), (78, -56, 24)]
        out = "".join(ellipse(x, y, r, r, f, INK, ink * 1.7) for x, y, r in bumps)
        out += "".join(ellipse(x, y, r - 1, r - 1, f) for x, y, r in bumps)
        out += path("M -96 -10 C -100 -52 -76 -74 -46 -70 C -30 -46 -4 -40 8 -58 C 20 -36 48 -34 58 -54 "
                    "C 74 -50 94 -38 96 -10 L 82 -30 C 50 -60 -50 -66 -84 -34 Z", f, width=ink)
        out += path("M -58 -92 C -46 -108 -28 -110 -18 -100 M 10 -110 C 28 -122 46 -112 50 -98 M -34 -74 C -22 -86 -6 -84 0 -74",
                    stroke=SHINE, width=9)
        return out
    if style == "klimis":
        return (path("M -100 6 C -108 -66 -70 -116 6 -118 C 72 -120 116 -78 102 4 L 90 -6 C 90 -40 78 -62 52 -68 "
                     "C 20 -60 -28 -62 -54 -76 C -76 -62 -86 -40 -88 -4 Z", f, width=ink)
                + path("M -46 -92 C -10 -106 40 -108 82 -74 M -26 -80 C 8 -88 46 -86 74 -58 M -60 -100 C -30 -114 24 -118 66 -100",
                       stroke=SHINE, width=8))
    if style == "bob":
        return (path("M -104 40 C -122 -70 -66 -114 0 -114 C 66 -114 122 -70 104 40 L 86 52 C 92 10 88 -20 78 -38 "
                     "C 30 -28 -30 -28 -78 -38 C -88 -20 -92 10 -86 52 Z", f, width=ink)
                + path("M -64 -74 C -36 -98 14 -104 46 -90", stroke=SHINE, width=11))
    if style == "lurus":
        return (path("M -102 60 C -122 -66 -66 -112 0 -112 C 66 -112 122 -66 102 60 L 88 70 C 92 16 78 -30 6 -74 "
                     "C -54 -30 -92 -6 -86 70 Z", f, width=ink)
                + path("M -70 -62 C -52 -88 -28 -98 -6 -98 M 24 -96 C 52 -88 72 -70 80 -48", stroke=SHINE, width=10))
    if style == "kepang":
        return (path("M -100 30 C -116 -66 -64 -110 0 -110 C 64 -110 116 -66 100 30 L 90 34 C 86 -10 62 -52 4 -74 "
                     "C -52 -52 -86 -10 -90 34 Z", f, width=ink)
                + path("M -62 -70 C -44 -90 -22 -98 -8 -98 M 16 -98 C 40 -92 58 -80 70 -62", stroke=SHINE, width=10))
    return ""


def veil(ink, colour=WHITE):
    return (path("M 0 -120 C 78 -120 118 -66 112 14 C 108 62 98 96 116 136 C 76 160 34 166 0 166 "
                 "C -34 166 -76 160 -116 136 C -98 96 -108 62 -112 14 C -118 -66 -78 -120 0 -120 Z", colour, width=ink)
            + path("M -70 118 C -36 138 36 138 70 118", stroke="#d9d2c4", width=10))


def eyes_and_mouth(mood, dx, ink, skin, shade, shut=0.0, look=(0, 0), wag=0.0):
    """shut closes the eyes (0 to 1), look shifts them, wag swings the tongue."""
    out = ""
    lx, rx, y = -36 + dx + look[0], 36 + dx + look[0], 10 + look[1]

    def brow(x, inner, outer, side, lift=0):
        return path(f"M {x + side * 24} {-28 + outer + lift} Q {x} {-36 + (inner + outer) / 2 + lift} "
                    f"{x - side * 20} {-28 + inner + lift}", stroke=HAIR, width=11)

    def closed(x):
        return path(f"M {x - 16} {y + 3} Q {x} {y + 11} {x + 16} {y + 3}", stroke=INK, width=9)

    def eye(x, ry=20, rx_=15):
        if shut > 0.75:
            return closed(x)
        ry *= 1 - shut * 0.8
        return (ellipse(x, y, rx_, ry, HAIR) + ellipse(x - 4, y - ry * 0.38, 5.5, 6.5, WHITE)
                + ellipse(x + 5, y + ry * 0.42, 2.5, 2.5, WHITE))

    def wide(x):
        if shut > 0.75:
            return closed(x)
        return (ellipse(x, y, 21, 25 * (1 - shut * 0.7), WHITE, INK, 6)
                + ellipse(x + look[0] * 0.9, y + 2 + look[1] * 0.9, 7, 8 * (1 - shut * 0.5), HAIR))

    def m(d, fill="none", w=8):
        return path(d, fill, INK, w)

    mx = dx * 1.2
    if mood == "senang":
        out += brow(lx, -4, -2, -1) + brow(rx, -4, -2, 1)
        out += m(f"M {lx - 17} {y + 4} Q {lx} {y - 20} {lx + 17} {y + 4}", w=10)
        out += m(f"M {rx - 17} {y + 4} Q {rx} {y - 20} {rx + 17} {y + 4}", w=10)
        out += m(f"M {mx - 30} 48 Q {mx} 56 {mx + 30} 48 Q {mx + 22} 86 {mx} 86 Q {mx - 22} 86 {mx - 30} 48 Z", "#7a2b25")
        out += ellipse(mx, 76, 14, 8, "#e06a5a")
    elif mood == "kaget":
        out += brow(lx, -10, -8, -1, -6) + brow(rx, -10, -8, 1, -6)
        out += wide(lx) + wide(rx)
        out += ellipse(mx, 68, 14, 19, "#7a2b25", INK, 7)
    elif mood == "panik":
        out += brow(lx, -14, 6, -1, -4) + brow(rx, -14, 6, 1, -4)
        out += wide(lx) + wide(rx)
        out += m(f"M {mx - 28} 62 Q {mx} 46 {mx + 28} 62 Q {mx + 24} 86 {mx} 84 Q {mx - 24} 86 {mx - 28} 62 Z", "#7a2b25")
        out += path("M 84 -40 C 96 -18 100 -8 90 -2 C 78 -4 76 -18 84 -40 Z", "#bfe8ff", width=5)
    elif mood in ("semangat", "teriak"):
        out += brow(lx, 8, -8, -1) + brow(rx, 8, -8, 1)
        out += eye(lx) + eye(rx)
        if mood == "teriak":
            out += m(f"M {mx - 30} 46 Q {mx} 40 {mx + 30} 46 Q {mx + 26} 94 {mx} 94 Q {mx - 26} 94 {mx - 30} 46 Z", "#7a2b25")
            out += path(f"M {mx - 22} 52 L {mx + 22} 52", stroke=WHITE, width=9)
            out += ellipse(mx, 82, 13, 8, "#e06a5a")
        else:
            out += m(f"M {mx - 27} 52 Q {mx} 58 {mx + 27} 52 Q {mx + 18} 76 {mx} 76 Q {mx - 18} 76 {mx - 27} 52 Z", WHITE)
    elif mood in ("fokus", "yakin"):
        out += brow(lx, 12, -8, -1, 2) + brow(rx, 12, -8, 1, 2)
        out += eye(lx, 16) + eye(rx, 16)
        out += m(f"M {lx - 20} {y - 14} L {lx + 19} {y - 8}", w=9) + m(f"M {rx - 19} {y - 8} L {rx + 20} {y - 14}", w=9)
        if mood == "yakin":
            out += m(f"M {mx - 20} 60 Q {mx + 2} 72 {mx + 26} 52")
        else:
            out += m(f"M {mx - 17} 62 Q {mx} 58 {mx + 17} 62")
    elif mood == "licik":
        out += brow(lx, 14, -4, -1, 4) + brow(rx, 2, -12, 1, -6)
        for x, side in ((lx, -1), (rx, 1)):
            out += path(f"M {x - 18} {y} Q {x} {y + 30} {x + 18} {y} Z", WHITE, width=5)
            out += ellipse(x + 5, y + 8, 9, 9, HAIR) + ellipse(x + 2, y + 5, 3, 3, WHITE)
            out += m(f"M {x - 22} {y + (side * 3)} L {x + 22} {y - (side * 3)}", w=10)
        out += m(f"M {mx - 30} 56 Q {mx + 4} 66 {mx + 38} 40 Q {mx + 30} 76 {mx + 2} 78 Q {mx - 20} 76 {mx - 30} 56 Z", WHITE)
        out += path(f"M {mx - 16} 67 Q {mx + 8} 68 {mx + 30} 55", stroke=INK, width=4)
    elif mood == "aduh":
        out += brow(lx, -12, 6, -1) + brow(rx, -12, 6, 1)
        out += m(f"M {lx - 15} {y - 12} L {lx + 13} {y + 2} L {lx - 15} {y + 16}", w=10)
        out += m(f"M {rx + 15} {y - 12} L {rx - 13} {y + 2} L {rx + 15} {y + 16}", w=10)
        out += m(f"M {mx - 28} 70 Q {mx - 14} 48 {mx} 62 Q {mx + 14} 48 {mx + 28} 70 Q {mx + 6} 92 {mx - 28} 70 Z", "#7a2b25")
    elif mood == "pusing":
        for x in (lx, rx):
            out += ellipse(x, y, 20, 22, WHITE, INK, 6)
            out += m(f"M {x} {y} C {x + 8} {y - 4} {x + 6} {y + 10} {x - 4} {y + 8} C {x - 16} {y + 4} {x - 10} {y - 16} {x + 4} {y - 14} "
                     f"C {x + 18} {y - 10} {x + 18} {y + 14} {x} {y + 18}", w=5)
        out += m(f"M {mx - 24} 66 Q {mx - 12} 52 {mx} 66 T {mx + 24} 66")
    elif mood == "melet":
        out += brow(lx, -2, -4, -1, -2) + brow(rx, 6, -2, 1, 4)
        out += eye(lx)
        out += m(f"M {rx - 17} {y - 2} Q {rx} {y + 12} {rx + 17} {y - 2}", w=10)
        out += m(f"M {mx - 27} 52 Q {mx} 60 {mx + 27} 52 Q {mx + 20} 70 {mx} 70 Q {mx - 20} 70 {mx - 27} 52 Z", "#7a2b25")
        out += m(f"M {mx - 4} 64 C {mx - 8 + wag} 100 {mx + 30 + wag} 100 {mx + 24} 62 Z", "#e8716a", w=6)
        out += path(f"M {mx + 10} 68 L {mx + 11 + wag * 0.7} 86", stroke=INK, width=3)
    elif mood == "sedih":
        out += brow(lx, -10, 6, -1) + brow(rx, -10, 6, 1)
        out += eye(lx, 16) + eye(rx, 16)
        out += m(f"M {mx - 18} 70 Q {mx} 54 {mx + 18} 70")
    else:
        out += brow(lx, 0, 0, -1) + brow(rx, 0, 0, 1)
        out += eye(lx) + eye(rx)
        out += m(f"M {mx - 18} 56 Q {mx} 70 {mx + 18} 56")
    out += path(f"M {dx * 1.5 - 3} 28 Q {dx * 1.5 + 9} 37 {dx * 1.5 - 4} 41", stroke=shade, width=7)
    if mood in ("senang", "teriak", "semangat", "yakin", "melet"):
        out += ellipse(-62 + dx, 40, 15, 8, "#e5674f", extra='opacity="0.45"')
        out += ellipse(62 + dx, 40, 15, 8, "#e5674f", extra='opacity="0.45"')
    return out


def head(style, mood, skin="a", turn=0.0, ink=6, shut=0.0, look=(0, 0), wag=0.0, sway=0.0):
    """A head about (0, 0), 200 wide. turn is -1 to 1: which way the face looks.
    sway swings a bun, plaits or long hair, in degrees."""
    s, shade = SKINS[skin]
    dx = turn * 20
    if style == "jilbab":
        out = veil(ink)
        out += path("M 0 -84 C 52 -84 82 -52 82 -4 C 86 48 50 92 0 92 C -50 92 -86 48 -82 -4 C -82 -52 -52 -84 0 -84 Z",
                    s, width=ink)
        out += path("M -80 -30 C -40 -62 40 -62 80 -30 C 70 -76 36 -90 0 -90 C -36 -90 -70 -76 -80 -30 Z", "#efe9dc", width=ink)
        return out + eyes_and_mouth(mood, dx * 0.7, ink, s, shade, shut, look, wag)
    out = hair_back(style, ink)
    if sway:
        out = f'<g transform="rotate({sway:.1f} 0 {-70 if style == "cepol" else -20})">{out}</g>'
    for side in (-1, 1):
        x = side * 97 - dx * 0.45
        out += ellipse(x, 14, 20, 26, s, INK, ink) + path(f"M {x - side * 3} 4 Q {x + side * 10} 14 {x - side * 2} 26", stroke=shade, width=6)
    out += path(FACE, s, width=ink)
    out += eyes_and_mouth(mood, dx, ink, s, shade, shut, look, wag)
    out += f'<g transform="translate({dx * 0.25:.1f},0)">{hair_front(style, ink)}</g>'
    return out


# ---------------------------------------------------------------- the body

# Joints for each pose, facing the viewer and a little to the right, with the
# ground at y = 0: elbows and hands (left, right), knees and feet, hip and neck.
POSES = {
    "stand": dict(hip=(0, -232), neck=(0, -398), el=[(-78, -294), (78, -294)], ha=[(-86, -212), (86, -212)],
                  kn=[(-34, -126), (34, -126)], ft=[(-40, -18), (40, -18)]),
    "hips": dict(hip=(0, -232), neck=(-4, -400), el=[(-118, -318), (112, -318)], ha=[(-56, -250), (50, -250)],
                 kn=[(-52, -126), (50, -126)], ft=[(-74, -18), (70, -18)]),
    "crossed": dict(hip=(0, -232), neck=(0, -400), el=[(-86, -296), (86, -296)], ha=[(34, -318), (-34, -306)],
                    kn=[(-50, -126), (50, -126)], ft=[(-68, -18), (68, -18)]),
    "toss": dict(hip=(0, -232), neck=(-6, -400), el=[(-92, -296), (96, -314)], ha=[(-48, -234), (138, -356)],
                 kn=[(-46, -126), (48, -126)], ft=[(-60, -18), (66, -18)]),
    # squatting, knees out, the way a kampung child waits
    "jongkok": dict(hip=(-4, -96), neck=(8, -252), el=[(-104, -160), (104, -164)], ha=[(-34, -96), (132, -100)],
                    kn=[(-86, -122), (86, -126)], ft=[(-54, -16), (58, -16)]),
    "place": dict(hip=(-22, -100), neck=(30, -250), el=[(-20, -150), (150, -252)], ha=[(40, -88), (232, -356)],
                  kn=[(-92, -112), (66, -132)], ft=[(-70, -16), (40, -16)]),
    "run": dict(hip=(0, -238), neck=(62, -386), el=[(-44, -330), (118, -296)], ha=[(-104, -276), (162, -360)],
                kn=[(-66, -156), (84, -176)], ft=[(-156, -122), (76, -54)]),
    "panic": dict(hip=(0, -234), neck=(44, -390), el=[(-92, -418), (146, -426)], ha=[(-168, -476), (124, -532)],
                  kn=[(-76, -150), (92, -190)], ft=[(-160, -98), (90, -70)]),
    # leaning right back, under a sandal
    "kayang": dict(hip=(10, -196), neck=(-126, -286), el=[(-200, -206), (-16, -296)], ha=[(-244, -116), (96, -300)],
                   kn=[(70, -136), (152, -142)], ft=[(6, -18), (132, -18)]),
    # sucking the tummy in, on tiptoe, arms flung up
    "kempes": dict(hip=(-70, -226), neck=(26, -374), el=[(-132, -404), (156, -392)], ha=[(-176, -508), (196, -494)],
                   kn=[(-24, -126), (12, -128)], ft=[(-6, -22), (32, -22)]),
    # jumping with the knees to the chest
    "tuck": dict(hip=(-6, -214), neck=(4, -378), el=[(-124, -346), (130, -352)], ha=[(-176, -434), (184, -446)],
                 kn=[(-94, -224), (86, -240)], ft=[(-62, -118), (48, -126)]),
    # a flying leap, legs apart, a sandal raised behind the head
    "leap": dict(hip=(-6, -228), neck=(40, -384), el=[(-86, -434), (132, -330)], ha=[(-70, -540), (232, -368)],
                 kn=[(-108, -168), (108, -232)], ft=[(-210, -132), (132, -128)]),
    # a flying lunge with the forearms crossed to take a hit
    "guard": dict(hip=(-6, -228), neck=(40, -384), el=[(-34, -290), (156, -300)], ha=[(112, -390), (30, -396)],
                  kn=[(-108, -168), (108, -232)], ft=[(-210, -132), (132, -128)]),
    "hooray": dict(hip=(0, -232), neck=(0, -398), el=[(-108, -448), (108, -448)], ha=[(-150, -548), (150, -548)],
                   kn=[(-62, -136), (66, -148)], ft=[(-110, -80), (70, -52)]),
    "windup": dict(hip=(0, -226), neck=(-48, -382), el=[(64, -338), (-154, -396)], ha=[(158, -350), (-186, -494)],
                   kn=[(-22, -122), (96, -218)], ft=[(-30, -18), (168, -148)]),
    "pass": dict(hip=(0, -228), neck=(22, -390), el=[(74, -318), (112, -346)], ha=[(154, -332), (184, -366)],
                 kn=[(-52, -124), (52, -128)], ft=[(-92, -20), (70, -18)]),
    "throw": dict(hip=(0, -226), neck=(34, -386), el=[(-64, -366), (132, -376)], ha=[(-128, -408), (212, -352)],
                  kn=[(-72, -124), (66, -132)], ft=[(-146, -40), (86, -18)]),
    # sliding in on the knees
    "slide": dict(hip=(-34, -96), neck=(-84, -256), el=[(-188, -212), (40, -186)], ha=[(-244, -116), (146, -200)],
                  kn=[(66, -52), (-30, -22)], ft=[(178, -30), (-140, -34)]),
    "hit": dict(hip=(-20, -196), neck=(-104, -340), el=[(-188, -368), (-24, -398)], ha=[(-214, -450), (34, -458)],
                kn=[(62, -168), (80, -108)], ft=[(146, -124), (100, -14)]),
    "held": dict(hip=(20, -226), neck=(72, -376), el=[(10, -300), (150, -314)], ha=[(-44, -250), (216, -336)],
                 kn=[(-18, -128), (88, -138)], ft=[(-74, -24), (92, -18)]),
    "grab": dict(hip=(-44, -214), neck=(22, -362), el=[(92, -296), (112, -324)], ha=[(162, -286), (176, -318)],
                 kn=[(-86, -110), (24, -114)], ft=[(-156, -22), (-4, -16)]),
    "ready": dict(hip=(0, -188), neck=(14, -348), el=[(-104, -282), (110, -274)], ha=[(-110, -196), (146, -204)],
                  kn=[(-74, -110), (78, -110)], ft=[(-86, -18), (96, -18)]),
    "sit": dict(hip=(-20, -52), neck=(-8, -214), el=[(-78, -130), (76, -122)], ha=[(2, -96), (84, -46)],
                kn=[(62, -130), (112, -120)], ft=[(140, -18), (196, -16)]),
}


OPEN_FEET = ("stand", "hips", "crossed", "toss", "jongkok", "tuck", "hooray", "ready", "kayang")


def lifted(name):
    """A pose's joints as drawn: longer in the leg, and which way the left foot points."""
    p = POSES[name]
    high = min(1.0, -p["hip"][1] / 232)
    lift = lambda q: (q[0], q[1] - 26 * high * min(1.0, max(0.0, -q[1] / 232)))
    p = {k: (lift(v) if isinstance(v, tuple) else [lift(q) for q in v]) for k, v in p.items()}
    return dict(p, way=-1 if name in OPEN_FEET else 1, guard=name == "guard")


class Kid:
    """top is the shirt's colour, cut "tee", "singlet" or "dress"; feet are bare."""

    def __init__(self, hair, skin="a", top=RED, bottom="#4a5575", cut="tee", trim=None, sarong=False,
                 plaster=False, smudge=False, long=False):
        self.hair, self.skin, self.top, self.bottom, self.cut = hair, skin, top, bottom, cut
        self.trim, self.sarong, self.plaster, self.smudge = trim, sarong, plaster, smudge
        self.long = long

    def draw(self, x, y, scale, pose="stand", mood="biasa", turn=0.35, flip=False, tilt=0.0, lean=0.0,
             shadow=True, silhouette=None, hold=None, hold_at=1, ink=None, air=0.0,
             shut=0.0, look=(0, 0), wag=0.0, sway=0.0, squash=1.0, shod=None):
        """Feet at (x, y), lifted `air` pixels off it in a jump. scale 1 is about
        590 tall. hold is a strap colour for a sandal in hand number hold_at.
        pose is a name, or joints from lifted() that the animation has moved.
        shod maps a foot to the strap of the sandal it still wears."""
        ink = ink if ink is not None else max(4.0, (2.6 + 2.0 * scale) / scale)
        p = lifted(pose) if isinstance(pose, str) else pose
        s, shade = SKINS[self.skin]
        hip, neck = p["hip"], p["neck"]
        up = (neck[0] - hip[0], neck[1] - hip[1])
        length = math.hypot(*up)
        up = (up[0] / length, up[1] / length)
        side = (-up[1], up[0])

        def at(base, along, across):
            return (base[0] + up[0] * along + side[0] * across, base[1] + up[1] * along + side[1] * across)

        shoulders = [at(neck, -36, -56), at(neck, -36, 56)]
        hips = [at(hip, -4, -26), at(hip, -4, 26)]

        def arm(i):
            sh, el, ha = shoulders[i], p["el"][i], p["ha"][i]
            out = limb([sh, el, ha], 33, s, ink)
            if self.cut != "singlet":
                out += limb([sh, el, mix(el, ha, 0.76)] if self.long else [sh, mix(sh, el, 0.46)], 47, self.top, ink)
            out += ellipse(ha[0], ha[1], 24, 23, s, INK, ink)
            ang = math.atan2(ha[1] - el[1], ha[0] - el[0])
            out += path(f"M {ha[0] - math.sin(ang) * 12:.1f} {ha[1] + math.cos(ang) * 12:.1f} "
                        f"q {math.cos(ang) * 16:.1f} {math.sin(ang) * 16:.1f} {math.cos(ang) * 4:.1f} {math.sin(ang) * 22:.1f}",
                        stroke=shade, width=6)
            if hold and i == hold_at:
                out += sandal(ha[0] + math.cos(ang) * 22, ha[1] + math.sin(ang) * 22, 0.95, math.degrees(ang) + 90, hold)
                out += ellipse(ha[0], ha[1], 19, 18, s, INK, ink)
            return out

        def leg(i):
            h, kn, ft = hips[i], p["kn"][i], p["ft"][i]
            out = limb([h, kn, ft], 40, s, ink)
            way = 1 if i == 1 else p["way"]
            angle = math.degrees(math.atan2(ft[1] - kn[1], ft[0] - kn[0])) - 90
            angle = max(-60, min(60, angle))
            foot = (f'<g transform="translate({ft[0]:.1f},{ft[1]:.1f}) rotate({angle:.1f}) scale({way},1)">'
                    + path("M -20 -12 C -26 16 -12 20 12 20 C 40 22 56 12 50 0 C 44 -10 26 -8 16 -14 C 4 -24 -18 -24 -20 -12 Z",
                           s, width=ink)
                    + path("M 30 18 q -4 -8 2 -13 M 40 14 q -4 -7 1 -11", stroke=shade, width=5) + "</g>")
            if shod and i in shod:
                sole = "M -20 24 L 50 27"
                strap = path("M 4 20 Q 14 -18 40 14", stroke=shod[i], width=10)
                foot = foot[:-4] + path(sole, stroke=INK, width=20) + path(sole, stroke=CREAM, width=10) + strap + "</g>"
            out += foot
            if self.plaster and i == 1:
                out += (f'<g transform="translate({kn[0]:.1f},{kn[1]:.1f}) rotate(-35)">'
                        f'<rect x="-20" y="-9" width="40" height="18" rx="8" fill="#f0c99a" stroke="{INK}" stroke-width="4"/>'
                        f'<rect x="-7" y="-9" width="14" height="18" fill="#e2b27c"/></g>')
            return out

        def shorts():
            out = ""
            if self.cut == "dress":
                a, b = mix(hips[0], p["kn"][0], 0.8), mix(hips[1], p["kn"][1], 0.8)
                if a[0] > b[0]:
                    a, b = b, a
                left, right = (hips[0], hips[1]) if hips[0][0] <= hips[1][0] else (hips[1], hips[0])
                mid = mix(a, b, 0.5)
                out += path(f"M {P([(left[0] - 30, left[1] - 14)])} L {P([(right[0] + 30, right[1] - 14)])} "
                            f"L {P([(b[0] + 48, b[1])])} Q {P([(mid[0], max(a[1], b[1]) + 26)])} {P([(a[0] - 48, a[1])])} Z",
                            self.top, width=ink)
                for t in (-30, 10, 42):
                    out += ellipse(mid[0] + t, mid[1] - 8 - abs(t) * 0.3, 8, 8, CREAM)
            else:
                for i in (0, 1):
                    out += limb([hips[i], mix(hips[i], p["kn"][i], 0.58)], 60, self.bottom, ink)
                out += path(f"M {P([at(hip, 30, -52)])} L {P([at(hip, 30, 52)])} L {P([at(hip, -14, 54)])} "
                            f"L {P([at(hip, -34, 0)])} L {P([at(hip, -14, -54)])} Z", self.bottom, stroke="none", width=0)
            return out

        def torso():
            d = (f"M {P([at(neck, 4, -26)])} Q {P([at(neck, -4, -72)])} {P([at(neck, -46, -66)])} "
                 f"L {P([at(hip, 22, -50)])} Q {P([at(hip, 8, 0)])} {P([at(hip, 22, 50)])} "
                 f"L {P([at(neck, -46, 66)])} Q {P([at(neck, -4, 72)])} {P([at(neck, 4, 26)])} Z")
            if self.cut == "singlet":
                out = path(d, s, width=ink)
                out += path(f"M {P([at(neck, 2, -38)])} L {P([at(neck, 2, -22)])} Q {P([at(neck, -70, 0)])} {P([at(neck, 2, 22)])} "
                            f"L {P([at(neck, 2, 38)])} Q {P([at(neck, -50, 40)])} {P([at(neck, -58, 62)])} "
                            f"L {P([at(hip, 22, 50)])} Q {P([at(hip, 8, 0)])} {P([at(hip, 22, -50)])} "
                            f"L {P([at(neck, -58, -62)])} Q {P([at(neck, -50, -40)])} {P([at(neck, 2, -38)])} Z",
                            self.top, width=ink)
            else:
                out = path(d, self.top, width=ink)
                out += path(f"M {P([at(neck, 2, -26)])} Q {P([at(neck, -34, 0)])} {P([at(neck, 2, 26)])}", s, stroke=INK, width=ink)
            if self.trim:
                out += path(f"M {P([at(neck, -70, -57)])} L {P([at(neck, -70, 57)])}", stroke=self.trim, width=17)
            if self.sarong:
                band = (f"M {P([at(neck, -8, 62)])} L {P([at(neck, -46, 72)])} L {P([at(hip, 2, -34)])} "
                        f"L {P([at(hip, 40, -62)])} Z")
                out += path(band, "#3f7d55", width=ink)
                out += path(f"M {P([at(neck, -26, 66)])} L {P([at(hip, 22, -48)])}", stroke="#e8c96a", width=7)
                out += path(f"M {P([at(neck, -52, 34)])} l 22 18 M {P([at(neck, -86, -2)])} l 22 18", stroke="#e8c96a", width=6)
            return out

        front_behind = pose == "stand"  # arms hanging: the shirt covers their tops
        body = "" if p["guard"] else arm(0)  # a guard has both arms in front
        if front_behind:
            body += arm(1)
        body += leg(0) + leg(1) + shorts()
        body += limb([at(neck, -8, 0), at(neck, 26, 0)], 44, s, ink)
        body += torso()
        head_at = at(neck, 92, 0)
        lean_up = math.degrees(math.atan2(up[0], -up[1]))
        smudge = ellipse(-52 + turn * 20, 48, 13, 6, "#7a4a30", extra='opacity="0.5" transform="rotate(-18 -52 48)"') if self.smudge else ""
        body += (f'<g transform="translate({head_at[0]:.1f},{head_at[1]:.1f}) rotate({lean_up * 0.45 + tilt:.1f}) scale(0.94)">'
                 f'{head(self.hair, mood, self.skin, turn, ink, shut, look, wag, sway)}{smudge}</g>')
        if p["guard"]:
            body += arm(0)
        if not front_behind:
            body += arm(1)

        out = ""
        if shadow:
            thin = 1.0 / (1.0 + air / 160.0)
            out += ellipse(x, y + 2 * scale, 130 * scale * thin + 8, 24 * scale * thin + 2, INK,
                           extra=f'opacity="{0.28 * thin + 0.08:.2f}"')
        inner = (f'<g transform="translate({x:.1f},{y - air:.1f}) scale({(-scale if flip else scale) * (2 - squash):.3f},{scale * squash:.3f}) '
                 f'rotate({lean:.1f})">{body}</g>')
        if silhouette:
            inner = f'<g filter="url(#{silhouette})">{inner}</g>'
        return out + inner


# ---------------------------------------------------------------- sandals

def sandal(x, y, scale=1.0, angle=0.0, strap=RED, sole=CREAM, ink=6):
    """A sandal jepit seen from above, toe up, about 120 long."""
    d = ("M 0 -62 C 26 -62 33 -40 31 -16 C 29 4 22 12 24 30 C 27 52 16 64 0 64 "
         "C -16 64 -27 52 -24 30 C -22 12 -29 4 -31 -16 C -33 -40 -26 -62 0 -62 Z")
    return (f'<g transform="translate({x:.1f},{y:.1f}) rotate({angle:.1f}) scale({scale:.3f})">'
            + f'<g transform="translate(6,8)">{path(d, "#c9b58f", width=ink)}</g>'
            + path(d, sole, width=ink)
            + path("M 0 -34 L -25 6 M 0 -34 L 25 6", stroke=INK, width=17)
            + path("M 0 -34 L -25 6 M 0 -34 L 25 6", stroke=strap, width=10)
            + ellipse(0, -35, 6, 6, strap, INK, 4) + "</g>")


def stack(x, y, scale=1.0, straps=(BLUE, RED, "#3d9a52")):
    """The three sandals leaning together, standing on (x, y)."""
    out = ellipse(x, y + 4 * scale, 82 * scale, 17 * scale, INK, extra='opacity="0.25"')
    if len(straps) > 0:
        out += sandal(x - 34 * scale, y - 58 * scale, scale, 25, straps[0])
    if len(straps) > 2:
        out += sandal(x + 34 * scale, y - 58 * scale, scale, -25, straps[2])
    if len(straps) > 1:
        out += sandal(x + 1 * scale, y - 60 * scale, scale, 0, straps[1])
    return out


# ---------------------------------------------------------------- effects

def burst(x, y, r, fill=YELLOW, spikes=14, ink=6, inner=0.55):
    points = []
    for i in range(spikes * 2):
        a = math.pi * i / spikes
        k = (1.0 if i % 2 == 0 else inner) * (1.0 + 0.18 * math.sin(i * 7.3))
        points.append((x + math.cos(a) * r * k, y + math.sin(a) * r * k))
    return f'<polygon points="{P(points)}" fill="{fill}" stroke="{INK}" stroke-width="{ink}" stroke-linejoin="round"/>'


def shout(x, y, text, size, fill=CREAM, turn=-8.0, outline=INK):
    style = f'font-family="Arial Rounded MT Bold, Arial Black, sans-serif" font-size="{size}" text-anchor="middle"'
    return (f'<g transform="translate({x},{y}) rotate({turn})">'
            f'<text {style} fill="none" stroke="{outline}" stroke-width="{size * 0.22:.0f}" stroke-linejoin="round">{text}</text>'
            f'<text {style} fill="{fill}">{text}</text></g>')


def speed_lines(cx, cy, colour="#ffffff", count=64, inner=260, outer=900, width=16, opacity=0.8, seed=3):
    out = ""
    for i in range(count):
        a = 2 * math.pi * (i + 0.5 * math.sin(i * seed)) / count
        r0 = inner * (1.0 + 0.3 * math.sin(i * 2.7 + seed))
        w = width * (0.35 + 0.65 * abs(math.sin(i * 1.9)))
        tip = (cx + math.cos(a) * r0, cy + math.sin(a) * r0)
        far = (cx + math.cos(a) * outer, cy + math.sin(a) * outer)
        nx, ny = -math.sin(a) * w, math.cos(a) * w
        out += f'<polygon points="{P([tip, (far[0] + nx, far[1] + ny), (far[0] - nx, far[1] - ny)])}" fill="{colour}" opacity="{opacity}"/>'
    return out


def streaks(x0, y0, x1, y1, n=7, spread=70, colour="#ffffff", width=8, opacity=0.85):
    """Lines of motion from (x0, y0) towards (x1, y1)."""
    a = math.atan2(y1 - y0, x1 - x0)
    out = ""
    for i in range(n):
        off = (i - (n - 1) / 2) * spread / n * 2
        cut = 0.35 * abs(math.sin(i * 2.3))
        sx, sy = x0 - math.sin(a) * off, y0 + math.cos(a) * off
        ex, ey = x1 - math.sin(a) * off, y1 + math.cos(a) * off
        out += path(f"M {sx + (ex - sx) * cut:.0f} {sy + (ey - sy) * cut:.0f} L {ex:.0f} {ey:.0f}",
                    stroke=colour, width=width * (0.5 + 0.5 * abs(math.cos(i))), extra=f'opacity="{opacity}"')
    return out


def dust(x, y, scale=1.0, colour="#ecd3ad"):
    out = ""
    for dx, dy, r in [(-46, 0, 26), (-14, -14, 34), (26, -6, 30), (56, 4, 18), (-74, 8, 15)]:
        out += ellipse(x + dx * scale, y + dy * scale, r * scale, r * scale * 0.8, colour, INK, 4)
    for dx, dy, r in [(-44, 2, 22), (-14, -10, 30), (24, -4, 26)]:
        out += ellipse(x + dx * scale, y + dy * scale, r * scale, r * scale * 0.8, colour)
    return out


# ---------------------------------------------------------------- the kampung

MOODS_OF_DAY = {
    "noon": dict(sky=("#8fd0ee", "#ffe4ac"), ground=("#cf9460", "#a5653a"), leaf="#4f8a3c", leaf2="#6da84a",
                 shade=None),
    "cold": dict(sky=("#59678c", "#d89a76"), ground=("#9a6b5c", "#6e4a44"), leaf="#3f6148", leaf2="#507456",
                 shade="#2c2147"),
    "dusk": dict(sky=("#ee7433", "#ffd978"), ground=("#c97f48", "#8a4a2f"), leaf="#56692f", leaf2="#77833a",
                 shade="#8a3218"),
}


def banana(x, base, scale, look):
    c = MOODS_OF_DAY[look]
    out = path(f"M {x} {base} L {x} {base - 120 * scale}", stroke=INK, width=26 * scale + 8)
    out += path(f"M {x} {base} L {x} {base - 120 * scale}", stroke="#8fa04a", width=26 * scale)
    for i, (dx, dy, cx, cy) in enumerate([(-120, -150, -60, -215), (116, -160, 58, -225), (-84, -226, -20, -240),
                                          (76, -240, 18, -250), (-6, -268, -34, -200)]):
        tip = (x + dx * scale, base + dy * scale)
        root = (x, base - 118 * scale)
        d = (f"M {P([root])} Q {x + cx * scale:.0f} {base + cy * scale:.0f} {P([tip])} "
             f"Q {x + (cx + 24) * scale:.0f} {base + (cy + 54) * scale:.0f} {P([root])} Z")
        out += path(d, c["leaf"] if i % 2 else c["leaf2"], width=4)
        out += path(f"M {P([root])} Q {x + (cx + 8) * scale:.0f} {base + (cy + 22) * scale:.0f} {P([tip])}", stroke=INK, width=2)
    return out


def palm(x, base, scale, look):
    c = MOODS_OF_DAY[look]
    top = (x + 30 * scale, base - 300 * scale)
    trunk = f"M {x} {base} Q {x - 10 * scale} {base - 170 * scale} {P([top])}"
    out = path(trunk, stroke=INK, width=20 * scale + 8) + path(trunk, stroke="#9a7148", width=20 * scale)
    for dx, dy in [(-120, 30), (-96, -52), (-10, -82), (92, -46), (126, 34)]:
        tip = (top[0] + dx * scale, top[1] + dy * scale)
        out += path(f"M {P([top])} Q {top[0] + dx * 0.4 * scale:.0f} {top[1] + (dy - 58) * scale:.0f} {P([tip])} "
                    f"Q {top[0] + dx * 0.55 * scale:.0f} {top[1] + (dy - 8) * scale:.0f} {P([top])} Z", c["leaf"], width=4)
    for dx in (-14, 12):
        out += ellipse(top[0] + dx * scale, top[1] + 16 * scale, 15 * scale, 17 * scale, "#7c6a2c", INK, 3)
    return out


def house(x, base, w, wall, look):
    h = w * 0.52
    out = f'<rect x="{x}" y="{base - h}" width="{w}" height="{h}" fill="{wall}" stroke="{INK}" stroke-width="4"/>'
    out += f'<rect x="{x}" y="{base - h * 0.2}" width="{w}" height="{h * 0.2}" fill="#8d6a52" stroke="{INK}" stroke-width="4"/>'
    top = base - h - w * 0.3
    out += path(f"M {x - w * 0.09} {base - h + 4} L {x + w * 0.2} {top} L {x + w * 0.8} {top} L {x + w * 1.09} {base - h + 4} Z",
                "#b9503a", width=5)
    for i in range(1, 11):
        out += path(f"M {x - w * 0.09 + w * 1.18 * i / 11:.0f} {base - h + 4} L {x + w * 0.2 + w * 0.6 * i / 11:.0f} {top}",
                    stroke=INK, width=2, extra='opacity="0.32"')
    out += f'<rect x="{x + w * 0.14}" y="{base - h * 0.74}" width="{w * 0.2}" height="{h * 0.74}" fill="#2f7a62" stroke="{INK}" stroke-width="4"/>'
    wx, wy, ww, wh = x + w * 0.52, base - h * 0.72, w * 0.3, h * 0.36
    out += f'<rect x="{wx}" y="{wy}" width="{ww}" height="{wh}" fill="#ffe9a8" stroke="{INK}" stroke-width="4"/>'
    out += path(f"M {wx + ww / 2} {wy} L {wx + ww / 2} {wy + wh} M {wx} {wy + wh / 2} L {wx + ww} {wy + wh / 2}", stroke=INK, width=3)
    for side in (-1, 1):
        sx = wx - w * 0.08 if side < 0 else wx + ww
        out += f'<rect x="{sx}" y="{wy}" width="{w * 0.08}" height="{wh}" fill="#3b8a70" stroke="{INK}" stroke-width="3"/>'
    return out


def warung(x, base, w, look):
    h = w * 0.62
    out = f'<rect x="{x}" y="{base - h}" width="{w}" height="{h}" fill="#8a5b36" stroke="{INK}" stroke-width="4"/>'
    out += f'<rect x="{x + w * 0.08}" y="{base - h * 0.78}" width="{w * 0.84}" height="{h * 0.42}" fill="#3a2517" stroke="{INK}" stroke-width="4"/>'
    for i in range(9):
        cx = x + w * (0.13 + i * 0.09)
        colour = ["#e4574a", "#ffd23f", "#4fa3d8", "#6cbf5a"][i % 4]
        out += f'<rect x="{cx}" y="{base - h * 0.76}" width="{w * 0.05}" height="{h * (0.16 + 0.05 * (i % 3))}" fill="{colour}" stroke="{INK}" stroke-width="2"/>'
    for i in range(4):
        cx = x + w * (0.2 + i * 0.2)
        out += f'<rect x="{cx - w * 0.05}" y="{base - h * 0.5}" width="{w * 0.1}" height="{h * 0.14}" rx="4" fill="#cfe8ec" stroke="{INK}" stroke-width="3"/>'
    for i in range(8):
        sx = x - w * 0.04 + w * 1.08 * i / 8
        out += path(f"M {sx} {base - h - 4} l {w * 0.135} 0 l 0 {h * 0.14} q {-w * 0.067} {h * 0.1} {-w * 0.135} 0 Z",
                    RED if i % 2 else CREAM, width=3)
    out += f'<rect x="{x + w * 0.06}" y="{base - h - w * 0.17}" width="{w * 0.88}" height="{w * 0.15}" rx="6" fill="#1f5c42" stroke="{INK}" stroke-width="4"/>'
    out += (f'<text x="{x + w / 2}" y="{base - h - w * 0.065}" font-family="Arial Rounded MT Bold, sans-serif" '
            f'font-size="{w * 0.085:.0f}" fill="{CREAM}" text-anchor="middle">WARUNG BU SITI</text>')
    return out


def fence(y, x0, x1, height):
    out = path(f"M {x0} {y - height * 0.7} L {x1} {y - height * 0.7} M {x0} {y - height * 0.3} L {x1} {y - height * 0.3}",
               stroke=INK, width=height * 0.14 + 5)
    out += path(f"M {x0} {y - height * 0.7} L {x1} {y - height * 0.7} M {x0} {y - height * 0.3} L {x1} {y - height * 0.3}",
                stroke="#c79a4e", width=height * 0.14)
    x = x0
    i = 0
    while x <= x1:
        d = f"M {x} {y} L {x} {y - height * (1.0 if i % 3 else 1.12)}"
        out += path(d, stroke=INK, width=height * 0.16 + 5) + path(d, stroke="#d9ad5c", width=height * 0.16)
        x += height * 0.55
        i += 1
    return out


def washing(x0, x1, y, scale=1.0):
    out = path(f"M {x0} {y} Q {(x0 + x1) / 2} {y + 26 * scale} {x1} {y}", stroke=INK, width=3)
    for t, colour in [(0.2, "#4fa3d8"), (0.45, "#ffd23f"), (0.68, CREAM), (0.86, "#e4574a")]:
        x = x0 + (x1 - x0) * t
        yy = y + 52 * scale * t * (1 - t)
        out += path(f"M {x - 18 * scale} {yy} l {36 * scale} 0 l {14 * scale} {16 * scale} l {-10 * scale} {8 * scale} "
                    f"l {-6 * scale} {-8 * scale} l 0 {30 * scale} l {-32 * scale} 0 l 0 {-30 * scale} l {-6 * scale} {8 * scale} "
                    f"l {-10 * scale} {-8 * scale} Z", colour, width=3)
    return out


def kite(x, y, scale=1.0):
    out = path(f"M {x} {y + 34 * scale} q {-20 * scale} {50 * scale} {6 * scale} {86 * scale} t {-16 * scale} {70 * scale}",
               stroke=INK, width=2)
    out += path(f"M {x} {y - 40 * scale} L {x + 30 * scale} {y} L {x} {y + 34 * scale} L {x - 30 * scale} {y} Z", RED, width=4)
    out += path(f"M {x} {y - 40 * scale} L {x} {y + 34 * scale} L {x - 30 * scale} {y} Z", CREAM, width=4)
    return out


def chicken(x, y, scale=1.0, flip=False, flying=False):
    wing = ("M -8 -30 C -46 -84 -16 -96 -2 -52 C 4 -92 40 -84 16 -40 Z" if flying
            else "M -16 -30 C -8 -44 20 -42 18 -26 C 6 -12 -12 -16 -16 -30 Z")
    out = "" if flying else path("M -6 -8 L -8 6 M 10 -8 L 12 6", stroke="#d98b2b", width=6)
    out += path("M -36 -48 C -22 -34 -16 -46 -4 -46 C 14 -46 14 -64 26 -68 C 40 -70 46 -54 38 -46 C 42 -18 22 -2 0 -4 "
                "C -24 -6 -38 -24 -36 -48 Z", CREAM, width=4)
    out += path(wing, "#e8d3a8", width=4)
    out += path("M 26 -68 q 2 -12 9 -5 q 7 -8 8 5", RED, width=3) + path("M 40 -56 L 54 -52 L 40 -47 Z", "#ffb52e", width=3)
    out += ellipse(32, -57, 3.4, 3.4, INK)
    return f'<g transform="translate({x},{y}) scale({-scale if flip else scale},{scale})">{out}</g>'


def drum(x, base, scale=1.0):
    w, h = 96 * scale, 122 * scale
    out = ellipse(x, base + 4, w * 0.66, 13 * scale, INK, extra='opacity="0.3"')
    out += f'<rect x="{x - w / 2}" y="{base - h}" width="{w}" height="{h}" rx="{12 * scale}" fill="#2f7f8c" stroke="{INK}" stroke-width="5"/>'
    for t in (0.3, 0.68):
        out += f'<rect x="{x - w / 2 - 4}" y="{base - h * t}" width="{w + 8}" height="{9 * scale}" rx="4" fill="#d9a83a" stroke="{INK}" stroke-width="3"/>'
    out += ellipse(x, base - h, w / 2, 13 * scale, "#3f97a4", INK, 5)
    return out


def village(look, horizon, scale=1.0, shift=0.0):
    """The houses, warung and trees along the back of the yard."""
    inner = palm(-60, 0, 0.9, look) + palm(1010, 0, 1.0, look) + palm(318, -20, 0.66, look)
    inner += house(-20, 0, 210, "#f4ddb0", look) + warung(236, 0, 190, look) + house(478, 0, 200, "#bfe0cd", look)
    inner += house(736, 0, 186, "#f2bfa4", look) + washing(908, 1080, -112)
    inner += fence(4, -80, 1060, 38)
    inner += banana(212, 6, 0.55, look) + banana(704, 8, 0.6, look)
    return f'<g transform="translate({shift},{horizon}) scale({scale})">{inner}</g>'


def dirt(horizon, look, w=960, h=540):
    out = f'<rect x="0" y="{horizon}" width="{w}" height="{h - horizon}" fill="url(#ground-{look})"/>'
    depth = max(1.0, h - horizon)
    for i in range(150):
        u, v = (i * 0.6180339) % 1.0, (i * 0.7548776) % 1.0
        x, y = u * w, horizon + v ** 1.4 * depth
        r = 1.5 + 5.0 * (y - horizon) / depth
        out += ellipse(x, y, r, r * 0.55, "#7a4a2e" if i % 3 else "#e8bd87", extra='opacity="0.55"')
    for i in range(16):
        u, v = (i * 0.3819660 + 0.13) % 1.0, (i * 0.5698403 + 0.4) % 1.0
        x, y = u * w, horizon + 14 + v * (depth - 14)
        if 190 < x < 770:
            x = 40 + x % 150 if i % 2 else 920 - x % 150
        k = 0.5 + (y - horizon) / depth
        out += path(f"M {x:.0f} {y:.0f} q {-4 * k:.0f} {-12 * k:.0f} {-12 * k:.0f} {-16 * k:.0f} M {x:.0f} {y:.0f} q 0 {-14 * k:.0f} {3 * k:.0f} {-22 * k:.0f} "
                    f"M {x:.0f} {y:.0f} q {5 * k:.0f} {-10 * k:.0f} {13 * k:.0f} {-14 * k:.0f}", stroke="#5f7d34", width=4 * k)
    return out


def defs():
    out = "<defs>"
    for name, c in MOODS_OF_DAY.items():
        out += (f'<linearGradient id="sky-{name}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c["sky"][0]}"/>'
                f'<stop offset="1" stop-color="{c["sky"][1]}"/></linearGradient>')
        out += (f'<linearGradient id="ground-{name}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{c["ground"][0]}"/>'
                f'<stop offset="1" stop-color="{c["ground"][1]}"/></linearGradient>')
    for name, colour in (("dark", "#241a3a"), ("red", RED), ("blue", BLUE)):
        out += f'<filter id="{name}"><feFlood flood-color="{colour}" result="f"/><feComposite in="f" in2="SourceAlpha" operator="in"/></filter>'
    out += '<filter id="soft" x="-10%" y="-10%" width="120%" height="120%"><feGaussianBlur stdDeviation="3.2"/></filter>'
    out += ('<radialGradient id="vignette" cx="0.5" cy="0.5" r="0.75"><stop offset="0.6" stop-color="#000" stop-opacity="0"/>'
            '<stop offset="1" stop-color="#1a0d08" stop-opacity="0.55"/></radialGradient>')
    out += ('<radialGradient id="sun" cx="0.5" cy="0.5" r="0.5"><stop offset="0" stop-color="#fffbe8"/>'
            '<stop offset="0.55" stop-color="#ffe28a"/><stop offset="1" stop-color="#ffb347" stop-opacity="0"/></radialGradient>')
    return out + "</defs>"


def yard(look="noon", horizon=250, scale=1.0, shift=0.0, blur=False, extras=True):
    out = f'<rect width="960" height="540" fill="url(#sky-{look})"/>'
    for cx, cy, r in [(150, 62, 26), (186, 54, 36), (226, 66, 24), (650, 40, 22), (682, 34, 30)]:
        out += ellipse(cx, cy, r, r * 0.66, CREAM, extra='opacity="0.8"')
    if extras:
        out += kite(806, 64, 0.8)
    for i, (cx, r) in enumerate([(20, 90), (190, 66), (340, 54), (470, 72), (640, 58), (790, 84), (940, 74)]):
        out += ellipse(cx, horizon - 56 * scale, r * scale, r * 0.9 * scale, MOODS_OF_DAY[look]["leaf"], extra='opacity="0.75"')
    out += village(look, horizon, scale, shift)
    out += dirt(horizon, look)
    shade = MOODS_OF_DAY[look]["shade"]
    if shade:
        out += f'<rect width="960" height="540" fill="{shade}" opacity="{0.16 if look == "cold" else 0.08}"/>'
    return f'<g filter="url(#soft)">{out}</g>' if blur else out


def chalk_circle(cx, cy, rx, ry):
    """The ring scratched into the dirt."""
    return (ellipse(cx, cy + 3, rx, ry, "none", "#6e4026", 7, 'stroke-dasharray="70 6 130 4" opacity="0.8"')
            + ellipse(cx, cy, rx, ry, "none", "#f1cd9b", 4, 'stroke-dasharray="70 6 130 4"'))
