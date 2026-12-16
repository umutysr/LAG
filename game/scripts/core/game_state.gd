extends Node

const SAVE_PATH := "user://lag_run_save.json"
const BACKUP_PATH := "user://lag_run_save.bak"
const TEMP_PATH := "user://lag_run_save.tmp"
const ACTIVE := "res://resources/catalogs/active_abilities.json"
const PASSIVES := "res://resources/catalogs/passive_abilities.json"
const EQUIPMENT := "res://resources/catalogs/equipment_definitions.json"
const SCHEMA_VERSION := 1
const INVENTORY_CAPACITY := 25
var run_data: Dictionary = {}
var permanent: Dictionary = {"best_floor": 1, "total_kills": 0, "runs": 0}
var _instance_counter := 0
var _active_catalog: Array = []
var _passive_catalog: Array = []
var _equipment_catalog: Array = []

func _ready() -> void:
    _active_catalog = _read_json(ACTIVE)
    _passive_catalog = _read_json(PASSIVES)
    _equipment_catalog = _read_json(EQUIPMENT)
    load_saved_run()

static func starting_pair_for_seed(seed_value: int, active_catalog: Array, passive_catalog: Array) -> Array[String]:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    return [str(active_catalog[rng.randi_range(0, active_catalog.size()-1)].get("id", "")), str(passive_catalog[rng.randi_range(0, passive_catalog.size()-1)].get("id", ""))]

func begin_new_run(seed_value: int = -1) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    if seed_value < 0:
        rng.randomize()
    else:
        rng.seed = seed_value
    var pair: Array[String] = starting_pair_for_seed(rng.seed, _active_catalog, _passive_catalog)
    var active_id := pair[0]
    var passive_id := pair[1]
    run_data = {"schema_version": SCHEMA_VERSION, "seed": rng.seed, "active_abilities": [active_id], "passive_abilities": [passive_id], "active_slots": [active_id, ""], "passive_slots": [passive_id, "", "", "", ""], "ability_levels": {active_id: 1, passive_id: 1}, "equipment": {"weapon": "", "helmet": "", "armor": "", "boots": "", "accessory": ""}, "inventory": [], "gold": 0, "souls": 0, "floor": 1, "kills": 0, "player": {"health": 100.0, "mana": 100.0}}
    save_run()
    return run_data

func has_active_run() -> bool:
    return not run_data.is_empty()

func finish_run() -> void:
    if run_data.is_empty(): return
    permanent["best_floor"] = maxi(int(permanent.get("best_floor", 1)), int(run_data.get("floor", 1)))
    permanent["total_kills"] = int(permanent.get("total_kills", 0)) + int(run_data.get("kills", 0))
    permanent["runs"] = int(permanent.get("runs", 0)) + 1
    run_data.clear()
    save_run()

func add_item(definition_id: String) -> String:
    if run_data.is_empty() or run_data["inventory"].size() >= INVENTORY_CAPACITY: return ""
    if _find_definition(definition_id).is_empty(): return ""
    _instance_counter += 1
    var instance_id := "item_%d_%d" % [int(run_data.get("seed", 0)), _instance_counter]
    run_data["inventory"].append({"instance_id": instance_id, "definition_id": definition_id, "favorite": false, "acquired_order": _instance_counter})
    save_run()
    return instance_id

func equip_item(instance_id: String) -> bool:
    var item := _find_instance(instance_id)
    if item.is_empty(): return false
    var definition := _find_definition(str(item.get("definition_id", "")))
    var slot := str(definition.get("slot", ""))
    if not run_data.get("equipment", {}).has(slot): return false
    var previous: String = run_data["equipment"][slot]
    if previous == instance_id: return true
    run_data["equipment"][slot] = instance_id
    save_run()
    return true

func unequip_slot(slot: String) -> bool:
    if run_data.is_empty() or not run_data.get("equipment", {}).has(slot): return false
    run_data["equipment"][slot] = ""
    save_run()
    return true

func equipped_definition_ids() -> Array:
    var ids: Array = []
    if run_data.is_empty(): return ids
    for instance_id: Variant in run_data.get("equipment", {}).values():
        if str(instance_id).is_empty(): continue
        var instance := _find_instance(str(instance_id))
        if not instance.is_empty(): ids.append(str(instance.get("definition_id", "")))
    return ids

func equipped_definitions() -> Array:
    var definitions: Array = []
    for definition_id: String in equipped_definition_ids():
        var definition := _find_definition(definition_id)
        if not definition.is_empty(): definitions.append(definition)
    return definitions

func ability_status(ability_id: String, passive: bool = false) -> String:
    var ability := EquipmentRules.get_ability(ability_id, "passive" if passive else "active")
    return EquipmentRules.state(ability, _equipment_catalog, equipped_definition_ids())

func stat_totals() -> Dictionary:
    var result := {"attack": 0.0, "defense": 0.0, "max_health": 100.0, "critical_chance": 0.0, "attack_speed": 0.0, "magic_damage": 0.0, "lightning_damage": 0.0}
    for definition: Dictionary in equipped_definitions():
        for stat: Variant in definition.get("stats", {}).keys():
            result[stat] = float(result.get(stat, 0.0)) + float(definition["stats"][stat])
    return result

func save_run() -> bool:
    var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
    if file == null: return false
    file.store_string(JSON.stringify({"schema_version": SCHEMA_VERSION, "run": run_data, "permanent": permanent}))
    file.flush()
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
    if FileAccess.file_exists(SAVE_PATH): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
    var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
    return err == OK

func load_saved_run() -> bool:
    var data := _load_path(SAVE_PATH)
    if data.is_empty(): data = _load_path(BACKUP_PATH)
    if data.is_empty() or int(data.get("schema_version", 0)) > SCHEMA_VERSION: return false
    run_data = data.get("run", {})
    permanent = data.get("permanent", permanent)
    _instance_counter = int(run_data.get("inventory", []).size())
    return not run_data.is_empty()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
        save_run()

func _read_json(path: String) -> Array:
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    return parsed if parsed is Array else []

func _find_definition(definition_id: String) -> Dictionary:
    for definition: Variant in _equipment_catalog:
        if str(definition.get("id", "")) == definition_id: return definition
    return {}

func _find_instance(instance_id: String) -> Dictionary:
    if run_data.is_empty(): return {}
    for instance: Variant in run_data.get("inventory", []):
        if str(instance.get("instance_id", "")) == instance_id: return instance
    return {}

func _load_path(path: String) -> Dictionary:
    if not FileAccess.file_exists(path): return {}
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    return data if data is Dictionary else {}
