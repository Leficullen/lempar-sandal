"""The sound of the opening film: a score played on the instruments of
scripts/make_music.py, hens and drums made here, and the game's own effects.
Nothing in it is recorded for the film."""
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

# What is heard in each shot: seconds into it, sound, how loud, for how long.
CUES = {
    "1": [(.16, "step1", .5), (.42, "step2", .5), (.67, "step3", .5), (.95, "step4", .6), (1.10, "throw1", .6), (1.72, "land1", .5), (1.78, "cheer2", .30, 1.4), (2.18, "catch", .4),
          (.30, "cluck1", .60), (.74, "cluck2", .60), (1.30, "cluck3", .50), (2.50, "cluck1", .60), (2.86, "cluck3", .55)],
    "2": [(.92, "place3", 1.0), (1.36, "cheer1", .40, 1.0), (.35, "cluck3", .45), (2.30, "throw3", .7)],
    "3": [(.0, "throw2", .9), (.10, "cluck2", .4), (.72, "hit1", 1.1), (.72, "knockdown1", 1.2), (.74, "knockdown2", .7), (.72, "boom", .8), (.80, "squawk2", .40), (.92, "slow", .8), (1.68, "squawk1", .95), (1.74, "flap", .9), (2.62, "squawk3", .35),
          (2.06, "land2", .6), (2.27, "land1", .5), (2.40, "land1", .4), (2.72, "cluck3", .45)],
    "4": [(.42, "boom", .55), (.70, "step1", .5), (.84, "step3", .5)],
    "5": [(.10, "step2", .6), (.42, "step1", .7), (.62, "step4", .55), (.80, "step3", .6), (1.08, "step2", .7), (1.30, "step1", .6), (1.48, "step4", .6), (1.74, "step3", .7)],
    "6": [(.06, "step1", .5), (.30, "step2", .5), (.52, "step3", .5), (.72, "step4", .5), (.95, "step1", .5), (1.18, "step2", .5), (1.42, "step3", .7), (1.85, "pass1", .5), (2.35, "catch", .9)],
    "7": [(.20, "yell", .55), (.40, "squawk2", .75), (.42, "flap", .7), (.60, "squawk1", .55), (.64, "flap", .5), (1.02, "squawk3", .5), (1.04, "flap", .4), (1.41, "throw1", .9), (.35, "patter", .7), (1.9, "squawk2", .22)],
    "8": [(.0, "patter", .5, .4), (.34, "slide", .5, .4), (.42, "throw3", .5), (.85, "slow", .8), (1.72, "dodge", .7), (1.95, "cheer2", .34, .35)],
    "9": [(.14, "throw2", .8), (.46, "step4", .8), (.62, "slow", .7), (1.42, "dodge", .7), (1.70, "land1", .7), (1.84, "cheer1", .30, .36)],
    "10": [(.0, "patter", .6), (1.2, "patter", .6), (.19, "pass2", .9), (.62, "catch", 1.0), (.80, "windup", .4, .5), (1.31, "throw3", 1.0), (1.58, "dodge", .8), (2.0, "yell", .28, .5)],
    "11": [(.12, "throw1", .9), (.30, "yell", .3, .5), (.45, "slow", .6), (1.08, "hit2", 1.2), (1.08, "boom", .5), (1.52, "land2", .8), (1.62, "dizzy", .32)],
    "12": [(.10, "windup", .5), (.0, "patter", .4, 1.3), (1.0, "throw2", .8), (1.40, "hit3", 1.2), (1.40, "boom", .5), (1.84, "land2", .8), (1.96, "land1", .6), (2.0, "dizzy", .26)],
    "13": [(.0, "slide", .9), (.84, "place1", .9), (1.18, "place2", .9), (1.34, "throw2", .8), (1.86, "hit1", 1.2), (1.86, "boom", .6), (1.90, "knockdown1", 1.0), (2.28, "land2", .8), (2.34, "dizzy", .30)],
    "14": [(.0, "heart", .9), (.62, "heart", .95), (1.24, "heart", 1.0), (1.86, "heart", 1.0), (2.02, "yell", .75)],
    "15": [(.0, "patter", .7, .75), (.62, "throw3", .8), (.76, "step4", 1.0), (.85, "slow", .5), (1.20, "hit2", 1.2), (1.29, "throw1", .7), (1.60, "land1", .9), (1.52, "slide", .9), (1.95, "dodge", .9), (2.2, "patter", .8, .5), (2.1, "yell", .4)],
    "16": [(.06, "cluck1", .70), (.27, "cluck2", .70), (.62, "squawk1", .85), (.64, "flap", .8), (.35, "patter", .6), (.72, "patter", .9, .5), (1.02, "yell", .75), (1.22, "boom", 1.0), (1.30, "slow", .9), (1.45, "squawk2", .16),
           (4.33, "dodge", .7), (4.65, "boom", .9), (4.65, "knockdown2", .55), (4.65, "place3", .7), (4.95, "cheer1", .42)],
}
# Slow motion: the music draws back for it. Shot, from, to.
HUSH = [("8", .62, 1.62), ("9", .72, 1.42), ("11", .55, 1.05), ("15", .92, 1.38)]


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


def made():
    out = {f"cluck{n}": cluck(n) for n in (1, 2, 3)} | {f"squawk{n}": squawk(n) for n in (1, 2, 3)}
    return out | {"flap": flap(), "boom": boom(), "heart": heart(), "patter": patter(), "slide": slide(), "slow": slow(), "dizzy": dizzy()}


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

    # An afternoon in the village, until the sandal comes.
    hit, beat = at["3"] + 0.72, 0.5
    play(mix, m.TUNE_A, 0.0, beat, hit - 0.45, flute(0.20))
    for bar, chord in enumerate(["C", "A", "C"]):
        high, top, root, fifth = m.CHORD[chord]
        t = bar * 4 * beat
        for off in (1, 3):
            m.angklung(mix, high, t + off * beat, beat * 0.45, 0.075, -0.45)
            m.angklung(mix, top, t + off * beat, beat * 0.45, 0.06, 0.45)
        for i, name in enumerate((root, fifth, root, fifth)):
            m.bass(mix, name, t + i * beat, 0.26)
        m.kendang(mix, "D..k..T.D.d...T.", t, beat / 4, 0.24)

    # Shadows, feet: low drums, coming closer, then a roll.
    m.gong(mix, at["4"] + 0.42, 0.42)
    t, i = at["5"] + 0.05, 0
    while t < at["6"] + 1.5:
        mix.add(m.cached("step", lambda: m.drum(130, 58, 0.7, 0.20)), t, 0.40 + 0.03 * i, 0.0, 0.3)
        m.bass(mix, "A2" if i % 4 != 3 else "G2", t, 0.20)
        if i % 2:
            m.kendang(mix, "k.k", t + 0.26, 0.065, 0.3)
        t, i = t + 0.52, i + 1
    m.gong(mix, at["6"] + 1.45, 0.38)
    m.angklung(mix, "E4", at["6"] + 1.5, 1.6, 0.06, -0.4)
    m.angklung(mix, "A4", at["6"] + 1.5, 1.6, 0.06, 0.4)
    roll(mix, at["6"] + 2.42, at["7"], 0.15, 0.55)

    # The chase.
    beat, start, fall = 0.4, at["7"], at["13"] + 1.86
    chase(mix, start, fall, beat, m.CHORDS_B + m.CHORDS_A, m.TUNE_B + m.TUNE_A)

    # Two left, and eyes all round. Only a flute, far away.
    m.suling(mix, "E4", at["14"] + 0.10, 1.0, None, 0.10, -0.3)
    m.suling(mix, "G4", at["14"] + 1.12, 0.50, "E4", 0.10, -0.3)
    m.kendang(mix, "T", at["14"] + 1.62, 0.1, 0.5)
    m.kendang(mix, "T", at["14"] + 1.78, 0.1, 0.6)
    roll(mix, at["14"] + 2.0, at["15"], 0.3, 0.7)

    # Off they go again, higher and faster.
    chase(mix, at["15"], at["16"] - 0.05, 0.3375, ["C", "G"], [("G5", .5), ("G5", .5), ("E5", .5), ("D5", .5), ("E5", 1), ("C5", .5), ("D5", .5), ("E5", .5), ("G5", .5), ("A5", .5), ("G5", .5), ("D5", 2)])
    m.gong(mix, at["16"] - 0.05, 0.25)

    # The yard is still. Then all ten of them, and time stops.
    leap = at["16"] + 1.22
    roll(mix, at["16"] + 0.55, leap, 0.1, 0.8)
    m.gong(mix, leap, 0.55)
    drop = at["16"] + 4.65
    long = (drop - leap - 0.30) / 4
    play(mix, [("E5", 1), ("G5", 1), ("A5", .75), ("G5", .25), ("D5", 1)], leap + 0.25, long, drop - 0.05, flute(0.22))
    for i, chord in enumerate(["C", "A", "A", "G"]):
        high, top, root, _ = m.CHORD[chord]
        t = leap + 0.25 + i * long
        for name, pan in ((high, -0.5), (top, 0.5)):
            m.angklung(mix, name, t, long, 0.07 + 0.025 * i, pan)
        m.bass(mix, root, t, 0.35)
        mix.add(m.cached("step", lambda: m.drum(130, 58, 0.7, 0.20)), t, 0.5, 0.0, 0.3)
    roll(mix, drop - 0.65, drop, 0.1, 0.75)

    # The name.
    m.gong(mix, drop, 0.60)
    for i, name in enumerate(["G4", "C5", "D5", "E5", "G5"]):
        m.saron(mix, name, drop + i * 0.10, 0.30, -0.4 + i * 0.2)
    for i, name in enumerate(["C4", "E4", "G4", "C5"]):
        m.angklung(mix, name, drop + 0.5, 1.7, 0.18, i * 0.3 - 0.45)
    m.kendang(mix, "D.T.TTD.", drop, 0.10, 0.6)
    play(mix, [("E5", .5), ("G5", .5), ("C5", 3)], drop + 0.5, 0.45, end - 0.4, flute(0.18))
    m.write(path, mix, 0.80)


def roll(mix, start, end, low, high):
    """Kendang, faster and louder up to `end`."""
    t = start
    while t < end - 0.03:
        u = (t - start) / (end - start)
        m.kendang(mix, "Td"[int(u * 40) % 2], t, 1.0, low + (high - low) * u)
        t += 0.105 - 0.045 * u


def chase(mix, start, end, beat, chords, tune):
    t = start
    for bar, chord in enumerate(chords):
        high, top, root, fifth = m.CHORD[chord]
        for i in range(16):
            now = t + i * beat / 4
            if now >= end:
                break
            m.kendang(mix, ("D.kTd.TkD.kTdkTT" if bar % 4 == 3 else "D.kTd.TkDdk.T.kk")[i], now, 1.0, 0.55)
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

def store(path, x):
    with wave.open(str(path), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(int(max(-1, min(1, v)) * 32767).to_bytes(2, "little", signed=True) for v in s.fade(x, 0.002, 0.01)))


def effects(folder):
    random.seed(5)
    for name, x in made().items():
        store(folder / f"{name}.wav", x)


def mix(folder, starts, end):
    """Writes sound.wav into `folder`. `starts` says when each shot begins."""
    with ProcessPoolExecutor(2) as pool:
        for one in [pool.submit(effects, folder), pool.submit(score, folder / "score.wav", starts, end)]:
            one.result()
    inputs = ["-stream_loop", "2", "-i", str(GAME / "ambience.wav"), "-i", str(folder / "score.wav")]
    hush = "*".join(f"(1-0.62*min(1,max(0,min((t-{starts[shot] + a:.3f})/0.15,({starts[shot] + b:.3f}-t)/0.25))))" for shot, a, b in HUSH)
    form = "aresample=48000,aformat=channel_layouts=stereo"
    graph = f"[0]atrim=0:{end:.3f},{form},volume=0.5,afade=t=out:st={end - 0.8:.3f}:d=0.8[a0];[1]{form},volume='0.72*{hush}':eval=frame[a1];"
    n = 2
    for shot, cues in CUES.items():
        for at, name, loud, *long in cues:
            path = folder / f"{name}.wav"
            inputs += ["-i", str(path if path.exists() else GAME / f"{name}.wav")]
            cut = f"atrim=0:{long[0]},afade=t=out:st={max(0, long[0] - 0.15):.3f}:d=0.15," if long else ""
            graph += f"[{n}]{cut}{form},volume={loud * 0.8:.3f},adelay={round((starts[shot] + at) * 1000)}:all=1[a{n}];"
            n += 1
    graph += "".join(f"[a{i}]" for i in range(n)) + f"amix=inputs={n}:normalize=0,alimiter=limit=0.89:level=0,apad,atrim=0:{end:.3f},afade=t=out:st={end - 0.5:.3f}:d=0.5[out]"
    subprocess.run(["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex", graph, "-map", "[out]", str(folder / "sound.wav")], check=True)
