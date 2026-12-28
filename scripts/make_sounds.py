#!/usr/bin/env python3
"""Builds the effects and the village background into client/sounds.

    python3 scripts/make_sounds.py
    python3 scripts/make_music.py

Standard library plus ffmpeg, which reads the recordings in
scripts/sound_sources (sources and licences: docs/assets.md). Everything not
recorded is synthesized here.
"""
import math
import random
import struct
import subprocess
import wave
from pathlib import Path

RATE = 32000
HERE = Path(__file__).resolve().parent
SOURCES = HERE / "sound_sources"
OUT = HERE.parent / "client" / "sounds"


def load(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(RATE), "-f", "s16le", "-"],
                         capture_output=True, check=True).stdout
    return [v / 32768 for v in struct.unpack("<%dh" % (len(raw) // 2), raw)]


def sample(name, n):
    return load(SOURCES / "impact" / ("%s_%03d.ogg" % (name, n)))


def biquad(x, kind, freq, q=0.707):
    """A second-order filter. `freq` may be a function of time in seconds."""
    out = []
    x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(x):
        f = freq(i / RATE) if callable(freq) else freq
        w = 2 * math.pi * min(f, RATE * 0.45) / RATE
        alpha, c = math.sin(w) / (2 * q), math.cos(w)
        if kind == "low":
            b0 = b2 = (1 - c) / 2
            b1 = 1 - c
        elif kind == "high":
            b0 = b2 = (1 + c) / 2
            b1 = -(1 + c)
        else:  # band
            b0, b1, b2 = alpha, 0.0, -alpha
        y = (b0 * v + b1 * x1 + b2 * x2 + 2 * c * y1 - (1 - alpha) * y2) / (1 + alpha)
        x2, x1, y2, y1 = x1, v, y1, y
        out.append(y)
    return out


def noise(seconds):
    return [random.uniform(-1, 1) for _ in range(int(seconds * RATE))]


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def add(target, x, at=0.0, gain=1.0):
    start = int(at * RATE)
    if start + len(x) > len(target):
        target.extend([0.0] * (start + len(x) - len(target)))
    for i, v in enumerate(x):
        target[start + i] += v * gain
    return target


def speed(x, rate):
    """Plays faster and higher, or slower and lower."""
    return [x[int(i)] + (x[min(int(i) + 1, len(x) - 1)] - x[int(i)]) * (i % 1)
            for i in (k * rate for k in range(int(len(x) / rate)))]


def fade(x, rise, fall):
    n, a, b = len(x), max(1, int(rise * RATE)), max(1, int(fall * RATE))
    return [v * min(1.0, i / a, (n - 1 - i) / b) for i, v in enumerate(x)]


def decayed(x, decay):
    return [v * math.exp(-i / (decay * RATE)) * min(1.0, i / 40) for i, v in enumerate(x)]


def top(x, peak=0.89):
    m = max(map(abs, x)) or 1.0
    return [v / m * peak for v in x]


def save(name, x, edges=True):
    if edges:
        x = fade(x, 0.002, 0.006)  # no click at either end
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in x))


# --- the sandals and the feet ---------------------------------------------------

def slap(n):
    """A rubber sandal on skin: a punch for the body, a plank for the crack."""
    out = silence(0.3)
    add(out, speed(sample("impact_punch_medium", n), 1.15), 0.0, 0.8)
    add(out, biquad(speed(sample("impact_plank_medium", n), 1.5), "high", 900), 0.0, 0.75)
    add(out, decayed(biquad(noise(0.08), "band", 2800, 0.8), 0.012), 0.002, 1.4)
    return top(out)


def clatter(n):
    """Three sandals flying apart and flopping onto the earth."""
    out = silence(0.9)
    add(out, sample("impact_soft_heavy", n), 0.0, 0.45)
    at = 0.0
    for i, gain in enumerate([1.0, 0.85, 0.8, 0.55, 0.6, 0.42, 0.3, 0.2, 0.14]):
        name = ("impact_wood_light", "impact_plank_medium", "impact_soft_medium")[(i + n) % 3]
        add(out, biquad(speed(sample(name, (i + n) % 5), random.uniform(0.85, 1.3)), "low", 4200), at, gain)
        at += random.uniform(0.025, 0.05) if i in (0, 1) else random.uniform(0.06, 0.12)
    # Round off the spikes so that the later flops can be heard.
    return top([math.tanh(v * 2.2) for v in top(out, 1.0)])


def step(n):
    """Bare feet on packed earth."""
    out = silence(0.14)
    add(out, biquad(sample("footstep_concrete", n), "low", 1500), 0.0, 0.9)
    add(out, biquad(biquad(sample("footstep_grass", n), "low", 3800), "high", 500), 0.006, 0.45)
    return top(out, 0.7)


def land(n):
    out = silence(0.2)
    add(out, biquad(sample("impact_soft_medium", n), "low", 2500), 0.0, 1.0)
    add(out, biquad(sample("footstep_grass", n), "high", 700), 0.02, 0.35)
    return top(out, 0.75)


def catch():
    out = silence(0.16)
    add(out, biquad(sample("impact_generic_light", 1), "low", 3000), 0.0, 0.9)
    add(out, sample("impact_soft_medium", 2), 0.01, 0.6)
    return top(out, 0.75)


def build(n):
    """A sandal nudged into place against the others."""
    out = silence(0.16)
    add(out, biquad(sample("impact_soft_medium", n), "low", 2000), 0.0, 0.7)
    add(out, biquad(sample("impact_wood_light", n), "low", 2600), 0.05, 0.45)
    return top(out, 0.6)


def whoosh(seconds, low, high, flutter, peak=0.8):
    """A flip-flop cutting the air, turning over as it goes."""
    sweep = lambda t: low + (high - low) * math.sin(math.pi * min(1, t / seconds)) ** 2
    air = biquad(noise(seconds), "band", sweep, 1.6)
    body = biquad(noise(seconds), "band", lambda t: sweep(t) * 0.4, 1.2)
    n = len(air)
    return top([(a + 0.6 * b) * math.sin(math.pi * i / n) ** 1.6 * (1 - flutter * 0.5 * (1 + math.sin(2 * math.pi * 26 * i / RATE)))
                for i, (a, b) in enumerate(zip(air, body))], peak)


def windup(seconds=1.0):
    """The arm drawing back: air that climbs as the throw gets stronger."""
    air = biquad(noise(seconds), "band", lambda t: 260 + 900 * t / seconds, 5.0)
    n = len(air)
    return top([v * (i / n) ** 0.7 for i, v in enumerate(air)], 0.45)


# --- voices and the village -----------------------------------------------------

def shout(kids, start, seconds, fall):
    part = kids[int(start * RATE):int((start + seconds) * RATE)]
    return top(fade(biquad(part, "high", 180), 0.08, fall))


def surf(seconds=4.2):
    """A wave running up the beach: a rush that swells, breaks and hisses away."""
    rise = 1.5  # seconds until it breaks
    swell = lambda t: min(1.0, (t / rise) ** 2) if t < rise else math.exp(-(t - rise) / 0.95)
    low = biquad(noise(seconds), "low", lambda t: 240 + 900 * swell(t), 0.6)
    hiss = biquad(noise(seconds), "band", lambda t: 1500 + 2200 * swell(t), 0.6)
    return top(fade([(a + 0.55 * b) * swell(i / RATE) for i, (a, b) in enumerate(zip(low, hiss))], 0.05, 0.5), 0.7)


def chirp(base):
    """A small bird: a whistle that bends and trills, never twice the same."""
    out = silence(0.02)
    at = 0.0
    bend = random.uniform(-0.3, 0.5)
    for _ in range(random.randint(2, 6)):
        length = random.uniform(0.035, 0.1)
        phase, note = 0.0, []
        trill, pitch = random.uniform(30, 70), base * random.uniform(0.85, 1.2)
        for i in range(int(length * RATE)):
            t = i / RATE
            phase += 2 * math.pi * pitch * (1 + bend * t / length + 0.05 * math.sin(2 * math.pi * trill * t)) / RATE
            note.append((math.sin(phase) + 0.12 * math.sin(2 * phase)) * math.sin(math.pi * t / length) ** 2)
        add(out, note, at)
        at += length + random.uniform(0.02, 0.07)
    return out


def ambience(kids, seconds=24.0, blend=2.0):
    """An afternoon in the kampung: children further off, a breeze, birds. Loops."""
    total = seconds + blend
    far = biquad(biquad(kids[int(3 * RATE):int((3 + total) * RATE)], "low", 2600), "high", 250)
    out = top(far, 0.22)
    wind = biquad(biquad(noise(total), "low", lambda t: 700 + 250 * math.sin(t * 0.7), 0.6), "high", 140)
    add(out, wind, 0.0, 0.05)
    at = 0.8
    while at < seconds - 1.5:
        add(out, chirp(random.uniform(2200, 4200)), at, random.uniform(0.03, 0.08))
        at += random.uniform(1.3, 3.4)
    # Fold the tail into the start, so that the loop has no seam.
    n, m = int(seconds * RATE), int(blend * RATE)
    for i in range(m):
        k = i / m
        out[i] = out[i] * math.sqrt(k) + out[n + i] * math.sqrt(1.0 - k)
    return out[:n]


def main():
    OUT.mkdir(exist_ok=True)
    random.seed(5)
    for i, n in enumerate((0, 1, 3)):
        save("hit%d" % (i + 1), slap(n))
    for i, n in enumerate((0, 2)):
        save("knockdown%d" % (i + 1), clatter(n))
    for i, n in enumerate((0, 1, 2, 4)):
        save("step%d" % (i + 1), step(n))
    for i, n in enumerate((1, 3)):
        save("land%d" % (i + 1), land(n))
        save("build%d" % (i + 1), build(n))
    save("catch", catch())
    for i, shape in enumerate([(0.34, 450, 2600, 0.5), (0.3, 550, 3000, 0.5), (0.37, 400, 2300, 0.55)]):
        save("throw%d" % (i + 1), whoosh(*shape))
    save("pass1", whoosh(0.26, 600, 1700, 0.4, 0.55))
    save("pass2", whoosh(0.24, 700, 1500, 0.4, 0.55))
    save("dodge", whoosh(0.2, 300, 1400, 0.0, 0.6))
    save("windup", windup())
    kids = load(SOURCES / "kids_on_playground.ogg")
    save("cheer1", shout(kids, 23.0, 3.0, 0.8))
    save("cheer2", shout(kids, 19.5, 2.2, 0.7))
    save("yell", shout(kids, 24.3, 0.9, 0.35))
    random.seed(3)
    save("ambience", ambience(kids), edges=False)

    random.seed(11)
    save("wave", surf())


if __name__ == "__main__":
    main()
