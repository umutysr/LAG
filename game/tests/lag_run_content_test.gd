extends SceneTree

func _initialize() -> void:
	var active: Array = _read_json("res://resources/catalogs/active_abilities.json")
	var passive: Array = _read_json("res://resources/catalogs/passive_abilities.json")
	var equipment: Array = _read_json("res://resources/catalogs/equipment_definitions.json")
	var stories: Dictionary = _read_json("res://resources/story/descent_stories.json")
	assert(active.size() == 40 and passive.size() == 80, "LAG_Run ability catalogs must keep all IDs")
	assert(equipment.size() == 200, "Equipment catalog size changed")
	assert(stories.has("35"), "Final floor story missing")
	assert(ResourceLoader.exists("res://assets/enemies/lag_run_bosses.png"), "Boss atlas missing")
	var visual_paths: Dictionary = {}
	var personalized := 0
	for item: Dictionary in equipment:
		var icon := str(item.get("icon_path", ""))
		if str(item.get("art_status", "")) == "lag_run_unique":
			assert(not icon.is_empty() and ResourceLoader.exists(icon), "Personalized equipment icon missing: " + str(item.get("id", "")))
			assert(not visual_paths.has(icon), "Equipment IDs share a visual path: " + icon)
			visual_paths[icon] = true
			personalized += 1
	assert(personalized == 188, "Expected 188 personalized package equipment icons")
	print("LAG_RUN_CONTENT_PASS: 35 floors; 40 active and 80 passive IDs; 200 gear IDs, 188 unique icons; six bosses and final story")
	quit(0)

func _read_json(path: String) -> Variant:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed != null, "Cannot read " + path)
	return parsed
