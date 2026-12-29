"""The sound of the opening film: a score played on the instruments of
scripts/make_music.py, recordings from scripts/sound_sources (docs/assets.md says
whose), the game's own effects, and what is made here. Nothing in it is recorded
for the film."""
import functools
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
    "11": [(.20, "shout", .55, {"pan": -.1}), (.27, "shriek", .36, {"pan": .4}), (.42, "call2", .26, {"pan": -.45, "pitch": 1.1}), (.30, "wings", .40, {"pan": (-.8, -.5, .6)}), (.36, "alarm", .42, {"pan": .65, "long": .9}), (.92, "wings", .30, {"pan": .55, "pitch": 1.15}),
           (.36, "feet5", .60, {"pan": (-.1, .6, 1.5)}), (1.30, "zip", .42, {"pan": (-.3, .7, .3)}), (1.31, "cloth1", .22, {"pan": -.3}), (1.50, "cluck", .22, {"pan": -.5})],
    "13": [(.0, "feet5", .95), (.06, "wail", .38, {"pan": -.55}), (.40, "shriek", .32, {"pan": .5, "pitch": .9}), (.62, "call1", .30, {"pan": .1, "pitch": 1.08, "long": .5})],
    "14": [(.05, "cloth1", .35), (.29, "hup", .45, {"pan": .1, "pitch": 1.05}), (.34, "hurl", .62, {"pan": (.3, -.2, .2)}), (.38, "snap", .22)],
    "15": [(.04, "drag1", .55, {"pan": (-.3, .1, .4), "long": .6}), (.30, "slow", .28), (.45, "by_slow", 1.0, {"pan": (-.9, .8, 1.15)}), (.55, "heart", .60), (1.10, "heart", .45), (1.36, "cloth2", .40, {"pan": .1}), (1.62, "sand4", .30), (1.66, "giggle2", .22, {"pan": .05, "long": .32, "pitch": 1.05})],
    "16": [(.05, "cloth2", .40, {"pan": -.1}), (.29, "hup", .42, {"pitch": .84}), (.34, "hurl", .62, {"pan": (-.4, .2, .2), "pitch": .85}), (.38, "tap", .25)],
    "17": [(.0, "feet1", .45, {"long": .25, "pan": .2}), (.26, "heel", .60, {"pan": .2}), (.26, "sand2", .45, {"pan": .2}), (.28, "hup", .32, {"pan": .2, "pitch": 1.2}), (.34, "by_low", .95, {"pan": (-.9, .8, 1.0)}), (.70, "heart", .35), (1.21, "heel", .70, {"pan": .2}), (1.21, "sand3", .60, {"pan": .2}), (1.46, "hey", .34, {"pan": .2, "pitch": 1.12})],
    "18": [(.0, "feet1", .60, {"pan": (-.4, .3, 1.4)}), (.09, "zip", .32, {"pan": (-.2, .7, .4), "pitch": 1.2}), (.52, "catch", .50, {"pan": .7}), (.52, "tap", .25, {"pan": .7, "pitch": 1.15}), (.74, "call3", .28, {"pan": .7, "far": .3, "pitch": .92}), (1.22, "zip", .40, {"pan": (.6, .1, .3), "pitch": .75})],
    "19": [(.02, "giggle1", .26, {"pan": -.6, "far": .2, "long": .9, "pitch": .9}), (.10, "zip", .28, {"pan": (-.6, .3, .25), "pitch": 1.35}), (.34, "catch", .48, {"pan": .5}), (.16, "sand1", .35), (.47, "zip", .30, {"pan": (.5, .1, .25), "pitch": .95}), (.53, "sand5", .35), (.71, "catch", .52, {"pan": -.4, "pitch": .9}), (.62, "sand2", .28, {"pan": -.2})],
    "20": [(.10, "heel", .55), (.10, "sand4", .45), (.13, "hup", .34, {"pitch": 1.14}), (.20, "hurl", .45, {"pan": .8, "far": .2}), (.42, "slap", 1.25, {"pitch": 1.08}), (.42, "slap_low", .80), (.42, "punch", .70), (.42, "boom", .45), (.47, "wail", .46, {"pan": (.0, -.2, .6)}), (.72, "cloth1", .32, {"pan": .1}),
           (1.23, "body", .85, {"pan": .1}), (1.25, "drag2", .40, {"pan": .1, "long": .45}), (1.48, "drop2", .22, {"pan": .85, "far": .5}), (1.45, "dizzy", .12, {"pan": .2})],
    "22": [(.0, "feet1", .55, {"long": .4}), (.35, "tap", .50, {"pan": -.1}), (.35, "cloth1", .45, {"pitch": 1.15}), (.38, "drag1", .75, {"pan": -.3, "long": .8}), (.44, "hey", .42, {"pan": .3}), (.76, "drag2", .50, {"pan": .3, "long": .45}), (.82, "call2", .28, {"pan": .3, "pitch": 1.15, "long": .5}),
           (1.13, "snap", .42, {"pan": .1}), (1.15, "cloth1", .40, {"pan": .4, "pitch": .9})],
    "24": [(.06, "sand2", .40), (.06, "by_quick", .85, {"pan": (.9, -.9, .40)}), (.40, "hurl", .38, {"pan": .85, "far": .25, "pitch": 1.1}), (.64, "slap", 1.30, {"pitch": .93}), (.64, "slap_low", .85, {"pitch": 1.1}), (.64, "punch", .75, {"pitch": 1.12}), (.64, "boom", .45), (.69, "shriek", .36, {"pan": -.2}),
           (.86, "cloth2", .35, {"pan": -.2}), (1.17, "body", .80, {"pan": -.2, "pitch": .92}), (1.18, "drag1", .35, {"pan": -.1, "long": .4}), (1.40, "drop3", .25, {"pan": .8, "far": .4}), (1.42, "dizzy", .12, {"pan": -.2})],
    "25": [(.0, "drag2", .85, {"pan": (.5, .1, .8)}), (.06, "hup", .24, {"pan": .3, "pitch": 1.02}), (.78, "leather", .35, {"pan": -.1}), (.87, "tok", .62), (.87, "place1", .28), (1.08, "leather2", .32), (1.22, "tok", .55, {"pitch": 1.12}), (1.22, "place2", .25), (1.44, "giggle2", .22, {"pan": .2, "long": .3, "pitch": .92})],
    "27": [(.02, "cloth2", .40), (.08, "riser", .42), (.45, "heel", 1.0), (.45, "sand6", .55), (.50, "call1", .52, {"pitch": .80, "long": .55}), (.56, "hurl", .95, {"pan": (.4, -.3, .25), "pitch": .8}), (.62, "snap", .42), (.62, "boom", .38)],
    "28": [(.0, "ride", .34), (.12, "heart", .66), (.62, "heart", .80)],
    "29": [(.0, "slap", 1.70, {"pitch": .90}), (.0, "slap_low", 1.20, {"pitch": .92}), (.0, "punch", 1.20, {"pitch": .90}), (.0, "boom", .95), (.03, "knockdown2", .55, {"far": .1}), (.10, "wail", .42, {"pan": .3, "pitch": .93}), (.40, "drop2", .30, {"pan": -.6, "pitch": 1.1}), (.94, "body", .62, {"pan": .5}), (.96, "drag1", .28, {"pan": .5, "long": .4}),
           (1.14, "drop1", .36, {"pan": -.8}), (1.30, "dizzy", .13, {"pan": .5}), (1.52, "cluck", .17, {"pan": -.7, "far": .5})],
    "30": [(.05, "pant", .20), (.10, "heart", .55), (.36, "sand1", .20, {"pan": -.8, "far": .3}), (.62, "sand4", .20, {"pan": .8, "far": .3}), (.80, "heart", .65), (1.10, "sand3", .22, {"pan": -.7, "far": .2}), (1.40, "heart", .75), (1.45, "sand5", .22, {"pan": .7, "far": .2}), (1.78, "drag1", .35, {"long": .3}),
           (1.95, "heel", 1.05), (1.95, "sand2", .65, {"pan": -.4}), (1.96, "sand6", .65, {"pan": .4}), (1.96, "boom", .38), (1.97, "snap", .25), (2.0, "hey", .48, {"pan": -.2, "pitch": .95}), (2.02, "hup", .42, {"pan": .3, "pitch": 1.2})],
    "31": [(.0, "snap", .38, {"pitch": .85}), (.0, "boom", .40), (.10, "shing", .15, {"pan": -.2}), (.04, "shout", .34, {"long": .42, "pitch": .95})],
    "32": [(.0, "snap", .42), (.0, "boom", .45), (.10, "shing", .15, {"pan": .3})],
    "33": [(.0, "feet5", .60), (.12, "cloth1", .40, {"pan": (.0, -.6, .2)}), (.16, "call1", .62, {"pitch": .82}), (.20, "tap", .30, {"pan": -.4})],
    "34": [(.0, "feet1", .62, {"long": .5}), (.05, "feet1", .35, {"pan": -.6, "long": .9, "pitch": 1.1}), (.33, "hurl", .32, {"pan": .9, "far": .45}), (.46, "hup", .36, {"pitch": 1.12, "pan": .1}), (.52, "oil", .60, {"pan": .3}), (.45, "by_near", 1.0, {"pan": (.95, -.95, 1.25)}), (1.24, "drag2", .75, {"pan": (-.7, -.3, .5), "long": .65}),
           (1.28, "heel", .62, {"pan": .45}), (1.28, "sand3", .50, {"pan": .45}), (1.56, "call3", .28, {"pan": .7, "pitch": .84, "far": .15}), (1.68, "feet1", .60, {"pan": (.1, .5, .6), "long": .7})],
    "40": [(.0, "feet1", .55, {"long": .4, "pan": .1}), (.20, "drag1", .85, {"pan": (-.8, -.4, .5), "long": .7}), (.36, "leather", .45, {"pan": -.4}), (.46, "leather2", .40, {"pan": -.4}), (.70, "heel", .50, {"pan": .4}), (.70, "sand5", .40, {"pan": .4}), (1.14, "tok", .66, {"pan": -.1}), (1.14, "place1", .28, {"pan": -.1}),
           (1.32, "leather2", .30, {"pan": -.1}), (1.52, "tok", .60, {"pan": -.1, "pitch": 1.12}), (1.52, "place2", .25, {"pan": -.1}), (1.30, "feet5", .36, {"pan": (.9, .6, .8), "far": .35, "long": .9}), (1.72, "call1", .30, {"pan": .8, "pitch": .84, "far": .35, "long": .5})],
    "41": [(.44, "shout", .55, {"pitch": 1.05}), (.45, "call2", .42, {"pan": -.5, "pitch": 1.08}), (.47, "shriek", .32, {"pan": .5}), (.44, "crowd", .42, {"long": .8}), (.46, "pop", .28), (.92, "heel", .35, {"pan": .4}), (.98, "sand1", .35, {"pan": -.4})],
    "42": [(.30, "heart", .50), (.66, "leather2", .42, {"pan": -.1}), (.92, "tok", .80), (.92, "place3", .40), (1.12, "giggle2", .20, {"pan": -.4, "long": .22, "pitch": 1.1})],
    "37": [(.17, "heel", .95), (.17, "sand2", .60), (.20, "hey", .44, {"pitch": .80}), (.22, "hurl", .38, {"pan": (-.3, .3, .3), "pitch": .7})],
    "38": [(.17, "heel", .95, {"pitch": 1.1}), (.17, "sand4", .60), (.20, "hup", .48, {"pitch": 1.05}), (.24, "cloth1", .40, {"pitch": 1.15})],
    "39": [(.0, "slap_low", .55), (.0, "boom", 1.0), (.04, "crowd", .50, {"far": .25, "pitch": .8}), (.10, "slow", .45), (.70, "wind", .30), (1.27, "shing", .17, {"pan": .6}), (2.55, "spin", .55, {"pan": (.9, .05, .75)}), (3.32, "drop1", .75), (3.32, "snap", .70), (3.32, "boom", .95),
           (3.55, "cheer1", .46), (3.70, "shriek", .22, {"pan": -.6, "far": .2}), (4.05, "call2", .20, {"pan": .6, "far": .2, "pitch": 1.1}), (4.62, "rooster", .26, {"pan": -.7, "far": .85}), (5.05, "giggle1", .24, {"pan": .4, "far": .3})],
}
# How much of the village is heard: cut, seconds into it, how loud. It holds its breath
# with them, and is gone when the sandal lands.
AIR = [("01", 0.0, .95), ("01", 2.2, .75), ("01", 3.6, .30), ("01", 4.5, .42), ("01", 5.05, .30), ("01", 5.35, .05), ("05", .22, .02), ("05", 1.2, .06), ("06", .0, .20), ("07", .0, .18), ("10", 1.2, .10),
       ("11", .8, .25), ("15", .2, .22), ("15", .5, .05), ("15", 1.2, .05), ("16", .0, .20), ("27", .2, .20), ("28", .0, .02), ("29", 1.0, .04), ("30", .1, .55), ("30", 1.8, .45), ("31", .0, .12), ("41", .0, .25), ("42", .2, .30), ("42", 1.25, .04), ("39", .3, .06), ("39", 3.4, .25), ("39", 5.0, .70), ("39", 7.2, .70)]
# And how loud the music is: it makes room for whatever matters more.
MUSIC = [("01", 0.0, .72), ("11", .0, .72), ("11", .4, .50), ("15", .10, .46), ("15", .40, .10), ("15", 1.15, .10), ("15", 1.40, .48), ("17", .35, .50), ("17", .55, .20), ("17", 1.05, .20), ("17", 1.25, .50), ("20", .36, .52), ("20", .42, .06), ("20", .85, .08), ("20", 1.30, .42),
         ("24", .58, .50), ("24", .64, .06), ("24", 1.10, .08), ("24", 1.55, .40), ("25", 1.5, .46), ("27", .9, .72), ("28", .05, .20), ("28", 1.15, .10), ("29", .0, .55), ("30", .0, .72), ("34", .0, .68), ("34", .50, .46), ("34", 1.10, .42), ("34", 1.60, .56), ("40", 1.0, .46), ("41", .40, .46), ("41", .46, .72),
         ("42", .0, .55), ("42", .20, .26), ("42", 1.25, .30), ("37", .0, .70), ("39", .0, .80), ("39", 7.2, .80)]


KIDS = "kids_on_playground.ogg"
# Recordings: file in scripts/sound_sources, from and to in seconds, played at what speed.
TAKES = {
    "rooster": ("hens/Medium_rooster_crowing.ogg", 2.88, 5.45, 1.0), "hens": ("hens/Chickens_demanding_food.ogg", 5.55, 7.85, 1.0), "clucks": ("hens/Hen_announcing_shes_lain_an_egg.ogg", .02, 1.80, 1.0),
    "cluck": ("hens/Hen_announcing_shes_lain_an_egg.ogg", 2.98, 3.30, 1.0), "alarm": ("hens/Hen_announcing_shes_lain_an_egg.ogg", 4.40, 5.68, 1.06), "wings": ("hens/Hens_leaving_coop.ogg", 6.90, 7.50, 1.15),
    "giggle1": ("group_giggling.ogg", 2.20, 4.30, 1.12), "giggle2": ("group_giggling.ogg", .10, 1.10, 1.15),
    "cloth1": ("foley/cloth1.ogg", 0, .66, 1.0), "cloth2": ("foley/cloth2.ogg", 0, .42, 1.0), "cloth4": ("foley/cloth4.ogg", 0, .38, 1.0),
    "leather": ("foley/dropLeather.ogg", 0, .42, 1.1), "leather2": ("foley/handleSmallLeather2.ogg", 0, .31, 1.0), "tok": ("foley/bookPlace2.ogg", .078, .35, 1.12),
    "slap": ("thwack/thwack-01.wav", 0, .31, .86), "slap_low": ("thwack/thwack-05.wav", 0, .33, .90), "punch": ("hits/hit21.flac", .205, .70, .92), "heel": ("thwack/thwack-03.wav", 0, .16, .80), "tap": ("thwack/thwack-02.wav", 0, .21, 1.1),
    "snap": ("thwack/thwack-06.wav", 0, .36, 1.0), "drop1": ("thwack/thwack-08.wav", .01, .50, 1.05), "drop2": ("foley/bookPlace3.ogg", 0, .26, .85), "drop3": ("foley/bookPlace1.ogg", .04, .28, .95),
    "flick": ("swishes/swish-10.wav", 0, .12, .55), "thrust": ("swishes/swish-4.wav", 0, .15, .55), "grit": ("steps/Fantozzi-SandR2.flac", 0, .34, .55),
    # Children: single voices out of a whole playground.
    "shout": (KIDS, .02, .66, 1.0), "shriek": (KIDS, 1.20, 1.92, 1.0), "crowd": (KIDS, 1.95, 3.60, 1.0), "wail": (KIDS, 26.90, 27.60, 1.0), "call1": (KIDS, 31.40, 31.95, 1.0), "call2": (KIDS, 22.93, 23.50, 1.0), "call3": (KIDS, 36.13, 36.78, 1.0),
    "hey": (KIDS, 32.25, 32.78, 1.0), "hup": (KIDS, 45.55, 46.08, 1.0),
} | {f"sand{i + 1}": (f"steps/Fantozzi-Sand{step}.flac", 0, .30, .82) for i, step in enumerate(["R1", "L1", "R2", "L2", "R3", "L3"])}


@functools.cache
def raw(file):
    return s.load(s.SOURCES / file)


def take(name):
    file, start, end, rate = TAKES[name]
    x = raw(file)[int(start * RATE):int(end * RATE)]
    if file.startswith("hens"):  # the wind in the microphone
        x = s.biquad(x, "high", 320)
    if file == KIDS:  # and the traffic behind the playground
        x = s.biquad(s.biquad(x, "high", 620), "high", 620)
        return s.top(s.fade(x, 0.03, 0.14), 0.85)
    return s.top(s.fade(s.speed(x, rate), 0.004, 0.05), 0.85)


# --- sandals in the air, and feet on the ground ----------------------------------

def flight(seed, long, near_at, turning, pitch, spread=0.16, falls=0.22):
    """A sandal turning over and over in the air: a beat of air for every turn, loudest
    when it is nearest, and lower once it has gone by."""
    pick = random.Random(seed)
    out = s.silence(long + 0.1)
    wind = s.biquad([pick.uniform(-1, 1) for _ in range(len(out))], "band", lambda t: pitch * (1500 if t < near_at else 1050) + 300 * math.exp(-((t - near_at) / spread) ** 2), 1.1)
    at = 0.0
    while at < long:
        off = (at - near_at) / spread
        near = 1.0 / (1.0 + off * off)
        rate = pitch * (0.72 + 0.28 * near) * (1.0 if at < near_at else 1.0 - falls)
        beat = s.speed(raw(f"swishes/swish-{pick.choice([7, 8, 9, 10, 10, 12, 12, 13])}.wav"), rate)
        s.add(out, s.biquad(beat, "high", 220), at, near * pick.uniform(0.8, 1.0))
        n = int(turning * 0.9 * RATE)
        start = int(at * RATE)
        s.add(out, [v * math.sin(math.pi * i / n) ** 2 for i, v in enumerate(wind[start:start + n])], at, 1.5 * near)
        at += turning * pick.uniform(0.94, 1.06)
    return s.top(s.fade(out, 0.02, 0.06), 0.9)


def spin():
    """The one that breaks the stack, all the way in: closer together and sharper as it comes."""
    pick = random.Random(4)
    out = s.silence(0.80)
    wind = s.biquad([pick.uniform(-1, 1) for _ in range(len(out))], "band", lambda t: 520 + 1500 * (t / 0.8) ** 2, 1.1)
    at = 0.0
    for turn in [10, 7, 12, 9, 10, 8, 12, 13, 10, 12, 13, 10, 12, 13]:
        near = at / 0.70
        if near > 1.0:
            break
        beat = s.speed(raw(f"swishes/swish-{turn}.wav"), 0.55 + 0.45 * near)
        s.add(out, s.biquad(beat, "high", 260), at, 0.10 + 0.90 * near ** 1.6)
        long = 0.105 - 0.045 * near
        start = int(at * RATE)
        s.add(out, [v * math.sin(math.pi * i / (long * RATE)) ** 2 for i, v in enumerate(wind[start:start + int(long * RATE)])], at, 0.45 + 1.4 * near ** 1.3)
        at += 0.098 - 0.045 * near
    return s.top(s.fade(out, 0.01, 0.03), 0.9)


def hurl():
    """An arm and a sandal coming round."""
    out = s.silence(0.34)
    air = s.biquad(s.noise(0.26), "band", lambda t: 650 + 2300 * math.sin(math.pi * min(1.0, t / 0.26)) ** 2, 1.2)
    s.add(out, [v * math.sin(math.pi * i / len(air)) ** 2 for i, v in enumerate(air)], 0.0, 1.0)
    s.add(out, s.speed(raw("swishes/swish-9.wav"), 0.62), 0.02, 0.45)
    return s.top(out, 0.85)


def feet(seed, long, children, pace):
    """Bare feet running on dry earth."""
    pick = random.Random(seed)
    out = s.silence(long + 0.3)
    for child in range(children):
        at = pick.uniform(0, pace)
        own, size = pick.uniform(0.9, 1.1), pick.uniform(0.55, 1.0) if child else 1.0
        while at < long:
            hard = pick.uniform(0.7, 1.0) * size
            s.add(out, s.speed(raw(f"steps/Fantozzi-Sand{pick.choice(['L1', 'L2', 'L3', 'R1', 'R2', 'R3'])}.flac")[:int(0.16 * RATE)], own * pick.uniform(0.95, 1.1)), at, 0.55 * hard)
            s.add(out, s.speed(raw("thwack/thwack-03.wav"), own * pick.uniform(0.75, 0.95)), at, 0.60 * hard)
            at += pace * own * pick.uniform(0.95, 1.05)
    return s.top(s.fade(out, 0.01, 0.15), 0.8)


def drag(seed, long):
    """Soles and knees ploughing through it: the same earth, in crumbs."""
    pick = random.Random(seed)
    out = s.silence(long + 0.15)
    at = 0.0
    while at < long:
        earth = raw(f"steps/Fantozzi-Sand{pick.choice(['L1', 'L2', 'R1', 'R2', 'R3'])}.flac")
        start = pick.randrange(int(0.02 * RATE), int(0.20 * RATE))
        crumb = s.fade(s.speed(earth[start:start + int(0.075 * RATE)], pick.uniform(0.55, 0.85)), 0.02, 0.04)
        s.add(out, crumb, at, pick.uniform(0.6, 1.0) * (1.0 - 0.75 * at / long))
        at += 0.022
    return s.top(s.fade(out, 0.03, 0.15), 0.8)


def body():
    """Somebody landing on the ground, softest part first."""
    out = s.silence(0.6)
    s.add(out, s.speed(raw("hits/hit21.flac")[int(0.205 * RATE):int(0.60 * RATE)], 0.72), 0.0, 0.9)
    s.add(out, s.speed(raw("steps/Fantozzi-SandR2.flac"), 0.62), 0.01, 0.40)
    s.add(out, s.speed(raw("foley/cloth1.ogg"), 0.9), 0.0, 0.5)
    return s.top(s.fade(out, 0.003, 0.2), 0.85)


def oil():
    """A hand and a foot on an empty oil drum."""
    out = m.ping(148.0, 0.75, 0.16, [(1, 1.0, 1.0), (1.59, 0.7, 0.7), (2.41, 0.5, 0.45), (3.73, 0.3, 0.25), (5.1, 0.2, 0.15)])
    s.add(out, raw("thwack/thwack-02.wav"), 0.0, 0.5)
    return s.top(out, 0.8)


# --- the rest ------------------------------------------------------------------

def boom():
    return s.top([a + b for a, b in zip(m.drum(120, 46, 1.1, 0.30), s.biquad(s.decayed(s.noise(1.1), 0.05), "low", 380))], 0.9)


def heart():
    out = s.silence(0.6)
    s.add(out, m.drum(88, 50, 0.3, 0.075), 0.0, 1.0)
    s.add(out, m.drum(78, 44, 0.3, 0.085), 0.19, 0.72)
    return s.top(out, 0.9)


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
    return {"boom": boom(), "heart": heart(), "slow": slow(), "dizzy": dizzy(), "pant": pant(), "shing": shing(), "riser": riser(), "wind": wind(), "pop": pop(), "spin": spin(), "body": body(), "oil": oil(), "hurl": hurl(), "zip": flight(16, 0.20, 0.08, 0.042, 1.15, 0.06), "feet1": feet(1, 1.4, 1, 0.165), "feet5": feet(2, 1.9, 5, 0.17), "drag1": drag(3, 0.8), "drag2": drag(4, 0.9),
                  "by_slow": flight(11, 1.25, 0.52, 0.135, 0.52, 0.30, 0.15), "by_low": flight(12, 1.0, 0.46, 0.105, 0.62, 0.26, 0.18), "by_quick": flight(13, 0.42, 0.17, 0.050, 0.95, 0.09), "by_near": flight(14, 1.30, 0.50, 0.085, 0.80, 0.18, 0.28),
                  "ride": s.top([v * (0.55 + 0.45 * i / (1.15 * RATE)) for i, v in enumerate(flight(15, 1.15, 0.9, 0.078, 0.70, 1.4))], 0.85)} | {name: take(name) for name in TAKES}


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
    form = "aresample=48000,aformat=channel_layouts=stereo"
    air, music = (line([(starts[shot] + at, loud) for shot, at, loud in marks]) for marks in (AIR, MUSIC))
    graph = f"[0]atrim=0:{end:.3f},{form},volume='{air}':eval=frame,afade=t=out:st={end - 0.8:.3f}:d=0.8[a0];[1]{form},volume='{music}':eval=frame[a1];"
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
