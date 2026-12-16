#!/usr/bin/env python3
"""Build cumulative per-level key-pose variants and passive motif previews."""
from __future__ import annotations
import hashlib
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
PROFILE_PATH = ROOT / "game/resources/catalogs/ability_animation_profiles.json"
POSE_DIR = ROOT / "game/assets/characters/player/hero_v2/abilities"
LEVEL_DIR = ROOT / "game/assets/characters/player/hero_v2/ability_levels"
PREVIEW_DIR = ROOT / "previews/animation_bible"
COLORS = {
    "A": (96, 208, 190, 235), "W": (238, 166, 73, 235),
    "S": (151, 112, 218, 235), "M": (105, 181, 240, 235),
}


def accent_for(code: str, motif: str) -> tuple[int, int, int, int]:
    text = motif.casefold()
    choices = [
        (("kızıl", "kan", "alev", "kor"), (242, 86, 67, 235)),
        (("zehir", "yeşil", "mantar", "yosun"), (116, 214, 105, 235)),
        (("buz", "kristal", "cam", "don"), (117, 215, 246, 235)),
        (("gölge", "gece", "karanlık", "mor"), (178, 115, 245, 235)),
        (("altın", "kehribar", "sarı"), (255, 199, 73, 235)),
    ]
    for words, color in choices:
        if any(word in text for word in words):
            return color
    base = COLORS[code[0]]
    seed = hashlib.sha256((code + motif).encode()).digest()
    shift = (seed[0] % 35) - 17
    return tuple(max(45, min(255, c + shift)) for c in base[:3]) + (235,)


def draw_motif(image: Image.Image, code: str, motifs: list[str], level: int) -> Image.Image:
    overlay = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    seed = int.from_bytes(hashlib.sha256((code + "|" + "|".join(motifs)).encode()).digest()[:8], "little")
    # The authored body pose remains the visual focus; the motifs frame its silhouette.
    for index, motif in enumerate(motifs):
        color = accent_for(code, motif)
        fade = max(0.45, 1.0 - index * 0.095)
        color = (color[0], color[1], color[2], int(color[3] * fade))
        phase = ((seed >> (index * 7 % 48)) & 255) / 255.0 * math.tau
        radius_x = 43 + index * 3
        radius_y = 29 + index * 2
        cx, cy = 64, 104
        if any(word in motif.casefold() for word in ("halka", "çember", "yay", "disk", "göz", "iris")):
            box = (cx-radius_x, cy-radius_y, cx+radius_x, cy+radius_y)
            draw.arc(box, start=int(math.degrees(phase)) % 360, end=int(math.degrees(phase)) % 360 + 205, fill=color, width=1 + int(level >= 4))
        elif any(word in motif.casefold() for word in ("çatlak", "çizgi", "iz", "yıldırım", "damar", "şerit")):
            side = -1 if index % 2 == 0 else 1
            x = cx + side * (37 + index)
            draw.line([(x, cy+22), (x-side*5, cy+7), (x+side*4, cy-3), (x-side*2, cy-22)], fill=color, width=1 + int(level >= 3))
        else:
            # Distinct authored rune cluster, seeded from stable ID and exact Bible motif.
            x = cx + int(math.cos(phase) * radius_x)
            y = cy + int(math.sin(phase) * radius_y)
            r = 2 + (index % 2)
            draw.polygon([(x, y-r-2), (x+r, y), (x, y+r+2), (x-r, y)], outline=color)
            if index % 2 == 0:
                draw.point((x, y), fill=color)
    return Image.alpha_composite(image, overlay)


def main() -> None:
    data = json.loads(PROFILE_PATH.read_text(encoding="utf-8"))["profiles"]
    LEVEL_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    active: dict[str, list[Image.Image]] = {}
    for code, profile in data.items():
        source = POSE_DIR / f"{code}.png"
        if profile["type"] != "active" or not source.exists():
            continue
        base = Image.open(source).convert("RGBA")
        levels = []
        for stage in profile["stages"]:
            image = draw_motif(base, code, stage["cumulative_motifs_tr"], stage["level"])
            image.save(LEVEL_DIR / f"{code}_L{stage['level']}.png", optimize=True)
            levels.append(image)
        active[code] = levels
    # Review sheets show the in-game character key pose at all five levels.
    cell_w, cell_h, cols = 128, 180, 5
    rows = len(active)
    sheet = Image.new("RGBA", (cols*cell_w, rows*cell_h), (17, 22, 34, 255))
    draw = ImageDraw.Draw(sheet)
    for row, code in enumerate(sorted(active)):
        for level, image in enumerate(active[code]):
            x, y = level*cell_w, row*cell_h
            sheet.alpha_composite(image, (x, y))
            draw.text((x+4, y+4), f"{code} · L{level+1}", fill=(244, 222, 177, 255))
    sheet.convert("RGB").save(PREVIEW_DIR / "active_level_pose_comparison.png", quality=95)
    print(f"GENERATED {len(active)*5} cumulative active stage poses; passive stage source motifs remain metadata-only")


if __name__ == "__main__":
    main()
