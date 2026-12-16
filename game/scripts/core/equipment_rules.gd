class_name EquipmentRules
extends RefCounted

const ACTIVE_PATH := "res://resources/catalogs/active_abilities.json"
const PASSIVE_PATH := "res://resources/catalogs/passive_abilities.json"
const ACTIVE_STATES := ["OWNED_AND_ACTIVE", "OWNED_BUT_EQUIPMENT_LOCKED", "OWNED_BUT_CONDITIONALLY_INACTIVE", "OWNED_BUT_MISSING_SYNERGY"]

static func load_catalog(path: String) -> Array:
    if not FileAccess.file_exists(path):
        push_error("Catalog not found: %s" % path)
        return []
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    return parsed if parsed is Array else []

static func get_ability(ability_id: String, ability_type: String = "active") -> Dictionary:
    var path := ACTIVE_PATH if ability_type == "active" else PASSIVE_PATH
    for item: Variant in load_catalog(path):
        if item is Dictionary and str(item.get("id", "")) == ability_id:
            return item
    return {}

static func equipped_tags(definitions: Array, equipped_ids: Array) -> Array[String]:
    var tags: Array[String] = []
    for definition: Variant in definitions:
        if not definition is Dictionary or not equipped_ids.has(definition.get("id", "")):
            continue
        for tag: Variant in definition.get("tags", []):
            var value := str(tag)
            if not tags.has(value): tags.append(value)
    return tags

static func requirement_met(ability: Dictionary, definitions: Array, equipped_ids: Array) -> bool:
    var mode := str(ability.get("requirement_mode", "NONE"))
    var required: Array = ability.get("required_equipment_tags", [])
    if mode == "NONE" or not bool(ability.get("requires_equipped_item", false)):
        return true
    var actual := equipped_tags(definitions, equipped_ids)
    match mode:
        "ANY_OF", "EQUIPMENT_CATEGORY":
            for tag: Variant in required:
                if actual.has(str(tag)): return true
            return false
        "ALL_OF":
            for tag: Variant in required:
                if not actual.has(str(tag)): return false
            return true
        "SPECIFIC_ITEM":
            for definition: Variant in definitions:
                if equipped_ids.has(definition.get("id", "")) and required.has(definition.get("id", "")): return true
            return false
        "EQUIPMENT_SET":
            var set_id := str(ability.get("required_set_id", ""))
            for definition: Variant in definitions:
                if equipped_ids.has(definition.get("id", "")) and str(definition.get("set_id", "")) == set_id and not set_id.is_empty(): return true
            return false
        _:
            return false

static func state(ability: Dictionary, definitions: Array, equipped_ids: Array, conditions: Array[String] = [], synergies: Array[String] = []) -> String:
    if not requirement_met(ability, definitions, equipped_ids):
        return "OWNED_BUT_EQUIPMENT_LOCKED"
    for tag: Variant in ability.get("condition_tags", []):
        if not conditions.has(str(tag)): return "OWNED_BUT_CONDITIONALLY_INACTIVE"
    var needed: Array = ability.get("required_synergy_tags", [])
    for tag: Variant in needed:
        if not synergies.has(str(tag)): return "OWNED_BUT_MISSING_SYNERGY"
    return "OWNED_AND_ACTIVE"

static func can_activate(ability_id: String, definitions: Array, equipped_ids: Array) -> Dictionary:
    var ability := get_ability(ability_id, "active")
    if ability.is_empty(): return {"ok": false, "reason": "UNKNOWN_ABILITY"}
    if not requirement_met(ability, definitions, equipped_ids):
        var tags: Array = ability.get("required_equipment_tags", [])
        return {"ok": false, "reason": "EQUIPMENT_REQUIRED", "required": tags, "ability": ability}
    return {"ok": true, "ability": ability}
