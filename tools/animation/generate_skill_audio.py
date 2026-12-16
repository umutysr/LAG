#!/usr/bin/env python3
"""Offline deterministic synthesis of unique short cues from ANIMATION_BIBLE profiles."""
from __future__ import annotations
import hashlib
import json
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROFILES = ROOT / "game/resources/catalogs/ability_animation_profiles.json"
OUT = ROOT / "game/assets/audio/abilities"
RATE = 22050

FAMILIES = {
    "metal": ("metal", "çelik", "zincir", "çın", "sürgü", "perçin", "klik", "tik", "kristal", "cam"),
    "stone": ("taş", "kaya", "kırıl", "bas", "gümbürtü", "tok", "davul", "burç"),
    "wind": ("esinti", "rüzgâr", "rüzgar", "flüt", "kuş", "kanat", "hışırtı", "yaprak", "nefes", "soluk", "fısıltı"),
    "fire": ("kor", "alev", "körük", "puf", "patlama", "cız", "asit", "fokurtu", "baloncuk"),
    "magic": ("koro", "ruh", "çan", "nota", "akor", "yankı", "gece", "vakum", "sonsuz", "gizem", "yıldız", "saat", "tik tak"),
}


def family_for(cue: str) -> str:
    lowered = cue.casefold()
    for family, words in FAMILIES.items():
        if any(word in lowered for word in words):
            return family
    return "magic"


def synthesize(ability_id: str, cue: str, family: str) -> bytes:
    seed = int.from_bytes(hashlib.sha256((ability_id + cue).encode("utf-8")).digest()[:8], "little")
    rng = random.Random(seed)
    duration = rng.uniform(0.19, 0.47) if family != "stone" else rng.uniform(0.24, 0.54)
    count = int(RATE * duration)
    base = {"metal": 660, "stone": 74, "wind": 420, "fire": 185, "magic": 310}[family]
    base *= rng.uniform(0.82, 1.24)
    attack = rng.uniform(0.004, 0.025)
    decay = rng.uniform(0.045, 0.14)
    output = bytearray()
    phases = [rng.random() * math.tau for _ in range(5)]
    for index in range(count):
        t = index / RATE
        remaining = duration - t
        env = min(1.0, t / attack) * min(1.0, remaining / decay)
        vibrato = 1.0 + 0.014 * math.sin(math.tau * rng.uniform(3.4, 6.2) * t)
        f = base * vibrato
        if family == "metal":
            value = 0.48 * math.sin(math.tau * f * t + phases[0]) + 0.24 * math.sin(math.tau * f * 2.71 * t + phases[1]) + 0.12 * math.sin(math.tau * f * 4.03 * t + phases[2])
        elif family == "stone":
            impact = math.exp(-t * rng.uniform(8.0, 16.0))
            value = 0.55 * math.sin(math.tau * f * t + phases[0]) * impact + 0.22 * math.sin(math.tau * f * 0.49 * t + phases[1])
            if t < 0.035: value += rng.uniform(-0.7, 0.7) * (1.0 - t / 0.035)
        elif family == "wind":
            value = 0.42 * math.sin(math.tau * f * t + phases[0]) + 0.20 * math.sin(math.tau * f * 1.51 * t + phases[1]) + rng.uniform(-0.22, 0.22)
        elif family == "fire":
            value = 0.38 * math.sin(math.tau * f * t + phases[0]) + 0.28 * rng.uniform(-1.0, 1.0)
            value *= 0.8 + 0.2 * math.sin(math.tau * rng.uniform(17, 31) * t)
        else:
            value = 0.40 * math.sin(math.tau * f * t + phases[0]) + 0.20 * math.sin(math.tau * f * 1.498 * t + phases[1]) + 0.13 * math.sin(math.tau * f * 2.006 * t + phases[2])
        sample = max(-1.0, min(1.0, value * env * rng.uniform(0.82, 1.0) * 0.74))
        output.extend(struct.pack("<h", round(sample * 32767)))
    return bytes(output)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    data = json.loads(PROFILES.read_text(encoding="utf-8"))["profiles"]
    counts = {family: 0 for family in FAMILIES}
    counts["magic"] = 0
    for ability_id, profile in data.items():
        cue = profile["audio_cue_tr"]
        family = family_for(cue)
        counts[family] += 1
        with wave.open(str(OUT / f"{ability_id}.wav"), "wb") as output:
            output.setnchannels(1)
            output.setsampwidth(2)
            output.setframerate(RATE)
            output.writeframes(synthesize(ability_id, cue, family))
    print(f"SYNTHESIZED {len(data)} unique offline cues at {RATE} Hz; families={counts}")

if __name__ == "__main__": main()
