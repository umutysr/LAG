#!/usr/bin/env python3
"""Structural checks for the Bible-to-runtime animation asset pipeline."""
import hashlib
import json
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROFILES = json.loads((ROOT / "game/resources/catalogs/ability_animation_profiles.json").read_text(encoding="utf-8"))
active = json.loads((ROOT / "game/resources/catalogs/active_abilities.json").read_text(encoding="utf-8"))
passive = json.loads((ROOT / "game/resources/catalogs/passive_abilities.json").read_text(encoding="utf-8"))
profiles = PROFILES["profiles"]
assert len(active) == 40 and len(passive) == 80
assert set(profiles) == {x["id"] for x in active + passive}
assert PROFILES["active_count"] == 40 and PROFILES["passive_count"] == 80
assert PROFILES["visual_level_count"] == 600
for code, profile in profiles.items():
    assert len(profile["stages"]) == 5, code
    assert all(s["level"] == i + 1 and len(s["cumulative_motifs_tr"]) == i + 1 for i, s in enumerate(profile["stages"])), code
    assert profile["motion_description_tr"] and profile["audio_cue_tr"], code

poses = ROOT / "game/assets/characters/player/hero_v2/abilities"
levels = ROOT / "game/assets/characters/player/hero_v2/ability_levels"
passive_levels = ROOT / "game/assets/abilities/passive_motifs"
audio = ROOT / "game/assets/audio/abilities"
active_ids = {x["id"] for x in active}
for code in active_ids:
    assert (poses / f"{code}.png").is_file(), f"missing key pose {code}"
    hashes = [hashlib.sha256((levels / f"{code}_L{i}.png").read_bytes()).hexdigest() for i in range(1, 6)]
    assert len(set(hashes)) == 5, f"non-distinct level pose {code}"
for code, profile in profiles.items():
    if profile["type"] != "passive": continue
    hashes = [hashlib.sha256((passive_levels / f"{code}_L{i}.png").read_bytes()).hexdigest() for i in range(1, 6)]
    assert len(set(hashes)) == 5, f"non-distinct passive level motif {code}"
    assert profile.get("runtime_event"), f"missing runtime event mapping {code}"
audio_hashes = []
for code in profiles:
    path = audio / f"{code}.wav"
    assert path.is_file() and path.stat().st_size > 500, f"missing/empty cue {code}"
    with wave.open(str(path), "rb") as wav:
        assert wav.getnchannels() == 1 and wav.getframerate() == 22050, code
    audio_hashes.append(hashlib.sha256(path.read_bytes()).hexdigest())
assert len(set(audio_hashes)) == 120, "ability cues must be distinct"
print("ANIMATION_ASSETS_PASS: 120 stable IDs, 600 level profiles, 40 x 5 active poses, 80 x 5 passive motifs, 120 unique WAV cues")
