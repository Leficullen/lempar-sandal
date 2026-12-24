#!/usr/bin/env python3
"""Synthesizes every sound in the game into client/sounds. Standard library only.

    python3 scripts/make_sounds.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "client" / "sounds"


def silence(seconds):
    return [0.0] * int(seconds * RATE)


def noise(seconds):
    return [random.uniform(-1.0, 1.0) for _ in range(int(seconds * RATE))]


def biquad(signal, kind, freq, q=0.707):
    """A second-order filter. `freq` may be a function of time in seconds."""
    out = []
    x1 = x2 = y1 = y2 = 0.0
    for i, x in enumerate(signal):
        f = freq(i / RATE) if callable(freq) else freq
        w = 2.0 * math.pi * min(f, RATE * 0.45) / RATE
        alpha = math.sin(w) / (2.0 * q)
        cos = math.cos(w)
        if kind == "low":
            b0 = b2 = (1.0 - cos) / 2.0
            b1 = 1.0 - cos
        elif kind == "high":
            b0 = b2 = (1.0 + cos) / 2.0
            b1 = -(1.0 + cos)
        else:  # band
            b0, b1, b2 = alpha, 0.0, -alpha
        a0, a1, a2 = 1.0 + alpha, -2.0 * cos, 1.0 - alpha
        y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def shaped(signal, attack, decay):
    """Rises over `attack` seconds, then dies away with time constant `decay`."""
    out = []
    for i, x in enumerate(signal):
        t = i / RATE
        rise = min(1.0, t / attack) if attack > 0 else 1.0
        out.append(x * rise * math.exp(-max(0.0, t - attack) / decay))
    return out


def swell(signal):
    """Fades in and out over the whole length."""
    n = len(signal)
    return [x * math.sin(math.pi * i / n) ** 2 for i, x in enumerate(signal)]


def tone(seconds, freq, harmonics=(1.0,)):
    """`freq` may be a function of time. Each harmonic is (multiple of freq)."""
    out = []
    phase = 0.0
    for i in range(int(seconds * RATE)):
        f = freq(i / RATE) if callable(freq) else freq
        phase += 2.0 * math.pi * f / RATE
        out.append(sum(a * math.sin(phase * (k + 1)) for k, a in enumerate(harmonics)))
    return out


def add(target, signal, at=0.0, gain=1.0):
    start = int(at * RATE)
    if start + len(signal) > len(target):
        target.extend([0.0] * (start + len(signal) - len(target)))
    for i, x in enumerate(signal):
        target[start + i] += x * gain
    return target


def save(name, signal, peak):
    top = max(abs(x) for x in signal) or 1.0
    fade = int(0.004 * RATE)  # no click at either end
    n = len(signal)
    data = bytearray()
    for i, x in enumerate(signal):
        edge = min(1.0, i / fade, (n - 1 - i) / fade)
        data += struct.pack("<h", int(x / top * peak * edge * 32767))
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(bytes(data))


def whoosh(seconds, low, high):
    sweep = lambda t: low + (high - low) * math.sin(math.pi * t / seconds)
    return swell(biquad(noise(seconds), "band", sweep, 2.2))


def slap():
    out = shaped(biquad(noise(0.22), "band", 2100.0, 0.9), 0.001, 0.028)
    add(out, shaped(tone(0.22, lambda t: 190.0 * math.exp(-t * 6.0)), 0.001, 0.05), gain=0.45)
    add(out, shaped(biquad(noise(0.1), "high", 3500.0), 0.001, 0.012), gain=0.5)
    return out


def knock(pitch, decay):
    """One sandal flopping onto packed earth."""
    out = shaped(biquad(noise(0.12), "band", pitch * 3.2, 1.4), 0.001, decay * 0.6)
    add(out, shaped(tone(0.12, pitch, (1.0, 0.35)), 0.001, decay), gain=0.35)
    return out


def clatter():
    out = silence(0.75)
    for at, pitch, gain in [(0.0, 260, 1.0), (0.035, 340, 0.8), (0.07, 215, 0.75), (0.2, 300, 0.5),
                            (0.31, 240, 0.55), (0.42, 355, 0.4), (0.5, 270, 0.22), (0.57, 320, 0.15)]:
        add(out, knock(pitch, 0.03), at, gain)
    add(out, shaped(biquad(noise(0.3), "low", 900.0), 0.005, 0.07), gain=0.5)
    return out


def place():
    out = shaped(tone(0.2, lambda t: 420.0 + 900.0 * min(t, 0.08), (1.0, 0.3)), 0.002, 0.05)
    add(out, knock(300, 0.02), gain=0.8)
    return out


def step(seed):
    random.seed(seed)
    return shaped(biquad(biquad(noise(0.09), "low", 700.0 + seed * 90), "high", 120.0), 0.006, 0.018)


def bell(freq, seconds=0.5):
    """A struck bamboo or gamelan bar."""
    out = shaped(tone(seconds, freq), 0.002, seconds * 0.28)
    add(out, shaped(tone(seconds, freq * 2.76), 0.002, seconds * 0.09), gain=0.35)
    add(out, shaped(tone(seconds, freq * 5.4), 0.001, seconds * 0.03), gain=0.15)
    return out


def jingle(notes, gap):
    out = silence(0.1)
    for i, freq in enumerate(notes):
        add(out, bell(freq), i * gap)
    return out


def voice(seconds, start, peak, vowel):
    """A child shouting: a rich tone through the two resonances of a vowel."""
    wobble = random.uniform(5.0, 7.5)
    def pitch(t):
        rise = start + (peak - start) * min(1.0, t / 0.22)
        fall = 1.0 - 0.14 * max(0.0, t - seconds * 0.55)
        return rise * fall * (1.0 + 0.018 * math.sin(2 * math.pi * wobble * t))
    raw = tone(seconds, pitch, tuple(1.0 / k for k in range(1, 9)))
    raw = [x + random.uniform(-0.3, 0.3) for x in raw]  # breath
    out = biquad(raw, "band", vowel[0], 4.0)
    add(out, biquad(raw, "band", vowel[1], 6.0), gain=0.7)
    n = len(out)
    return [x * min(1.0, i / (0.07 * RATE), (n - i) / (0.35 * RATE)) for i, x in enumerate(out)]


def cheer():
    random.seed(11)
    out = silence(1.6)
    for _ in range(12):
        start = random.uniform(270.0, 370.0)
        vowel = random.choice([(1000.0, 1750.0), (820.0, 2300.0), (700.0, 2600.0)])
        add(out, voice(random.uniform(0.9, 1.3), start, start * random.uniform(1.2, 1.45), vowel),
            random.uniform(0.0, 0.22), random.uniform(0.6, 1.0))
    for i in range(14):  # claps
        add(out, shaped(biquad(noise(0.05), "band", random.uniform(1100.0, 1900.0), 1.2), 0.001, 0.009),
            0.15 + i * 0.09 + random.uniform(-0.03, 0.03), 0.3)
    return out


def chirp(base, notes):
    out = silence(0.02)
    for i in range(notes):
        length = random.uniform(0.05, 0.09)
        bend = random.uniform(-0.35, 0.45)
        add(out, swell(tone(length, lambda t: base * (1.0 + bend * t / length), (1.0, 0.15))), i * 0.11)
    return out


def ambience(seconds=14.0, blend=1.5):
    """Afternoon in the village: a light breeze, birds and a distant cricket. Loops."""
    random.seed(3)
    total = seconds + blend
    wind = biquad(noise(total), "low", lambda t: 420.0 + 160.0 * math.sin(2 * math.pi * t / seconds), 0.6)
    out = [x * (0.16 + 0.06 * math.sin(2 * math.pi * i / RATE / seconds * 2)) for i, x in enumerate(wind)]
    for _ in range(9):
        add(out, chirp(random.uniform(2300.0, 4200.0), random.randint(2, 5)),
            random.uniform(0.3, seconds - 1.0), random.uniform(0.025, 0.09))
    for start in [2.1, 6.4, 10.9]:  # cricket
        for i in range(9):
            add(out, swell(tone(0.035, 4700.0)), start + i * 0.055, 0.018)
    out = out[:int(total * RATE)]
    # Fold the tail into the start, so that the loop has no seam.
    n, m = int(seconds * RATE), int(blend * RATE)
    for i in range(m):
        k = i / m
        out[i] = out[i] * math.sqrt(k) + out[n + i] * math.sqrt(1.0 - k)
    return out[:n]


def main():
    OUT.mkdir(exist_ok=True)
    random.seed(1)
    save("throw", whoosh(0.3, 500.0, 2400.0), 0.6)
    save("pass", whoosh(0.24, 700.0, 1500.0), 0.4)
    save("catch", knock(230, 0.025), 0.45)
    save("land", shaped(biquad(noise(0.16), "low", 650.0), 0.003, 0.04), 0.5)
    save("hit", slap(), 0.9)
    save("knockdown", clatter(), 0.85)
    save("place", place(), 0.65)
    for i in range(3):
        save("step%d" % (i + 1), step(i + 1), 0.35)
    random.seed(2)
    save("miss", shaped(tone(0.45, lambda t: 420.0 - 340.0 * t, (1.0, 0.25, 0.1)), 0.02, 0.16), 0.3)
    save("win", jingle([523.25, 659.25, 783.99, 1046.5], 0.12), 0.6)
    save("lose", jingle([523.25, 440.0, 349.23], 0.18), 0.5)
    save("cheer", cheer(), 0.6)
    save("click", shaped(tone(0.06, 880.0, (1.0, 0.2)), 0.001, 0.012), 0.35)
    loop = ambience()
    # No fade at the ends of a loop: write it as it is.
    top = max(abs(x) for x in loop)
    with wave.open(str(OUT / "ambience.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(x / top * 0.4 * 32767)) for x in loop))


if __name__ == "__main__":
    main()
