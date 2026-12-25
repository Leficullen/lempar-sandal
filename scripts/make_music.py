#!/usr/bin/env python3
"""Writes the music and the musical cues into client/sounds: an original tune on
imitations of angklung, suling, saron, kendang and gong. Standard library only.

    python3 scripts/make_music.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 32000
OUT = Path(__file__).resolve().parent.parent / "client" / "sounds"
random.seed(7)

NOTE = {"C": 0, "D": 2, "E": 4, "G": 7, "A": 9}


def hz(name):
    return 440.0 * 2 ** ((NOTE[name[0]] + 12 * (int(name[1]) + 1) - 69) / 12)


class Mix:
    def __init__(self, seconds):
        n = int(seconds * RATE)
        self.l, self.r, self.send = [0.0] * n, [0.0] * n, [0.0] * n

    def add(self, samples, at, gain=1.0, pan=0.0, wet=0.2):
        start = int(at * RATE)
        gl = gain * math.cos((pan + 1) * math.pi / 4)
        gr = gain * math.sin((pan + 1) * math.pi / 4)
        for i, x in enumerate(samples[: max(0, len(self.l) - start)]):
            self.l[start + i] += x * gl
            self.r[start + i] += x * gr
            self.send[start + i] += x * gain * wet


def ping(freq, seconds, decay, partials):
    """A struck bar: partials of (multiple, level, decay scale)."""
    out = [0.0] * int(seconds * RATE)
    for mult, level, scale in partials:
        w = 2 * math.pi * freq * mult / RATE
        if w >= math.pi:
            continue
        k = math.exp(-1.0 / (decay * scale * RATE))
        env = level
        for i in range(len(out)):
            out[i] += math.sin(w * i) * env * min(1.0, i / 90)
            env *= k
    return out


CACHE = {}


def cached(key, make):
    if key not in CACHE:
        CACHE[key] = make()
    return CACHE[key]


def bamboo(freq, variant):
    return cached(("bamboo", freq, variant), lambda: ping(
        freq * (1 + (variant - 1.5) * 0.0012), 0.22, 0.055,
        [(1, 1.0, 1.0), (2.0, 0.55, 0.8), (3.01, 0.12, 0.4), (5.9, 0.07, 0.15)]))


def angklung(mix, name, at, length, gain=0.2, pan=0.0):
    """A shaken angklung: the tube pair rattles about thirteen times a second."""
    t = 0.0
    while t < length:
        swell = min(1.0, 0.65 + t * 2.5) * (1.0 if t < length - 0.12 else 0.6)
        mix.add(bamboo(hz(name), random.randrange(4)), at + t + random.uniform(-0.006, 0.006),
                gain * swell * random.uniform(0.75, 1.0), pan, 0.28)
        t += 0.075


def saron(mix, name, at, gain=0.16, pan=0.0):
    note = cached(("saron", name), lambda: ping(hz(name), 1.2, 0.32, [(1, 1.0, 1.0), (2.76, 0.28, 0.35), (5.4, 0.1, 0.12)]))
    mix.add(note, at, gain, pan, 0.3)


def bass(mix, name, at, gain=0.34):
    note = cached(("bass", name), lambda: ping(hz(name), 0.6, 0.17, [(1, 1.0, 1.0), (2, 0.45, 0.6), (3.9, 0.08, 0.2)]))
    mix.add(note, at, gain, 0.0, 0.08)


def gong(mix, at, gain=0.3):
    note = cached("gong", lambda: ping(hz("C2"), 4.0, 1.3, [(1, 1.0, 1.0), (1.012, 0.7, 1.0), (2.02, 0.4, 0.7), (3.4, 0.14, 0.3)]))
    mix.add(note, at, gain, 0.0, 0.35)


def suling(mix, name, at, length, before=None, gain=0.17, pan=0.12):
    """A bamboo flute: it slides into the note, breathes, then starts to waver."""
    target = hz(name)
    start = hz(before) if before else target * 0.97
    out, phase, low, band = [], 0.0, 0.0, 0.0
    f = 2 * math.sin(math.pi * min(target * 2, 9000) / RATE)
    n = int((length + 0.08) * RATE)
    for i in range(n):
        t = i / RATE
        glide = min(1.0, t / 0.06)
        waver = 1 + 0.011 * math.sin(2 * math.pi * 5.3 * t) * min(1.0, max(0.0, t - 0.18) / 0.25)
        phase += 2 * math.pi * (start + (target - start) * glide) * waver / RATE
        low += f * band
        band += f * (random.uniform(-1, 1) - low - 0.25 * band)
        env = min(1.0, t / 0.05, max(0.0, (length + 0.08 - t) / 0.1))
        out.append(env * (math.sin(phase) + 0.18 * math.sin(2 * phase) + 0.07 * math.sin(3 * phase) + 0.035 * band))
    mix.add(out, at, gain, pan, 0.4)


def noise_hit(seconds, decay, smooth, sharp):
    """Noise between two one-pole filters."""
    out, low, slow = [], 0.0, 0.0
    for i in range(int(seconds * RATE)):
        x = random.uniform(-1, 1)
        low += (x - low) * smooth
        slow += (low - slow) * sharp
        out.append((low - slow) * math.exp(-i / (decay * RATE)) * min(1.0, i / 40))
    return out


def drum(start, end, seconds, decay):
    out, phase = [], 0.0
    for i in range(int(seconds * RATE)):
        t = i / RATE
        phase += 2 * math.pi * (end + (start - end) * math.exp(-t / 0.035)) / RATE
        out.append((math.sin(phase) + 0.3 * math.sin(1.6 * phase)) * math.exp(-t / decay) * min(1.0, i / 60))
    return out


KENDANG = {
    "D": lambda: drum(170, 82, 0.5, 0.15),  # dhung, the deep head
    "d": lambda: drum(250, 165, 0.25, 0.07),  # dut
    "T": lambda: [a + b * 0.5 for a, b in zip(noise_hit(0.16, 0.022, 0.55, 0.12), drum(520, 430, 0.16, 0.03))],  # tak
    "k": lambda: noise_hit(0.08, 0.012, 0.7, 0.2),  # ket
}


def kendang(mix, pattern, at, step, gain=0.42):
    for i, mark in enumerate(pattern):
        if mark in KENDANG:
            hit = cached(("kendang", mark), KENDANG[mark])
            mix.add(hit, at + i * step, gain * (0.55 if mark == "k" else 1.0) * random.uniform(0.85, 1.0),
                    -0.18, 0.1)


def kecrek(mix, at, beat, per_beat, gain=0.09):
    for i in range(4 * per_beat):
        hit = noise_hit(0.06, 0.012 if i % per_beat else 0.022, 0.95, 0.55)
        mix.add(hit, at + i * beat / per_beat, gain * (1.0 if i % per_beat == 0 else 0.55), 0.35, 0.12)


def reverb(send, delays, feedback=0.76):
    out = [0.0] * len(send)
    for d in delays:
        line, store = [0.0] * d, 0.0
        for i, x in enumerate(send):
            y = line[i % d]
            store = y * 0.65 + store * 0.35  # the high end dies first
            line[i % d] = x + store * feedback
            out[i] += y * 0.25
    for d in (556, 441):
        line = [0.0] * d
        for i, x in enumerate(out):
            y = line[i % d]
            line[i % d] = x + y * 0.5
            out[i] = y - x * 0.5
    return out


def write(path, mix, peak=0.89):
    wet_l = reverb(mix.send, (1557, 1617, 1491, 1422))
    wet_r = reverb(mix.send, (1580, 1640, 1514, 1445))
    left = [a + b for a, b in zip(mix.l, wet_l)]
    right = [a + b for a, b in zip(mix.r, wet_r)]
    top = max(max(map(abs, left)), max(map(abs, right))) or 1.0
    # A soft knee keeps the drum peaks from deciding how quiet the tune is.
    drive = 1.6
    shape = lambda x: math.tanh(x / top * drive) / math.tanh(drive) * peak
    n = len(left)
    data = bytearray()
    for i in range(n):
        edge = min(1.0, i / 200, (n - 1 - i) / 2000)
        data += struct.pack("<hh", int(shape(left[i]) * edge * 32767), int(shape(right[i]) * edge * 32767))
    with wave.open(str(path), "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(bytes(data))


# Eight bars each, as (note, beats); "-" is a rest.
TUNE_A = [("G4", 1), ("A4", .5), ("G4", .5), ("E4", 1), ("G4", 1),
          ("A4", 1.5), ("C5", .5), ("A4", 2),
          ("G4", 1), ("E4", .5), ("D4", .5), ("E4", 1), ("G4", 1),
          ("D4", 3), ("-", 1),
          ("E4", 1), ("G4", .5), ("A4", .5), ("C5", 1), ("D5", 1),
          ("E5", 1.5), ("D5", .5), ("C5", 2),
          ("A4", 1), ("C5", .5), ("A4", .5), ("G4", 1), ("E4", 1),
          ("C4", 3), ("-", 1)]
TUNE_B = [("E5", .5), ("E5", .5), ("D5", .5), ("C5", .5), ("D5", 1), ("G4", 1),
          ("C5", .5), ("C5", .5), ("A4", .5), ("G4", .5), ("A4", 2),
          ("D5", .5), ("D5", .5), ("C5", .5), ("A4", .5), ("C5", 1), ("E4", 1),
          ("G4", .5), ("A4", .5), ("G4", .5), ("E4", .5), ("D4", 2),
          ("E5", .5), ("E5", .5), ("D5", .5), ("C5", .5), ("D5", 1), ("G5", 1),
          ("E5", .5), ("D5", .5), ("C5", .5), ("D5", .5), ("A4", 2),
          ("C5", 1), ("A4", .5), ("G4", .5), ("E4", .5), ("G4", .5), ("A4", .5), ("D5", .5),
          ("C5", 3), ("-", 1)]
CHORDS_A = ["C", "A", "C", "G", "C", "A", "G", "C"]
CHORDS_B = ["C", "A", "A", "G", "C", "A", "G", "C"]
CHORD = {"C": ("E4", "G4", "C3", "G2"), "A": ("E4", "A4", "A2", "E3"), "G": ("D4", "G4", "G2", "D3")}


def section(mix, at, beat, tune, chords, lead, drive):
    """Lays down eight bars and returns the time they end. Without a lead it is
    the quiet bed that plays under a match."""
    for bar, chord in enumerate(chords):
        t = at + bar * 4 * beat
        high, top, root, fifth = CHORD[chord]
        for off in (1, 3):  # angklung answers on the off beats
            angklung(mix, high, t + off * beat, beat * 0.45, 0.085, -0.45)
            angklung(mix, top, t + off * beat, beat * 0.45, 0.07, 0.45)
        for i, name in enumerate((root, fifth, root, fifth)):
            bass(mix, name, t + i * beat)
        for i, name in enumerate((high, top, high, top, high, top, high, top)):
            saron(mix, name[0] + "5", t + i * beat / 2, 0.07 if drive else 0.05, 0.55)
        if drive:
            kendang(mix, "D.kTd.TkD.kTdkTT" if bar % 4 == 3 else "D.kTd.TkDdk.T.kk", t, beat / 4, 0.5)
            kecrek(mix, t, beat, 4)
        else:
            kendang(mix, "D..T.dT.D..Td.TT" if bar % 4 == 3 else "D..k..T.D.d...T.", t, beat / 4, 0.42 if lead else 0.3)
            kecrek(mix, t, beat, 2, 0.09 if lead else 0.06)
    t, last = at, None
    for name, beats in tune:
        if name != "-" and lead == "suling":
            suling(mix, name, t, beats * beat * 0.93, last)
        elif name != "-" and lead == "angklung":
            angklung(mix, name, t, beats * beat * 0.9, 0.2, 0.0)
            if drive:
                saron(mix, name, t, 0.14, -0.2)
        last = name if name != "-" else None
        t += beats * beat
    return at + 8 * 4 * beat


def save(name, left, right, peak):
    top = max(max(map(abs, left)), max(map(abs, right))) or 1.0
    # A soft knee keeps the drum peaks from deciding how quiet the tune is.
    drive = 1.6
    data = bytearray()
    for a, b in zip(left, right):
        data += struct.pack("<hh", *(int(math.tanh(x / top * drive) / math.tanh(drive) * peak * 32767) for x in (a, b)))
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setnchannels(2)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(bytes(data))


def finished(mix):
    wet_l = reverb(mix.send, [d * RATE // 44100 for d in (1557, 1617, 1491, 1422)])
    wet_r = reverb(mix.send, [d * RATE // 44100 for d in (1580, 1640, 1514, 1445)])
    return [a + b for a, b in zip(mix.l, wet_l)], [a + b for a, b in zip(mix.r, wet_r)]


def loop(name, seconds, lay, peak=0.89):
    """What rings on past the end is folded back onto the start: no seam."""
    mix = Mix(seconds + 3.0)
    lay(mix)
    n = int(seconds * RATE)
    sides = finished(mix)
    for side in sides:
        for i in range(n, len(side)):
            side[i - n] += side[i]
    save(name, sides[0][:n], sides[1][:n], peak)


def cue(name, mix, peak):
    left, right = finished(mix)
    fade = lambda x: [v * min(1.0, i / 60, (len(x) - 1 - i) / 1500) for i, v in enumerate(x)]
    save(name, fade(left), fade(right), peak)


def win():
    mix = Mix(3.0)
    for i, name in enumerate(["G4", "C5", "D5", "E5", "G5"]):
        saron(mix, name, i * 0.11, 0.3, -0.4 + i * 0.2)
    for i, name in enumerate(["C4", "E4", "G4", "C5"]):
        angklung(mix, name, 0.6, 1.5, 0.19, i * 0.3 - 0.45)
    kendang(mix, "T.T.TTD.........", 0.0, 0.1, 0.55)
    gong(mix, 0.6, 0.4)
    return mix


def lose():
    mix = Mix(2.6)
    for i, (name, length) in enumerate([("E5", .28), ("D5", .28), ("C5", .28), ("A4", .9)]):
        suling(mix, name, i * 0.34, length, None, 0.3, 0.0)
    for name in ("A2", "E3"):
        bass(mix, name, 1.02, 0.45)
    gong(mix, 1.02, 0.22)
    return mix


def miss():
    mix = Mix(0.9)
    suling(mix, "D5", 0.0, 0.14, None, 0.3, 0.0)
    suling(mix, "A4", 0.17, 0.36, "D5", 0.3, 0.0)
    return mix


def placed(low, high):
    """Each sandal put back is one step higher."""
    mix = Mix(0.9)
    kendang(mix, "d", 0.0, 0.1, 0.5)
    angklung(mix, low, 0.0, 0.3, 0.28, -0.2)
    angklung(mix, high, 0.08, 0.34, 0.24, 0.2)
    return mix


def struck(name, seconds, level, partials, decay):
    mix = Mix(seconds)
    mix.add(ping(hz(name), seconds, decay, partials), 0.0, level, 0.0, 0.12)
    return mix


def whistle():
    """The kid in charge blows a pea whistle."""
    mix = Mix(0.75)
    out, phase = [], 0.0
    n = int(0.55 * RATE)
    for i in range(n):
        t = i / RATE
        pea = math.sin(2 * math.pi * 34 * t)
        phase += 2 * math.pi * (2350 + 170 * pea) / RATE
        env = min(1.0, t / 0.02, (n - i) / (0.08 * RATE))
        out.append(env * (math.sin(phase) * (0.8 + 0.2 * pea) + 0.06 * random.uniform(-1, 1)))
    mix.add(out, 0.0, 0.5, 0.0, 0.15)
    return mix


def main():
    OUT.mkdir(exist_ok=True)
    calm, quick = 60 / 108, 60 / 128

    def menu(mix):
        gong(mix, 0.0, 0.18)
        t = section(mix, 0.0, calm, TUNE_A, CHORDS_A, "suling", False)
        section(mix, t, calm, TUNE_B, CHORDS_B, "angklung", False)

    def match(mix):
        t = section(mix, 0.0, calm, TUNE_A, CHORDS_A, None, False)
        section(mix, t, calm, TUNE_B, CHORDS_B, None, False)

    def tense(mix):
        gong(mix, 0.0, 0.26)
        section(mix, 0.0, quick, TUNE_B, CHORDS_B, "angklung", True)

    loop("music_menu", 64 * calm, menu)
    loop("music_match", 64 * calm, match, 0.8)
    loop("music_tense", 32 * quick, tense)
    cue("win", win(), 0.89)
    cue("lose", lose(), 0.75)
    cue("miss", miss(), 0.6)
    for i, (low, high) in enumerate([("C5", "E5"), ("E5", "G5"), ("G5", "C6")]):
        cue("place%d" % (i + 1), placed(low, high), 0.85)
    wood = [(1, 1.0, 1.0), (2.7, 0.4, 0.4), (4.9, 0.2, 0.2)]
    cue("click", struck("A5", 0.09, 0.6, wood, 0.018), 0.45)
    cue("tick", struck("E5", 0.16, 0.7, wood, 0.03), 0.6)
    cue("count", struck("C5", 0.55, 0.8, [(1, 1.0, 1.0), (2.0, 0.55, 0.8), (3.01, 0.12, 0.4)], 0.13), 0.7)
    cue("whistle", whistle(), 0.5)


if __name__ == "__main__":
    main()
