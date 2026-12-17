#!/usr/bin/env python3
"""Generate stable-ID animation profiles directly from the reviewed animation bible."""
from __future__ import annotations
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BIBLE = ROOT / "ANIMATION_BIBLE.md"
ACTIVE = ROOT / "game/resources/catalogs/active_abilities.json"
PASSIVE = ROOT / "game/resources/catalogs/passive_abilities.json"
OUT = ROOT / "game/resources/catalogs/ability_animation_profiles.json"

# Event IDs bind the Bible's natural-language triggers to gameplay signals.
# Unavailable gameplay events remain dormant rather than faking a proc.
PASSIVE_EVENTS = {
    "WP01":"damage_reduced","WP02":"physical_bonus","WP03":"combat_bonus","WP04":"charge_gained","WP05":"max_health_changed",
    "WP06":"knockback_resisted","WP07":"low_health","WP08":"control_reduced","WP09":"stamina_bonus","WP10":"defense_broken",
    "WP11":"equipment_changed","WP12":"counterattack","WP13":"enemy_killed","WP14":"protection_started","WP15":"damage_absorbed",
    "WP16":"armor_bonus","WP17":"lethal_prevented","WP18":"resistance_checked","WP19":"combo_threshold","WP20":"invulnerability_started",
    **{f"RP{i:02d}": event for i,event in enumerate(["ranged_hit","speed_bonus","ranged_projectile","pierce","threat_spotted","rapid_shot","focus_stationary","vision_revealed","moved","attack_prepared","second_hit","same_target_hit","protection_started","target_tracked","ranged_critical","ranged_attack","dodge_reaction","wind_ability","loot_found","target_marked"],1)},
    **{f"SP{i:02d}": event for i,event in enumerate(["moved","stealth_started","critical_hit","threat_spotted","healed","enemy_killed","clone_triggered","shadow_bonus","defense_reaction","dodged","poison_applied","resource_gained","opening_attack","combo_threshold","luck_success","combo_hit","low_health","secret_bonus","moved","shadow_synergy"],1)},
    **{f"MP{i:02d}": event for i,event in enumerate(["mana_restored","fire_effect","frost_effect","lightning_hit","poison_spread","soul_collected","duration_changed","element_bonus","ability_repeat","free_cast","magic_bonus","mana_absorbed","magic_powered","synergy_triggered","mana_discount","overcharge","elemental_combo","resurrection","knowledge_bonus","mastery_triggered"],1)},
}


def stable_id(code: str) -> str:
    if code.startswith("R"):
        return "A" + code[1:]
    if code.startswith("RP"):
        return "AP" + code[2:]
    return code


def parse_entries(text: str) -> dict[str, dict]:
    chunks = re.split(r"(?=^###\s+[A-Z]+\d+\s+·)", text, flags=re.M)
    profiles: dict[str, dict] = {}
    for chunk in chunks:
        head = re.match(r"###\s+([A-Z]+\d+)\s+·\s+([^\n]+)", chunk)
        if not head:
            continue
        code, name = head.group(1), head.group(2).strip()
        body = chunk[head.end():]
        timing = re.search(r"\*\*(?:Hareket|Tetik ve hareket)\s+·\s+([^*]+)\*\*", body)
        if not timing:
            raise ValueError(f"Missing timing for {code}")
        motion_line = next((line.strip() for line in body.strip().splitlines() if line.strip() and not line.strip().startswith("**")), "")
        stage_line = next((line.strip() for line in body.splitlines() if re.search(r"\*\*1\*\*.*\*\*5\*\*", line)), "")
        stages = [re.sub(r"\s+", " ", item.strip()) for item in re.findall(r"\*\*\d\*\*\s*(.*?)(?=\s*→\s*\*\*\d\*\*|$)", stage_line)]
        if len(stages) != 5:
            raise ValueError(f"Expected 5 visual stages for {code}; got {len(stages)}")
        audio = re.search(r"Ses olarak\s+(.+?)\s+kullan\.", motion_line)
        values = [int(v) for v in re.findall(r"\d+", timing.group(1))]
        if code.startswith(("WP", "RP", "SP", "MP")):
            total_ms = values[0]
            event_ms = None
            phases = {"appear_ms": round(total_ms * 0.20), "action_ms": round(total_ms * 0.35), "fade_ms": total_ms - round(total_ms * 0.20) - round(total_ms * 0.35)}
        else:
            total_ms, event_ms = values
            phases = {"total_ms": total_ms, "event_ms": event_ms, "recovery_ms": total_ms - event_ms}
        profile = {
            "bible_code": code,
            "id": stable_id(code),
            "name_tr": name,
            "type": "passive" if code.startswith(("WP", "RP", "SP", "MP")) else "active",
            "timing": phases,
            "motion_description_tr": re.sub(r"\s+", " ", motion_line),
            "audio_cue_tr": audio.group(1).strip() if audio else "",
            "stages": [{"level": i + 1, "motif_tr": motif, "cumulative_motifs_tr": stages[:i + 1]} for i, motif in enumerate(stages)],
        }
        if profile["id"] in profiles:
            raise ValueError(f"Duplicate stable ID: {profile['id']}")
        if profile["type"] == "passive":
            profile["runtime_event"] = PASSIVE_EVENTS.get(code, "")
        profiles[profile["id"]] = profile
    return profiles


def main() -> None:
    profiles = parse_entries(BIBLE.read_text(encoding="utf-8"))
    catalogs = {
        "active": json.loads(ACTIVE.read_text(encoding="utf-8")),
        "passive": json.loads(PASSIVE.read_text(encoding="utf-8")),
    }
    catalog_ids = {row["id"]: kind for kind, rows in catalogs.items() for row in rows}
    if set(profiles) != set(catalog_ids):
        raise ValueError(f"Profile/catalog mismatch: missing={sorted(set(catalog_ids)-set(profiles))}, extra={sorted(set(profiles)-set(catalog_ids))}")
    for ability_id, profile in profiles.items():
        if catalog_ids[ability_id] != profile["type"]:
            raise ValueError(f"Type mismatch for {ability_id}")
        catalog = catalogs[profile["type"]]
        row = next(item for item in catalog if item["id"] == ability_id)
        # Localized display names come from the Bible; stable IDs remain untouched.
        row.setdefault("name", {})["tr"] = profile["name_tr"]
        row["animation_profile_id"] = ability_id
    ACTIVE.write_text(json.dumps(catalogs["active"], ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    PASSIVE.write_text(json.dumps(catalogs["passive"], ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    result = {
        "schema_version": 1,
        "source": "ANIMATION_BIBLE.md",
        "active_count": sum(p["type"] == "active" for p in profiles.values()),
        "passive_count": sum(p["type"] == "passive" for p in profiles.values()),
        "visual_level_count": sum(len(p["stages"]) for p in profiles.values()),
        "profiles": profiles,
    }
    OUT.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"GENERATED {len(profiles)} profiles; {result['active_count']} active, {result['passive_count']} passive, {result['visual_level_count']} cumulative visual levels")

if __name__ == "__main__":
    main()
