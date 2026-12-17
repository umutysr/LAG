#!/usr/bin/env python3
"""Generate short original L.A.G. combat cues with deterministic synthesis."""
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "game/assets/audio/combat"
RATE = 22050


def write(name: str, duration: float, voice) -> None:
    frames = bytearray()
    total = int(RATE * duration)
    for i in range(total):
        t = i / RATE
        envelope = max(0.0, 1.0 - t / duration) ** 2.0
        sample = max(-1.0, min(1.0, voice(t, envelope)))
        frames.extend(struct.pack("<h", int(sample * 32767)))
    with wave.open(str(OUT / name), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(frames)


rng = random.Random(314159)
noise = [rng.uniform(-1, 1) for _ in range(4096)]
write("impact_soft.wav", 0.11, lambda t, e: e * (0.22 * noise[int(t * RATE) % len(noise)] + 0.26 * math.sin(2 * math.pi * (190 - 700 * t) * t)))
write("impact_critical.wav", 0.18, lambda t, e: e * (0.25 * noise[int(t * RATE) % len(noise)] + 0.48 * math.sin(2 * math.pi * (440 - 1100 * t) * t) + 0.2 * math.sin(2 * math.pi * 880 * t)))
write("arrow_release.wav", 0.16, lambda t, e: e * (0.20 * noise[int(t * RATE) % len(noise)] + 0.22 * math.sin(2 * math.pi * (720 - 440 * t) * t)))
write("arcane_release.wav", 0.22, lambda t, e: e * (0.22 * math.sin(2 * math.pi * (330 + 900 * t) * t) + 0.16 * math.sin(2 * math.pi * 660 * t)))
