extends SceneTree

const FLOOR := preload("res://scripts/dungeon_floor.gd")
const MANAGER := preload("res://scripts/core/floor_manager.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state_node := root.get_node("GameState")
	var saved_run: Dictionary = state_node.run_data.duplicate(true)
	var saved_permanent: Dictionary = state_node.permanent.duplicate(true)
	var save_path := "user://lag_run_save.json"
	var backup_path := "user://lag_run_save.bak"
	var original_save := FileAccess.get_file_as_string(save_path) if FileAccess.file_exists(save_path) else ""
	var original_backup := FileAccess.get_file_as_string(backup_path) if FileAccess.file_exists(backup_path) else ""
	if not await _test_live_floor(state_node):
		_restore(state_node,saved_run,saved_permanent,save_path,backup_path,original_save,original_backup)
		return
	if not _test_seed_matrix():
		_restore(state_node,saved_run,saved_permanent,save_path,backup_path,original_save,original_backup)
		return
	_restore(state_node,saved_run,saved_permanent,save_path,backup_path,original_save,original_backup)
	print("PERSISTENT_POPULATION_PASS: fixed floor budgets; safe deterministic placement; 5 kills persist through 60s/save-load; dead IDs never respawn; floors 1-30 seeded and boss locks remain honest; 1000-seed connectivity and count checks")
	quit(0)

func _test_live_floor(state_node: Node) -> bool:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_run(77531)
	if not _check(game.floor_number == 1 and game.enemy_nodes.size() == 15,"First floor is not 15 enemies"): return false
	if not _check(int(state_node.run_data.get("seed",0)) <= 2147483647,"Run seed exceeds lossless JSON integer range"): return false
	var ids := {}
	var room_population := {}
	for enemy in game.enemy_nodes:
		var record: Dictionary = enemy.record
		var pos: Vector2 = enemy.global_position
		if not _check(not ids.has(record.enemy_id),"Duplicate enemy ID"): return false
		ids[record.enemy_id] = true
		room_population[record.home_room_id] = int(room_population.get(record.home_room_id,0)) + 1
		if not _check(game.dungeon.room_index_at(pos) != 0,"Enemy in the safe start room"): return false
		if not _check(pos.distance_to(game.dungeon.nearest_room_center(0)) >= 256.0,"Enemy spawned within eight tiles of start"): return false
		if not _check(game.dungeon.is_world_position_walkable(pos),"Enemy spawned on blocked terrain"): return false
		if not _check(pos.distance_to(game.dungeon.stairs_position) >= 64.0,"Enemy overlaps the stairs"): return false
	for count: int in room_population.values():
		if not _check(count <= 3,"First floor exceeded three enemies in one room"): return false
	for left_index in range(game.enemy_nodes.size()):
		for right_index in range(left_index + 1,game.enemy_nodes.size()):
			if not _check(game.enemy_nodes[left_index].global_position.distance_to(game.enemy_nodes[right_index].global_position) >= 56.0,"Two enemies overlap on spawn"): return false
	var killed_ids: Array[String] = []
	for index in range(5):
		var enemy: DungeonEnemy = game.enemy_nodes[index]
		killed_ids.append(str(enemy.record.enemy_id))
		enemy.take_damage(enemy.health + 1.0)
	if not _check(game.enemy_nodes.size() == 10 and _alive_count(game.floor_state) == 10,"Five deaths did not reduce the population to ten"): return false
	var paused_enemy: DungeonEnemy = game.enemy_nodes[0]
	paused_enemy.global_position = game.player.global_position + Vector2(18,0)
	paused_enemy.attack_range = 80.0
	paused_enemy.windup = 0.18
	var frozen_windup := paused_enemy.windup
	var frozen_hp: float = game.hp
	var frozen_position: Vector2 = paused_enemy.global_position
	game._open_inventory()
	if not _check(not game.paused,"Inventory UI incorrectly froze a turn-based world"): return false
	await create_timer(0.25).timeout
	if not _check(is_equal_approx(paused_enemy.windup,frozen_windup) and is_equal_approx(game.hp,frozen_hp) and paused_enemy.global_position.is_equal_approx(frozen_position),"Enemy advanced while inventory was inspected without an action"): return false
	for child in game.hud.get_children():
		if child.has_signal("closed"): child.emit_signal("closed")
	await process_frame
	paused_enemy.windup = 0.0
	paused_enemy.global_position = paused_enemy.home_position
	for enemy: DungeonEnemy in game.enemy_nodes: enemy.detection_range = 0.0
	# Advance a scaled minute through Godot's normal process and physics loops.
	# The player remains in the safe room; remaining enemies cannot see them.
	Engine.time_scale = 40.0
	await create_timer(60.0, true, false, false).timeout
	Engine.time_scale = 1.0
	if not _check(game.enemy_nodes.size() == 10 and _alive_count(game.floor_state) == 10,"Population respawned during simulated 60 seconds"): return false
	var damaged: DungeonEnemy = game.enemy_nodes[0]
	var damaged_id := str(damaged.record.enemy_id)
	damaged.take_damage(7.0)
	var health_saved := float(damaged.record.current_health)
	state_node.save_run()
	state_node.run_data = {}
	if not _check(state_node.load_saved_run(),"Saved run could not be read back from disk"): return false
	game._continue_run()
	if not _check(game.floor_number == 1 and game.enemy_nodes.size() == 10,"Continue changed floor/population"): return false
	var loaded_health := -1.0
	for enemy in game.enemy_nodes:
		if str(enemy.record.enemy_id) == damaged_id: loaded_health = enemy.health
	if not _check(is_equal_approx(loaded_health,health_saved),"Damaged enemy health was restored on Continue"): return false
	for enemy in game.enemy_nodes.duplicate(): enemy.take_damage(enemy.health + 1.0)
	if not _check(game.enemy_nodes.is_empty() and _alive_count(game.floor_state) == 0,"Clearing a floor did not leave a permanent zero population"): return false
	for enemy_id in killed_ids:
		for record: Dictionary in game.floor_state.enemies:
			if str(record.enemy_id) == enemy_id and not _check(not bool(record.is_alive),"A dead enemy returned after loading"): return false
	game._advance_floor()
	if not _check(game.floor_number == 2 and game.enemy_nodes.size() == 18,"Second floor did not create its own 18 records"): return false
	for enemy in game.enemy_nodes:
		if not _check(str(enemy.record.enemy_id).begins_with("F02_"),"Floor one enemy carried into floor two"): return false
	game.player.global_position += Vector2(40,0)
	state_node.run_data.player["position"] = [game.player.global_position.x,game.player.global_position.y]
	var expected_saved_cell: Vector2i = game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position))
	var expected_saved_center: Vector2 = game.dungeon.to_global(game.dungeon.cell_to_world_center(expected_saved_cell))
	state_node.store_floor_state(game.floor_state)
	game._continue_run()
	if not _check(game.floor_number == 2 and game.player.global_position.distance_to(expected_saved_center) < 1.0,"Continue did not restore the recorded player tile center"): return false
	var preserved_hp: float = game.hp
	var preserved_mana: float = game.mana
	game.player.global_position = game.dungeon.to_global(game.dungeon.stairs_position) - Vector2(38,0)
	game.stairs_requested = true
	game._check_stairs_arrival()
	if not _check(game.paused and game.stairs_prompt_open,"Accessible stairs did not open the confirmation prompt"): return false
	game._advance_floor()
	if not _check(game.floor_number == 3 and game.enemy_nodes.size() == 20,"Confirming stairs did not advance exactly one floor"): return false
	if not _check(is_equal_approx(game.hp,preserved_hp) and is_equal_approx(game.mana,preserved_mana),"Floor transition changed health or mana"): return false
	game.floor_number = 5
	game.floor_state = MANAGER.create_floor_state(5,int(state_node.run_data.get("seed",1))+5,game.dungeon)
	game.player.global_position = game.dungeon.to_global(game.dungeon.stairs_position)
	game.stairs_requested = true
	game._check_stairs_arrival()
	if not _check(not game.paused and not game.stairs_prompt_open,"Unimplemented boss floor was allowed to advance"): return false
	game._end_run()
	game.queue_free()
	await process_frame
	return true

func _test_seed_matrix() -> bool:
	var expected_counts := [15,18,20,23,20,25,27,30,32,28,30,33,36,39,32,35,38,41,44,36,40,43,46,49,42,45,48,52,56,50]
	for floor_number in range(1,31):
		if not _check(MANAGER.floor_enemy_count(floor_number) == expected_counts[floor_number-1],"Bad floor population budget F%02d" % floor_number): return false
		if not _check(MANAGER.is_boss_floor(floor_number) == (floor_number % 5 == 0),"Bad boss gate F%02d" % floor_number): return false
	for index in range(1,1001):
		var floor_world: LAGDungeonFloor = FLOOR.new()
		var seed_value := 900000 + index
		floor_world.generate(seed_value,false)
		var state: Dictionary = MANAGER.create_floor_state(1,seed_value,floor_world)
		if not _check(state.enemies.size() == 15,"Bad F01 population at seed %d" % seed_value): return false
		if not _check(_connected_floor_cells(floor_world,floor_world.nearest_room_center(0),floor_world.stairs_position),"Stairs inaccessible at seed %d" % seed_value): return false
		var ids := {}
		for enemy: Dictionary in state.enemies:
			var position := Vector2(float(enemy.initial_position[0]),float(enemy.initial_position[1]))
			if not _check(not ids.has(enemy.enemy_id),"Duplicate ID at seed %d" % seed_value): return false
			ids[enemy.enemy_id] = true
			if not _check(floor_world.room_index_at(position) > 0 and floor_world.is_world_position_walkable(position),"Enemy is not placed on a walkable non-start room at seed %d" % seed_value): return false
			if not _check(position.distance_to(floor_world.nearest_room_center(0)) >= 256.0,"Enemy is too close to start at seed %d" % seed_value): return false
			if not _check(not floor_world.trap_cells.has(Vector2i(floori(position.x/32.0),floori(position.y/32.0))),"Enemy spawned on a trap at seed %d" % seed_value): return false
		if not _check(state.enemies.size() == ids.size(),"Population IDs are not unique at seed %d" % seed_value): return false
		if index == 1:
			var same: LAGDungeonFloor = FLOOR.new(); same.generate(seed_value,false)
			var same_state: Dictionary = MANAGER.create_floor_state(1,seed_value,same)
			if not _check(floor_world.rooms == same.rooms and floor_world.corridors == same.corridors and state.enemies == same_state.enemies,"Seed did not reproduce map and population"): return false
			var different: LAGDungeonFloor = FLOOR.new(); different.generate(seed_value + 1,false)
			if not _check(floor_world.rooms != different.rooms,"Independent run seeds reused a map"): return false
			for floor_number in range(1,31):
				var population_floor: LAGDungeonFloor = FLOOR.new()
				population_floor.generate(seed_value + floor_number,false,false,floor_number)
				var floor_state: Dictionary = MANAGER.create_floor_state(floor_number,seed_value + floor_number,population_floor)
				if not _check(floor_state.enemies.size() == expected_counts[floor_number-1],"Floor %02d population mismatch" % floor_number): return false
				if floor_number == 5:
					if not _check(floor_state.boss.is_boss and floor_state.boss.enemy_type == "bell_warden" and floor_state.boss.current_state == "DORMANT" and not floor_state.stairs_unlocked,"Floor 05 bell warden encounter was not initialized behind the seal"): return false
				elif floor_number % 5 == 0:
					if not _check(floor_state.boss.is_boss and floor_state.boss.current_state == "CONTENT_NOT_IMPLEMENTED" and not floor_state.stairs_unlocked,"Unimplemented later boss F%02d state=%s unlocked=%s" % [floor_number,str(floor_state.boss.get("current_state")),str(floor_state.stairs_unlocked)]): return false
				population_floor.free()
			same.free()
			different.free()
		floor_world.free()
	return true

func _connected_floor_cells(floor_world: LAGDungeonFloor, start_world: Vector2, end_world: Vector2) -> bool:
	var start := Vector2i(floori(start_world.x/32.0),floori(start_world.y/32.0))
	var finish := Vector2i(floori(end_world.x/32.0),floori(end_world.y/32.0))
	var queue: Array[Vector2i] = [start]
	var visited := {start:true}
	var index := 0
	while index < queue.size():
		var cell := queue[index]; index += 1
		if cell == finish: return true
		for next in [cell + Vector2i.UP,cell + Vector2i.RIGHT,cell + Vector2i.DOWN,cell + Vector2i.LEFT]:
			if floor_world.floors.has(next) and not visited.has(next): visited[next] = true; queue.append(next)
	return false

func _alive_count(state: Dictionary) -> int:
	var count := 0
	for enemy: Dictionary in state.get("enemies",[]):
		if bool(enemy.get("is_alive",false)): count += 1
	return count

func _restore(state_node: Node, run: Dictionary, permanent_data: Dictionary, save_path: String, backup_path: String, save_contents: String, backup_contents: String) -> void:
	state_node.run_data = run
	state_node.permanent = permanent_data
	if save_contents.is_empty():
		if FileAccess.file_exists(save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	else:
		var f := FileAccess.open(save_path,FileAccess.WRITE); f.store_string(save_contents); f.close()
	if backup_contents.is_empty():
		if FileAccess.file_exists(backup_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	else:
		var b := FileAccess.open(backup_path,FileAccess.WRITE); b.store_string(backup_contents); b.close()

func _check(condition: bool, message: String) -> bool:
	if condition: return true
	push_error(message)
	quit(1)
	return false
