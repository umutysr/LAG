extends Node

const SAVE_PATH := "user://lag_run_save.json"
const BACKUP_PATH := "user://lag_run_save.bak"
const TEMP_PATH := "user://lag_run_save.tmp"
const ACTIVE := "res://resources/catalogs/active_abilities.json"
const PASSIVES := "res://resources/catalogs/passive_abilities.json"
const EQUIPMENT := "res://resources/catalogs/equipment_definitions.json"
const CONSUMABLES := "res://resources/catalogs/consumable_definitions.json"
const SCHEMA_VERSION := 3
const PROFILE_PATH := "user://lag_profile.json"
const INVENTORY_CAPACITY := 25
var run_data: Dictionary = {}
var permanent: Dictionary = {"best_floor": 1, "total_kills": 0, "runs": 0}
var settings: Dictionary = {"master": 1.0, "music": 0.7, "sfx": 0.8, "ambience": 0.65, "vibration": true, "camera_shake": true, "camera_columns": 10.0, "quality": 1, "fps_limit": 60, "skip_intro": false, "reduced_motion": false, "intro_seen": false}
var _instance_counter := 0
var _active_catalog: Array = []
var _passive_catalog: Array = []
var _equipment_catalog: Array = []
var _consumable_catalog: Array = []

func _ready() -> void:
    _active_catalog = _read_json(ACTIVE)
    _passive_catalog = _read_json(PASSIVES)
    _equipment_catalog = _read_json(EQUIPMENT)
    _consumable_catalog = _read_json(CONSUMABLES)
    load_profile()
    _ensure_audio_buses()
    _apply_audio_settings()
    load_saved_run()

static func starting_pair_for_seed(seed_value: int, active_catalog: Array, passive_catalog: Array) -> Array[String]:
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    if active_catalog.size() < 2 or passive_catalog.is_empty(): return []
    var first_index := rng.randi_range(0, active_catalog.size() - 1)
    var second_index := rng.randi_range(0, active_catalog.size() - 2)
    if second_index >= first_index: second_index += 1
    var passive_index := rng.randi_range(0, passive_catalog.size() - 1)
    return [str(active_catalog[first_index].get("id", "")), str(active_catalog[second_index].get("id", "")), str(passive_catalog[passive_index].get("id", ""))]

func begin_new_run(seed_value: int = -1) -> Dictionary:
    var previous_seed := int(run_data.get("seed", 0))
    var rng := RandomNumberGenerator.new()
    if seed_value < 0:
        rng.randomize()
        seed_value = rng.randi_range(1, 2147483647)
        while seed_value == previous_seed:
            seed_value = rng.randi_range(1, 2147483647)
        rng.seed = seed_value
    else:
        rng.seed = seed_value
    var pair: Array[String] = starting_pair_for_seed(rng.seed, _active_catalog, _passive_catalog)
    var active_ids := [pair[0], pair[1]]
    var passive_id := pair[2]
    var ability_levels: Dictionary = {passive_id: 1}
    for active_id: String in active_ids: ability_levels[active_id] = 1
    run_data = {"schema_version": SCHEMA_VERSION, "seed": rng.seed, "vault_version": 3, "story_archive": [], "level": 1, "experience": 0, "skill_points": 0, "rng_stream_seeds": {"map": hash("MAP:%d" % rng.seed), "population": hash("POP:%d" % rng.seed), "loot": hash("LOOT:%d" % rng.seed), "abilities": hash("ABILITY:%d" % rng.seed)}, "active_abilities": active_ids.duplicate(), "passive_abilities": [passive_id], "active_slots": active_ids.duplicate(), "passive_slots": [passive_id, "", "", "", ""], "ability_levels": ability_levels, "equipment": {"weapon": "", "helmet": "", "armor": "", "boots": "", "accessory": ""}, "inventory": [], "consumables": {"healing_potion": 0}, "claimed_loot_ids": [], "gold": 0, "souls": 0, "floor": 1, "floor_seed": 0, "floor_states": {}, "kills": 0, "turn_in_progress": false, "turn_effects": {}, "ability_cooldowns_turns": {}, "dash_cooldown_turns": 0, "turn_state": {"logical_time":0,"player_energy":100.0,"player_speed":100.0,"actor_energy":{},"actor_speeds":{},"action_number":0,"state":0}, "player": {"health": 100.0, "mana": 100.0, "position": [0.0,0.0]}}
    save_run()
    return run_data

func has_active_run() -> bool:
    return not run_data.is_empty()

func rng_for_stream(stream_name: String, floor_number: int = 0) -> RandomNumberGenerator:
    var rng := RandomNumberGenerator.new()
    var root_seed := int(run_data.get("seed", 1))
    var stream_seed := int(run_data.get("rng_stream_seeds", {}).get(stream_name, hash("%s:%d" % [stream_name, root_seed])))
    rng.seed = hash("%d:%d:%s" % [stream_seed, floor_number, stream_name])
    return rng

func current_floor_state() -> Dictionary:
    if run_data.is_empty(): return {}
    var states: Dictionary = run_data.get("floor_states", {})
    return states.get(str(int(run_data.get("floor", 1))), {})

func store_floor_state(state: Dictionary) -> void:
    if run_data.is_empty() or state.is_empty(): return
    var states: Dictionary = run_data.get("floor_states", {})
    states[str(int(state.get("floor_number", 1)))] = state
    run_data["floor_states"] = states

func finish_run() -> void:
    if run_data.is_empty(): return
    permanent["best_floor"] = maxi(int(permanent.get("best_floor", 1)), int(run_data.get("floor", 1)))
    permanent["total_kills"] = int(permanent.get("total_kills", 0)) + int(run_data.get("kills", 0))
    permanent["runs"] = int(permanent.get("runs", 0)) + 1
    var history: Array = permanent.get("history", [])
    history.append({"name": str(run_data.get("character_name", "Gezgin")), "seed": int(run_data.get("seed", 0)), "floor": int(run_data.get("floor", 1)), "kills": int(run_data.get("kills", 0)), "outcome": str(run_data.get("outcome", "Düştü")), "date": Time.get_datetime_string_from_system(false, true)})
    permanent["history"] = history
    run_data.clear()
    save_run()

func has_living_run() -> bool:
    return has_active_run() and float(run_data.get("player", {}).get("health", 100.0)) > 0.0

func load_profile() -> void:
    if not FileAccess.file_exists(PROFILE_PATH): return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
    if parsed is Dictionary:
        var stored: Dictionary = parsed.get("settings", {})
        for key: String in settings:
            if stored.has(key): settings[key] = stored[key]

func save_profile() -> bool:
    var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
    if file == null: return false
    file.store_string(JSON.stringify({"settings": settings}))
    return true

func set_setting(key: String, value: Variant) -> void:
    if not settings.has(key): return
    settings[key] = value
    save_profile()
    _apply_audio_settings()

func _apply_audio_settings() -> void:
    for pair: Array in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"], ["Ambience", "ambience"]]:
        var bus_index := AudioServer.get_bus_index(str(pair[0]))
        if bus_index >= 0:
            var amount := clampf(float(settings.get(str(pair[1]), 1.0)), 0.0, 1.0)
            AudioServer.set_bus_volume_db(bus_index, linear_to_db(amount) if amount > 0.001 else -80.0)

func _ensure_audio_buses() -> void:
    for bus_name: String in ["Music", "SFX", "Ambience"]:
        if AudioServer.get_bus_index(bus_name) >= 0: continue
        var index := AudioServer.bus_count
        AudioServer.add_bus(index)
        AudioServer.set_bus_name(index, bus_name)

func add_item(definition_id: String, loot_id: String = "") -> String:
    if run_data.is_empty() or run_data["inventory"].size() >= INVENTORY_CAPACITY: return ""
    if _find_definition(definition_id).is_empty(): return ""
    if not loot_id.is_empty() and run_data.get("claimed_loot_ids", []).has(loot_id): return "already-claimed"
    _instance_counter += 1
    var instance_id := "item_%d_%d" % [int(run_data.get("seed", 0)), _instance_counter]
    var item := {"instance_id": instance_id, "definition_id": definition_id, "favorite": false, "acquired_order": _instance_counter}
    if not loot_id.is_empty():
        item["source_loot_id"] = loot_id
        var claimed: Array = run_data.get("claimed_loot_ids", [])
        claimed.append(loot_id)
        run_data["claimed_loot_ids"] = claimed
        var state := current_floor_state()
        var loot_records: Array = state.get("uncollected_loot", [])
        var collected_items: Array = state.get("collected_items", [])
        for loot: Dictionary in loot_records:
            if str(loot.get("loot_id", "")) == loot_id:
                loot["collected"] = true
                collected_items.append({"loot_id":loot_id,"definition_id":definition_id})
        state["collected_items"] = collected_items
        for enemy: Dictionary in state.get("enemies", []):
            if str(enemy.get("enemy_id", "")) == loot_id.trim_suffix("_L"): enemy["reward_claimed"] = true
        store_floor_state(state)
    run_data["inventory"].append(item)
    save_run()
    return instance_id

func add_consumable(definition_id: String, loot_id: String = "", amount: int = 1) -> bool:
    if run_data.is_empty() or amount <= 0 or consumable_definition(definition_id).is_empty(): return false
    if not loot_id.is_empty() and run_data.get("claimed_loot_ids", []).has(loot_id): return false
    var counts: Dictionary = run_data.get("consumables", {"healing_potion":0})
    var definition := consumable_definition(definition_id)
    var stack_limit := int(definition.get("stack_limit", 9))
    var current := int(counts.get(definition_id, 0))
    if current >= stack_limit: return false
    counts[definition_id] = mini(stack_limit, current + amount)
    run_data["consumables"] = counts
    if not loot_id.is_empty():
        var claimed: Array = run_data.get("claimed_loot_ids", [])
        claimed.append(loot_id)
        run_data["claimed_loot_ids"] = claimed
        var state := current_floor_state()
        for loot: Dictionary in state.get("uncollected_loot", []):
            if str(loot.get("loot_id", "")) == loot_id: loot["collected"] = true
        store_floor_state(state)
    save_run()
    return true

func consume_consumable(definition_id: String, amount: int = 1) -> bool:
    if run_data.is_empty() or amount <= 0: return false
    var counts: Dictionary = run_data.get("consumables", {})
    var current := int(counts.get(definition_id, 0))
    if current < amount: return false
    counts[definition_id] = current - amount
    run_data["consumables"] = counts
    return true

func consumable_count(definition_id: String) -> int:
    return int(run_data.get("consumables", {}).get(definition_id, 0))

func consumable_definition(definition_id: String) -> Dictionary:
    for definition: Dictionary in _consumable_catalog:
        if str(definition.get("id", "")) == definition_id: return definition
    return {}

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
    if bool(run_data.get("turn_in_progress", false)): return false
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
    _migrate_run_data()
    _instance_counter = int(run_data.get("inventory", []).size())
    return not run_data.is_empty()

func _migrate_run_data() -> void:
    if run_data.is_empty(): return
    var version := int(run_data.get("schema_version", 1))
    if version < 2:
        # Preserve the legacy run and its progression. Its absent floor data is
        # initialized lazily on Continue; old wave enemies are not resurrected.
        run_data["floor"] = clampi(int(run_data.get("floor", 1)), 1, 30)
        run_data["floor_seed"] = 0
        run_data["floor_states"] = {}
        var player: Dictionary = run_data.get("player", {})
        player["position"] = [0.0,0.0]
        run_data["player"] = player
        run_data["rng_stream_seeds"] = {"map": hash("MAP:%d" % int(run_data.get("seed", 1))), "population": hash("POP:%d" % int(run_data.get("seed", 1))), "loot": hash("LOOT:%d" % int(run_data.get("seed", 1))), "abilities": hash("ABILITY:%d" % int(run_data.get("seed", 1)))}
    if version < 3 or not run_data.has("turn_state"):
        # Legacy real-time saves resume at a clean player decision with no elapsed-time reward.
        run_data["turn_state"] = {"logical_time":0,"player_energy":100.0,"player_speed":100.0,"actor_energy":{},"actor_speeds":{},"action_number":0,"state":0}
    run_data["turn_in_progress"] = false
    var run_seed := int(run_data.get("seed", 1))
    if run_seed > 2147483647 or run_seed < -2147483647:
        # Older saves used RNG seeds too wide for lossless JSON integers.
        # The current floor keeps its stored floor seed; only future floor seeds use this normalized lineage.
        run_seed = int(hash("LAG_LEGACY_RUN:%s" % str(run_data.get("seed", 1)))) & 0x7fffffff
        if run_seed == 0: run_seed = 1
        run_data["seed"] = run_seed
        run_data["rng_stream_seeds"] = {"map": hash("MAP:%d" % run_seed), "population": hash("POP:%d" % run_seed), "loot": hash("LOOT:%d" % run_seed), "abilities": hash("ABILITY:%d" % run_seed)}
    run_data["schema_version"] = SCHEMA_VERSION
    if not run_data.has("level"): run_data["level"] = 1
    if not run_data.has("experience"): run_data["experience"] = 0
    if not run_data.has("skill_points"): run_data["skill_points"] = 0
    if not run_data.has("consumables"): run_data["consumables"] = {"healing_potion": 0}
    if not run_data.has("claimed_loot_ids"): run_data["claimed_loot_ids"] = []
    save_run()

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
    var content := FileAccess.get_file_as_string(path)
    # Interrupted atomic saves can leave a zero-byte backup. Treat that as an
    # unavailable fallback, without emitting a JSON parser error at startup.
    if content.strip_edges().is_empty(): return {}
    var data: Variant = JSON.parse_string(content)
    return data if data is Dictionary else {}
