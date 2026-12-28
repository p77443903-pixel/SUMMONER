#!/usr/bin/env python3
"""Generates Sprint 2 Champion ability SFX (16-bit mono PCM WAV, zero external deps)."""

from __future__ import annotations

import math
import os
import random
import struct
import wave

SAMPLE_RATE = 22050
OUT_DIR = "/home/antigravity/SUMMONER/assets/audio"


def write_wav(name: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-1.0, min(1.0, s))
            frames.extend(struct.pack("<h", int(clamped * 30000)))
        wf.writeframes(bytes(frames))
    print(f"Wrote {name} ({len(samples)/SAMPLE_RATE:.2f}s)")


def env_ad(t: float, attack: float, duration: float, decay_pow: float = 2.0) -> float:
    if t < 0.0 or t > duration:
        return 0.0
    if t < attack:
        return t / max(0.0001, attack)
    rem = 1.0 - (t - attack) / max(0.0001, duration - attack)
    return max(0.0, rem) ** decay_pow


def gen_ability_slam() -> list[float]:
    dur = 0.45
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(301)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        bass = math.sin(2.0 * math.pi * (140.0 * math.exp(-t * 9.0) + 38.0) * t) * env_ad(t, 0.005, dur, 1.8)
        ring = math.sin(2.0 * math.pi * 660.0 * t) * env_ad(t, 0.01, 0.35, 2.2) * 0.25
        crunch = rng.uniform(-1.0, 1.0) * env_ad(t, 0.004, 0.16, 2.4) * 0.42
        out.append((bass * 0.8 + ring + crunch) * 0.85)
    return out


def gen_ability_shield() -> list[float]:
    dur = 0.52
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        c1 = math.sin(2.0 * math.pi * 392.0 * t)
        c2 = math.sin(2.0 * math.pi * 587.33 * t) * 0.65
        c3 = math.sin(2.0 * math.pi * 783.99 * t) * 0.45
        shimmer = 1.0 + 0.18 * math.sin(2.0 * math.pi * 14.0 * t)
        out.append((c1 + c2 + c3) * shimmer * env_ad(t, 0.04, dur, 1.9) * 0.34)
    return out


def gen_ability_beam() -> list[float]:
    dur = 0.85
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(303)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 220.0 + 620.0 * math.exp(-t * 2.5)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        chord = math.sin(phase) * 0.45 + math.sin(phase * 1.5) * 0.28 + math.sin(2.0 * math.pi * 62.0 * t) * 0.42
        roar = rng.uniform(-1.0, 1.0) * 0.26
        out.append((chord + roar) * env_ad(t, 0.03, dur, 1.6) * 0.72)
    return out


def gen_ability_pulse() -> list[float]:
    dur = 0.42
    n = int(SAMPLE_RATE * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 640.0 * math.exp(-t * 3.8) + 120.0
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        wobble = math.sin(2.0 * math.pi * 18.0 * t) * 0.25 + 0.75
        out.append((math.sin(phase) + 0.3 * math.sin(phase * 2.0)) * wobble * env_ad(t, 0.02, dur, 1.7) * 0.56)
    return out


def gen_ability_explosion() -> list[float]:
    dur = 0.62
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(305)
    lp = 0.0
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        noise = rng.uniform(-1.0, 1.0)
        lp += (0.06 + 0.22 * math.exp(-t * 6.0)) * (noise - lp)
        boom = math.sin(2.0 * math.pi * (95.0 * math.exp(-t * 7.5) + 32.0) * t) * env_ad(t, 0.005, dur, 1.7)
        out.append((lp * 1.35 * env_ad(t, 0.005, dur, 1.9) + boom * 0.75) * 0.88)
    return out


def gen_ability_dash_slash() -> list[float]:
    dur = 0.20
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(306)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 920.0 - 620.0 * (t / dur)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        hiss = rng.uniform(-1.0, 1.0) * 0.35
        out.append((math.sin(phase) * 0.65 + hiss) * env_ad(t, 0.01, dur, 1.8) * 0.72)
    return out


def gen_ability_parry() -> list[float]:
    dur = 0.44
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        ping = (
            math.sin(2.0 * math.pi * 1046.5 * t) * 0.55
            + math.sin(2.0 * math.pi * 1567.98 * t) * 0.40
            + math.sin(2.0 * math.pi * 2093.0 * t) * 0.25
        )
        out.append(ping * env_ad(t, 0.003, dur, 2.3) * 0.68)
    return out


def main() -> None:
    write_wav("ability_slam.wav", gen_ability_slam())
    write_wav("ability_shield.wav", gen_ability_shield())
    write_wav("ability_beam.wav", gen_ability_beam())
    write_wav("ability_pulse.wav", gen_ability_pulse())
    write_wav("ability_explosion.wav", gen_ability_explosion())
    write_wav("ability_dash_slash.wav", gen_ability_dash_slash())
    write_wav("ability_parry.wav", gen_ability_parry())


if __name__ == "__main__":
    main()
