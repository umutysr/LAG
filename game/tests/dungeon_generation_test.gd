extends SceneTree

const FLOOR_SCRIPT := preload("res://scripts/dungeon_floor.gd")

func _initialize() -> void:
	var visual_floor := FLOOR_SCRIPT.new() as LAGDungeonFloor
	visual_floor.generate(4672026,true)
	if visual_floor.floor_tile_layer.tile_set.tile_size != Vector2i(32,32):
		push_error("Logical tile size is not 32x32"); quit(1); return
	var atlas_id: int = visual_floor.floor_tile_layer.tile_set.get_source_id(0)
	var floor_source := visual_floor.floor_tile_layer.tile_set.get_source(atlas_id) as TileSetAtlasSource
	if floor_source.texture.get_width() != 128 or floor_source.texture_region_size != Vector2i(32,32):
		push_error("128px floor atlas does not map through 32px logical cells"); quit(1); return
	if visual_floor.floor_tile_layer.get_used_cells().size() != visual_floor.floors.size():
		push_error("Floor atlas omitted map cells"); quit(1); return
	if visual_floor._wall_segment_key(0,1,Vector2i(4,8)) == visual_floor._wall_segment_key(0,1,Vector2i(4,9)):
		push_error("Horizontal wall key collided across rows"); quit(1); return
	if visual_floor._wall_segment_key(1,1,Vector2i(8,4)) == visual_floor._wall_segment_key(1,1,Vector2i(9,4)):
		push_error("Vertical wall key collided across columns"); quit(1); return
	visual_floor.free()
	var tested := 0
	for seed in range(1000):
		var floor := FLOOR_SCRIPT.new() as LAGDungeonFloor
		floor.generate(seed + 7000, false)
		assert(floor.rooms.size() == 14, "room count seed %d" % seed)
		for room_index in range(floor.rooms.size()):
			var room := floor.rooms[room_index]
			if room_index == 0:
				assert(room.size == Vector2i(12,12), "mausoleum safe room seed %d: %s" % [seed,str(room.size)])
				continue
			var minimum := 5 if room_index < 3 else (7 if room_index < 9 else 10)
			var maximum := 7 if room_index < 3 else (9 if room_index < 9 else 12)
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
