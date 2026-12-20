#!/usr/bin/env python3
"""Map Stage 05 ability archetypes to the independently authored HUD icons."""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "game/resources/catalogs/active_abilities.json"
ARCHETYPE_ICONS = {
    "Okçu": "archetype_archer.png",
    "Savaşçı": "archetype_warrior.png",
    "Suikastçı": "archetype_assassin.png",
    "Büyücü": "archetype_mage.png",
}


def main() -> None:
    catalog = json.loads(CATALOG.read_text())
    for ability in catalog:
        icon_name = ARCHETYPE_ICONS.get(str(ability.get("archetype", "")), "archetype_mage.png")
        ability["icon_path"] = f"res://assets/ui/icons/stage05/{icon_name}"
    CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
