#!/usr/bin/env python3
"""Generate compact catalog-linked symbols for the two active skill slots."""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "game/resources/catalogs/active_abilities.json"
OUTPUT = ROOT / "game/assets/abilities/icons"
PALETTES = {"Okçu": ("#8ee6f2", "#247c93"), "Savaşçı": ("#ffc65d", "#a94b2b"), "Suikastçı": ("#d0a0f6", "#6b3f9b"), "Büyücü": ("#93bdf9", "#6854bd")}


def icon_svg(ability: dict[str, object], index: int) -> str:
    archetype = str(ability.get("archetype", ""))
    bright, deep = PALETTES.get(archetype, ("#e9d9ae", "#8f7044"))
    family = {"Okçu": "arrow", "Savaşçı": "blade", "Suikastçı": "shade", "Büyücü": "arcane"}.get(archetype, "arcane")
    rotation = (index * 37) % 360
    if family == "arrow":
        count = 1 + index % 3
        traces = "".join(f'<path d="M{28+i*7} 68 L{70+i*2} {30+i*5}"/>' for i in range(count))
        glyph = f'<g fill="none" stroke="{bright}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round" transform="rotate({rotation//8} 48 48)">{traces}<path d="M62 30 L72 27 L69 38 M38 58 L28 61 L31 51" stroke="{deep}"/></g>'
    elif family == "blade":
        glyph = f'<g transform="rotate({rotation} 48 48)"><path d="M48 16 L58 45 L51 71 L45 71 L38 45 Z" fill="{bright}" stroke="{deep}" stroke-width="4"/><path d="M31 69 L65 69 M48 69 L48 83" stroke="{deep}" stroke-width="6" stroke-linecap="round"/><path d="M48 24 L49 57" stroke="#fff1c8" stroke-width="2" opacity=".8"/></g>'
    elif family == "shade":
        glyph = f'<g transform="rotate({rotation} 48 48)"><path d="M48 14 L62 40 L50 46 L68 60 L40 82 L46 56 L30 43 Z" fill="{bright}" stroke="{deep}" stroke-width="4" stroke-linejoin="round"/><path d="M48 22 L39 48" stroke="#fff1dc" stroke-width="2" opacity=".8"/></g>'
    else:
        rays = "".join(f'<path d="M48 15 L48 {26+i%3*3}" transform="rotate({i*45} 48 48)"/>' for i in range(8))
        glyph = f'<g fill="none" stroke="{bright}" stroke-linecap="round" stroke-linejoin="round"><circle cx="48" cy="48" r="17" stroke-width="5"/><path d="M48 32 C28 35 35 50 48 49 C61 48 67 61 49 66 C35 70 32 60 37 57" stroke="{deep}" stroke-width="5"/><g stroke-width="4">{rays}</g><circle cx="48" cy="48" r="5" fill="{bright}"/></g>'
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">
<defs><radialGradient id="g"><stop stop-color="{bright}" stop-opacity=".28"/><stop offset="1" stop-color="{deep}" stop-opacity="0"/></radialGradient></defs>
<circle cx="48" cy="48" r="43" fill="url(#g)"/><circle cx="48" cy="48" r="35" fill="none" stroke="{deep}" stroke-width="2" opacity=".75"/><path d="M48 8 L52 13 L48 18 L44 13 Z M48 78 L52 83 L48 88 L44 83 Z" fill="{bright}" opacity=".85"/>{glyph}</svg>'''


def main() -> None:
    catalog = json.loads(CATALOG.read_text())
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for index, ability in enumerate(catalog):
        icon_path = f"res://assets/abilities/icons/{ability['id']}.svg"
        ability["icon_path"] = icon_path
        (OUTPUT / f"{ability['id']}.svg").write_text(icon_svg(ability, index))
    CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
