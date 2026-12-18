extends SceneTree

const DIRECTIONS := ["n", "ne", "e", "se", "s", "sw", "w", "nw"]
const PROFILES := ["unarmed", "sword", "dagger", "heavy", "bow", "staff"]
const WEAPON_IDS := {"sword":"moonlight_sword", "dagger":"lag_item_041", "heavy":"crimson_guard", "bow":"lag_item_021", "staff":"lag_item_061"}
const EXPECTED_CLIPS := {"unarmed":"unarmed_attack_", "sword":"sword_attack_1_", "dagger":"dagger_attack_1_", "heavy":"heavy_attack_1_", "bow":"bow_attack_", "staff":"staff_attack_"}
const DIR_VECTORS := {"n":Vector2.UP,"ne":Vector2(1,-1),"e":Vector2.RIGHT,"se":Vector2(1,1),"s":Vector2.DOWN,"sw":Vector2(-1,1),"w":Vector2.LEFT,"nw":Vector2(-1,-1)}
const REPEATS := 10

var output: FileAccess
var game: Node2D
var target: DungeonEnemy
var rows := 0
var passed := 0
var failed := 0
var problems: Array[String] = []
var saved_run: Dictionary
var saved_permanent: Dictionary
var original_catalog: Array
var old_save := ""
var old_backup := ""

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var review_dir := OS.get_environment("LAG_REVIEW_DIR")
	if review_dir.is_empty(): review_dir = ProjectSettings.globalize_path("res://../REVIEW/stage_04_6")
	DirAccess.make_dir_recursive_absolute(review_dir)
	output = FileAccess.open(review_dir.path_join("TEST_MATRIX.csv"), FileAccess.WRITE)
	if output == null:
		push_error("Could not create TEST_MATRIX.csv")
		quit(2)
		return
	output.store_line("platform,weapon,direction,iteration,clip,damage_delta,attack_action_delta,post_idle,pass,detail")
	var state: Node = root.get_node("GameState")
	saved_run = state.run_data.duplicate(true)
	saved_permanent = state.permanent.duplicate(true)
	original_catalog = state._equipment_catalog.duplicate(true)
	old_save = _read_user_file("user://lag_run_save.json")
	old_backup = _read_user_file("user://lag_run_save.bak")
	Engine.time_scale = 6.0
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.call("_start_run", 460406)
	for enemy_value in game.enemy_nodes:
		var enemy := enemy_value as DungeonEnemy
		enemy.visible = false
		enemy.detection_range = 0.0
		enemy.damage = 0.0
	target = game.enemy_nodes[0] as DungeonEnemy
	target.visible = true
	target.health = 100000.0
	target.defense = 0.0
	target.record["maximum_health"] = 100000.0
	target.record["current_health"] = 100000.0
	target._sync_record()
	for weapon in PROFILES:
		if not _equip_profile(str(weapon)):
			for direction in DIRECTIONS:
				for iteration in range(REPEATS):
					rows += 1
					_record_failure(str(weapon), str(direction), iteration + 1, "weapon fixture unavailable")
			continue
		for direction_value in DIRECTIONS:
			var direction := str(direction_value)
			for iteration in range(1, REPEATS + 1):
				await _run_one_attack(str(weapon), direction, iteration)
	_restore(state)
	Engine.time_scale = 1.0
	if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
	if is_instance_valid(game.combat_sfx_player): game.combat_sfx_player.stop(); game.combat_sfx_player.stream = null
	game.queue_free()
	await process_frame
	output.store_line("# SUMMARY,executed=%d,pass=%d,fail=%d" % [rows, passed, failed])
	output.close()
	if failed == 0:
		print("COMBAT_MATRIX_PASS: executed=%d, pass=%d, fail=0, weapons=6, directions=8, repetitions=10" % [rows, passed])
		quit(0)
	else:
		for problem in problems: push_error(problem)
		print("COMBAT_MATRIX_FAIL: executed=%d, pass=%d, fail=%d" % [rows, passed, failed])
		quit(1)

func _run_one_attack(weapon: String, direction: String, iteration: int) -> void:
	rows += 1
	var failures: Array[String] = []
	if not game.turn_manager.is_waiting():
		await _wait_for_player_turn(240)
	if not game.turn_manager.is_waiting(): failures.append("turn did not return to player")
	game.navigation.cancel_movement()
	game.auto_walk = false
	game.attack_after_approach = false
	game.move_dir = Vector2.ZERO
	game.combat_controller.clear_target()
	var target_position := _find_attack_position(direction, weapon)
	if target_position == Vector2.ZERO:
		_record_failure(weapon, direction, iteration, "no walkable visible position in profile range")
		return
	target.global_position = target_position
	target.home_position = target_position
	target.visible = true
	target.health = 100000.0
	target.record["current_health"] = target.health
	target.record["maximum_health"] = target.health
	target._sync_record()
	var profile: Dictionary = game.combat_controller.current_profile()
	if not LAGTargetSelector.can_attack(game.player.global_position, target, profile, game.dungeon):
		_record_failure(weapon, direction, iteration, "fixture ended outside attack range")
		return
	var expected_clip := str(EXPECTED_CLIPS[weapon]) + direction
	var start_health := target.health
	var start_actions := int(game.turn_manager.action_number)
	var start_position: Vector2 = game.player.global_position
	game._command_attack_target(target)
	var clip_at_start: String = game.hero_sprite.animation
	var state_at_start: int = game.hero_visual_state
	var clip_matches := clip_at_start == expected_clip
	if weapon == "unarmed": clip_matches = clip_at_start.begins_with("unarmed_attack_") and clip_at_start.ends_with("_" + direction)
	if not clip_matches: failures.append("expected clip did not begin: %s (got %s)" % [expected_clip, clip_at_start])
	if state_at_start != game.HeroVisualState.ATTACKING: failures.append("visual state did not enter ATTACKING")
	if game.navigation.active or game.move_dir != Vector2.ZERO: failures.append("movement remained active during attack")
	var event_seen := false
	for frame in range(360):
		await process_frame
		if target.health < start_health: event_seen = true
		if game.turn_manager.is_waiting() and game.turn_manager.action_number > start_actions: break
	if not event_seen: failures.append("no contact damage at authored contact/release frame")
	var damage_delta := start_health - target.health
	if not game.turn_manager.is_waiting(): failures.append("attack action did not complete")
	if game.turn_manager.action_number != start_actions + 1: failures.append("one command consumed != one action")
	if game.player.global_position.distance_to(start_position) > 0.1: failures.append("attack moved the hero root")
	for _frame in range(5): await process_frame
	if game.hero_sprite.animation != "idle_" + direction: failures.append("attack did not return to directional idle: %s" % game.hero_sprite.animation)
	if not is_equal_approx(target.health, start_health - damage_delta): failures.append("attack applied duplicate delayed damage")
	if game.player.get_node_or_null("AttackTrail") != null: failures.append("legacy attack trail node exists")
	if failures.is_empty():
		passed += 1
		_write_row(weapon, direction, iteration, expected_clip, damage_delta, 1, true, true, "")
	else:
		failed += 1
		var detail := "; ".join(failures)
		problems.append("%s/%s #%d: %s" % [weapon, direction, iteration, detail])
		_write_row(weapon, direction, iteration, game.hero_sprite.animation, damage_delta, game.turn_manager.action_number - start_actions, game.hero_sprite.animation == "idle_" + direction, false, detail)

func _equip_profile(weapon: String) -> bool:
	var state: Node = root.get_node("GameState")
	state.unequip_slot("weapon")
	if weapon == "unarmed": return true
	var definition_id: String = WEAPON_IDS.get(weapon, "")
	var definition: Dictionary = state._find_definition(definition_id)
	if definition.is_empty(): return false
	var tags: Array = definition.get("tags", []).duplicate()
	var tag_by_weapon := {"sword":"sword", "dagger":"dagger", "heavy":"heavy_melee", "bow":"bow", "staff":"staff"}
	var required_tag: String = tag_by_weapon[weapon]
	if weapon == "sword": tags.erase("heavy_melee")
	if not tags.has(required_tag): tags.append(required_tag)
	definition["tags"] = tags
	var instance_id: String = state.add_item(definition_id)
	return not instance_id.is_empty() and state.equip_item(instance_id) and game._equipped_weapon_definition().get("tags", []).has(required_tag)

func _find_attack_position(direction: String, weapon: String) -> Vector2:
	var vector: Vector2 = DIR_VECTORS[direction]
	vector = vector.normalized()
	var profile: Dictionary = game.combat_controller.current_profile()
	var max_distance := float(profile.get("range", 32.0)) + target.target_radius - 2.0
	var ideal_distance := minf(max_distance * 0.82, 100.0) if weapon in ["bow", "staff"] else minf(max_distance * 0.78, 48.0)
	for step in range(20):
		var distance := clampf(ideal_distance + float(step % 5 - 2) * 4.0, 12.0, max_distance)
		var candidate: Vector2 = game.player.global_position + vector * distance
		if not game.dungeon.is_world_position_walkable(game.dungeon.to_local(candidate)): continue
		if not game.dungeon.has_line_of_sight(game.dungeon.to_local(game.player.global_position), game.dungeon.to_local(candidate)): continue
		if game.player.global_position.distance_to(candidate) <= max_distance: return candidate
	return Vector2.ZERO

func _wait_for_animation(expected: String, max_frames: int) -> bool:
	for _frame in range(max_frames):
		await process_frame
		if game.hero_sprite.animation == expected: return true
		if game.turn_manager.is_waiting(): return false
	return false

func _wait_for_player_turn(max_frames: int) -> void:
	for _frame in range(max_frames):
		if game.turn_manager.is_waiting(): return
		await process_frame

func _record_failure(weapon: String, direction: String, iteration: int, detail: String) -> void:
	failed += 1
	problems.append("%s/%s #%d: %s" % [weapon, direction, iteration, detail])
	_write_row(weapon, direction, iteration, "", 0.0, 0, false, false, detail)

func _write_row(weapon: String, direction: String, iteration: int, clip: String, damage: float, actions: int, post_idle: bool, success: bool, detail: String) -> void:
	output.store_line("desktop,%s,%s,%d,%s,%.2f,%d,%s,%s,%s" % [weapon, direction, iteration, clip, damage, actions, str(post_idle), str(success), detail.replace(",", ";")])

func _read_user_file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

func _restore(state: Node) -> void:
	state.run_data = saved_run
	state.permanent = saved_permanent
	state._equipment_catalog = original_catalog
	_restore_user_file("user://lag_run_save.json", old_save)
	_restore_user_file("user://lag_run_save.bak", old_backup)

func _restore_user_file(path: String, content: String) -> void:
	if content.is_empty():
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	else:
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null: file.store_string(content)
