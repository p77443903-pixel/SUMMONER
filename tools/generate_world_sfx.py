#!/usr/bin/env python3
"""Generates original procedural ambience & gameplay SFX WAVs for SUMMONER v0.8.0."""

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
            frames.extend(struct.pack("<h", int(clamped * 28000)))
        wf.writeframes(bytes(frames))
    print(f"Wrote {name} ({len(samples)/SAMPLE_RATE:.2f}s)")


def env_ad(t: float, attack: float, duration: float, decay_pow: float = 2.0) -> float:
    if t < 0.0 or t > duration:
        return 0.0
    if t < attack:
        return t / max(0.0001, attack)
    rem = 1.0 - (t - attack) / max(0.0001, duration - attack)
    return max(0.0, rem) ** decay_pow


def gen_ambience(seed: int, base_freqs: list[float], noise_cutoff: float, dur: float = 2.6) -> list[float]:
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(seed)
    lp = 0.0
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        # Smooth cross-fade-friendly envelope for looping ambience.
        fade = math.sin(math.pi * t / dur) ** 0.35
        lp += noise_cutoff * (rng.uniform(-1.0, 1.0) - lp)
        pad = sum(math.sin(2.0 * math.pi * f * t + math.sin(2.0 * math.pi * 0.25 * t)) for f in base_freqs) / max(1, len(base_freqs))
        out.append((pad * 0.22 + lp * 0.28) * fade * 0.55)
    return out


def gen_tone(freqs: list[tuple[float, float, float]], dur: float) -> list[float]:
    n = int(SAMPLE_RATE * dur)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        v = 0.0
        for freq, start, length in freqs:
            lt = t - start
            if 0.0 <= lt <= length:
                v += (math.sin(2.0 * math.pi * freq * lt) + 0.22 * math.sin(4.0 * math.pi * freq * lt)) * env_ad(lt, 0.008, length, 2.0)
        out.append(v * 0.38)
    return out


def gen_noise_burst(dur: float, cutoff: float, seed: int, pitch_drop: float = 120.0) -> list[float]:
    n = int(SAMPLE_RATE * dur)
    rng = random.Random(seed)
    lp = 0.0
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        lp += cutoff * (rng.uniform(-1.0, 1.0) - lp)
        thump = math.sin(2.0 * math.pi * (pitch_drop * math.exp(-t * 10.0) + 42.0) * t)
        out.append((lp * 0.8 + thump * 0.55) * env_ad(t, 0.004, dur, 2.0) * 0.72)
    return out


def main() -> None:
    # 5 Distinct Realm Ambient Beds
    write_wav("amb_heaven.wav", gen_ambience(11, [261.63, 329.63, 392.0], 0.03))
    write_wav("amb_haunted.wav", gen_ambience(22, [110.0, 116.54, 164.81], 0.02))
    write_wav("amb_shadow.wav", gen_ambience(33, [146.83, 220.0, 293.66], 0.035))
    write_wav("amb_military.wav", gen_ambience(44, [98.0, 146.83], 0.06))
    write_wav("amb_temple.wav", gen_ambience(55, [196.0, 293.66, 392.0], 0.045))

    # Gameplay / UI / Event SFX
    write_wav("weapon_pickup.wav", gen_tone([(587.33, 0.0, 0.14), (880.0, 0.06, 0.22)], 0.30))
    write_wav("trap_trigger.wav", gen_noise_burst(0.32, 0.28, 701, 210.0))
    write_wav("boss_spawn.wav", gen_tone([(110.0, 0.0, 0.65), (164.81, 0.08, 0.65), (82.41, 0.16, 0.75)], 0.92))
    write_wav("ui_click.wav", gen_tone([(880.0, 0.0, 0.07)], 0.08))
    write_wav("zone_warning.wav", gen_tone([(440.0, 0.0, 0.18), (349.23, 0.20, 0.24)], 0.48))
    write_wav("low_hp.wav", gen_tone([(220.0, 0.0, 0.14), (196.0, 0.18, 0.16)], 0.38))
    write_wav("footstep.wav", gen_noise_burst(0.09, 0.16, 707, 90.0))


if __name__ == "__main__":
    main()
