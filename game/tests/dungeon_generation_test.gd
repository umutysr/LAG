extends SceneTree

const FLOOR_SCRIPT := preload("res://scripts/dungeon_floor.gd")

func _initialize() -> void:
	var tested := 0
	for seed in range(1000):
		var floor := FLOOR_SCRIPT.new() as LAGDungeonFloor
		floor.generate(seed + 7000, false)
		assert(floor.rooms.size() == 14, "room count seed %d" % seed)
		for room_index in range(floor.rooms.size()):
			var room := floor.rooms[room_index]
			if room_index == 0:
				assert(room.size == Vector2i(16,22), "mausoleum landmark room seed %d: %s" % [seed,str(room.size)])
				continue
			var minimum := 5 if room_index < 3 else (7 if room_index < 9 else 12)
			var maximum := 7 if room_index < 3 else (11 if room_index < 9 else 16)
			assert(room.size.x >= minimum and room.size.x <= maximum and room.size.y >= minimum and room.size.y <= maximum, "room size seed %d room %d: %s" % [seed,room_index,str(room.size)])
		for corridor: Dictionary in floor.corridors:
			assert(int(corridor.get("width", 0)) in [1, 2, 3], "corridor width seed %d" % seed)
		assert(floor.route_loops >= 2, "alternate routes seed %d" % seed)
		assert(floor.trap_cells.size() >= 5 and floor.trap_cells.size() <= 15, "trap count seed %d" % seed)
		assert(floor.floors.size() >= 1000, "floor coverage seed %d" % seed)
		assert(floor.trap_cells.all(func(cell: Vector2i): return cell.distance_to(Vector2i(floor.room_centers[0] / 32.0)) > 8), "spawn trap seed %d" % seed)
		assert(_all_connected(floor), "connectivity seed %d" % seed)
		if seed % 100 == 0:
			var route := floor.get_world_path(floor.room_centers[0],floor.room_centers[-1])
			assert(not route.is_empty(), "tap route seed %d" % seed)
			for point in route: assert(floor.is_world_walkable(point), "tap route crosses wall seed %d" % seed)
		tested += 1
		floor.free()
		if seed < 10:
			var legacy_floor := FLOOR_SCRIPT.new() as LAGDungeonFloor
			legacy_floor.generate(seed + 7000, false, true)
			assert(legacy_floor.rooms.all(func(room: Rect2i): return room.size.x >= 17 and room.size.x <= 20 and room.size.y >= 17 and room.size.y <= 20), "legacy save room layout seed %d" % seed)
			assert(legacy_floor.corridors.all(func(corridor: Dictionary): return int(corridor.get("width", 3)) == 3), "legacy save corridor seed %d" % seed)
			legacy_floor.free()
	print("DUNGEON_GENERATION_PASS: %d deterministic seeds, 14 rooms, >=2 route loops, safe traps, full walkability connectivity" % tested)
	quit()

func _all_connected(floor: LAGDungeonFloor) -> bool:
	var keys: Array = floor.floors.keys()
	if keys.is_empty(): return false
	var visited: Dictionary = {keys[0]: true}
	var frontier: Array[Vector2i] = [keys[0]]
	var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_back()
		for direction: Vector2i in directions:
			var next: Vector2i = current + direction
			if floor.floors.has(next) and not visited.has(next):
				visited[next] = true
				frontier.append(next)
	return visited.size() == floor.floors.size()
