extends RefCounted
class_name LAGFloorManager

const TOTAL_FLOORS := 35
const BOSS_TYPES := ["bell_warden", "root_eater", "last_preacher", "grave_king", "ash_merchant", "first_watchman"]
const ENEMY_COUNTS := [15,18,20,23,20,25,27,30,32,28,30,33,36,39,32,35,38,41,44,36,40,43,46,49,42,45,48,52,56,50,52,54,56,58,60]

static func floor_seed_for_run(run_seed: int, floor_number: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("LAG_FLOOR:%d:%d" % [run_seed, floor_number])
	return int(rng.randi())

static func floor_enemy_count(floor_number: int) -> int:
	return int(ENEMY_COUNTS[clampi(floor_number - 1, 0, TOTAL_FLOORS - 1)])

static func is_boss_floor(floor_number: int) -> bool:
	return floor_number % 5 == 0

static func create_floor_state(floor_number: int, floor_seed: int, dungeon: LAGDungeonFloor) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("POPULATION:%d" % floor_seed)
	var room_start := dungeon.nearest_room_center(0)
	# Room centers are authored on tile boundaries. Actor movement and AStar
	# waypoints use tile centers, so spawn the player on the center of the same
	# walkable cell to avoid a misleading half-tile diagonal before a tap route.
	var start_cell := dungeon.world_to_cell(room_start)
	var start := dungeon.cell_to_world_center(start_cell)
	var stairs := dungeon.stairs_position
	var exit_room_index: int = dungeon.vault_plan.exit_index if dungeon.vault_plan != null else -1
	var eligible_rooms: Array[int] = []
	for room_index in range(1, dungeon.rooms.size()):
		if room_index == exit_room_index: continue
		if dungeon.room_centers[room_index].distance_to(start) >= 8.0 * 32.0:
			eligible_rooms.append(room_index)
	_shuffle(eligible_rooms, rng)
	var population: Array[Dictionary] = []
	var occupancy: Dictionary = {}
	var types := ["rat", "guard", "wraith", "crawler", "cultist"]
	var total := floor_enemy_count(floor_number)
	for index in range(total):
		var room_cap := 3 if floor_number == 1 else (6 if floor_number > 5 else 5)
		var available_rooms: Array[int] = []
		for candidate_room in eligible_rooms:
			if int(occupancy.get(candidate_room, 0)) < room_cap:
				available_rooms.append(candidate_room)
		available_rooms.sort_custom(func(a: int, b: int):
			var count_a := int(occupancy.get(a, 0))
			var count_b := int(occupancy.get(b, 0))
			if count_a != count_b: return count_a < count_b
			return dungeon.rooms[a].get_area() > dungeon.rooms[b].get_area()
		)
		var room_index := -1
		var position := Vector2.INF
		for candidate_room in available_rooms:
			var candidate_position := _position_in_room(dungeon.rooms[candidate_room], dungeon, stairs, population, rng)
			if candidate_position != Vector2.INF:
				room_index = candidate_room
				position = candidate_position
				break
		if room_index < 0: break
		occupancy[room_index] = int(occupancy.get(room_index, 0)) + 1
		var enemy_type := str(types[rng.randi_range(0, types.size() - 1)])
		var enemy_id := "F%02d_E%03d" % [floor_number, index + 1]
		population.append({
			"enemy_id": enemy_id, "floor_number": floor_number, "enemy_type": enemy_type,
			"initial_position": _vector_data(position), "current_position": _vector_data(position),
			"current_health": _base_health(enemy_type), "maximum_health": _base_health(enemy_type),
			"is_alive": true, "is_elite": false, "is_boss": false,
			"home_room_id": "F%02d_R%02d" % [floor_number, room_index + 1],
			"patrol_route": [], "current_state": "IDLE", "loot_generated": false,
			"reward_claimed": false
		})
	var boss_record: Dictionary = {}
	if is_boss_floor(floor_number):
		var boss_position := dungeon.cell_to_world_center(dungeon.world_to_cell(stairs) + Vector2i.UP * 2)
		if not dungeon.is_world_position_walkable(boss_position): boss_position = stairs - Vector2(0.0, float(dungeon.TILE) * 2.0)
		var boss_index := posmod(int(floor_number / 5) - 1, BOSS_TYPES.size())
		var boss_health := 540.0 + float(floor_number - 5) * 34.0
		boss_record = {
			"enemy_id": "F%02d_BOSS" % floor_number, "floor_number": floor_number,
			"enemy_type": BOSS_TYPES[boss_index], "boss_variant": boss_index,
			"initial_position": _vector_data(boss_position), "current_position": _vector_data(boss_position),
			"current_health": boss_health, "maximum_health": boss_health,
			"is_alive": true,
			"is_elite": false, "is_boss": true, "home_room_id": "F%02d_R%02d" % [floor_number, dungeon.room_index_at(stairs) + 1],
			"patrol_route": [], "current_state": "DORMANT",
			"loot_generated": false, "reward_claimed": false
		}
	var uncollected_loot := _stage05_consumables(dungeon, floor_number, floor_seed)
	return {
		"floor_number": floor_number, "floor_seed": floor_seed,
		"rooms": _room_data(dungeon, floor_number), "corridors": dungeon.corridors.duplicate(true),
		"start_position": _vector_data(start), "stairs_position": _vector_data(stairs),
		"enemies": population, "boss": boss_record,
		"collected_items": [], "uncollected_loot": uncollected_loot,
		"discovered_cells": [], "trap_states": _trap_states(dungeon),
		"boss_defeated": false, "stairs_unlocked": not is_boss_floor(floor_number)
	}

static func _stage05_consumables(dungeon: LAGDungeonFloor, floor_number: int, floor_seed: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if floor_number < 1 or dungeon.rooms.size() < 3: return result
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("STAGE05_POTION:%d:%d" % [floor_seed, floor_number])
	var eligible_rooms: Array[int] = []
	for index in range(1,dungeon.rooms.size()):
		if dungeon.vault_plan != null and index == dungeon.vault_plan.exit_index: continue
		eligible_rooms.append(index)
	if eligible_rooms.is_empty(): return result
	var room_index: int = eligible_rooms[rng.randi_range(0,eligible_rooms.size()-1)]
	var room: Rect2i = dungeon.rooms[room_index]
	var cells := [room.position + Vector2i(2, 2), room.position + Vector2i(room.size.x - 3, 2), room.position + Vector2i(2, room.size.y - 3), room.position + room.size - Vector2i(3, 3)]
	for cell: Vector2i in cells:
		if not dungeon.is_world_position_walkable(dungeon.cell_to_world_center(cell)) or dungeon.trap_cells.has(cell): continue
		if dungeon.cell_to_world_center(cell).distance_to(dungeon.stairs_position) < 4.0 * dungeon.TILE: continue
		result.append({"loot_id":"F%02d_POTION_%02d" % [floor_number,cell.x+cell.y],"definition_id":"healing_potion","item_type":"consumable","position":_vector_data(dungeon.cell_to_world_center(cell)),"collected":false})
		break
	return result

static func _position_in_room(room: Rect2i, dungeon: LAGDungeonFloor, stairs: Vector2, placed: Array[Dictionary], rng: RandomNumberGenerator) -> Vector2:
	for attempt in range(40):
		var cell := Vector2i(rng.randi_range(room.position.x + 2, room.end.x - 3), rng.randi_range(room.position.y + 2, room.end.y - 3))
		var position := dungeon.cell_to_world_center(cell)
		if position.distance_to(dungeon.nearest_room_center(0)) < 8.0 * 32.0: continue
		if position.distance_to(stairs) < 64.0: continue
		if dungeon.trap_cells.has(cell): continue
		if not dungeon.is_world_position_walkable(position): continue
		var too_close := false
		for record in placed:
			if position.distance_to(_vector_from(record.get("initial_position", []))) < 56.0:
				too_close = true
				break
		if not too_close: return position
	return Vector2.INF

static func _base_health(enemy_type: String) -> float:
	return {"rat":40.0, "guard":68.0, "wraith":48.0, "crawler":36.0, "cultist":38.0}.get(enemy_type, 42.0)

static func _room_data(dungeon: LAGDungeonFloor, floor_number: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(dungeon.rooms.size()):
		var rect: Rect2i = dungeon.rooms[index]
		result.append({"room_id":"F%02d_R%02d" % [floor_number,index + 1], "bounds":[rect.position.x,rect.position.y,rect.size.x,rect.size.y], "center":_vector_data(dungeon.room_centers[index])})
	return result

static func _trap_states(dungeon: LAGDungeonFloor) -> Dictionary:
	var result := {}
	for cell in dungeon.trap_cells: result["%d,%d" % [cell.x,cell.y]] = "untriggered"
	return result

static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for index in range(values.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var value: Variant = values[index]
		values[index] = values[other]
		values[other] = value

static func _vector_data(value: Vector2) -> Array[float]:
	return [value.x, value.y]

static func _vector_from(value: Variant) -> Vector2:
	if value is Array and value.size() >= 2: return Vector2(float(value[0]), float(value[1]))
	if value is Vector2: return value
	return Vector2.ZERO
