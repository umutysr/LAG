extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state: Node = root.get_node("GameState")
	var saved_run: Dictionary = state.run_data.duplicate(true)
	var saved_profile: Dictionary = state.permanent.duplicate(true)
	var save_path := "user://lag_run_save.json"
	var backup_path := "user://lag_run_save.bak"
	var save_copy := FileAccess.get_file_as_string(save_path) if FileAccess.file_exists(save_path) else ""
	var backup_copy := FileAccess.get_file_as_string(backup_path) if FileAccess.file_exists(backup_path) else ""
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_run(54103)
	state.run_data["inventory"].append({"instance_id":"qa_bow","definition_id":"lag_item_021"})
	state.run_data["equipment"]["weapon"] = "qa_bow"
	for enemy in game.enemy_nodes:
		if is_instance_valid(enemy): enemy.queue_free()
	game.enemy_nodes.clear()
	var mana_before: float = game.mana
	var cost: float = game._ability_resource_cost(EquipmentRules.get_ability("A01"))
	var rejected: Variant = game._perform_ability("A01",cost)
	assert(rejected == false, "Targeted active skill without a visible target should be rejected")
	assert(is_equal_approx(game.mana,mana_before), "Rejected ability consumed mana")
	assert(not game.ability_cooldowns.has("A01"), "Rejected ability started a cooldown")
	game._resolve_active_ability("A06")
	assert(not game.turn_effects.get_effect("player","veil").is_empty(), "A06 veil support effect did not activate")
	game.queue_free()
	await process_frame
	state.run_data = saved_run
	state.permanent = saved_profile
	_restore_file(save_path,save_copy)
	_restore_file(backup_path,backup_copy)
	print("ACTIVE_ABILITY_MECHANICS_PASS: invalid target is free; support skill applies a persistent turn effect")
	quit(0)

func _restore_file(path: String, content: String) -> void:
	if content.is_empty():
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		return
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(content)
	file.close()
