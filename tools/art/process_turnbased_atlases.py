#!/usr/bin/env python3
"""Slice authored 8-way hero atlases into fixed-pivot Godot frames."""
from __future__ import annotations

import json
from pathlib import Path
from PIL import Image
from collections import deque

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art_source/hero/generated/turnbased"
DEST = ROOT / "game/assets/characters/player/hero_v3"
DIRECTIONS = ("n", "ne", "e", "se", "s", "sw", "w", "nw")
CANVAS = (96, 96)
FEET = (48, 92)
TARGET_BODY_HEIGHT = 74  # 9% larger than the prior 68 px runtime silhouette.

CLIPS = {
    "idle": ("idle_8way_source.png", 12, 15, True, 0, 0),
    "unarmed_attack_1": ("unarmed_attack_8way_source.png", 12, 15, False, 6, 6),
    "unarmed_attack_2": ("unarmed_attack_2_8way_source.png", 12, 15, False, 6, 6),
    "unarmed_attack_3": ("unarmed_attack_3_8way_source.png", 12, 15, False, 7, 7),
    "sword_attack_1": ("sword_8way_source.png", 12, 15, False, 6, 6),
    "heavy_attack_1": ("heavy_8way_source.png", 12, 15, False, 7, 7),
    "dagger_attack_1": ("dagger_8way_source.png", 12, 21, False, 4, 4),
    "bow_attack": ("bow_8way_source.png", 12, 15, False, 7, 7),
    "staff_attack": ("staff_8way_source.png", 12, 15, False, 7, 7),
    "spell_cast": ("spell_cast_8way_source.png", 12, 15, False, 7, 7),
    "hit_reaction": ("hit_8way_source.png", 12, 15, False, 4, 4),
    "death": ("death_8way_source.png", 12, 12, False, 11, 11),
}


def clean_components(rgba: Image.Image) -> Image.Image:
    alpha = rgba.getchannel("A").point(lambda value: 255 if value >= 80 else 0)
    mask = list(alpha.getdata())
    seen = bytearray(len(mask))
    components: list[list[int]] = []
    width, height = rgba.size
    for start, value in enumerate(mask):
        if not value or seen[start]:
            continue
        seen[start] = 1
        queue = deque([start])
        component: list[int] = []
        while queue:
            point = queue.popleft()
            component.append(point)
            x, y = point % width, point // width
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < width and 0 <= ny < height:
                        neighbor = ny * width + nx
                        if mask[neighbor] and not seen[neighbor]:
                            seen[neighbor] = 1
                            queue.append(neighbor)
        components.append(component)
    if not components:
        rgba.putalpha(alpha)
        return rgba
    components.sort(key=len, reverse=True)
    main = components[0]
    xs = [point % width for point in main]
    ys = [point // width for point in main]
    left, top, right, bottom = min(xs), min(ys), max(xs), max(ys)
    keep = bytearray(len(mask))
    for point in main:
        keep[point] = 1
    for component in components[1:]:
        cx = sum(point % width for point in component) / len(component)
        cy = sum(point // width for point in component) / len(component)
        near_body = left - 6 <= cx <= right + 6 and top - 6 <= cy <= bottom + 6
        if near_body and len(component) >= max(8, int(len(main) * 0.025)):
            for point in component:
                keep[point] = 1
    rgba.putalpha(Image.frombytes("L", rgba.size, bytes(255 if value else 0 for value in keep)))
    return rgba


def make_frame(cell: Image.Image, scale: float, keep_separated_cloth: bool = False) -> Image.Image:
    rgba = cell.convert("RGBA")
    # Image generation can leave near-transparent colored matte pixels. Keep only
    # the authored opaque sprite clusters and fully clear the rest.
    if keep_separated_cloth:
        rgba.putalpha(rgba.getchannel("A").point(lambda value: 255 if value >= 80 else 0))
    else:
        rgba = clean_components(rgba)
    bbox = rgba.getchannel("A").getbbox()
    output = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    if bbox is None:
        return output
    sprite = rgba.crop(bbox)
    size = (max(1, round(sprite.width * scale)), max(1, round(sprite.height * scale)))
    sprite = sprite.resize(size, Image.Resampling.NEAREST)
    x = FEET[0] - size[0] // 2
    y = FEET[1] - size[1]
    output.alpha_composite(sprite, (x, y))
    return output


def main() -> None:
    metadata: dict[str, dict] = {}
    previews = ROOT / "previews/characters/stage_04_3"
    previews.mkdir(parents=True, exist_ok=True)
    for clip, (filename, count, fps, loop, contact, release) in CLIPS.items():
        atlas_path = SOURCE / filename
        if not atlas_path.exists():
            raise FileNotFoundError(atlas_path)
        atlas = Image.open(atlas_path).convert("RGBA")
        if clip != "death" and atlas.size != (1536, 1024):
            raise ValueError(f"{filename}: expected 1536x1024, found {atlas.size}")
        if clip == "death":
            if atlas.size != (1024, 1536):
                raise ValueError(f"{filename}: expected 1024x1536 death contact sheet, found {atlas.size}")
            cells = [[atlas.crop((i * atlas.width // count, row * atlas.height // 8, (i + 1) * atlas.width // count, (row + 1) * atlas.height // 8)) for i in range(count)] for row in range(8)]
        else:
            cells = [[atlas.crop((i * 128, row * 128, (i + 1) * 128, (row + 1) * 128)) for i in range(count)] for row in range(8)]
        reference_heights: list[int] = []
        reference_widths: list[int] = []
        for row in cells:
            for cell in row[:4]:
                measure = cell.copy()
                if clip == "death":
                    measure.putalpha(measure.getchannel("A").point(lambda value: 255 if value >= 80 else 0))
                else:
                    measure = clean_components(measure)
                bbox = measure.getchannel("A").getbbox()
                if bbox:
                    reference_widths.append(bbox[2] - bbox[0])
                    reference_heights.append(bbox[3] - bbox[1])
        median_height = sorted(reference_heights)[len(reference_heights) // 2] if reference_heights else 100
        widest = max(reference_widths, default=90)
        scale = min(TARGET_BODY_HEIGHT / max(1, median_height), 82.0 / max(1, widest))
        for row, direction in enumerate(DIRECTIONS):
            out_dir = DEST / clip / direction
            out_dir.mkdir(parents=True, exist_ok=True)
            for frame_index in range(count):
                source_cell = cells[row][frame_index]
                make_frame(source_cell, scale, clip == "death").save(out_dir / f"frame_{frame_index:02}.png", optimize=True)
        sheet = Image.new("RGBA", (count * 96, 8 * 96), (11, 17, 28, 255))
        for row, direction in enumerate(DIRECTIONS):
            for frame_index in range(count):
                frame = Image.open(DEST / clip / direction / f"frame_{frame_index:02}.png").convert("RGBA")
                sheet.alpha_composite(frame, (frame_index * 96, row * 96))
        sheet.save(previews / f"{clip}_8way.png", optimize=True)
        metadata[f"{clip}_*direction"] = {
            "source": str(atlas_path.relative_to(ROOT)), "frame_count": count,
            "fps": fps, "loop": loop, "contact_frame": contact,
            "release_frame": release, "recovery_frame": count - 1,
            "feet_anchor": list(FEET), "canvas": list(CANVAS),
            "left_hand_anchor": [35, 47], "right_hand_anchor": [61, 47],
            "equipment_layer_order": ["Back", "WeaponBack", "Body", "WeaponHand", "FrontCloth", "Effects"],
        }
    metadata_path = DEST / "metadata/turnbased_clips.json"
    metadata_path.parent.mkdir(parents=True, exist_ok=True)
    metadata_path.write_text(json.dumps(metadata, ensure_ascii=False, indent=2) + "\n")
    print(f"Processed {len(CLIPS)} clips × 8 directions × 12 frames")


if __name__ == "__main__":
    main()
