"""The sound of the opening film: a score played on the instruments of
scripts/make_music.py, recordings from scripts/sound_sources (docs/assets.md says
whose), the game's own effects, and what is made here. Nothing in it is recorded
for the film."""
import math
import random
import subprocess
import sys
import wave
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
GAME = ROOT / "client" / "sounds"
sys.path.insert(0, str(ROOT / "scripts"))
import make_music as m  # noqa: E402
import make_sounds as s  # noqa: E402

RATE = s.RATE
ECHO = 0.16  # how much of everything comes back from the houses

# What is heard in each cut: seconds into it, sound, how loud, and how:
#   long   seconds until it is faded out
#   pan    where, from -1 left to 1 right; or (from, to, seconds) if it moves
#   far    0 beside us to 1 at the other end of the yard: duller, and more of the
#          houses' echo than of the thing itself
#   pitch  above 1 higher and quicker, below 1 lower and slower
CUES = {
    "01": [(.10, "rooster", .30, {"pan": -.75, "far": .9}), (.35, "clucks", .34, {"pan": -.55, "far": .25}), (1.15, "hens", .22, {"pan": .75, "far": .6}), (.62, "cloth2", .30, {"pan": -.2}), (.96, "leather", .55, {"pan": -.15}),
           (1.55, "giggle1", .30, {"pan": .35, "far": .35}), (2.30, "clucks", .13, {"pan": -.7, "far": .5, "long": .8}), (2.45, "cloth4", .35, {"pan": .3}), (3.58, "leather2", .40),
           (3.85, "tok", .62), (3.85, "place3", .34), (4.62, "giggle2", .34, {"pan": -.1, "far": .15, "long": .62}), (5.30, "cluck", .20, {"pan": -.7, "far": .5})],
    "04": [(.04, "spin", 1.15, {"pan": (-.15, .05, .78)})],
    "05": [(.22, "slap", 1.65), (.22, "slap_low", 1.15), (.22, "punch", 1.15), (.22, "boom", .85), (.24, "knockdown1", .75, {"far": .1}), (.30, "yell", .50, {"far": .15, "long": 1.0}), (.62, "grit", .30, {"pan": (-.5, .5, .5)}),
           (.96, "alarm", .46, {"pan": (-.55, .75, 1.1)}), (.98, "wings", .40, {"pan": (-.5, .8, .6)}), (1.40, "drop1", .42, {"pan": -.7}), (1.53, "drop2", .36, {"pan": .45}), (1.69, "drop3", .28, {"pan": .65}), (1.98, "dizzy", .13, {"pan": .1})],
    "06": [(.10, "cloth4", .16, {"pan": -.2}), (.45, "heart", .55), (.85, "cluck", .12, {"pan": .8, "far": .8}), (1.22, "heart", .65)],
    "07": [(.02, "sand1", .34, {"pan": .6}), (.02, "heel", .37, {"pan": .5}), (.32, "sand2", .37, {"pan": .4}), (.32, "heel", .43, {"pan": .3}), (.62, "sand3", .40, {"pan": -.5}), (.62, "heel", .50, {"pan": -.4}), (.70, "sand5", .22, {"pan": .7}),
           (.92, "sand4", .46, {"pan": .3}), (.92, "heel", .56, {"pan": .2}), (1.02, "sand6", .28, {"pan": -.8}), (1.22, "sand2", .53, {"pan": -.2}), (1.22, "heel", .62, {"pan": -.1})],
    "08": [(.12, "sand1", .19, {"pan": -.3, "far": .45}), (.12, "heel", .34, {"far": .4}), (.20, "sand4", .12, {"pan": .5, "far": .5}), (.42, "sand3", .20, {"pan": .3, "far": .4}), (.42, "heel", .38, {"far": .35}), (.52, "sand5", .14, {"pan": -.6, "far": .5}),
           (.72, "sand6", .25, {"pan": -.2, "far": .3}), (.72, "heel", .45, {"far": .25}), (.80, "sand2", .15, {"pan": .6, "far": .4}), (1.02, "sand1", .30, {"pan": .2, "far": .2}), (1.02, "heel", .51, {"far": .2}), (1.32, "sand3", .36, {"far": .1}), (1.32, "heel", .59, {"far": .1})],
    "09": [(.0, "flick", .40, {"pan": -.3}), (.50, "catch", .55, {"pan": -.2}), (.50, "tap", .30, {"pan": -.2})],
    "10": [(.32, "thrust", .60, {"pan": (.3, -.3, .2)}), (.42, "snap", .50), (.42, "boom", .42), (.47, "yell", .36, {"pitch": .84, "long": .65})],
    "11": [(.08, "breath", .3, .2), (.20, "yell", .55), (.20, "pop", .7), (.32, "squawk2", .75), (.34, "flap", .7), (.52, "squawk1", .5), (.54, "flap", .5), (.40, "patter", .8), (.92, "squawk3", .45), (.96, "flap", .4), (1.30, "patter", .8, .9), (1.28, "whoosh2", .8), (1.31, "throw1", .9)],
    "13": [(.0, "patter", 1.0), (.0, "whoosh3", .5), (.18, "pant", .45), (.52, "yell", .35, .5)],
    "14": [(.10, "cloth", .5), (.20, "whoosh1", 1.0), (.36, "throw3", 1.0), (.34, "smack", .35)],
    "15": [(.05, "skid", 1.0, .5), (.30, "slow", .9), (.62, "shing", .30), (.60, "heart", .8), (1.18, "whoosh1", 1.1), (1.20, "dodge", .9), (1.34, "cloth", .5), (1.60, "breath", .4)],
    "16": [(.10, "cloth", .5), (.20, "whoosh2", 1.0), (.36, "throw2", 1.0), (.34, "smack", .35)],
    "17": [(.0, "patter", .6, .25), (.16, "cloth", .5), (.26, "step4", .9), (.52, "slow", .6), (.60, "whoosh1", 1.0), (.70, "dodge", .8), (1.21, "land1", .9), (1.22, "thud", .6), (1.45, "cheer1", .35, .35)],
    "18": [(.0, "patter", .8), (.09, "pass2", .9), (.12, "whoosh2", .5), (.52, "catch", 1.0), (.98, "windup", .4, .2), (1.20, "throw3", 1.0), (1.24, "whoosh1", .8)],
    "19": [(.0, "pant", .45), (.10, "whoosh2", .8), (.34, "catch", 1.0), (.47, "whoosh3", .8), (.71, "catch", 1.1), (.16, "skid", .4, .25), (.53, "skid", .4, .25)],
    "20": [(.10, "step4", .9), (.12, "cloth", .6), (.20, "throw1", 1.0), (.22, "whoosh1", 1.0), (.42, "smack", 1.5), (.42, "hit2", 1.2), (.42, "boom", .9), (.56, "whoosh3", .9), (.72, "cloth", .7), (1.23, "land2", 1.1), (1.23, "thud", 1.0), (1.27, "skid", .7, .35), (1.42, "dizzy", .30)],
    "22": [(.0, "patter", .9, .35), (.35, "catch", .9), (.36, "cloth", .8), (.38, "skid", .9, .5), (.55, "pant", .5), (.76, "skid", .5, .35), (1.13, "whoosh1", 1.0), (1.14, "pop", .5), (1.16, "cloth", .8)],
    "24": [(.02, "throw2", .8), (.05, "land1", .7), (.10, "whoosh2", 1.1), (.18, "dodge", .9), (.36, "breath", .5, .2), (.40, "throw1", .8), (.44, "whoosh3", .9), (.64, "smack", 1.5), (.64, "hit3", 1.2), (.64, "boom", .9), (.80, "whoosh1", .6), (.84, "cloth", .7), (1.17, "land2", 1.0), (1.18, "thud", .9), (1.35, "dizzy", .28)],
    "25": [(.0, "skid", 1.3), (.08, "slide", .9), (.10, "yell", .25, .5), (.56, "slide", .4, .25), (.87, "place1", 1.1), (.88, "shing", .22), (1.22, "place2", 1.1), (1.23, "shing", .26), (1.42, "breath", .35, .3)],
    "27": [(.10, "riser", .9), (.02, "cloth", .6), (.28, "shing", .35), (.45, "thud", 1.1), (.56, "whoosh1", 1.3), (.63, "throw3", 1.1), (.63, "boom", .7)],
    "28": [(.0, "whoosh3", .6), (.12, "heart", 1.0), (.62, "heart", 1.1), (.36, "whoosh2", .45), (.95, "breath", .5, .22)],
    "29": [(.0, "smack", 1.7), (.0, "hit1", 1.3), (.0, "boom", 1.3), (.03, "knockdown1", 1.2), (.05, "knockdown2", .9), (.10, "slow", .9), (.45, "whoosh3", .8), (.66, "whoosh2", .7), (.90, "land2", .9), (1.15, "land1", .7), (1.32, "land1", .5), (1.20, "dizzy", .25)],
    "30": [(.0, "pant", .55), (.10, "heart", .9), (.80, "heart", .95), (1.40, "heart", 1.0), (1.72, "breath", .45, .25), (1.80, "cloth", .5), (1.86, "whoosh2", .9), (1.96, "smack", .5), (1.96, "thud", 1.1), (1.97, "boom", .6), (2.0, "yell", .45, .5)],
    "31": [(.0, "smack", .7), (.0, "boom", .7), (.10, "shing", .5)],
    "32": [(.0, "smack", .7), (.0, "boom", .8), (.10, "shing", .5)],
    "33": [(.02, "breath", .5, .15), (.13, "whoosh1", .9), (.20, "yell", .75, .5), (.22, "boom", .7), (.0, "patter", .8, .8)],
    "34": [(.0, "patter", .9, .5), (.32, "throw3", .9), (.46, "step4", 1.0), (.48, "cloth", .6), (.62, "whoosh1", 1.2), (.80, "dodge", .8), (1.02, "throw1", .8), (1.28, "land1", .9), (1.25, "skid", 1.1, .5), (1.40, "whoosh2", 1.0), (1.8, "patter", .9, .6)],
    "40": [(.0, "patter", .9, .35), (.22, "skid", 1.2), (.28, "slide", .8), (.36, "catch", .8), (.46, "catch", .8), (.70, "thud", .6), (1.14, "place1", 1.1), (1.15, "shing", .24), (1.52, "place2", 1.1), (1.53, "shing", .28), (1.2, "patter", .5, 1.0), (1.75, "yell", .3, .4)],
    "41": [(.10, "breath", .35, .25), (.47, "pop", .8), (.44, "cheer1", .60, .7), (.46, "whoosh2", .5), (.52, "cheer2", .45, .65), (.90, "land1", .5), (.98, "cloth", .5)],
    "42": [(.10, "breath", .4, .4), (.35, "heart", .7), (.91, "place3", 1.15), (.92, "shing", .36), (1.26, "whoosh3", .8), (1.34, "breath", .5, .2)],
    "37": [(.0, "breath", .5, .16), (.18, "thud", .9), (.20, "whoosh1", .7), (.21, "cloth", .4)],
    "38": [(.0, "breath", .5, .16), (.18, "thud", .9), (.20, "whoosh2", .7), (.21, "cloth", .4)],
    "39": [(.0, "boom", 1.5), (.0, "smack", .6), (.04, "slow", 1.0), (.10, "cloth", .5), (.8, "wind", .5), (1.25, "shing", .45), (2.90, "whoosh2", .8), (3.10, "whoosh1", .9), (3.32, "boom", 1.2), (3.32, "smack", .8), (3.32, "knockdown2", .7), (3.32, "place3", .7), (3.60, "cheer1", .50), (3.9, "cheer2", .35), (4.2, "wind", .35)],
}
# How much of the village is heard: cut, seconds into it, how loud. It holds its breath
# with them, and is gone when the sandal lands.
AIR = [("01", 0.0, .95), ("01", 2.2, .75), ("01", 3.6, .30), ("01", 4.5, .42), ("01", 5.05, .30), ("01", 5.35, .05), ("05", .22, .02), ("05", 1.2, .06), ("06", .0, .20), ("07", .0, .18), ("10", 1.2, .10), ("11", .0, .50)]
# Where the music draws back: cut, from, to.
HUSH = [("15", .34, 1.16), ("28", .1, 1.15), ("29", .15, 1.5), ("42", .1, 1.75)]


# Recordings: file in scripts/sound_sources, from and to in seconds, played at what speed.
TAKES = {
    "rooster": ("hens/Medium_rooster_crowing.ogg", 2.88, 5.45, 1.0), "hens": ("hens/Chickens_demanding_food.ogg", 5.55, 7.85, 1.0), "clucks": ("hens/Hen_announcing_shes_lain_an_egg.ogg", .02, 1.80, 1.0),
    "cluck": ("hens/Hen_announcing_shes_lain_an_egg.ogg", 2.98, 3.30, 1.0), "alarm": ("hens/Hen_announcing_shes_lain_an_egg.ogg", 4.40, 5.68, 1.06), "wings": ("hens/Hens_leaving_coop.ogg", 6.90, 7.50, 1.15),
    "giggle1": ("group_giggling.ogg", 2.20, 4.30, 1.12), "giggle2": ("group_giggling.ogg", .10, 1.10, 1.15),
    "cloth1": ("foley/cloth1.ogg", 0, .66, 1.0), "cloth2": ("foley/cloth2.ogg", 0, .42, 1.0), "cloth4": ("foley/cloth4.ogg", 0, .38, 1.0),
    "leather": ("foley/dropLeather.ogg", 0, .42, 1.1), "leather2": ("foley/handleSmallLeather2.ogg", 0, .31, 1.0), "tok": ("foley/bookPlace2.ogg", .03, .35, 1.12),
    "slap": ("thwack/thwack-01.wav", 0, .31, .86), "slap_low": ("thwack/thwack-05.wav", 0, .33, .90), "punch": ("hits/hit21.flac", .205, .70, .92), "heel": ("thwack/thwack-03.wav", 0, .16, .80), "tap": ("thwack/thwack-02.wav", 0, .21, 1.1),
    "snap": ("thwack/thwack-06.wav", 0, .36, 1.0), "drop1": ("thwack/thwack-08.wav", .01, .50, 1.05), "drop2": ("foley/bookPlace3.ogg", 0, .26, .85), "drop3": ("foley/bookPlace1.ogg", .04, .28, .95),
    "flick": ("swishes/swish-10.wav", 0, .12, .55), "thrust": ("swishes/swish-4.wav", 0, .15, .55), "grit": ("steps/Fantozzi-SandR2.flac", 0, .34, .55),
} | {f"sand{i + 1}": (f"steps/Fantozzi-Sand{step}.flac", 0, .30, .82) for i, step in enumerate(["R1", "L1", "R2", "L2", "R3", "L3"])}


def take(name):
    file, start, end, rate = TAKES[name]
    x = s.load(s.SOURCES / file)[int(start * RATE):int(end * RATE)]
    if file.startswith("hens"):  # the wind in the microphone
        x = s.biquad(x, "high", 320)
    return s.top(s.fade(s.speed(x, rate), 0.004, 0.05), 0.85)


def spin():
    """A sandal turning over and over in the air, coming at us: a beat of air for
    every turn, closer together and sharper as it comes."""
    out = s.silence(0.80)
    wind = s.biquad(s.noise(0.80), "band", lambda t: 520 + 1500 * (t / 0.8) ** 2, 1.1)
    at = 0.0
    for turn in [10, 7, 12, 9, 10, 8, 12, 13, 10, 12, 13, 10, 12, 13]:
        near = at / 0.70
        if near > 1.0:
            break
        beat = s.speed(s.load(s.SOURCES / f"swishes/swish-{turn}.wav"), 0.55 + 0.45 * near)
        s.add(out, s.biquad(beat, "high", 260), at, 0.10 + 0.90 * near ** 1.6)
        long = 0.105 - 0.045 * near
        start = int(at * RATE)
        puff = [v * math.sin(math.pi * i / (long * RATE)) ** 2 for i, v in enumerate(wind[start:start + int(long * RATE)])]
        s.add(out, puff, at, 0.45 + 1.4 * near ** 1.3)
        at += 0.098 - 0.045 * near
    return s.top(s.fade(out, 0.01, 0.03), 0.9)


# --- hens --------------------------------------------------------------------

def voice(seconds, pitch, loud, rough, seed):
    """A throat: a buzz at `pitch`, rasped, through a beak."""
    pick = random.Random(seed)
    buzz, phase, drift = [], 0.0, 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        drift += (pick.uniform(-1, 1) - drift) * 0.004
        phase = (phase + pitch(t / seconds) * (1 + 0.9 * drift) / RATE) % 1.0
        rasp = 1.0 - rough * (0.5 + 0.5 * math.sin(2 * math.pi * 78 * t))
        buzz.append(((1 - 2 * phase) + pick.uniform(-1, 1) * (0.12 + 0.5 * rough)) * loud(t / seconds) * rasp)
    out = [0.0] * len(buzz)
    for freq, q, gain in [(1050, 4, 1.0), (1750, 6, 0.55), (2900, 5, 0.5), (4300, 4, 0.18)]:
        for i, v in enumerate(s.biquad(buzz, "band", freq, q)):
            out[i] += v * gain
    return out


def bok(seed, base=330, long=0.085):
    return voice(long, lambda u: base * (1.25 - 0.5 * u), lambda u: min(1, u / 0.12) * (1 - u) ** 1.2, 0.15, seed)


def cluck(n):
    """Pok. Pok-pok."""
    out = s.silence(0.5)
    for i, (at, gain) in enumerate([[(0, 1.0)], [(0, .8), (.17, 1.0)], [(0, .6), (.13, .7), (.29, 1.0)]][n - 1]):
        s.add(out, bok(n * 10 + i, 300 + 25 * n + 12 * i), at, gain)
    return s.top(out, 0.8)


def squawk(n):
    """Bok-bok-bokAAAK!"""
    out = s.silence(0.95)
    at = 0.0
    for i in range([2, 0, 1][n - 1]):
        s.add(out, bok(n * 31 + i, 420, 0.07), at, 0.6)
        at += 0.095
    high = [760, 880, 690][n - 1]
    rise = lambda u: high * math.sin(math.pi / 2 * min(1.0, 0.35 + u / 0.30)) * (1.0 - 0.10 * u - 0.38 * max(0.0, (u - 0.70) / 0.30))
    s.add(out, voice([.48, .40, .52][n - 1], rise, lambda u: min(1, u / 0.05) * min(1, (1 - u) / 0.35), 0.55, n * 77), at, 1.0)
    return s.top(out, 0.85)


def flap():
    """Wings beating, faster than they need to."""
    out = s.silence(1.1)
    for i in range(8):
        puff = s.fade(s.noise(0.095), 0.03, 0.06)
        s.add(out, s.biquad(puff, "band", 420, 0.7), i * 0.125, 1.0 - i * 0.09)
        s.add(out, s.biquad(puff, "high", 2600), i * 0.125 + 0.02, 0.16 * (1.0 - i * 0.09))
    return s.top(out, 0.8)


# --- the rest ------------------------------------------------------------------

def boom():
    return s.top([a + b for a, b in zip(m.drum(120, 46, 1.1, 0.30), s.biquad(s.decayed(s.noise(1.1), 0.05), "low", 380))], 0.9)


def heart():
    out = s.silence(0.6)
    s.add(out, m.drum(88, 50, 0.3, 0.075), 0.0, 1.0)
    s.add(out, m.drum(78, 44, 0.3, 0.085), 0.19, 0.72)
    return s.top(out, 0.9)


def patter():
    """Many bare feet running."""
    out = s.silence(1.3)
    for i in range(17):
        s.add(out, s.step(i % 4), i * 0.068 + random.uniform(0, 0.02), random.uniform(0.4, 1.0))
    return s.top(out, 0.6)


def slide():
    grit = [v * (0.6 + 0.4 * random.random()) for v in s.noise(0.72)]
    return s.top(s.fade(s.biquad(grit, "band", lambda t: 1500 - 1100 * t, 0.8), 0.04, 0.45), 0.6)


def slow():
    """Time drawing out: a breath that sinks."""
    out = s.fade(s.biquad(s.noise(1.0), "band", lambda t: 900 - 620 * t, 1.6), 0.25, 0.5)
    s.add(out, s.fade([math.sin(2 * math.pi * (95 * t - 22 * t * t)) for t in (i / RATE for i in range(RATE))], 0.2, 0.6), 0.0, 0.35)
    return s.top(out, 0.55)


def dizzy():
    """Stars going round."""
    out = s.silence(0.9)
    for i in range(6):
        s.add(out, m.ping(m.hz(["E5", "G5", "A5"][i % 3]) * 2, 0.35, 0.09, [(1, 1.0, 1.0), (2.76, 0.2, 0.3)]), i * 0.125, 1.0 - i * 0.12)
    return s.top(out, 0.5)


def whoosh(n):
    """Something going past, quick (1), light (2) or long (3)."""
    long, low, high = [(.34, 380, 2300), (.24, 700, 3400), (.52, 260, 1500)][n - 1]
    air = s.biquad(s.noise(long), "band", lambda t: low + (high - low) * math.sin(math.pi * min(1.0, t / long)) ** 2, 1.3)
    return s.top([v * math.sin(math.pi * i / len(air)) ** 1.6 for i, v in enumerate(air)], 0.8)


def smack():
    """A sole landing flat: a crack, a slap, and a weight under it."""
    out = s.silence(0.5)
    s.add(out, s.biquad(s.decayed(s.noise(0.2), 0.012), "high", 1800), 0.0, 1.0)
    s.add(out, s.biquad(s.decayed(s.noise(0.3), 0.045), "band", 900, 0.8), 0.004, 1.2)
    s.add(out, m.drum(210, 62, 0.45, 0.10), 0.0, 0.9)
    return s.top(out, 0.95)


def thud():
    """A bare heel put down hard."""
    out = m.drum(105, 48, 0.4, 0.09)
    s.add(out, s.biquad(s.decayed(s.noise(0.3), 0.03), "low", 700), 0.0, 0.6)
    return s.top(out, 0.85)


def cloth():
    """A shirt snapping in the wind."""
    air = s.biquad(s.noise(0.32), "band", 1250, 0.6)
    return s.top(s.fade([v * (0.25 + 0.75 * max(0.0, math.sin(2 * math.pi * 21 * i / RATE)) ** 2) for i, v in enumerate(air)], 0.01, 0.22), 0.5)


def skid():
    """Bare soles ploughing through dry earth."""
    grit = [v * (0.45 + 0.55 * random.random() ** 2) for v in s.noise(0.62)]
    out = s.biquad(grit, "band", lambda t: 2300 - 1900 * t, 0.7)
    s.add(out, s.biquad(grit, "low", 320), 0.0, 0.5)
    return s.top(s.fade(out, 0.02, 0.40), 0.65)


def breath():
    """In through the nose, sharply, and out."""
    out = s.silence(0.62)
    s.add(out, s.fade(s.biquad(s.noise(0.22), "band", lambda t: 1500 + 2600 * t, 1.6), 0.08, 0.05), 0.0, 0.8)
    s.add(out, s.fade(s.biquad(s.noise(0.32), "band", lambda t: 1300 - 1500 * t, 1.3), 0.03, 0.26), 0.27, 1.0)
    return s.top(out, 0.45)


def pant():
    out = s.silence(1.0)
    for i in range(3):
        s.add(out, s.fade(s.biquad(s.noise(0.13), "band", 2100, 1.5), 0.05, 0.05), i * 0.31, 0.6)
        s.add(out, s.fade(s.biquad(s.noise(0.15), "band", 1000, 1.3), 0.02, 0.11), i * 0.31 + 0.15, 1.0)
    return s.top(out, 0.45)


def shing():
    """Light catching on something."""
    return s.top(m.ping(2637.0, 0.7, 0.16, [(1, 1.0, 1.0), (1.5, 0.5, 0.7), (2.76, 0.35, 0.4)]), 0.5)


def riser():
    """Drawn back, and back."""
    air = s.biquad(s.noise(0.58), "band", lambda t: 300 * 2 ** (t / 0.58 * 3.2), 2.0)
    return s.top([v * (i / len(air)) ** 2 for i, v in enumerate(air)], 0.7)


def wind():
    air = s.biquad(s.noise(2.6), "band", lambda t: 520 + 260 * math.sin(t * 2.6), 1.1)
    return s.top(s.fade(air, 0.7, 1.2), 0.45)


def pop():
    return s.top([math.sin(2 * math.pi * (260 * t + 900 * t * t)) * math.exp(-t / 0.05) for t in (i / RATE for i in range(int(0.2 * RATE)))], 0.6)


def made():
    out = {f"cluck{n}": cluck(n) for n in (1, 2, 3)} | {f"squawk{n}": squawk(n) for n in (1, 2, 3)}
    return out | {"flap": flap(), "boom": boom(), "heart": heart(), "patter": patter(), "slide": slide(), "slow": slow(), "dizzy": dizzy(), "smack": smack(), "thud": thud(), "cloth": cloth(), "skid": skid(),
                  "breath": breath(), "pant": pant(), "shing": shing(), "riser": riser(), "wind": wind(), "pop": pop(), "spin": spin()} | {name: take(name) for name in TAKES} | {f"whoosh{n}": whoosh(n) for n in (1, 2, 3)}


# --- the score -------------------------------------------------------------------

def play(mix, tune, at, beat, until, lead):
    last = None
    for name, beats in tune:
        long = min(beats * beat, until - at)
        if long <= 0.05:
            return
        if name != "-":
            lead(name, at, long * 0.92, last)
        last = name if name != "-" else None
        at += beats * beat


def score(path, at, end):
    mix = m.Mix(end + 0.5)
    flute = lambda gain: lambda name, t, long, last: m.suling(mix, name, t, long, last, gain)
    big = lambda t, loud: mix.add(m.cached("step", lambda: m.drum(130, 58, 0.7, 0.20)), t, loud, 0.0, 0.3)

    # An afternoon in the village: somebody's flute, and hardly anything else.
    beat = 0.4
    play(mix, m.TUNE_A, 0.15, beat, at["01"] + 3.35, flute(0.15))
    for t, chord in ((0.15, "C"), (1.75, "A")):
        high, top, _, _ = m.CHORD[chord]
        m.angklung(mix, high, t, beat * 1.8, 0.045, -0.5)
        m.angklung(mix, top, t + 2 * beat, beat * 1.8, 0.035, 0.5)

    # It stands: one chord. Then a shadow, and nothing at all until it lands.
    tok = at["01"] + 3.85
    for i, name in enumerate(["C4", "E4", "G4", "C5"]):
        m.angklung(mix, name, tok + 0.45 + i * 0.05, 0.62, 0.10, i * 0.3 - 0.45)

    # Feet: a low drum under every step they take, and more between them the nearer they are.
    m.gong(mix, at["06"] + 0.42, 0.24)
    steps = [at["07"] + t for t in (.02, .32, .62, .92, 1.22)] + [at["08"] + t for t in (.12, .42, .72, 1.02, 1.32)] + [at["09"] + t for t in (.02, .27, .50)] + [at["10"] + t for t in (.0, .15, .30)]
    for i, t in enumerate(steps):
        u = i / (len(steps) - 1)
        big(t, 0.14 + 0.34 * u)
        if i > 2:
            m.bass(mix, "A2" if i % 4 != 3 else "G2", t, 0.08 + 0.18 * u)
        if t >= at["08"]:
            m.kendang(mix, "k.kk" if t > at["09"] else "k.k.", t + 0.1, 0.05, 0.10 + 0.28 * u)
    m.angklung(mix, "E4", at["08"] + 0.1, 1.5, 0.05, -0.4)
    m.angklung(mix, "A4", at["08"] + 0.1, 1.5, 0.05, 0.4)
    m.gong(mix, at["10"] + 0.42, 0.28)
    roll(mix, at["10"] + 0.5, at["11"], 0.12, 0.6)

    # The chase: every cut is on the drums, and the big ones get one of their own.
    chase(mix, at["11"], at["18"], beat, m.CHORDS_B + m.CHORDS_A, m.TUNE_B + m.TUNE_A)
    chase(mix, at["18"], at["27"], beat, m.CHORDS_A + m.CHORDS_B, m.TUNE_A + m.TUNE_B, True)
    for cut in ("11", "13", "14", "16", "18", "19", "20", "22", "24", "25"):
        big(at[cut], 0.55)
    # Ketua winds up; the drums run together, and stop. Only a heart, until it lands.
    roll(mix, at["27"], at["28"] - 0.2, 0.35, 0.9)
    m.gong(mix, at["29"], 0.60)

    # Two left, and eyes all round. Only a flute, far away; then they set their feet.
    m.suling(mix, "E4", at["30"] + 0.10, 0.85, None, 0.11, -0.3)
    m.suling(mix, "G4", at["30"] + 1.05, 0.70, "E4", 0.12, -0.3)
    big(at["30"] + 1.96, 0.9)
    m.gong(mix, at["30"] + 1.96, 0.45)
    m.kendang(mix, "D.TTD", at["30"] + 2.1, 0.1, 0.5)
    for cut, loud in (("31", .6), ("32", .7), ("33", .8)):
        big(at[cut], loud)
        m.kendang(mix, "D.TTd.", at[cut], 0.1, 0.5)
    roll(mix, at["33"] + 0.3, at["34"], 0.4, 0.8)

    # Off they go again, higher; the tune goes on while the stack goes up.
    last = [("G5", .5), ("G5", .5), ("E5", .5), ("D5", .5), ("E5", 1), ("C5", .5), ("D5", .5), ("E5", .5), ("G5", .5), ("A5", .5), ("G5", .5), ("D5", 2), ("E5", .5), ("G5", .5), ("A5", 2), ("C5", .5), ("D5", .5), ("E5", 1), ("G5", 1)]
    chase(mix, at["34"], at["42"], 0.36, ["C", "G", "A", "G", "C", "G"], last, True)
    for cut in ("34", "40", "41"):
        big(at[cut], 0.65)
    m.gong(mix, at["41"] + 0.44, 0.35)
    # The last sandal: nothing but a heart. Then two drums, one for each of them.
    for i, name in enumerate(["C5", "E5", "G5"]):
        m.angklung(mix, name, at["42"] + 0.93 + i * 0.05, 0.45, 0.13, i * 0.4 - 0.4)
    roll(mix, at["42"] + 1.35, at["37"], 0.15, 0.6)
    for cut in ("37", "38"):
        big(at[cut] + 0.18, 0.8)
        m.gong(mix, at[cut] + 0.18, 0.25)

    # Up, and time stops.
    leap = at["39"]
    drop = leap + 3.32
    m.gong(mix, leap, 0.60)
    big(leap, 0.9)
    long = (drop - leap - 0.25) / 4
    play(mix, [("E5", 1), ("G5", 1), ("A5", .75), ("G5", .25), ("D5", 1)], leap + 0.20, long, drop - 0.05, flute(0.24))
    for i, chord in enumerate(["C", "A", "A", "G"]):
        high, top, root, _ = m.CHORD[chord]
        t = leap + 0.20 + i * long
        for name, pan in ((high, -0.5), (top, 0.5)):
            m.angklung(mix, name, t, long, 0.08 + 0.03 * i, pan)
        m.bass(mix, root, t, 0.35)
        big(t, 0.45 + 0.08 * i)
    roll(mix, drop - 0.7, drop, 0.1, 0.85)

    # The name.
    m.gong(mix, drop, 0.65)
    for i, name in enumerate(["G4", "C5", "D5", "E5", "G5"]):
        m.saron(mix, name, drop + i * 0.08, 0.32, -0.4 + i * 0.2)
    for i, name in enumerate(["C4", "E4", "G4", "C5"]):
        m.angklung(mix, name, drop + 0.4, 1.7, 0.18, i * 0.3 - 0.45)
    m.kendang(mix, "D.T.TTD.", drop, 0.08, 0.7)
    play(mix, [("E5", .5), ("G5", .5), ("A5", .5), ("G5", .5), ("C5", 4)], drop + 0.4, 0.40, end - 0.4, flute(0.18))
    m.gong(mix, drop + 1.6, 0.35)
    m.write(path, mix, 0.80)


def roll(mix, start, end, low, high):
    """Kendang, faster and louder up to `end`."""
    t = start
    while t < end - 0.03:
        u = (t - start) / (end - start)
        m.kendang(mix, "Td"[int(u * 40) % 2], t, 1.0, low + (high - low) * u)
        t += 0.105 - 0.045 * u


def chase(mix, start, end, beat, chords, tune, hard=False):
    t = start
    for bar, chord in enumerate(chords):
        high, top, root, fifth = m.CHORD[chord]
        for i in range(16):
            now = t + i * beat / 4
            if now >= end:
                break
            m.kendang(mix, ("D.kTd.TkD.kTdkTT" if bar % 4 == 3 else "D.kTd.TkDdk.T.kk")[i], now, 1.0, 0.55)
            if hard and i % 2 == 0:  # a low drum running under it
                mix.add(m.cached("run", lambda: m.drum(150, 72, 0.3, 0.075)), now, 0.42 if i % 8 == 0 else 0.26, 0.0, 0.1)
            if i % 4 == 0:
                m.bass(mix, (root, fifth)[i // 4 % 2], now, 0.36)
                mix.add(m.noise_hit(0.06, 0.022, 0.95, 0.55), now, 0.09, 0.35, 0.12)
            if i % 2 == 0:
                m.saron(mix, (high, top)[i // 2 % 2][0] + "5", now, 0.06, 0.55)
            if i in (4, 12):
                m.angklung(mix, high, now, beat * 0.45, 0.085, -0.45)
                m.angklung(mix, top, now, beat * 0.45, 0.07, 0.45)
        t += 4 * beat
    def lead(name, at, long, _last):
        m.angklung(mix, name, at, long, 0.20, 0.0)
        m.saron(mix, name, at, 0.15, -0.2)
    play(mix, tune, start, beat, end, lead)


# --- together ----------------------------------------------------------------------

def store(path, *sides):
    sides = [s.fade(x, 0.002, 0.01) for x in sides]
    with wave.open(str(path), "wb") as f:
        f.setnchannels(len(sides))
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(int(max(-1, min(1, v)) * 32767).to_bytes(2, "little", signed=True) for all in zip(*sides) for v in all))


def yard(seed):
    """What comes back from the houses: a few walls, then a murmur."""
    pick = random.Random(seed)
    out = s.biquad([pick.uniform(-1, 1) * 0.10 * math.exp(-i / RATE / 0.16) * min(1.0, i / RATE / 0.05) for i in range(int(0.75 * RATE))], "low", 2600)
    for at, gain in ((.031, .50), (.067, .34), (.118, .42), (.196, .22)):
        out[int((at + pick.uniform(0, .009)) * RATE)] += gain
    return s.top(s.biquad(out, "low", 4200), 0.8)


def effects(folder):
    random.seed(5)
    for name, x in made().items():
        store(folder / f"{name}.wav", x)
    store(folder / "yard.wav", yard(1), yard(2))


def line(points):
    """An expression in t for a level that goes straight from point to point."""
    out = f"{points[-1][1]}"
    for (t0, a), (t1, b) in reversed(list(zip(points, points[1:]))):
        out = f"if(lt(t,{t1:.3f}),{a}+({b - a:.3f})*(t-{t0:.3f})/{t1 - t0:.3f},{out})"
    return out


def sides(where):
    """How much of it is heard left and right."""
    angle = (where + 1) * math.pi / 4
    return math.sqrt(2) * math.cos(angle), math.sqrt(2) * math.sin(angle)


def mix(folder, starts, end):
    """Writes sound.wav into `folder`. `starts` says when each cut begins."""
    with ProcessPoolExecutor(2) as pool:
        for one in [pool.submit(effects, folder), pool.submit(score, folder / "score.wav", starts, end)]:
            one.result()
    inputs = ["-stream_loop", "2", "-i", str(GAME / "ambience.wav"), "-i", str(folder / "score.wav"), "-i", str(folder / "yard.wav")]
    hush = "*".join(f"(1-0.62*min(1,max(0,min((t-{starts[shot] + a:.3f})/0.15,({starts[shot] + b:.3f}-t)/0.25))))" for shot, a, b in HUSH)
    form = "aresample=48000,aformat=channel_layouts=stereo"
    air = line([(starts[shot] + at, loud) for shot, at, loud in AIR])
    graph = f"[0]atrim=0:{end:.3f},{form},volume='{air}':eval=frame,afade=t=out:st={end - 0.8:.3f}:d=0.8[a0];[1]{form},volume='0.72*{hush}':eval=frame[a1];"
    n = 2
    for shot, cues in CUES.items():
        for at, name, loud, *more in cues:
            how = more[0] if more and isinstance(more[0], dict) else {"long": more[0]} if more else {}
            path = folder / f"{name}.wav"
            inputs += ["-i", str(path if path.exists() else GAME / f"{name}.wav")]
            far, where = how.get("far", 0.0), how.get("pan", 0.0)
            steps = ["aresample=48000,aformat=channel_layouts=mono"]
            if "pitch" in how:
                steps.append(f"asetrate={48000 * how['pitch']:.0f},aresample=48000")
            if "long" in how:
                steps.append(f"atrim=0:{how['long']},afade=t=out:st={max(0, how['long'] - 0.15):.3f}:d=0.15")
            if far:
                steps.append(f"lowpass=f={16000 * (2200 / 16000) ** far:.0f}")
            left, right = sides(where if not isinstance(where, tuple) else where[0])
            if isinstance(where, tuple):
                left2, right2 = sides(where[1])
                steps.append(f"aeval='val(0)*({left:.3f}+({left2 - left:.3f})*min(1,t/{where[2]}))|val(0)*({right:.3f}+({right2 - right:.3f})*min(1,t/{where[2]}))':c=stereo")
            else:
                steps.append(f"pan=stereo|c0={left:.3f}*c0|c1={right:.3f}*c0")
            steps.append(f"volume={loud * 0.8:.3f},adelay={round((starts[shot] + at) * 1000)}:all=1,asplit[d{n}][e{n}];[d{n}]volume={1 - 0.6 * far:.2f}[a{n}];[e{n}]volume={ECHO * (1 + 2.5 * far):.3f}[w{n}]")
            graph += f"[{n + 1}]" + ",".join(steps) + ";"
            n += 1
    graph += "".join(f"[w{i}]" for i in range(2, n)) + f"amix=inputs={n - 2}:normalize=0[toyard];[toyard][2]afir[back];"
    graph += "".join(f"[a{i}]" for i in range(n)) + f"[back]amix=inputs={n + 1}:normalize=0,alimiter=limit=0.89:level=0,apad,atrim=0:{end:.3f},afade=t=out:st={end - 0.5:.3f}:d=0.5[out]"
    subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex", graph, "-map", "[out]", str(folder / "sound.wav")], check=True)
