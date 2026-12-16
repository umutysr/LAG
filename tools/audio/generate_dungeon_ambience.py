#!/usr/bin/env python3
"""Create an original, deterministic, looping forgotten-dungeon ambience bed."""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
SECONDS = 30
COUNT = RATE * SECONDS
rng = random.Random(41027)
noise = [rng.uniform(-1.0, 1.0) for _ in range(COUNT)]
out = bytearray()
low = 0.0
mid = 0.0
for i in range(COUNT):
    t = i / RATE
    low += (noise[i] - low) * 0.0018
    mid += (noise[i] - mid) * 0.028
    filtered = mid - low
    breath = 0.72 + 0.28 * math.sin(2 * math.pi * t / 13.7)
    drone = (0.43 * math.sin(2 * math.pi * 48.5 * t)
             + 0.24 * math.sin(2 * math.pi * 52.1 * t + 0.8)
             + 0.12 * math.sin(2 * math.pi * 97.0 * t + 1.2))
    value = 0.12 * low + 0.035 * filtered + 0.028 * breath * drone
    # Sparse stone-water drops with a short cavern reflection.
    for onset in (3.4, 9.8, 17.2, 24.6, 28.1):
        dt = t - onset
        if 0 <= dt < 1.5:
            value += 0.105 * math.exp(-dt * 3.4) * (math.sin(2*math.pi*740*dt) + 0.32*math.sin(2*math.pi*1180*dt))
        echo = dt - 0.53
        if 0 <= echo < 1.4:
            value += 0.027 * math.exp(-echo * 2.7) * math.sin(2*math.pi*510*echo)
    fade = min(1.0, i / (RATE * 0.65), (COUNT - 1 - i) / (RATE * 0.65))
    sample = max(-1.0, min(1.0, value * fade))
    out += struct.pack('<h', round(sample * 32767))

path = Path(__file__).resolve().parents[2] / 'game/assets/audio/ambience/forgotten_dungeon_loop.wav'
with wave.open(str(path), 'wb') as stream:
    stream.setnchannels(1)
    stream.setsampwidth(2)
    stream.setframerate(RATE)
    stream.writeframes(out)
print(f'Generated {path} ({SECONDS}s, {RATE} Hz, mono PCM)')
