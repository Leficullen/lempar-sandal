"""Draws the key frames of the opening film (screenplay.md) and lays them out as
storyboard sheets: python3 storyboard.py. Needs Google Chrome to make the PNGs."""

import pathlib
import subprocess
import tempfile

from art import *

CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
HERE = pathlib.Path(__file__).resolve().parent

def child(hair, skin, top, bottom="#4a4a52", **more):
    return dict(hair=hair, skin=skin, top=top, bottom=bottom, **more)


MC = child("pendek", "a", RED, "#5a6b8a", trim=CREAM, plaster=True)
GIRL = child("cepol", "c", RED, "#5b6f9a", trim=YELLOW)
JILBAB = child("jilbab", "b", RED, "#39456a", long=True)
LURUS = child("lurus", "a", RED, cut="dress")
KLIMIS = child("klimis", "a", RED, "#7a6440")
KETUA = child("mullet", "b", BLUE, "#3a3a44", cut="singlet", sarong=True)
CEPAK = child("cepak", "d", BLUE, "#b9a27a", smudge=True)
BOB = child("bob", "c", BLUE, "#4a4a52", trim=CREAM)
KEPANG = child("kepang", "a", BLUE, cut="dress")
JAMBUL = child("jambul", "b", BLUE, "#4a4a52", cut="singlet")


def kid(who):
    return Kid(**who)


def vignette():
    return '<rect width="960" height="540" fill="url(#vignette)"/>'


def big_head(who, x, y, scale, mood, turn, tilt=0.0):
    skin = SKINS[who["skin"]][0]
    return (f'<g transform="translate({x},{y}) rotate({tilt}) scale({scale})">'
            + path("M -122 250 C -116 130 -66 104 0 104 C 66 104 116 130 122 250 Z", who["top"], width=5)
            + path("M -34 106 Q 0 150 34 106", skin, width=5)
            + head(who["hair"], mood, who["skin"], turn, 4.5) + "</g>")


def flying(x, y, scale, angle, strap=BLUE, to=None, spread=60):
    out = ""
    if to:
        out += streaks(to[0], to[1], x, y, 7, spread, width=9)
    return out + sandal(x, y, scale, angle, strap)


def bare_foot(x, y, w, side, shade="#8a5638", skin="#b4764d"):
    """A foot seen from the ground, toes first."""
    d = (f"M {x - w * 0.5} {y - w * 0.7} C {x - w * 0.95} {y + w * 0.5} {x + w * 0.95} {y + w * 0.5} "
         f"{x + w * 0.5} {y - w * 0.7} Z")
    out = path(d, skin, width=7)
    for i in range(5):
        tx = x - side * w * 0.56 + side * i * w * 0.27
        r = w * (0.17 - i * 0.017)
        out += ellipse(tx, y + w * 0.1 - abs(i - 1) * w * 0.02, r, r * 1.05, skin, INK, 5)
    return out + path(f"M {x - w * 0.3} {y - w * 0.45} q {w * 0.3} {w * 0.12} {w * 0.6} 0", stroke=shade, width=5)


# ---------------------------------------------------------------- the frames

def f01():
    out = yard("noon", 244)
    out += chalk_circle(480, 452, 176, 46)
    out += kid(LURUS).draw(828, 436, 0.37, "hips", "senang", 0.45, flip=True)
    out += kid(JILBAB).draw(398, 410, 0.36, "jongkok", "senang", 0.45)
    out += kid(KLIMIS).draw(568, 406, 0.36, "jongkok", "semangat", 0.45, flip=True)
    out += stack(482, 458, 0.6, (BLUE, RED))
    out += sandal(396, 486, 0.36, 110, "#3d9a52") + sandal(566, 494, 0.36, -70, RED) + sandal(604, 476, 0.36, 40, BLUE)
    out += kid(MC).draw(282, 510, 0.5, "jongkok", "biasa", 0.5)
    out += kid(GIRL).draw(694, 512, 0.5, "jongkok", "senang", 0.45, flip=True)
    out += chicken(96, 478, 0.9) + chicken(906, 506, 0.7, flip=True)
    return out + vignette()


def f02():
    out = yard("noon", 150, 1.3, -150, blur=True, extras=False)
    out += chalk_circle(486, 456, 320, 68)
    out += stack(498, 462, 1.45, (BLUE, RED))
    out += sandal(490, 262, 1.45, -8, "#3d9a52")
    out += kid(MC).draw(226, 640, 0.98, "place", "melet", 0.6, shadow=False)
    out += kid(GIRL).draw(806, 626, 0.98, "jongkok", "kaget", 0.5, flip=True, shadow=False)
    out += path("M 556 272 q 16 12 18 32 M 578 244 q 22 16 26 44", stroke=CREAM, width=7)
    out += shout(394, 190, "tok", 46, turn=-12)
    return out + vignette()


def f03():
    out = yard("noon", 250, 1.15, -70, blur=True)
    out += chalk_circle(430, 450, 260, 60)
    out += burst(430, 340, 190, YELLOW, 15) + burst(430, 340, 115, CREAM, 12, ink=0)
    out += flying(236, 232, 1.15, -62, BLUE, (420, 330), 40)
    out += flying(300, 448, 1.1, -116, "#3d9a52", (420, 372), 34)
    out += flying(596, 424, 1.1, 128, RED, (452, 356), 34)
    out += flying(560, 236, 1.3, -108, BLUE, (960, 84), 90)
    for x, y, r in [(352, 170, 9), (520, 170, 6), (660, 330, 8), (200, 360, 7), (470, 470, 10)]:
        out += ellipse(x, y, r, r, "#d9a877", INK, 3)
    out += dust(360, 470, 1.1) + dust(520, 478, 0.9)
    out += chicken(136, 190, 1.5, flip=True, flying=True)
    for x, y, a in [(208, 150, 30), (90, 262, -40), (196, 232, 70)]:
        out += ellipse(x, y, 16, 6, CREAM, INK, 3, f'transform="rotate({a} {x} {y})"')
    out += shout(724, 392, "BRAK!", 96, YELLOW, -12)
    return out + vignette()


def f04():
    out = '<rect width="960" height="540" fill="#f0a24a"/>'
    out += speed_lines(480, 290, "#fff0c4", 70, 300, 900, 20)
    out += path("M 520 -20 L 450 560", stroke=INK, width=26)
    out += path("M 520 -20 L 450 560", stroke=CREAM, width=12)
    out += big_head(MC, 232, 300, 2.05, "kaget", 0.6, -5)
    out += big_head(GIRL, 726, 318, 1.95, "panik", 0.6, 5)
    return out + vignette()


def f05():
    out = yard("cold", 214, 0.8, 96, extras=False)
    out += chalk_circle(486, 304, 92, 20)
    out += sandal(440, 316, 0.22, 70, RED) + sandal(540, 310, 0.22, -40, BLUE)
    out += kid(GIRL).draw(456, 308, 0.18, "jongkok", "kaget", 0.3)
    out += kid(MC).draw(524, 310, 0.18, "jongkok", "kaget", -0.2)
    feet = [(78, 458, 50, -1), (262, 496, 62, 1), (700, 508, 66, -1), (892, 452, 48, 1)]
    for x, foot, w, lead in feet:
        tip = (x + (480 - x) * 0.66, foot + (316 - foot) * 0.8)
        out += path(f"M {x - w * 1.5} {foot} L {x + w * 1.5} {foot} L {tip[0] + w * 0.4} {tip[1]} L {tip[0] - w * 0.4} {tip[1]} Z",
                    "#1c1226", stroke="none", width=0, extra='opacity="0.45"')
    for x, foot, w, lead in feet:
        for side in (-1, 1):
            step = 22 if side == lead else 0
            cx, fy = x + side * w * 0.82, foot + step
            knee, ankle = fy * 0.46, fy - w * 0.62
            top = x + side * w * 0.55
            out += path(f"M {top - w * 0.55} 40 L {cx - w * 0.4} {knee} "
                        f"C {cx - w * 0.74} {knee + 56} {cx - w * 0.5} {ankle - 70} {cx - w * 0.27} {ankle} "
                        f"L {cx - w * 0.3} {fy - w * 0.2} L {cx + w * 0.3} {fy - w * 0.2} L {cx + w * 0.27} {ankle} "
                        f"C {cx + w * 0.5} {ankle - 70} {cx + w * 0.74} {knee + 56} {cx + w * 0.4} {knee} "
                        f"L {top + w * 0.55} 40 Z", "#b4764d", width=8)
            out += path(f"M {cx - w * 0.2} {knee + 4} q {w * 0.2} {w * 0.16} {w * 0.4} 0", stroke="#8a5638", width=6)
            out += path(f"M {top - w * 0.8} -40 L {top - w * 0.72} {knee * 0.62} Q {top} {knee * 0.62 + 18} "
                        f"{top + w * 0.72} {knee * 0.62} L {top + w * 0.8} -40 Z", "#33405f", width=8)
            out += bare_foot(cx, fy, w, side)
    out += dust(344, 506, 0.8, "#b9907e") + dust(610, 518, 0.9, "#b9907e")
    return out + vignette()


def f06():
    out = yard("cold", 372, 1.08, -40)
    out += speed_lines(480, 250, BLUE, 40, 420, 900, 26, 0.42)
    out += kid(KEPANG).draw(108, 505, 0.56, "hips", "licik", -0.1)
    out += kid(JAMBUL).draw(852, 505, 0.56, "crossed", "licik", -0.35)
    out += kid(CEPAK).draw(278, 540, 0.66, "hips", "melet", 0.2)
    out += kid(BOB).draw(692, 540, 0.66, "crossed", "licik", -0.4)
    out += kid(KETUA).draw(478, 582, 0.8, "toss", "licik", -0.1, ink=6)
    out += sandal(596, 184, 0.68, 34, BLUE)
    out += path("M 560 214 q -6 24 6 40 M 638 208 q 14 20 6 42 M 586 118 q 22 -12 42 2", stroke=CREAM, width=7)
    out += '<rect width="960" height="540" fill="#1b1436" opacity="0.1"/>'
    return out + vignette()


def f07():
    out = yard("noon", 196, 0.84, 76)
    out += chalk_circle(480, 380, 130, 34)
    out += sandal(440, 380, 0.4, 66, BLUE) + sandal(516, 392, 0.4, -108, RED) + sandal(486, 358, 0.4, 20, "#3d9a52")
    out += drum(902, 334, 0.8)
    out += kid(LURUS).draw(214, 318, 0.28, "panic", "panik", -0.4, flip=True)
    out += kid(JILBAB).draw(710, 304, 0.28, "run", "panik", -0.6)
    out += kid(KLIMIS).draw(818, 476, 0.36, "panic", "teriak", 0.3, air=26)
    out += kid(GIRL).draw(146, 486, 0.4, "run", "panik", -0.6, flip=True)
    out += kid(MC).draw(488, 540, 0.45, "run", "teriak", -0.45, air=20)
    for x, y, k in [(300, 318, 0.6), (640, 310, 0.6), (790, 474, 0.9), (232, 484, 1.0), (380, 536, 1.1)]:
        out += dust(x, y, k)
    out += chicken(330, 250, 0.8, flip=True, flying=True) + chicken(620, 440, 0.9, flying=True)
    out += shout(482, 150, "KABUR!", 74, YELLOW, -6)
    return out + vignette()


def f08():
    out = yard("noon", 350, 1.1, -60, blur=True)
    out += speed_lines(480, 240, "#fff6de", 44, 420, 900, 18, 0.7)
    out += kid(GIRL).draw(520, 526, 0.92, "kayang", "panik", 0.5, tilt=-18, ink=6)
    out += flying(436, 80, 1.2, -94, BLUE, (940, 88), 70)
    out += path("M 344 80 q -30 8 -42 34 M 356 46 q -36 2 -56 22", stroke=CREAM, width=8)
    out += dust(712, 526, 1.0) + dust(430, 532, 0.7)
    out += shout(766, 214, "SYUUT!", 86, CREAM, -10)
    return out + vignette()


def f09():
    out = yard("noon", 384, 1.1, -60)
    out += speed_lines(450, 260, "#fff6de", 40, 380, 900, 16, 0.55)
    out += kid(CEPAK).draw(846, 466, 0.36, "throw", "kaget", 0.4, flip=True)
    out += kid(MC).draw(452, 512, 0.66, "tuck", "melet", 0.4, air=86, ink=6)
    out += flying(430, 446, 1.0, -94, BLUE, (840, 396), 40)
    out += path("M 372 350 q -20 22 -22 44 M 540 344 q 22 22 24 46", stroke=CREAM, width=8)
    out += dust(470, 514, 1.1)
    out += shout(204, 118, "WEK!", 92, YELLOW, -10) + shout(218, 186, "nggak kena!", 44, CREAM, -10)
    return out + vignette()


def f10():
    out = yard("noon", 224, 0.9, 30)
    out += chalk_circle(470, 470, 120, 30)
    out += sandal(446, 474, 0.4, 66, BLUE) + sandal(520, 484, 0.4, -108, RED) + sandal(492, 452, 0.4, 20, "#3d9a52")
    out += kid(KETUA).draw(116, 440, 0.44, "pass", "licik", 0.5)
    out += path("M 206 278 Q 420 40 680 196", stroke=CREAM, width=9, extra='stroke-dasharray="18 14"')
    out += sandal(330, 134, 0.5, 70, BLUE)
    out += kid(JAMBUL).draw(824, 444, 0.5, "windup", "licik", 0.5, flip=True, hold=BLUE)
    out += flying(626, 318, 0.62, -68, BLUE, (770, 220), 34)
    out += kid(MC).draw(318, 524, 0.56, "run", "teriak", 0.55, air=12, ink=6)
    out += dust(196, 522, 1.1) + dust(880, 456, 0.7)
    for n, x, y in [("1", 262, 126), ("2", 706, 154)]:
        out += ellipse(x, y, 24, 24, CREAM, INK, 5) + shout(x, y + 11, n, 30, INK, 0, CREAM)
    return out + vignette()


def f11():
    out = '<rect width="960" height="540" fill="#d9563a"/>'
    out += speed_lines(520, 280, "#ffd9a0", 72, 230, 900, 22, 0.85)
    out += dirt(440, "noon")
    out += kid(KEPANG).draw(850, 458, 0.34, "throw", "licik", 0.4, flip=True)
    out += kid(LURUS).draw(420, 540, 0.8, "kempes", "aduh", 0.3, ink=6)
    out += streaks(830, 300, 520, 318, 6, 46)
    out += burst(486, 316, 88, YELLOW, 13)
    out += flying(536, 320, 0.95, -86, BLUE)
    out += shout(716, 176, "PLAK!", 92, YELLOW, -10)
    out += path("M 258 236 q -24 26 -20 66 M 228 214 q -38 40 -32 100", stroke=CREAM, width=8)
    for x, y in [(160, 92), (232, 56), (312, 80)]:
        out += burst(x, y, 22, CREAM, 5, ink=4, inner=0.45)
    out += dust(400, 536, 0.9)
    return out + vignette()


def f12():
    out = yard("cold", 280, 1.25, -250, blur=True, extras=False)
    out += speed_lines(480, 270, BLUE, 44, 380, 900, 22, 0.45)
    out += path("M 590 250 C 530 268 470 250 404 254 L 404 284 C 470 296 530 330 590 344 Z", RED, width=6)
    out += path("M 560 266 Q 500 274 430 264 M 564 306 Q 500 292 432 276", stroke=INK, width=3)
    out += kid(JILBAB).draw(560, 534, 0.8, "held", "panik", 0.5, ink=6)
    out += kid(BOB).draw(268, 534, 0.84, "grab", "licik", 0.6, ink=6)
    out += path("M 452 226 l -12 -28 M 488 214 l 4 -32 M 456 322 l -16 26 M 492 336 l 0 32", stroke=YELLOW, width=9)
    out += flying(880, 214, 0.9, -84, BLUE, (960, 196), 56)
    out += shout(766, 108, "LEPASIN!", 62, CREAM, -6)
    out += dust(150, 536, 0.8) + dust(720, 540, 0.9)
    return out + vignette()


def f13():
    out = yard("cold", 236, 1.0, -30, blur=True)
    out += chalk_circle(590, 456, 184, 44)
    out += stack(608, 462, 0.95, (BLUE, RED))
    out += path("M 0 514 L 270 510 M 30 536 L 300 528 M 60 492 L 230 496", stroke="#f1cd9b", width=10, extra='opacity="0.85"')
    out += kid(KLIMIS).draw(378, 520, 0.76, "slide", "aduh", 0.4, tilt=-6, hold="#3d9a52", ink=6)
    out += dust(196, 508, 1.5) + dust(280, 526, 0.9)
    out += burst(238, 340, 70, YELLOW, 12)
    out += flying(196, 312, 0.9, 118, BLUE, (0, 190), 50)
    out += shout(132, 152, "PLAK!", 80, YELLOW, -12)
    out += kid(MC).draw(840, 398, 0.3, "stand", "panik", 0.3, flip=True)
    out += kid(GIRL).draw(904, 410, 0.3, "stand", "kaget", 0.3, flip=True)
    out += ellipse(608, 124, 118, 40, CREAM, INK, 6) + shout(608, 138, "2 / 3", 40, INK, 0, CREAM)
    return out + vignette()


def f14():
    out = yard("cold", 250, 0.9, 30, blur=True, extras=False)
    out += '<rect width="960" height="540" fill="#171031" opacity="0.5"/>'
    for who, x, y, s, flip, pose in [(KEPANG, 128, 430, 0.46, False, "hips"), (JAMBUL, 278, 362, 0.34, False, "crossed"),
                                     (KETUA, 486, 342, 0.34, False, "toss"), (CEPAK, 690, 366, 0.35, True, "hips"),
                                     (BOB, 848, 436, 0.46, True, "crossed")]:
        out += kid(who).draw(x, y, s, pose, "licik", 0.4, flip=flip, silhouette="dark")
        for dx in (-14, 14):
            out += ellipse(x + dx * s / 0.4, y - 505 * s, 7 * s / 0.4, 3.4 * s / 0.4, "#bfe4ff")
    out += ellipse(480, 500, 300, 56, "#ffe6a8", extra='opacity="0.28"')
    out += kid(MC).draw(408, 530, 0.64, "ready", "yakin", -0.6, flip=True, ink=6)
    out += kid(GIRL).draw(554, 530, 0.64, "ready", "yakin", -0.6, ink=6)
    return out + vignette()


def f15():
    out = yard("dusk", 344, 1.05, -40, blur=True, extras=False)
    out += speed_lines(900, 300, "#fff1cc", 76, 420, 1300, 24, 0.85, seed=5)
    out += streaks(0, 330, 150, 372, 8, 110, width=10)
    out += drum(640, 522, 1.2)
    out += kid(GIRL).draw(286, 508, 0.66, "slide", "teriak", 0.6, ink=6)
    out += flying(214, 180, 0.85, -100, BLUE, (600, 150), 40)
    out += kid(MC).draw(628, 520, 0.62, "guard", "semangat", 0.6, air=108, ink=6)
    out += dust(90, 496, 1.4) + dust(150, 530, 1.1) + dust(590, 524, 1.0)
    return out + vignette()


def finale(room=False):
    """Both sides running and leaping at each other, seen from the dirt against the sun.
    room pulls the camera back so the logo can sit above the children."""
    def child_at(who, x, y, scale, pose, mood, turn, air=0, **more):
        if room:
            scale, air = scale * 0.82, air * 0.45
        return kid(who).draw(x, y, scale, pose, mood, turn, air=air, **more)

    drop = 128 if room else 0
    out = '<rect x="-60" y="-60" width="1080" height="660" fill="url(#sky-dusk)"/>'
    out += f'<polygon points="-60,-60 500,-60 430,430 -60,430" fill="{RED}" opacity="0.5"/>'
    out += f'<polygon points="500,-60 1020,-60 1020,430 430,430" fill="{BLUE}" opacity="0.55"/>'
    out += speed_lines(480, 330, "#fff1cc", 60, 170, 900, 22, 0.7, seed=4)
    out += ellipse(480, 368, 290, 290, "url(#sun)")
    behind = "".join(village("dusk", 420, 0.56, shift) for shift in (-440, 196, 832))
    out += f'<g filter="url(#dark)" opacity="0.7">{behind}</g>'
    out += '<rect x="-60" y="420" width="1080" height="190" fill="url(#ground-dusk)"/>'
    out += path("M 436 430 L 250 600 M 524 430 L 720 600", stroke="#ffd98a", width=10, extra='opacity="0.5"')
    # behind
    out += child_at(JILBAB, 64, 420, 0.33, "guard", "semangat", 0.5, air=128)
    out += child_at(LURUS, 206, 396, 0.28, "hooray", "teriak", 0.4, air=118)
    out += child_at(KLIMIS, 30, 476, 0.36, "run", "teriak", 0.6)
    out += child_at(JAMBUL, 912, 424, 0.3, "hooray", "teriak", 0.4, air=104, flip=True)
    out += child_at(KEPANG, 730, 432, 0.28, "run", "teriak", 0.6, flip=True, air=24)
    out += child_at(CEPAK, 806, 440, 0.34, "tuck", "teriak", 0.4, flip=True, air=124)
    # where the two leapers kicked off
    for x in (236, 724):
        out += dust(x, 514, 1.35, "#f0c690")
    # runners on the ground, leapers over them: Jagoan guards, Ketua takes aim
    out += child_at(MC, 300, 522, 0.6, "guard", "semangat", 0.55, air=90, ink=6)
    out += child_at(KETUA, 672, 522, 0.6, "leap", "teriak", 0.55, flip=True, hold=BLUE, hold_at=0, air=90, ink=6)
    out += child_at(GIRL, 132, 540, 0.56, "run", "teriak", 0.55, ink=6)
    out += child_at(BOB, 842, 540, 0.54, "run", "semangat", 0.6, flip=True, ink=6)
    out += flying(472, 196 + drop, 0.62, -96, BLUE, (600, 150 + drop), 30)
    out += stack(480, 500, 1.15)
    for x, y, k in [(56, 532, 1.1), (214, 540, 0.8), (772, 540, 0.8), (922, 532, 1.1), (392, 540, 0.9), (572, 540, 0.9)]:
        out += dust(x, y, k, "#f0c690")
    return f'<g transform="translate(480,270) rotate(-3) scale(1.07) translate(-480,-270)">{out}</g>' + vignette()


def logo():
    out = ""
    for y, w, h, wood, turn in [(70, 420, 86, "#b0804e", -2), (156, 500, 100, "#2f7a62", 1.5)]:
        out += (f'<g transform="translate(480,{y}) rotate({turn})">'
                f'<rect x="{-w / 2 + 6}" y="{-h / 2 + 9}" width="{w}" height="{h}" rx="14" fill="{INK}" opacity="0.4"/>'
                f'<rect x="{-w / 2}" y="{-h / 2}" width="{w}" height="{h}" rx="14" fill="{wood}" stroke="{INK}" stroke-width="8"/></g>')
    out += shout(480, 97, "LEMPAR", 84, CREAM, -2)
    out += shout(480, 188, "SANDAL", 104, YELLOW, 1.5)
    return out


def f17():
    return finale(room=True) + f'<g transform="translate(480,14) scale(0.86) translate(-480,-27)">{logo()}</g>'


FRAMES = [
    ("1", "0:00", "Sore di kampung", "Tim Merah squat round the circle, sandals just kicked off.", f01),
    ("2", "0:03", "The third sandal", "Tongue out with care. Si Cepol holds her breath.", f02),
    ("3", "0:06", "BRAK!", "A sandal bursts the stack and a chicken takes off.", f03),
    ("4", "0:08", "Who did that?", "Two faces fill the screen.", f04),
    ("5", "0:09", "They arrive", "Camera in the dirt: dusty bare feet and long shadows.", f05),
    ("6", "0:11", "Tim Biru", "Camera tilts up. Ketua tosses a sandal.", f06),
    ("7", "0:14", "Kabur!", "Arms flailing, looking back, chickens everywhere.", f07),
    ("8", "0:16", "Lean back", "Si Cepol arches right back, the sandal skims her nose.", f08),
    ("9", "0:18", "Jump", "Knees to the chest, the sandal goes under. Wek!", f09),
    ("10", "0:20", "Pass and throw", "A pass, a one-legged wind-up, and Jagoan sprints under it.", f10),
    ("11", "0:22", "Out 1: Lurus", "Tummy sucked in, on tiptoe, and still not enough.", f11),
    ("12", "0:24", "Out 2: Jilbab", "Her shirt is grabbed and stretches and stretches.", f12),
    ("13", "0:26", "Out 3: Klimis", "Slides in on his knees, hit reaching for the third.", f13),
    ("14", "0:28", "Last two", "Back to back, ringed. A look, a nod.", f14),
    ("15", "0:30", "Break out", "She slides under a throw, he vaults the drum.", f15),
    ("16", "0:32", "The leap", "Tim Merah run and leap in guarding, Tim Biru come to meet them.", finale),
    ("17", "0:35", "Logo", "The camera pulls back and the logo drops in above them.", f17),
]


def frame(draw, x, y, w, clip):
    h = w * 9 / 16
    return (f'<clipPath id="{clip}"><rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6"/></clipPath>'
            f'<g clip-path="url(#{clip})"><g transform="translate({x},{y}) scale({w / 960})">{draw()}</g></g>'
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="none" stroke="{INK}" stroke-width="5"/>')


def caption(x, y, text, size, colour=INK, anchor="start", bold=True):
    return (f'<text x="{x}" y="{y}" font-family="{"Arial Rounded MT Bold" if bold else "Helvetica"}, sans-serif" '
            f'font-size="{size}" fill="{colour}" text-anchor="{anchor}">{text}</text>')


def png(svg, out, width, height):
    with tempfile.TemporaryDirectory() as tmp:
        page = pathlib.Path(tmp) / "page.html"
        page.write_text("<!DOCTYPE html><meta charset=utf-8><style>body{margin:0}svg{display:block}</style>" + svg)
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                        f"--user-data-dir={tmp}/profile", f"--window-size={width},{height}", f"--screenshot={out}", page.as_uri()],
                       check=True, capture_output=True, timeout=90)


def cast_sheet():
    w, h = 1600, 940
    out = f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}">{defs()}<rect width="{w}" height="{h}" fill="#f6e7c8"/>'
    rows = [("TIM MERAH", RED, 36, 420, 0.56, [(MC, "Jagoan", "yakin"), (GIRL, "Si Cepol", "yakin"),
             (JILBAB, "Jilbab", "senang"), (LURUS, "Lurus", "biasa"), (KLIMIS, "Klimis", "semangat")]),
            ("TIM BIRU", BLUE, 500, 892, 0.6, [(KETUA, "Ketua", "licik"), (CEPAK, "Cepak", "melet"),
             (BOB, "Bob", "licik"), (KEPANG, "Kepang", "licik"), (JAMBUL, "Jambul", "licik")])]
    for title, colour, top, ground, scale, members in rows:
        out += caption(40, top, title, 30, colour)
        for i, (who, name, mood) in enumerate(members):
            x = 170 + i * 315
            out += kid(who).draw(x, ground, scale, "stand", mood, 0.25)
            out += caption(x, ground + 36, name, 26, INK, "middle")
    png(out + "</svg>", HERE / "0-cast.png", w, h)


def sheets():
    w, cell_w, pic_w, row_h = 1600, 790, 764, 544
    for page, start in enumerate(range(0, len(FRAMES), 6)):
        chunk = FRAMES[start:start + 6]
        h = ((len(chunk) + 1) // 2) * row_h + 24
        out = f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}">{defs()}<rect width="{w}" height="{h}" fill="#f6e7c8"/>'
        for i, (number, when, title, what, draw) in enumerate(chunk):
            x, y = 18 + (i % 2) * cell_w, 18 + (i // 2) * row_h
            out += frame(draw, x, y, pic_w, f"clip{start + i}")
            out += caption(x, y + pic_w * 9 / 16 + 38, f"{number}  ·  {title}", 28)
            out += caption(x + pic_w, y + pic_w * 9 / 16 + 38, when, 24, "#8a6a46", "end")
            out += caption(x, y + pic_w * 9 / 16 + 72, what, 22, "#4a372a", bold=False)
        png(out + "</svg>", HERE / f"{page + 1}-storyboard.png", w, h)


if __name__ == "__main__":
    cast_sheet()
    sheets()
