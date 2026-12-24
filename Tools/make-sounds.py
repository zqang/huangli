#!/usr/bin/env python3
"""Makes the three sounds of the app from noise and decaying tones. Run: python3 Tools/make-sounds.py"""
import math, pathlib, random, struct, wave

RATE = 44100
OUT = pathlib.Path(__file__).parent.parent / "Huangli" / "Sounds"


def low(signal, cutoff):
    k, y, out = 1 - math.exp(-2 * math.pi * cutoff / RATE), 0.0, []
    for x in signal:
        y += k * (x - y)
        out.append(y)
    return out


def high(signal, cutoff):
    return [x - y for x, y in zip(signal, low(signal, cutoff))]


def save(name, signal, peak):
    top = max(map(abs, signal))
    fade = int(RATE * 0.01)
    n = len(signal)
    data = b"".join(struct.pack("<h", int(32767 * peak * x / top * min(1, (n - i) / fade))) for i, x in enumerate(signal))
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE); f.writeframes(data)


def tear():
    """Fibres break one after another, faster and faster, and the last ones let go together."""
    rng, length = random.Random(8), 0.46
    n = int(RATE * length)
    out = [0.0] * n
    at = 0.0
    while at < length - 0.03:
        p = at / length
        start, size = int(at * RATE), rng.paretovariate(2.2) * (0.35 + 0.65 * math.sin(math.pi * min(1, p * 1.15)) ** 0.6)
        decay = rng.uniform(0.0004, 0.0022) * RATE
        for i in range(min(int(decay * 5), n - start)):
            out[start + i] += min(size, 4) * rng.uniform(-1, 1) * math.exp(-i / decay)
        at += rng.expovariate(500 + 1700 * p)
    slow = low([rng.uniform(-1, 1) for _ in range(n)], 28)
    top = max(map(abs, slow))
    hiss = [rng.uniform(-1, 1) * (0.10 + 0.35 * abs(s) / top) * math.sin(math.pi * i / n) ** 0.7 for i, s in enumerate(slow)]
    return low(high([a + b for a, b in zip(out, hiss)], 1100), 9500)


def blocks():
    """Two bamboo-root blocks land, one just after the other, and rattle twice."""
    rng = random.Random(3)
    n = int(RATE * 0.62)
    out = [0.0] * n
    for when, force, tone in [(0.0, 1.0, 690), (0.052, 0.8, 835), (0.150, 0.34, 705), (0.196, 0.28, 850), (0.262, 0.13, 690), (0.292, 0.10, 835)]:
        start = int(when * RATE)
        for ratio, level, decay in [(1, 1.0, 0.030), (2.42, 0.55, 0.016), (4.15, 0.30, 0.009), (6.3, 0.16, 0.005), (0.24, 0.55, 0.034)]:
            f, phase = tone * ratio * rng.uniform(0.99, 1.01), rng.uniform(0, 1)
            for i in range(min(int(decay * 7 * RATE), n - start)):
                out[start + i] += force * level * math.exp(-i / (decay * RATE)) * math.sin(2 * math.pi * f * i / RATE + phase)
        for i in range(int(0.004 * RATE)):
            out[start + i] += force * 0.5 * rng.uniform(-1, 1) * math.exp(-i / (0.0009 * RATE))
    return low(out, 8000)


def stamp():
    """Stone on paper on a wooden table."""
    rng = random.Random(5)
    n = int(RATE * 0.20)
    thud = [math.exp(-i / (0.030 * RATE)) * math.sin(2 * math.pi * (150 - 200 * min(i / RATE, 0.2)) * i / RATE) for i in range(n)]
    pad = low([rng.uniform(-1, 1) * math.exp(-i / (0.011 * RATE)) for i in range(n)], 1500)
    knock = [math.exp(-i / (0.008 * RATE)) * math.sin(2 * math.pi * 430 * i / RATE) for i in range(n)]
    return [a + 2.4 * b + 0.35 * c for a, b, c in zip(thud, pad, knock)]


if __name__ == "__main__":
    save("tear", tear(), 0.55)
    save("blocks", blocks(), 0.7)
    save("stamp", stamp(), 0.5)
