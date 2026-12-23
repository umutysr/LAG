#!/usr/bin/env python3
"""Create deterministic, ID-specific gear icon SVGs for LAG_Run equipment."""
from __future__ import annotations

import hashlib
import json
import math
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "game/resources/catalogs/equipment_definitions.json"
OUTPUT = ROOT / "game/assets/items/lag_run"
PALETTES = ["#d9b66c", "#8fc6bf", "#b88074", "#a890cf", "#8aa7ce", "#cf8d5e"]


def silhouette(kind: int) -> str:
    shapes = [
        '<path d="M50 9L60 40L54 44L65 79L53 91L43 79L48 44L40 40Z"/><path d="M32 53Q50 42 68 53L65 60Q50 54 35 61Z"/>',
        '<path d="M18 23Q50 4 82 23Q76 54 50 76Q24 54 18 23Z"/><path d="M26 29Q50 18 74 29M50 22V70" fill="none"/>',
        '<path d="M62 12Q54 38 37 52L31 47L18 79L28 88L50 58L47 52Q65 40 72 16Z"/><path d="M26 73L41 86"/>',
        '<path d="M47 87L47 34L35 22L50 8L65 22L53 34L53 87Z"/><path d="M34 82H66"/>',
        '<path d="M50 12L78 24L75 60L62 80L50 89L38 80L25 60L22 24Z"/><path d="M31 35L50 28L69 35L65 58L50 70L35 58Z"/>',
        '<path d="M22 25L39 15L50 29L61 15L78 25L74 57L65 83H35L26 57Z"/><path d="M38 31L50 42L62 31"/>',
        '<path d="M31 16H69L64 49L77 63L76 81H23L24 63L36 49Z"/><path d="M35 65H65"/>',
        '<circle cx="50" cy="50" r="32"/><path d="M50 11L58 37L85 50L58 63L50 89L42 63L15 50L42 37Z"/>',
    ]
    return shapes[min(max(kind, 0), 7)]


def svg_for(item: dict) -> str:
    seed = int(hashlib.sha256(item["id"].encode()).hexdigest()[:8], 16)
    kind = int(item.get("kind", 7))
    accent = PALETTES[seed % len(PALETTES)]
    motes = []
    count = 2 + seed % 5
    for index in range(count):
        angle = math.radians(seed % 360 + index * 360 / count)
        x, y = 50 + 29 * math.cos(angle), 50 + 29 * math.sin(angle)
        radius = 2 + ((seed >> (index * 3 % 7)) % 2)
        motes.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{radius:.1f}"/>')
    runes = ["M44 49h12v3H44z", "M50 40v20m-7-13h14", "M43 56l7-14 7 14", "M43 45l14 10m0-10L43 55", "M45 42h10v16H45z", "M50 41l8 9-8 9-8-9z"]
    rune = runes[seed % len(runes)]
    gem_shapes = [
        '<path d="M50 37L57 44L50 51L43 44Z"/>',
        '<circle cx="50" cy="44" r="6"/>',
        '<path d="M50 36L56 40L54 49L46 49L44 40Z"/>',
        '<path d="M44 40Q50 34 56 40L54 49H46Z"/>',
    ]
    gem = gem_shapes[(seed >> 9) % len(gem_shapes)]
    fill = "none" if kind == 1 else "url(#g)"
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 100 100"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop stop-color="{accent}"/><stop offset="1" stop-color="#302522"/></linearGradient></defs><path d="M8 50L18 18 50 8 82 18 92 50 82 82 50 92 18 82Z" fill="#101316" stroke="#665541" stroke-width="3"/><g fill="{fill}" stroke="#e4d0a0" stroke-width="2" stroke-linejoin="round">{silhouette(kind)}</g><g fill="{accent}" stroke="#241e18" stroke-width="2">{gem}</g><g fill="#f4d98f" stroke="#201b18" stroke-width="1">{''.join(motes)}</g><path d="{rune}" fill="none" stroke="#f5e4bd" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/><path d="M16 72Q50 91 84 72" fill="none" stroke="{accent}" stroke-width="2" opacity=".8"/></svg>'''


def world_weapon_svg(item: dict, kind: int) -> str:
    seed = int(hashlib.sha256(item["id"].encode()).hexdigest()[:8], 16)
    accent = PALETTES[seed % len(PALETTES)]
    gem_paths = ["M50 35L56 42L50 49L44 42Z", "M44 39A6 6 0 1 0 56 39A6 6 0 1 0 44 39", "M44 39L50 34L56 39L54 48H46Z", "M44 41Q50 34 56 41L53 49H47Z"]
    gem = gem_paths[seed % len(gem_paths)]
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 100 100"><defs><linearGradient id="m" x1="0" y1="0" x2="1" y2="1"><stop stop-color="#f0dfb7"/><stop offset=".5" stop-color="{accent}"/><stop offset="1" stop-color="#56483b"/></linearGradient></defs><g fill="url(#m)" stroke="#201a18" stroke-width="4" stroke-linejoin="round">{silhouette(kind)}</g><path d="{gem}" fill="{accent}" stroke="#fff0cf" stroke-width="2"/><path d="M42 54L50 60L58 54" fill="none" stroke="#201a18" stroke-width="2"/></svg>'''


def main() -> None:
    items = json.loads(CATALOG.read_text())
    OUTPUT.mkdir(parents=True, exist_ok=True)
    world_dir = OUTPUT / "world"
    world_dir.mkdir(parents=True, exist_ok=True)
    generated = 0
    for index, item in enumerate(items):
        if item.get("category") == "weapon":
            kind = int(item.get("kind", index // 20))
            world_name = f"{item['id']}.svg"
            (world_dir / world_name).write_text(world_weapon_svg(item, kind))
            item["world_sprite"] = f"res://assets/items/lag_run/world/{world_name}"
        if item.get("art_status") != "lag_run_unique":
            continue
        local = item["local"]
        (OUTPUT / local).write_text(svg_for(item))
        generated += 1
    CATALOG.write_text(json.dumps(items, ensure_ascii=False, indent=2) + "\n")
    print(f"Generated {generated} stable equipment icons and {len(list(world_dir.glob('*.svg')))} per-weapon sprites")


if __name__ == "__main__":
    main()
