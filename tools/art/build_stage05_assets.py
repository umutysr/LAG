#!/usr/bin/env python3
"""Slice generated Stage 05 atlases into individually addressable game assets."""
from __future__ import annotations

import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art_source/produced/stage_05"
OUTPUT = ROOT / "game/assets/environments/dungeon/stage05"
SHEETS = {
    "01_mausoleum": "01_mausoleum_atlas_master.png",
    "02_cistern": "02_cistern_atlas_master.png",
    "03_archive": "03_archive_atlas_master.png",
    "04_hanging_cells": "04_hanging_cells_atlas_master.png",
    "05_threshold": "05_threshold_atlas_master.png",
    "05_bell_warden": "05_bell_warden_atlas_master.png",
}
REFERENCES = {
    "01_mausoleum": "01_Mahzen.png",
    "02_cistern": "02_Sarnic.png",
    "03_archive": "03_Arsiv.png",
    "04_hanging_cells": "04_Zindan.png",
    "05_threshold": "05_Esik.png",
    "05_bell_warden": "05_Boss.png",
}
CELL_NAMES = [
    "floor_00", "floor_01", "floor_02", "floor_03",
    "floor_04", "floor_05", "floor_06", "floor_07",
    "wall_00", "wall_01", "wall_02", "wall_03",
    "prop_00", "prop_01", "prop_02", "prop_03",
]
CELL_SIZES = [(128, 128)] * 8 + [(128, 192)] * 4 + [(256, 256)] * 4


def cell_bounds(index: int, width: int, height: int, inset: int = 3) -> tuple[int, int, int, int]:
    column, row = index % 4, index // 4
    x0, x1 = round(column * width / 4), round((column + 1) * width / 4)
    y0, y1 = round(row * height / 4), round((row + 1) * height / 4)
    return x0 + inset, y0 + inset, x1 - inset, y1 - inset


def main() -> None:
    manifest: dict[str, object] = {"source": "OpenAI image_gen; original modular sprite atlas generated against the named user level reference", "license": "Project-created artwork; source masters retained in art_source/produced/stage_05", "atlases": {}}
    for theme, filename in SHEETS.items():
        source = SOURCE / filename
        atlas = Image.open(source).convert("RGBA")
        theme_dir = OUTPUT / theme
        theme_dir.mkdir(parents=True, exist_ok=True)
        contact = Image.new("RGBA", (4 * 256, 4 * 256), (9, 12, 18, 255))
        draw = ImageDraw.Draw(contact)
        records: list[dict[str, object]] = []
        for index, name in enumerate(CELL_NAMES):
            cell = atlas.crop(cell_bounds(index, *atlas.size))
            target_size = CELL_SIZES[index]
            # Keep every source-pixel; fit large wall/prop crops into the
            # target canvas without enlarging a small source crop.
            fitted = ImageOps.contain(cell, target_size, Image.Resampling.LANCZOS)
            normalized = Image.new("RGBA", target_size, (0, 0, 0, 0))
            normalized.alpha_composite(fitted, ((target_size[0] - fitted.width) // 2, (target_size[1] - fitted.height) // 2))
            cell = normalized
            path = theme_dir / f"{name}.png"
            cell.save(path, optimize=True)
            preview = cell.resize((248, 248), Image.Resampling.NEAREST)
            x, y = (index % 4) * 256 + 4, (index // 4) * 256 + 4
            contact.alpha_composite(preview, (x, y))
            draw.text((x + 5, y + 5), name, fill=(245, 225, 180, 255), stroke_width=1, stroke_fill=(15, 14, 12, 255))
            alpha = cell.getchannel("A")
            records.append({"index": index, "file": str(path.relative_to(ROOT)), "size": list(cell.size), "alpha_range": list(alpha.getextrema()), "purpose": "walkable tile" if index < 8 else "wall module" if index < 12 else "decor prop"})
        contact.save(SOURCE / f"{theme}_contact.png", optimize=True)
        manifest["atlases"][theme] = {"master": str(source.relative_to(ROOT)), "reference": f"art_source/references/stage_05/LAG_05/{REFERENCES[theme]}", "cells": records}
    (SOURCE / "asset_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
