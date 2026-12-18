#!/usr/bin/env python3
"""Derive a restrained, foot-locked hero_v3 idle atlas from authored directional poses."""
from __future__ import annotations
import json
from pathlib import Path
import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "game/assets/characters/player/hero_v3"
DIRECTIONS = ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
# Slow inhale/hold/exhale arc. Body and limbs stay on the original neutral pose;
# only a tiny chest highlight, cape-tip highlight and eye emissive value change.
EYE_GLOW = [0, 1, 2, 3, 4, 4, 3, 2, 1, 0, 0, 0]
BREATH = [0, 0, 1, 1, 2, 2, 2, 2, 1, 1, 0, 0]
FPS = 2.4  # 12 frames / 2.4 fps = 5-second breathing loop.
LOCKED_FEET_Y = 82
OUT_DIR = ASSETS / "idle_calm"
ATLAS_PATH = ASSETS / "atlases/idle_calm.png"
META_PATH = ASSETS / "metadata/idle_calm_source.json"
CLIPS_PATH = ASSETS / "metadata/turnbased_clips.json"


def load_rgba(path: Path) -> np.ndarray:
    image = cv2.imread(str(path), cv2.IMREAD_UNCHANGED)
    if image is None or image.shape != (96, 96, 4):
        raise ValueError(f"Expected 96x96 RGBA sprite: {path}")
    return image


def make_frame(direction: str, frame_index: int) -> np.ndarray:
    base = load_rgba(ASSETS / "idle" / direction / "frame_00.png")
    pose = base.copy()
    # Chest breath: change the value of existing neutral cloth pixels by at most
    # two channel levels. No body, arm, weapon, hood or root translation occurs.
    breath = BREATH[frame_index]
    chest = pose[42:61, 39:58]
    chest_rgb = chest[:, :, :3].astype(np.int16)
    chest_mask = (
        (chest[:, :, 3] > 0)
        & (np.max(chest_rgb, axis=2) - np.min(chest_rgb, axis=2) < 58)
        & (np.mean(chest_rgb, axis=2) < 125)
    )
    chest_rgb[chest_mask] = np.minimum(255, chest_rgb[chest_mask] + breath)
    chest[:, :, :3] = chest_rgb.astype(np.uint8)
    pose[42:61, 39:58] = chest

    # The outer red cloth tips get an almost imperceptible, slow highlight shift.
    # This keeps the cape lively without swinging its silhouette or moving the arms.
    cape = pose[55:82, :, :]
    red_mask = (
        (cape[:, :, 3] > 0)
        & (cape[:, :, 0] < 120)
        & (cape[:, :, 2] > cape[:, :, 1] * 1.35)
    )
    for row in range(cape.shape[0]):
        xs = np.flatnonzero(red_mask[row])
        if len(xs) == 0:
            continue
        tip_x = int(xs[0] if frame_index % 4 in (1, 2) else xs[-1])
        pixel = cape[row, tip_x, :3].astype(np.int16)
        if BREATH[frame_index] > 0:
            pixel[2] = min(255, pixel[2] + 1)
        cape[row, tip_x, :3] = pixel.astype(np.uint8)
    pose[55:82, :, :] = cape

    # Hood silhouette stays fixed. The eyes get a tiny deterministic pulse.
    pulse = EYE_GLOW[frame_index]
    if pulse:
        roi = pose[15:38, 28:68]
        eye_mask = (roi[:, :, 3] > 0) & (roi[:, :, 2] < 135) & (roi[:, :, 1] > 80) & (roi[:, :, 0] > 80)
        pixels = roi[eye_mask].astype(np.int16)
        pixels[:, 0] = np.minimum(255, pixels[:, 0] + pulse)  # cyan channel, BGR
        pixels[:, 1] = np.minimum(255, pixels[:, 1] + max(0, pulse // 2))
        roi[eye_mask] = pixels.astype(np.uint8)
        pose[15:38, 28:68] = roi
    return pose


def main() -> None:
    atlas = np.zeros((len(DIRECTIONS) * 96, 12 * 96, 4), dtype=np.uint8)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    for direction_index, direction in enumerate(DIRECTIONS):
        direction_dir = OUT_DIR / direction
        direction_dir.mkdir(parents=True, exist_ok=True)
        base = load_rgba(ASSETS / "idle" / direction / "frame_00.png")
        for frame_index in range(12):
            frame = make_frame(direction, frame_index)
            if not np.array_equal(frame[LOCKED_FEET_Y:], base[LOCKED_FEET_Y:]):
                raise AssertionError(f"Feet changed in {direction} frame {frame_index}")
            ys, xs = np.nonzero(frame[:, :, 3] > 16)
            if not len(xs) or int(ys.max()) != 91:
                raise AssertionError(f"Unexpected feet anchor in {direction} frame {frame_index}")
            cv2.imwrite(str(direction_dir / f"frame_{frame_index:02d}.png"), frame)
            atlas[direction_index * 96:(direction_index + 1) * 96, frame_index * 96:(frame_index + 1) * 96] = frame
    if not cv2.imwrite(str(ATLAS_PATH), atlas):
        raise OSError(f"Could not write {ATLAS_PATH}")

    clips = json.loads(CLIPS_PATH.read_text())
    clips["idle_*direction"].update({
        "source": "game/assets/characters/player/hero_v3/idle_calm/{direction}/frame_XX.png",
        "atlas": "game/assets/characters/player/hero_v3/atlases/idle_calm.png",
        "frame_count": 12,
        "fps": FPS,
        "duration_seconds": 5.0,
        "feet_anchor": [48, 92],
        "locked_feet_rows": [LOCKED_FEET_Y, 95],
        "motion": "five-second restrained idle; body and arms geometrically fixed; chest/cape highlight changes <=2 intensity levels; tiny eye glow",
    })
    CLIPS_PATH.write_text(json.dumps(clips, ensure_ascii=False, indent=2) + "\n")
    META_PATH.write_text(json.dumps({
        "source": "Existing original hero_v3 directional idle poses, frames 00-03",
        "license": "Original L.A.G. project artwork; no third-party content",
        "directions": DIRECTIONS,
        "canvas": [96, 96],
        "frame_count": 12,
        "fps": FPS,
        "cycle_seconds": 5.0,
        "pose_source_indices": [0] * 12,
        "breath_value_steps": BREATH,
        "eye_glow_intensity_steps": EYE_GLOW,
        "locked_feet_rows": [LOCKED_FEET_Y, 95],
        "feet_anchor": [48, 92],
        "method": "Deterministic sprite-frame re-authoring from the authored neutral pose; arms, weapon, hood silhouette and feet remain fixed; chest/cape pixel highlights change by at most two intensity levels.",
    }, ensure_ascii=False, indent=2) + "\n")
    print(f"CALM_IDLE_PASS: {len(DIRECTIONS)} directions × 12 frames; 5.0 sec cycle; rows {LOCKED_FEET_Y}-95 pixel-identical per direction")


if __name__ == "__main__":
    main()
