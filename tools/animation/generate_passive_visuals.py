#!/usr/bin/env python3
"""Render cumulative, per-identity five-frame passive sigils and review sheet."""
from __future__ import annotations
import hashlib
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
PROFILES = json.loads((ROOT / "game/resources/catalogs/ability_animation_profiles.json").read_text(encoding="utf-8"))["profiles"]
OUT = ROOT / "game/assets/abilities/passive_motifs"
PREVIEW = ROOT / "previews/animation_bible/passive_level_comparison.png"


def palette(code: str, text: str) -> tuple[int, int, int, int]:
    options = [
        (("kızıl", "kan", "alev", "kor"), (238, 86, 69, 245)),
        (("yeşil", "yaprak", "zehir", "doğa", "rüzgâr"), (105, 206, 121, 245)),
        (("buz", "cam", "kristal", "soğuk"), (100, 209, 239, 245)),
        (("gölge", "gece", "karanlık"), (169, 113, 225, 245)),
        (("altın", "sarı", "kehribar"), (240, 193, 91, 245)),
    ]
    for words, color in options:
        if any(word in text.casefold() for word in words): return color
    seed = hashlib.sha256(code.encode()).digest()
    bases = {"WP": (220, 174, 95), "AP": (119, 205, 138), "SP": (174, 116, 226), "MP": (113, 179, 238)}
    base = bases[code[:2]]
    delta = int(seed[0] % 31) - 15
    return tuple(max(55, min(250, c + delta)) for c in base) + (245,)


def frame(code: str, motifs: list[str], level: int) -> Image.Image:
    result = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(result)
    seed = hashlib.sha256((code + "|" + "|".join(motifs)).encode()).digest()
    # fine rune enclosure, with one independently authored motif per attained level
    color = palette(code, " ".join(motifs))
    d.arc((8, 8, 56, 56), start=(seed[0] * 360 // 256), end=(seed[0] * 360 // 256) + 245, fill=(color[0], color[1], color[2], 120), width=1)
    for i, motif in enumerate(motifs):
        c = palette(code, motif)
        theta = (seed[i] / 255.0) * math.tau + i * math.tau / max(1, len(motifs))
        radius = 8 + min(i, 4) * 2
        x = round(32 + math.cos(theta) * radius)
        y = round(32 + math.sin(theta) * radius)
        terms = motif.casefold()
        if any(k in terms for k in ("halka", "çember", "iris", "göz", "disk", "yay")):
            r = 3 + i % 3
            d.arc((x-r, y-r, x+r, y+r), start=int(theta*57), end=int(theta*57)+260, fill=c, width=1)
        elif any(k in terms for k in ("çizgi", "iz", "yıldırım", "damar", "şerit", "çatlak")):
            side = -1 if i % 2 else 1
            d.line((x-2*side, y+4, x+side, y, x-2*side, y-4), fill=c, width=1)
        elif any(k in terms for k in ("pul", "plaka", "zırh", "taş", "kalkan")):
            d.polygon(((x,y-4),(x+4,y-1),(x+2,y+4),(x-2,y+4),(x-4,y-1)), outline=c)
        else:
            d.polygon(((x,y-4),(x+3,y),(x,y+4),(x-3,y)), outline=c)
        if i == len(motifs) - 1:
            d.point((32, 32), fill=c)
    if level >= 4:
        d.arc((4, 4, 60, 60), 185, 355, fill=(color[0], color[1], color[2], 160), width=1)
    if level == 5:
        d.polygon(((32,4),(35,12),(44,13),(37,19),(39,27),(32,22),(25,27),(27,19),(20,13),(29,12)), outline=color)
    return result


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ids = sorted(k for k, p in PROFILES.items() if p["type"] == "passive")
    sheet = Image.new("RGBA", (5 * 96, len(ids) * 82), (17, 22, 34, 255))
    d = ImageDraw.Draw(sheet)
    for row, code in enumerate(ids):
        for level, stage in enumerate(PROFILES[code]["stages"], 1):
            image = frame(code, stage["cumulative_motifs_tr"], level)
            image.save(OUT / f"{code}_L{level}.png", optimize=True)
            x, y = (level - 1) * 96, row * 82
            sheet.alpha_composite(image.resize((64, 64), Image.Resampling.NEAREST), (x + 10, y + 13))
            d.text((x + 3, y + 2), f"{code} L{level}", fill=(235, 221, 187, 255))
    PREVIEW.parent.mkdir(parents=True, exist_ok=True)
    sheet.convert("RGB").save(PREVIEW, quality=95)
    print(f"GENERATED {len(ids)*5} cumulative passive motif frames for {len(ids)} skills")


if __name__ == "__main__": main()
