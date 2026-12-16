extends SceneTree

const FLOOR_SCRIPT := preload("res://scripts/dungeon_floor.gd")

func _initialize() -> void:
	var tested := 0
	for seed in range(1000):
		var floor := FLOOR_SCRIPT.new() as LAGDungeonFloor
		floor.generate(seed + 7000, false)
		assert(floor.rooms.size() == 14, "room count seed %d" % seed)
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
