extends SceneTree

const PROFILE := preload("res://scripts/core/weapon_profile.gd")
const SELECTOR := preload("res://scripts/core/target_selector.gd")

var failures: Array[String] = []
var ranges: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state_node := root.get_node("GameState")
	var saved_run: Dictionary = state_node.run_data.duplicate(true)
	var saved_permanent: Dictionary = state_node.permanent.duplicate(true)
	var save_path := "user://lag_run_save.json"
	var backup_path := "user://lag_run_save.bak"
	var old_save := FileAccess.get_file_as_string(save_path) if FileAccess.file_exists(save_path) else ""
	var old_backup := FileAccess.get_file_as_string(backup_path) if FileAccess.file_exists(backup_path) else ""
	await _run_checks(state_node)
	_write_range_csv()
	_restore(state_node, saved_run, saved_permanent, save_path, backup_path, old_save, old_backup)
	if failures.is_empty():
		print("COMBAT_SYSTEM_PASS: 24 targeting, range, LOS, equipment, projectile, pause, cleanup and regression checks")
		quit(0)
	else:
		for failure in failures: push_error(failure)
		quit(1)

func _run_checks(state_node: Node) -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_run(314159)
	var unarmed: Dictionary = PROFILE.from_equipment({}, {})
	var dagger: Dictionary = PROFILE.from_equipment({"tags":["dagger"]}, {})
	var sword: Dictionary = PROFILE.from_equipment({"tags":["sword"]}, {})
	var great_sword: Dictionary = PROFILE.from_equipment({"tags":["heavy_melee"]}, {})
	var bow: Dictionary = PROFILE.from_equipment({"tags":["bow"]}, {})
	var focus: Dictionary = PROFILE.from_equipment({"tags":["staff"]}, {})
	_check(is_equal_approx(unarmed.range,32.0) and is_equal_approx(dagger.range,41.6) and is_equal_approx(sword.range,57.6) and is_equal_approx(great_sword.range,73.6) and is_equal_approx(bow.range,320.0) and is_equal_approx(focus.range,224.0),"01 Weapon profiles returned incorrect tile-based ranges")
	var target: DungeonEnemy = game.enemy_nodes[0]
	target.health = 10000.0
	target.record["maximum_health"] = 10000.0
	for enemy in game.enemy_nodes: enemy.visible = false; enemy.detection_range = 0.0
	target.visible = true
	var pair5 := _straight_pair(game.dungeon,5)
	_check(not pair5.is_empty(),"Could not find a five-tile open test lane")
	if pair5.size() >= 2:
		game.player.global_position = pair5[0]
		target.global_position = pair5[1]
		target._sync_record()
		var second: DungeonEnemy = game.enemy_nodes[1]
		second.visible = true; second.global_position = pair5[1] + Vector2(12,4); second._sync_record()
		var tap_choice := SELECTOR.select_at(pair5[1],game.player,game.enemy_nodes,game.dungeon)
		_check(tap_choice == target,"02 Tapping a live visible enemy failed to select it")
		game._handle_world_tap(pair5[1])
		_check(game.combat_controller.selected_enemy_id == str(target.record.enemy_id) and target.selected_for_player,"03 Target ID and ring were not assigned")
		var nearest_tap_choice := SELECTOR.select_at(second.global_position,game.player,game.enemy_nodes,game.dungeon)
		game._handle_world_tap(second.global_position)
		_check(nearest_tap_choice == second and not target.selected_for_player and second.selected_for_player,"04 Nearby target was not preferred and old marker remained")
		game.combat_controller.select_target(target)
		var unarmed_start: float = game.player.global_position.distance_to(target.global_position)
		await create_timer(2.2).timeout
		var unarmed_end: float = game.player.global_position.distance_to(target.global_position)
		ranges.append({"case":"unarmed_5_tile_approach","weapon":"unarmed","range_px":unarmed.range,"range_tiles":unarmed.range/32.0,"start_distance_px":unarmed_start,"end_distance_px":unarmed_end,"moved_px":unarmed_start-unarmed_end})
		_check(unarmed_end <= 55.0 and unarmed_end > 10.0,"05 Unarmed approach failed to stop within about one tile (end %.1f px)" % unarmed_end)
		_check(target.health < float(target.record.maximum_health),"06 Automatic melee attack did not damage the selected target")
		game._handle_world_tap(pair5[0])
		_check(game.combat_controller.selected_enemy_id.is_empty() and game.navigation.active,"07 Empty-floor tap did not cancel target and resume tap movement")
		game.combat_controller.select_target(target)
		target.take_damage(target.health + 1.0)
		await process_frame
		game.combat_controller.tick(0.016)
		_check(game.combat_controller.selected_enemy_id.is_empty(),"08 Killing the target did not stop automatic attacks")
		target = second
		target.health = 10000.0; target.record["maximum_health"] = 10000.0; target.record["current_health"] = 10000.0; target.dead = false; target.visible = true; target.detection_range = 0.0
	var bow_instance: String = state_node.add_item("lag_item_021")
	_check(not bow_instance.is_empty(),"08 Bow test item was not created")
	var inventory_only: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
	_check(inventory_only.kind == "unarmed" and inventory_only.projectile.is_empty(),"09 Unequipped bow incorrectly enabled ranged attacks")
	state_node.equip_item(bow_instance)
	var equipped_bow: Dictionary = game._current_weapon_profile_for_test() if game.has_method("_current_weapon_profile_for_test") else PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
	_check(equipped_bow.kind == "bow" and equipped_bow.projectile == "arrow","10 Equipped bow profile was not active")
	var pair15 := _straight_pair(game.dungeon,15)
	_check(not pair15.is_empty(),"Could not find a fifteen-tile bow test lane")
	if pair15.size() >= 2:
		game.combat_controller.clear_target()
		game.player.global_position = pair15[0]
		target.global_position = pair15[1]
		target.health = float(target.record.maximum_health)
		target.dead = false
		target.record["is_alive"] = true
		target._sync_record()
		var start: float = game.player.global_position.distance_to(target.global_position)
		game.combat_controller.select_target(target)
		await create_timer(2.5).timeout
		var finish: float = game.player.global_position.distance_to(target.global_position)
		ranges.append({"case":"bow_15_tile_approach","weapon":"bow","range_px":equipped_bow.range,"range_tiles":equipped_bow.range/32.0,"start_distance_px":start,"end_distance_px":finish,"moved_px":start-finish})
		_check(finish <= equipped_bow.range + target.target_radius and finish >= equipped_bow.range*0.82,"11 Bow approach failed to stop near maximum range (end %.1f px)" % finish)
		_check(game.player.global_position.distance_to(pair15[0]) >= 130.0 and game.player.global_position.distance_to(pair15[0]) <= 230.0,"12 Bow approached substantially more or less than approximately five tiles")
	var pair7 := _straight_pair(game.dungeon,7)
	_check(not pair7.is_empty(),"Could not find a seven-tile bow lane")
	if pair7.size() >= 2:
		game.combat_controller.clear_target(); game.player.global_position = pair7[0]; target.global_position = pair7[1]; target._sync_record()
		var still_position: Vector2 = game.player.global_position
		game.combat_controller.select_target(target)
		_check(not game.navigation.active and game.player.global_position == still_position,"13 Bow moved toward a target already within its seven-tile range")
	var staff_instance: String = state_node.add_item("lag_item_061")
	state_node.equip_item(staff_instance)
	var equipped_staff: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
	_check(equipped_staff.kind == "focus" and is_equal_approx(equipped_staff.range,224.0),"14 Staff did not use its seven-tile profile")
	var pair12 := _straight_pair(game.dungeon,12)
	_check(not pair12.is_empty(),"Could not find a twelve-tile staff lane")
	if pair12.size() >= 2:
		game.combat_controller.clear_target(); game.player.global_position = pair12[0]; target.global_position = pair12[1]; target._sync_record()
		game.combat_controller.select_target(target)
		_check(game.navigation.active,"15 Staff did not approach a target beyond seven-tile range")
		await create_timer(2.5).timeout
		var staff_end: float = game.player.global_position.distance_to(target.global_position)
		ranges.append({"case":"staff_12_tile_approach","weapon":"staff","range_px":equipped_staff.range,"range_tiles":equipped_staff.range/32.0,"start_distance_px":384.0,"end_distance_px":staff_end,"moved_px":384.0-staff_end})
		_check(staff_end <= equipped_staff.range + target.target_radius and staff_end >= equipped_staff.range*0.80,"16 Staff failed to stop near its maximum range (%.1f px)" % staff_end)
		_check(target.health < 10000.0,"Staff did not fire a real projectile after reaching spell range")
	var wall_pair := pair5
	_check(not wall_pair.is_empty(),"Could not find a wall separating walkable cells")
	if wall_pair.size() >= 2:
		game.combat_controller.clear_target(); game.player.global_position = wall_pair[0]; target.global_position = wall_pair[1]; target._sync_record()
		var cut_cell := Vector2i(floori(wall_pair[0].x/32.0)+2,floori(wall_pair[0].y/32.0))
		game.dungeon.floors.erase(cut_cell)
		var before_wall_health := target.health
		_check(not game.dungeon.has_line_of_sight(game.dungeon.to_local(wall_pair[0]),game.dungeon.to_local(wall_pair[1])),"17 Test wall did not block line of sight")
		_check(SELECTOR.select_at(wall_pair[1],game.player,game.enemy_nodes,game.dungeon) == null,"18 Enemy behind a wall was selectable")
		target.attack_range = 300.0; target.cooldown = 0.0; target.windup = 0.04
		var hp_before_windup: float = game.hp
		await create_timer(0.16).timeout
		_check(is_equal_approx(game.hp,hp_before_windup),"Enemy windup hit through a wall")
		state_node.equip_item(bow_instance)
		var arrow_profile: Dictionary = PROFILE.from_equipment(_bow_definition(game),state_node.stat_totals())
		# The actual projectile class is exercised through the production spawn path below.
		game.player.global_position = wall_pair[0]
		target.global_position = wall_pair[1]
		game.facing = wall_pair[0].direction_to(wall_pair[1])
		game._spawn_combat_projectile(target,arrow_profile)
		await create_timer(0.25).timeout
		_check(is_equal_approx(target.health,before_wall_health),"19 Projectile dealt damage through a wall")
		game.paused = true; target.windup = 0.08; var frozen_windup: float = target.windup; var frozen_hp: float = game.hp
		await create_timer(0.20).timeout
		_check(is_equal_approx(target.windup,frozen_windup) and is_equal_approx(game.hp,frozen_hp),"20 Enemy windup or player damage advanced while paused")
		game.paused = false
		game.dungeon.floors[cut_cell] = true
	var short_pair := _straight_pair(game.dungeon,3)
	if short_pair.size() >= 2:
		_clear_test_projectiles(game)
		game.combat_controller.clear_target(); game.player.global_position=short_pair[0]; target.global_position=short_pair[1]; target._sync_record(); target.visible=true
		state_node.unequip_slot("weapon"); state_node.equip_item(bow_instance)
		var before_projectile := target.health
		game.combat_controller.clear_target()
		var projectile_profile: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
		game.facing=short_pair[0].direction_to(short_pair[1]); game._spawn_combat_projectile(target,projectile_profile)
		_check(is_equal_approx(target.health,before_projectile),"Projectile applied damage at launch")
		await create_timer(0.55).timeout
		var after_one_hit := target.health
		_check(after_one_hit < before_projectile,"Projectile did not deal damage on contact")
		await create_timer(0.18).timeout
		_check(is_equal_approx(target.health,after_one_hit),"One projectile damaged its target more than once")
		state_node.unequip_slot("weapon")
	var sword_instance: String = state_node.add_item("moonlight_sword")
	state_node.equip_item(sword_instance)
	var sword_profile: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
	_check(sword_profile.base_damage > unarmed.base_damage and sword_profile.range > unarmed.range,"22 Equipped weapon statistics did not change calculated damage/range")
	state_node.unequip_slot("weapon")
	var restored_unarmed: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
	_check(restored_unarmed.kind == "unarmed" and restored_unarmed.range == 32.0 and restored_unarmed.base_damage == 8.0,"23 Unequipping did not restore unarmed profile")
	state_node.equip_item(bow_instance)
	var final_profile: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals())
	target.global_position = game.player.global_position + Vector2(80,0); target._sync_record()
	game.combat_controller.select_target(target)
	game._spawn_combat_projectile(target,final_profile)
	game._advance_floor()
	_check(game.floor_number == 2 and game.combat_controller.selected_enemy_id.is_empty() and game.projectile_nodes.is_empty(),"24 Floor transition retained an old target or projectile")
	game.combat_controller.clear_target()
	game._end_run()
	game.queue_free()
	await process_frame

func _straight_pair(dungeon: LAGDungeonFloor, tile_distance: int) -> Array[Vector2]:
	for room: Rect2i in dungeon.rooms:
		var y := room.position.y + room.size.y / 2
		for x in range(room.position.x + 1, room.end.x - tile_distance - 1):
			var clear := true
			for step in range(tile_distance + 1):
				if not dungeon.floors.has(Vector2i(x + step,y)): clear = false; break
			if clear:
				return [Vector2(Vector2i(x,y) * 32) + Vector2(16,16),Vector2(Vector2i(x+tile_distance,y)*32)+Vector2(16,16)]
	return []

func _wall_pair(dungeon: LAGDungeonFloor) -> Array[Vector2]:
	for key: Variant in dungeon.floors.keys():
		var cell: Vector2i = key
		for direction in [Vector2i.RIGHT,Vector2i.DOWN]:
			if dungeon.floors.has(cell + direction) or not dungeon.floors.has(cell + direction * 2): continue
			return [Vector2(cell*32)+Vector2(16,16),Vector2((cell+direction*2)*32)+Vector2(16,16)]
	return []

func _bow_definition(game: Node) -> Dictionary:
	return game._item_definition("lag_item_021")

func _clear_test_projectiles(game: Node) -> void:
	for projectile: LAGCombatProjectile in game.projectile_nodes.duplicate():
		projectile.queue_free()
	game.projectile_nodes.clear()

func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)

func _write_range_csv() -> void:
	var project_root := ProjectSettings.globalize_path("res://")
	var repository_root := project_root.trim_suffix("/game/")
	var file := FileAccess.open(repository_root + "/REVIEW/stage_03/RANGE_RESULTS.csv",FileAccess.WRITE)
	if file == null: failures.append("Could not write range results CSV"); return
	file.store_line("case,weapon,range_tiles,range_px,start_distance_px,end_distance_px,moved_px")
	for row: Dictionary in ranges:
		file.store_line("%s,%s,%.2f,%.1f,%.1f,%.1f,%.1f" % [row.get("case",""),row.get("weapon",""),float(row.get("range_tiles",0.0)),float(row.get("range_px",0.0)),float(row.get("start_distance_px",0.0)),float(row.get("end_distance_px",0.0)),float(row.get("moved_px",0.0))])

func _restore(state_node: Node, run: Dictionary, permanent_data: Dictionary, save_path: String, backup_path: String, save_contents: String, backup_contents: String) -> void:
	state_node.run_data = run
	state_node.permanent = permanent_data
	if save_contents.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	else:
		var file := FileAccess.open(save_path,FileAccess.WRITE); file.store_string(save_contents)
	if backup_contents.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	else:
		var file := FileAccess.open(backup_path,FileAccess.WRITE); file.store_string(backup_contents)
