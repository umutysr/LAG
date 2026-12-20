#!/usr/bin/env python3
"""Split authored 4x3 hero pose sheets into foot-aligned runtime frames."""
from __future__ import annotations

import argparse
import json
import statistics
from pathlib import Path
from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art_source/hero/generated"
OUTPUT = ROOT / "game/assets/characters/player/hero_v3"
CANVAS = (96, 96)
FEET = (48, 92)
TARGET_HEIGHT = 68
# Idle reference art is 74–76 alpha-visible pixels tall. Walk and run were
# authored to 68 px, making the hero visibly shrink at locomotion transitions.
# A single isotropic scale is chosen for each authored direction sheet and
# applied to every pose in that clip; pose-specific anatomy and knee bends stay
# intact, and the boot-contact point remains locked to FEET.
LOCOMOTION_TARGET_HEIGHT = 75

SHEETS = {
    "walk_south_12_pose_sheet.png": ("walk", "s", True),
    "walk_north_12_pose_sheet.png": ("walk", "n", True),
    "walk_east_12_pose_sheet.png": ("walk", "e", True),
    "walk_southeast_12_pose_sheet.png": ("walk", "se", True),
    "walk_northeast_12_pose_sheet.png": ("walk", "ne", True),
    "run_south_12_pose_sheet.png": ("run", "s", False),
    "run_north_12_pose_sheet.png": ("run", "n", False),
    "run_east_12_pose_sheet.png": ("run", "e", True),
    "run_southeast_12_pose_sheet.png": ("run", "se", True),
    "run_northeast_12_pose_sheet.png": ("run", "ne", True),
    "idle_south_12_pose_sheet.png": ("idle", "s", True),
    "unarmed_combo_1_east_12_pose_sheet.png": ("unarmed_attack_1", "e", False),
    "unarmed_combo_2_east_12_pose_sheet.png": ("unarmed_attack_2", "e", False),
    "unarmed_combo_3_east_12_pose_sheet.png": ("unarmed_attack_3", "e", False),
    "sword_form_east_12_pose_sheet.png": ("sword_attack_1", "e", False),
    "heavy_melee_form_east_12_pose_sheet.png": ("heavy_attack_1", "e", False),
    "dagger_form_east_12_pose_sheet.png": ("dagger_attack_1", "e", False),
    "bow_cast_east_12_pose_sheet.png": ("bow_attack", "e", False),
    "staff_cast_east_12_pose_sheet.png": ("staff_attack", "e", False),
    "hit_south_12_pose_sheet.png": ("hit_reaction", "s", False),
    "death_south_12_pose_sheet.png": ("death", "s", False),
}


def split_sheet(path: Path) -> list[Image.Image]:
    image = Image.open(path).convert("RGBA")
    frames = []
    for row in range(3):
        for col in range(4):
            left, right = round(col * image.width / 4), round((col + 1) * image.width / 4)
            top, bottom = round(row * image.height / 3), round((row + 1) * image.height / 3)
            frame = image.crop((left, top, right, bottom))
            alpha = frame.getchannel("A").point(lambda px: 255 if px > 20 else 0)
            bbox = alpha.getbbox()
            if bbox is None:
                raise ValueError(f"Empty frame: {path.name} row={row} col={col}")
            frames.append(frame.crop(bbox))
    return frames


def foot_anchor(frame: Image.Image) -> tuple[float, float]:
    pixels = frame.load()
    candidates: list[tuple[int, int]] = []
    y_start = max(0, frame.height - 42)
    for y in range(y_start, frame.height):
        for x in range(frame.width):
            r, g, b, a = pixels[x, y]
            # Leather boots and wraps are warm, unlike the cool painted ground shadow.
            if a > 80 and r > 76 and r > g * 1.12 and g > b * 1.12:
                candidates.append((x, y))
    if candidates:
        deepest = max(y for _, y in candidates)
        row = [(x, y) for x, y in candidates if y >= deepest - 2]
        return (statistics.mean(x for x, _ in row), float(deepest))
    return (frame.width * 0.5, float(frame.height - 1))


def normalize_clip(frames: list[Image.Image], target_height: int = TARGET_HEIGHT) -> list[Image.Image]:
    heights = [frame.height for frame in frames]
    scale = min(target_height / statistics.median(heights), 1.0)
    output = []
    for frame in frames:
        # One clip-wide scale prevents frame-to-frame character size changes.
        size = (max(1, round(frame.width * scale)), max(1, round(frame.height * scale)))
        resized = frame.resize(size, Image.Resampling.LANCZOS)
        fx, fy = foot_anchor(frame)
        scaled_anchor = (fx * scale, fy * scale)
        x = round(FEET[0] - scaled_anchor[0])
        y = round(FEET[1] - scaled_anchor[1])
        canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        canvas.alpha_composite(resized, (x, y))
        output.append(canvas)
    return output


def save_clip(name: str, direction: str, frames: list[Image.Image], mirrored: bool) -> None:
    base = OUTPUT / name / direction
    base.mkdir(parents=True, exist_ok=True)
    for index, frame in enumerate(frames):
        frame.save(base / f"frame_{index:02d}.png", optimize=True)
    if mirrored:
        opposite = {"e": "w", "se": "sw", "ne": "nw"}.get(direction)
        if opposite:
            mirrored_frames = [ImageOps.mirror(frame) for frame in frames]
            mirror_dir = OUTPUT / name / opposite
            mirror_dir.mkdir(parents=True, exist_ok=True)
            for index, frame in enumerate(mirrored_frames):
                frame.save(mirror_dir / f"frame_{index:02d}.png", optimize=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--only", action="append", help="Process a single source filename")
    args = parser.parse_args()
    mapping = SHEETS
    if args.only:
        mapping = {key: value for key, value in SHEETS.items() if key in args.only}
    report = {}
    for filename, (name, direction, mirrored) in mapping.items():
        source = SOURCE / filename
        if not source.exists():
            print(f"SKIP missing {filename}")
            continue
        target_height = LOCOMOTION_TARGET_HEIGHT if name in {"walk", "run"} else TARGET_HEIGHT
        frames = normalize_clip(split_sheet(source), target_height)
        save_clip(name, direction, frames, mirrored)
        report[f"{name}_{direction}"] = {
            "source": f"art_source/hero/generated/{filename}",
            "frame_count": len(frames),
            "fps": 24 if name.startswith("walk") else (18 if name.startswith("run") else 15),
            "loop": name.startswith("walk") or name == "idle",
            "feet_anchor": list(FEET),
            "anatomy_reference": "idle_calm; locomotion alpha-visible median target is 75px using one uniform sheet-wide scale, with boot contact locked at [48,92]",
            "mirror_source_for_unarmed_symmetric_direction": mirrored,
        }
    meta = OUTPUT / "metadata"
    meta.mkdir(parents=True, exist_ok=True)
    (meta / "processed_clips.json").write_text(json.dumps(report, indent=2) + "\n")
    print(f"Processed {len(report)} authored clips into {OUTPUT}")


if __name__ == "__main__":
    main()
