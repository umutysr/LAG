#!/usr/bin/env python3
"""Pack fixed 96px Hero v3 runtime frames into direction/frame texture atlases."""
from __future__ import annotations

from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
HERO = ROOT / "game/assets/characters/player/hero_v3"
DIRECTIONS = ("n", "ne", "e", "se", "s", "sw", "w", "nw")
CLIPS = (
    "idle", "walk", "run", "unarmed_attack_1", "unarmed_attack_2",
    "unarmed_attack_3", "sword_attack_1", "heavy_attack_1", "dagger_attack_1",
    "bow_attack", "staff_attack", "spell_cast", "hit_reaction", "death",
)


def main() -> None:
    target = HERO / "atlases"
    target.mkdir(parents=True, exist_ok=True)
    for clip in CLIPS:
        atlas = Image.new("RGBA", (12 * 96, 8 * 96), (0, 0, 0, 0))
        for direction_index, direction in enumerate(DIRECTIONS):
            for frame_index in range(12):
                frame_path = HERO / clip / direction / f"frame_{frame_index:02}.png"
                with Image.open(frame_path) as frame:
                    if frame.size != (96, 96):
                        raise ValueError(f"Unexpected hero frame size: {frame_path} {frame.size}")
                    atlas.alpha_composite(frame.convert("RGBA"), (frame_index * 96, direction_index * 96))
        atlas.save(target / f"{clip}.png", optimize=True)
    print(f"Packed {len(CLIPS)} clips into 1152x768 atlases")


if __name__ == "__main__":
    main()
