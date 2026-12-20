#!/usr/bin/env python3
"""Normalize the generated mausoleum stone sheet into crisp 32px game tiles."""
from pathlib import Path
from PIL import Image
from PIL import ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art_source/produced/stage_05_1_1/mausoleum_pixel_floor_sheet.png"
OUTPUT = ROOT / "game/assets/environments/dungeon/stage05_1/01_mausoleum"
SOURCE_TILES = ROOT / "art_source/produced/stage_05_1_1/normalized_tiles"


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(SOURCE).convert("RGB")
    if sheet.width != sheet.height:
        raise ValueError(f"Expected square atlas, got {sheet.size}")
    cell = sheet.width / 4
    palette = sheet.resize((256, 256), Image.Resampling.BOX).quantize(colors=20, method=Image.Quantize.MEDIANCUT)
    for index in range(16):
        col, row = index % 4, index // 4
        left, top = round(col * cell), round(row * cell)
        right, bottom = round((col + 1) * cell), round((row + 1) * cell)
        # The image model's dark grid lines are separators; remove them before
        # shrinking so each tile has no dark atlas gutter at its edges.
        inset = max(6, round(cell * 0.025))
        tile = sheet.crop((left + inset, top + inset, right - inset, bottom - inset))
        tile = tile.resize((32, 32), Image.Resampling.BOX).quantize(palette=palette)
        SOURCE_TILES.mkdir(parents=True, exist_ok=True)
        tile.convert("RGB").save(SOURCE_TILES / f"floor_pixel_{index:02d}.png", optimize=True)

    atlas = Image.new("RGB", (128, 128))
    for index in range(16):
        tile = Image.open(SOURCE_TILES / f"floor_pixel_{index:02d}.png").convert("RGB")
        atlas.paste(tile, ((index % 4) * 32, (index // 4) * 32))
    atlas.save(OUTPUT / "floor_pixel_atlas.png", optimize=True)

    make_pixel_props()


def make_pixel_props() -> None:
    SOURCE_TILES.mkdir(parents=True, exist_ok=True)
    transparent = (0, 0, 0, 0)

    moss = Image.new("RGBA", (32, 32), transparent)
    d = ImageDraw.Draw(moss)
    d.ellipse((4, 22, 28, 29), fill=(10, 17, 19, 150))
    for box, color in [((7, 17, 14, 25), (48, 92, 70, 255)), ((12, 12, 19, 25), (66, 111, 78, 255)), ((18, 16, 25, 26), (42, 81, 62, 255))]:
        d.rectangle(box, fill=color)
    for xy in [(9, 16), (15, 11), (21, 15), (12, 20), (19, 19)]:
        d.point(xy, fill=(128, 148, 94, 255))
    moss.save(SOURCE_TILES / "moss_pixel.png")

    urn = Image.new("RGBA", (32, 32), transparent)
    d = ImageDraw.Draw(urn)
    d.ellipse((7, 23, 25, 28), fill=(8, 12, 15, 150))
    d.rectangle((11, 8, 21, 11), fill=(70, 55, 45, 255))
    d.rectangle((9, 11, 23, 21), fill=(88, 68, 52, 255))
    d.rectangle((11, 21, 21, 24), fill=(53, 43, 38, 255))
    d.rectangle((11, 12, 12, 19), fill=(132, 103, 72, 255))
    d.rectangle((18, 13, 20, 14), fill=(49, 43, 39, 255))
    d.rectangle((15, 17, 17, 19), fill=(44, 39, 36, 255))
    urn.save(SOURCE_TILES / "urn_pixel.png")

    bones = Image.new("RGBA", (32, 32), transparent)
    d = ImageDraw.Draw(bones)
    d.ellipse((4, 24, 28, 29), fill=(8, 12, 15, 150))
    for box in [(7, 15, 24, 17), (11, 19, 27, 21), (5, 11, 18, 13)]:
        d.rectangle(box, fill=(174, 166, 139, 255))
        x1, y1, x2, y2 = box
        for x in (x1, x2 - 2):
            d.rectangle((x, y1 - 1, x + 3, y2 + 1), fill=(203, 193, 159, 255))
    bones.save(SOURCE_TILES / "bones_pixel.png")

    torch = Image.new("RGBA", (32, 32), transparent)
    d = ImageDraw.Draw(torch)
    d.ellipse((7, 26, 24, 30), fill=(8, 12, 15, 150))
    d.rectangle((14, 16, 18, 27), fill=(87, 52, 31, 255))
    d.rectangle((11, 14, 21, 17), fill=(108, 67, 36, 255))
    d.rectangle((13, 8, 19, 14), fill=(234, 104, 39, 255))
    d.rectangle((14, 5, 18, 11), fill=(255, 192, 78, 255))
    d.rectangle((15, 3, 17, 8), fill=(255, 229, 142, 255))
    d.point((11, 10), fill=(255, 167, 67, 255))
    d.point((21, 8), fill=(255, 167, 67, 255))
    torch.save(SOURCE_TILES / "torch_pixel.png")
    props = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    for index, name in enumerate(("moss_pixel", "urn_pixel", "bones_pixel", "torch_pixel")):
        props.alpha_composite(Image.open(SOURCE_TILES / f"{name}.png").convert("RGBA"), (index * 32, 0))
    props.save(OUTPUT / "props_pixel_atlas.png", optimize=True)


if __name__ == "__main__":
    main()
