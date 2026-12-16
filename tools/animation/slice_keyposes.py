#!/usr/bin/env python3
"""Crop the 40 authored active-skill body poses into stable hero sprite frames."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art_source/animations/ability_keyposes"
DEST = ROOT / "game/assets/characters/player/hero_v2/abilities"
PREVIEW = ROOT / "previews/animation_bible/active_pose_contact_sheet.png"
SHEETS = {"A": "archer_10_pose_sheet.png", "W": "warrior_10_pose_sheet.png", "S": "assassin_10_pose_sheet.png", "M": "mage_10_pose_sheet.png"}
DEST.mkdir(parents=True, exist_ok=True)
PREVIEW.parent.mkdir(parents=True, exist_ok=True)
cell_size = (128, 180)
contact = Image.new("RGBA", (5 * 128, 8 * 180), (11, 15, 23, 255))

for prefix, filename in SHEETS.items():
    sheet = Image.open(SOURCE / filename).convert("RGBA")
    width, height = sheet.size
    for index in range(10):
        x0 = round((index % 5) * width / 5)
        x1 = round(((index % 5) + 1) * width / 5)
        y0 = round((index // 5) * height / 2)
        y1 = round(((index // 5) + 1) * height / 2)
        frame = sheet.crop((x0, y0, x1, y1))
        alpha_mask = frame.getchannel("A").point(lambda value: 255 if value >= 24 else 0)
        bbox = alpha_mask.getbbox()
        if bbox is None:
            raise ValueError(f"Empty pose: {filename} cell {index + 1}")
        pose = frame.crop(bbox)
        # Keep a common sprite canvas and one foot anchor. Scale is fixed so crouched
        # poses remain physically lower instead of being enlarged to fill their cell.
        scale = min(0.285, 112 / pose.width, 150 / pose.height)
        target = (max(1, round(pose.width * scale)), max(1, round(pose.height * scale)))
        pose = pose.resize(target, Image.Resampling.NEAREST)
        canvas = Image.new("RGBA", cell_size, (0, 0, 0, 0))
        x = (cell_size[0] - pose.width) // 2
        y = cell_size[1] - pose.height - 4
        canvas.alpha_composite(pose, (x, y))
        ability_id = f"{prefix}{index + 1:02d}"
        out = DEST / f"{ability_id}.png"
        canvas.save(out, optimize=True)
        # Row order is archetype groups, columns are skills 1..5 and second row skills 6..10.
        archetype_row = {"A": 0, "W": 1, "S": 2, "M": 3}[prefix]
        preview_cell = (index % 5, archetype_row * 2 + index // 5)
        preview_pose = canvas.resize((128, 180), Image.Resampling.NEAREST)
        contact.alpha_composite(preview_pose, (preview_cell[0] * 128, preview_cell[1] * 180))
contact.convert("RGB").save(PREVIEW, optimize=True)
print(f"SLICED 40 unique active poses -> {DEST}")
print(f"CONTACT {PREVIEW}")
