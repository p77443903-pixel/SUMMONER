#!/usr/bin/env python3
"""Generates clean, lightweight 16-bit mono PCM WAV sound effects for SUMMONER Milestone 3.
Zero external dependencies (stdlib math/wave/struct/random only).
"""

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
    print(f"Wrote {name} ({len(samples)} samples, {len(samples)/SAMPLE_RATE:.2f}s)")


def env_ad(t: float, attack: float, duration: float, decay_pow: float = 2.0) -> float:
    if t < 0.0 or t > duration:
        return 0.0
    if t < attack:
        return t / max(0.0001, attack)
    rem = 1.0 - (t - attack) / max(0.0001, duration - attack)
    return max(0.0, rem) ** decay_pow


def gen_sword_swing() -> list[float]:
    dur = 0.24
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(101)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        # Band-like sweeping noise whoosh + crisp airy whine.
        noise = rng.uniform(-1.0, 1.0)
        cutoff = 0.08 + 0.34 * math.sin((t / dur) * math.pi)
        lp += cutoff * (noise - lp)
        tone = math.sin(2.0 * math.pi * (520.0 - 300.0 * (t / dur)) * t) * 0.22
        amp = env_ad(t, 0.04, dur, 1.6)
        out.append((lp * 1.15 + tone) * amp * 0.72)
    return out


def gen_hit_impact() -> list[float]:
    dur = 0.22
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(202)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        thump = math.sin(2.0 * math.pi * (165.0 * math.exp(-t * 14.0) + 48.0) * t) * env_ad(t, 0.004, dur, 2.2)
        crunch = rng.uniform(-1.0, 1.0) * env_ad(t, 0.002, 0.075, 2.4) * 0.55
        spark = math.sin(2.0 * math.pi * 1180.0 * t) * env_ad(t, 0.002, 0.06, 2.8) * 0.20
        out.append((thump * 0.85 + crunch + spark) * 0.82)
    return out


def gen_jump() -> list[float]:
    dur = 0.16
    n = int(SAMPLE_RATE * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 180.0 + 340.0 * (t / dur) ** 0.75
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        out.append(math.sin(phase) * env_ad(t, 0.015, dur, 1.7) * 0.42)
    return out


def gen_pickup_orb() -> list[float]:
    dur = 0.48
    n = int(SAMPLE_RATE * dur)
    notes = [(523.25, 0.0), (659.25, 0.08), (783.99, 0.16)]
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        v = 0.0
        for freq, start in notes:
            lt = t - start
            if lt >= 0.0:
                v += (math.sin(2.0 * math.pi * freq * lt) + 0.25 * math.sin(4.0 * math.pi * freq * lt)) * env_ad(lt, 0.01, 0.30, 2.1)
        out.append(v * 0.30)
    return out


def gen_seal_collect() -> list[float]:
    dur = 1.05
    n = int(SAMPLE_RATE * dur)
    # Lush fantasy major-9th arpeggio chime.
    notes = [(440.0, 0.0), (554.37, 0.09), (659.25, 0.18), (880.0, 0.28), (1108.73, 0.40)]
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        v = 0.0
        for freq, start in notes:
            lt = t - start
            if lt >= 0.0:
                v += (
                    math.sin(2.0 * math.pi * freq * lt)
                    + 0.30 * math.sin(2.0 * math.pi * freq * 2.0 * lt)
                    + 0.12 * math.sin(2.0 * math.pi * freq * 3.0 * lt)
                ) * env_ad(lt, 0.012, 0.65, 2.0)
        out.append(v * 0.22)
    return out


def gen_chest_open() -> list[float]:
    dur = 0.58
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(303)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        # Subtle latch clunk + warm gold chime.
        clunk = math.sin(2.0 * math.pi * 130.0 * t) * env_ad(t, 0.005, 0.11, 2.6) * 0.55
        creak = rng.uniform(-0.2, 0.2) * env_ad(t, 0.02, 0.15, 2.0)
        chime1 = math.sin(2.0 * math.pi * 587.33 * max(0.0, t - 0.12)) * env_ad(t - 0.12, 0.01, 0.40, 2.0)
        chime2 = math.sin(2.0 * math.pi * 880.00 * max(0.0, t - 0.22)) * env_ad(t - 0.22, 0.01, 0.35, 2.2)
        out.append((clunk + creak + (chime1 + chime2) * 0.38) * 0.65)
    return out


def gen_discovery_chime() -> list[float]:
    dur = 1.15
    n = int(SAMPLE_RATE * dur)
    notes = [(392.0, 0.0), (493.88, 0.12), (587.33, 0.24), (783.99, 0.38)]
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        v = 0.0
        for freq, start in notes:
            lt = t - start
            if lt >= 0.0:
                v += (math.sin(2.0 * math.pi * freq * lt) + 0.22 * math.sin(4.0 * math.pi * freq * lt)) * env_ad(lt, 0.02, 0.72, 2.2)
        out.append(v * 0.24)
    return out


def gen_gate_unseal() -> list[float]:
    dur = 1.25
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(404)
    lp = 0.0
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        noise = rng.uniform(-1.0, 1.0)
        lp += 0.035 * (noise - lp)
        rumble = (lp * 2.1 + math.sin(2.0 * math.pi * 62.0 * t) * 0.45) * env_ad(t, 0.08, dur, 1.4)
        bell = math.sin(2.0 * math.pi * 293.66 * max(0.0, t - 0.25)) * env_ad(t - 0.25, 0.01, 0.95, 2.4) * 0.42
        out.append((rumble * 0.55 + bell) * 0.78)
    return out


def gen_enemy_telegraph() -> list[float]:
    dur = 0.46
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 160.0 + 360.0 * (t / dur) ** 1.3
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        tone = math.sin(phase) + 0.35 * math.sin(phase * 1.5)
        out.append(tone * env_ad(t, 0.06, dur, 1.6) * 0.32)
    return out


def main() -> None:
    write_wav("sword_swing.wav", gen_sword_swing())
    write_wav("hit_impact.wav", gen_hit_impact())
    write_wav("jump.wav", gen_jump())
    write_wav("pickup_orb.wav", gen_pickup_orb())
    write_wav("seal_collect.wav", gen_seal_collect())
    write_wav("chest_open.wav", gen_chest_open())
    write_wav("discovery_chime.wav", gen_discovery_chime())
    write_wav("gate_unseal.wav", gen_gate_unseal())
    write_wav("enemy_telegraph.wav", gen_enemy_telegraph())


if __name__ == "__main__":
    main()
