extends SceneTree

const STATE_GUARD := preload("res://tests/state_guard.gd")
const DIRECTIONS := ["n", "ne", "e", "se", "s", "sw", "w", "nw"]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var guard: LAGTestStateGuard = STATE_GUARD.new()
	guard.capture(root.get_node("GameState"))
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_run(43043)
	var state: Node = root.get_node("GameState")
	var ability_target: DungeonEnemy = game.enemy_nodes[0]
	for enemy in game.enemy_nodes.duplicate():
		if enemy != ability_target and is_instance_valid(enemy):
			enemy.queue_free()
			game.enemy_nodes.erase(enemy)
	ability_target.visible = true
	ability_target.detection_range = 0.0
	ability_target.global_position = game.player.global_position + Vector2(float(game.dungeon.TILE),0.0)
	ability_target.health = 1000000.0
	ability_target.record["current_health"] = ability_target.health
	ability_target.record["maximum_health"] = ability_target.health
	var active_ids: Array[String] = []
	var passive_ids: Array[String] = []
	for id: Variant in game.ability_animation_profiles.keys():
		var profile: Dictionary = game.ability_animation_profiles[id]
		if profile.type == "active": active_ids.append(str(id))
		else: passive_ids.append(str(id))
	active_ids.sort(); passive_ids.sort()
	if active_ids.size() != 40 or passive_ids.size() != 80:
		_fail("Ability catalog count changed unexpectedly"); return
	var active_level_checks := 0
	for ability_id: String in active_ids:
		var active_def := EquipmentRules.get_ability(ability_id, "active")
		for level in range(1, 6):
			ability_target.health = 1000000.0
			ability_target.record["current_health"] = ability_target.health
			ability_target.record["maximum_health"] = ability_target.health
			state.run_data["ability_levels"][ability_id] = level
			if not _prepare_equipment(state, active_def, "active_test_%s" % ability_id):
				_fail("No test equipment matches active " + ability_id); return
			state.run_data["active_slots"] = [ability_id, ""]
			game.mana = 100.0; game.ability_cooldowns.clear()
			game._activate_assigned_slot(0)
			if game.ability_animation_id != ability_id or game.mana >= 100.0:
				_fail("Active action did not start: %s L%d (id=%s mana=%.1f waiting=%s running=%s)" % [ability_id, level, game.ability_animation_id, game.mana, str(game.turn_manager.is_waiting()), str(game.running)]); return
			# Let the turn manager attach to the returned animation signal before
			# advancing the authored event frame.
			await process_frame
			if game.hero_animation_controller.active_clip.contains("hero_v2"):
				_fail("Legacy body animation used by " + ability_id); return
			game.hero_sprite.set_frame_and_progress(game.ability_animation_event_frame, 0.0)
			game._tick_active_ability_animation(0.0)
			if not game.ability_animation_event_fired:
				_fail("Ability effect not tied to v3 contact pose: %s L%d" % [ability_id, level]); return
			if not game.ability_sfx_player.playing:
				_fail("Ability sound missing: " + ability_id); return
			active_level_checks += 1
			game.hero_sprite.set_frame_and_progress(11, 0.0)
			game.ability_animation_elapsed = game.ability_animation_end_time
			game._tick_active_ability_animation(0.0)
			for _frame in range(80):
				if game.turn_manager.is_waiting(): break
				await process_frame
			game.ability_sfx_player.stop()
			game.ability_sfx_player.stream = null
	var passive_level_checks := 0
	for ability_id: String in passive_ids:
		var passive_profile: Dictionary = game.ability_animation_profiles[ability_id]
		var passive_def := EquipmentRules.get_ability(ability_id, "passive")
		if not _prepare_equipment(state, passive_def, "passive_test_%s" % ability_id):
			_fail("No test equipment matches passive " + ability_id); return
		state.run_data["passive_slots"] = [ability_id]
		for level in range(1, 6):
			state.run_data["ability_levels"][ability_id] = level
			if not game._start_passive_animation(ability_id):
				_fail("Passive animation did not start: " + ability_id); return
			game.passive_animation_elapsed = 0.0
			game.passive_animation_duration = 1.0
			game.passive_animation_elapsed = 0.2 + 0.35 * ((float(level) - 0.01) / float(level))
			game._tick_passive_animation(0.0)
			if not game.passive_fx.visible or game.passive_fx.texture == null:
				_fail("Passive motif missing: %s L%d" % [ability_id, level]); return
			var expected := "res://assets/abilities/passive_motifs/%s_L%d.png" % [ability_id, level]
			if game.passive_fx.texture.resource_path != expected:
				_fail("Passive level motif mismatch: %s L%d" % [ability_id, level]); return
			passive_level_checks += 1
			game.ability_sfx_player.stop()
			game.ability_sfx_player.stream = null
	if active_level_checks != 200 or passive_level_checks != 400:
		_fail("Expected 600 level checks, got %d active/%d passive" % [active_level_checks, passive_level_checks]); return
	print("ANIMATION_RUNTIME_COVERAGE_PASS: all 40 active IDs × 5 levels activate on hero_v3 body/event frames; all 80 passive IDs × 5 existing motif levels load; 600 level checks")
	if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
	if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
	if is_instance_valid(game.combat_sfx_player): game.combat_sfx_player.stop(); game.combat_sfx_player.stream = null
	# Audio playback instances are released by the audio mixer asynchronously.
	await create_timer(0.5).timeout
	game.queue_free(); await process_frame; await process_frame; await process_frame; await process_frame
	guard.restore(); quit(0)

func _prepare_equipment(state: Node, ability: Dictionary, test_id: String) -> bool:
	state.run_data["inventory"] = []
	state.run_data["equipment"] = {"weapon":"", "helmet":"", "armor":"", "boots":"", "accessory":""}
	if not ability.get("requires_equipped_item", false): return true
	var requirements: Array = ability.get("required_equipment_tags", [])
	for item: Dictionary in state._equipment_catalog:
		for tag: Variant in requirements:
			if not item.get("tags", []).has(tag): continue
			var slot := str(item.get("slot", ability.get("required_equipment_slot", "weapon")))
			state.run_data["inventory"] = [{"instance_id": test_id, "definition_id": item.id}]
			state.run_data["equipment"][slot] = test_id
			return true
	return false

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
