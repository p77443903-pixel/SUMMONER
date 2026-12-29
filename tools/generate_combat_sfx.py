#!/usr/bin/env python3
"""Synthesises the combat SFX (16-bit mono WAV, stdlib only) into assets/audio/.

To replace any of them with a recorded sound, drop assets/audio/custom/<name>.ogg or .wav;
AudioManager prefers it automatically.
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio"
TAU = 2.0 * math.pi


def env(t: float, attack: float, dur: float, power: float = 2.0) -> float:
    if t < 0.0 or t >= dur:
        return 0.0
    if t < attack:
        return t / attack
    return (1.0 - (t - attack) / (dur - attack)) ** power


def lowpass(samples: list[float], cutoff_hz: float) -> list[float]:
    k = 1.0 - math.exp(-TAU * cutoff_hz / RATE)
    y, out = 0.0, []
    for s in samples:
        y += k * (s - y)
        out.append(y)
    return out


def noise(n: int, seed: int) -> list[float]:
    rng = random.Random(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def band(samples: list[float], lo: float, hi: float) -> list[float]:
    a, b = lowpass(samples, hi), lowpass(samples, lo)
    return [x - y for x, y in zip(a, b)]


def save(name: str, samples: list[float], peak: float) -> None:
    top = max(abs(s) for s in samples) or 1.0
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s / top * peak * 32767)) for s in samples))
    print(f"{name}: {len(samples) / RATE:.2f}s")


def metal(t: float, base: float, partials: tuple, dur: float) -> float:
    """Inharmonic partials with faster decay up high read as struck steel."""
    return sum(math.sin(TAU * base * r * t + r) * env(t, 0.001, dur / (1.0 + i * 0.35), 2.4) / (1.0 + i * 0.5)
               for i, r in enumerate(partials))


def impact(name: str, base: float, partials: tuple, seed: int, ghost: float) -> None:
    dur = 0.55
    n = int(RATE * dur)
    crack = band(noise(n, seed), 1500, 7000)
    air = band(noise(n, seed + 1), 500, 2200)
    out = []
    for i in range(n):
        t = i / RATE
        thump = math.sin(TAU * (90 * t + 7.0 * (1 - math.exp(-t * 22)))) * env(t, 0.002, 0.22)
        wail = math.sin(TAU * 330 * t + 5.0 * math.sin(TAU * 6 * t)) * env(t, 0.03, dur, 1.5)
        out.append(thump * 0.9 + crack[i] * env(t, 0.001, 0.07) * 1.4 + metal(t, base, partials, dur) * 0.42
                   + ghost * (wail * 0.3 + air[i] * env(t, 0.04, dur, 1.4) * 0.8))
    save(name, out, 0.9)


def swing(name: str, dur: float, lo: float, hi: float, seed: int, ghost: float) -> None:
    n = int(RATE * dur)
    src = noise(n, seed)
    y, z, out = 0.0, 0.0, []
    for i in range(n):
        t = i / RATE
        shape = math.sin(math.pi * t / dur)
        cut = lo + (hi - lo) * shape ** 2
        y += (1 - math.exp(-TAU * cut / RATE)) * (src[i] - y)
        z += (1 - math.exp(-TAU * cut * 0.35 / RATE)) * (y - z)
        moan = math.sin(TAU * (240 - 90 * t / dur) * t + 3.0 * math.sin(TAU * 9 * t))
        out.append((y - z) * shape ** 1.5 + ghost * moan * shape * 0.12)
    save(name, out, 0.7)


def growl(name: str, dur: float, f0: float, f1: float, seed: int, attack: float, peak: float) -> None:
    n = int(RATE * dur)
    breath = band(noise(n, seed), 180, 900)
    rough = lowpass(noise(n, seed + 1), 30)
    phase, raw = 0.0, []
    for i in range(n):
        t = i / RATE
        freq = f0 + (f1 - f0) * t / dur
        phase += freq * (1.0 + rough[i] * 0.9) / RATE
        saw = 2.0 * (phase % 1.0) - 1.0
        sub = math.sin(TAU * phase * 0.5)
        tremor = 0.65 + 0.35 * math.sin(TAU * 27 * t)
        raw.append(math.tanh((saw * 0.9 + sub * 0.7 + breath[i] * 1.6) * 2.2) * tremor * env(t, attack, dur, 1.3))
    save(name, lowpass(raw, 1500), peak)


def rumble() -> None:
    dur = 3.5
    n = int(RATE * dur)
    deep = lowpass(lowpass(noise(n, 71), 90), 90)
    top = max(map(abs, deep))
    shimmer = band(noise(n, 72), 1800, 4200)
    out = []
    for i in range(n):
        t = i / RATE
        swell = min(1.0, t / 1.7) * min(1.0, (dur - t) / 0.9)
        drone = math.sin(TAU * 41 * t) + 0.7 * math.sin(TAU * 61.5 * t + math.sin(TAU * 0.8 * t))
        hit = math.sin(TAU * (48 * t + 6 * (1 - math.exp(-(t - 1.7) * 6)))) * env(t - 1.7, 0.005, 1.4) if t >= 1.7 else 0.0
        rise = shimmer[i] * env(t - 0.6, 1.1, 1.6, 1.5) * 0.35
        out.append((deep[i] / top * 1.4 + drone * 0.35) * swell + hit * 1.3 + rise)
    save("summon_rumble", out, 0.9)


if __name__ == "__main__":
    impact("impact_sword", 620.0, (1.0, 1.73, 2.41, 3.58, 5.12), 11, 0.0)
    impact("impact_scythe", 410.0, (1.0, 1.52, 2.77, 4.07, 5.9), 23, 1.0)
    swing("swing_sword", 0.30, 250, 2600, 31, 0.0)
    swing("swing_scythe", 0.36, 350, 3400, 41, 1.0)
    growl("boss_windup", 0.70, 52, 96, 51, 0.45, 0.75)
    growl("boss_roar", 1.50, 92, 58, 61, 0.10, 0.92)
    growl("boss_death", 2.00, 80, 28, 67, 0.04, 0.92)
    rumble()


def sapphire_shot() -> None:
    """Arcane bolt: falling chime over a soft burst, deliberately not a gunshot."""
    dur = 0.22
    n = int(RATE * dur)
    air = band(noise(n, 81), 900, 3800)
    phase, out = 0.0, []
    for i in range(n):
        t = i / RATE
        phase += (1500 - 4200 * t) / RATE
        out.append(math.sin(TAU * phase) * env(t, 0.004, dur) + math.sin(TAU * 1.503 * phase) * env(t, 0.004, 0.12) * 0.5
                   + air[i] * env(t, 0.002, 0.09) * 0.7)
    save("sapphire_shot", out, 0.65)


if __name__ == "__main__":
    sapphire_shot()
