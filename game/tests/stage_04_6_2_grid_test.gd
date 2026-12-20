extends SceneTree

const FLOOR_SCRIPT := preload("res://scripts/dungeon_floor.gd")
const DIRECTIONS := [Vector2i(0,-1), Vector2i(1,-1), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1), Vector2i(-1,1), Vector2i(-1,0), Vector2i(-1,-1)]
const REVIEW_CSV := "/Users/umutyasar/Developer/LAG-Game/REVIEW/stage_04_6_2/TILE_CENTER_TESTS.csv"

func _initialize() -> void:
	var floor := FLOOR_SCRIPT.new() as LAGDungeonFloor
	floor.generate(4672026, false)
	floor.trap_cells.clear()
	floor._build_navigation()
	var room: Rect2i = floor.rooms[0]
	for candidate: Rect2i in floor.rooms:
		if candidate.size.x * candidate.size.y > room.size.x * room.size.y:
			room = candidate
	var start_cell := room.position + room.size / 2
	var start := floor.cell_to_world_center(start_cell)
	for direction: Vector2i in DIRECTIONS:
		var destination := floor.cell_to_world_center(start_cell + direction * 3)
		var route := floor.get_world_path(start, destination)
		assert(route.size() == 3, "8-way direction %s needs 3 tile turns, got %d" % [direction, route.size()])
		for point_index in range(route.size()):
			var previous := start if point_index == 0 else route[point_index - 1]
			var delta := floor.world_to_cell(route[point_index]) - floor.world_to_cell(previous)
			assert(maxi(absi(delta.x), absi(delta.y)) == 1, "Path contains a non-neighbor step")
	var diagonal := floor.get_world_path(start, floor.cell_to_world_center(start_cell + Vector2i(5, 5)))
	assert(diagonal.size() == 5, "5x5 open diagonal must cost 5 steps; got %d" % diagonal.size())
	for i in range(diagonal.size()):
		var previous := start if i == 0 else diagonal[i - 1]
		assert(floor.world_to_cell(diagonal[i]) - floor.world_to_cell(previous) == Vector2i.ONE, "Open diagonal route zigzags")
	assert(floor.get_world_path(start, floor.cell_to_world_center(start_cell)).is_empty(), "Same tile should produce no path/action")
	var corner_start := room.position + Vector2i(room.size.x - 2, 2)
	var corner_goal := corner_start + Vector2i.ONE
	for blocked: Vector2i in [corner_start + Vector2i.RIGHT, corner_start + Vector2i.DOWN]:
		floor.floors.erase(blocked)
		floor.navigation.set_point_solid(blocked, true)
	assert(not floor.can_step_between_cells(corner_start, corner_goal), "Direct step helper allowed a blocked diagonal corner")
	var corner_route := floor.get_world_path(floor.cell_to_world_center(corner_start), floor.cell_to_world_center(corner_goal))
	if not corner_route.is_empty():
		var first_corner_step := floor.world_to_cell(corner_route[0]) - corner_start
		assert(first_corner_step != Vector2i.ONE, "A* cut a blocked diagonal corner")
	var csv := FileAccess.open(REVIEW_CSV, FileAccess.WRITE)
	assert(csv != null, "Could not write center-test CSV")
	csv.store_line("tile_x,tile_y,sample,point_x,point_y,resolved_x,resolved_y,error_px,result")
	var tested := 0
	var samples := [Vector2(0.5,0.5), Vector2(0.5,16.0), Vector2(0.5,31.5), Vector2(16.0,0.5), Vector2(16.0,16.0), Vector2(16.0,31.5), Vector2(31.5,0.5), Vector2(31.5,16.0), Vector2(31.5,31.5)]
	var test_cells: Array[Vector2i] = []
	for candidate_room: Rect2i in floor.rooms:
		for y in range(candidate_room.position.y + 2,candidate_room.end.y - 2):
			for x in range(candidate_room.position.x + 2,candidate_room.end.x - 2):
				var cell := Vector2i(x,y)
				if floor.floors.has(cell): test_cells.append(cell)
	for cell in test_cells:
		if tested >= 100: break
		var expected := floor.cell_to_world_center(cell)
		for sample_index in range(samples.size()):
			var point: Vector2 = Vector2(cell) * float(floor.TILE) + samples[sample_index]
			var center := floor.world_to_cell_center(point)
			var error := center.distance_to(expected)
			assert(error == 0.0, "Tile-center sample drift at %s / %d" % [cell, sample_index])
			csv.store_line("%d,%d,%d,%.2f,%.2f,%.2f,%.2f,%.2f,PASS" % [cell.x,cell.y,sample_index,point.x,point.y,center.x,center.y,error])
		tested += 1
	assert(tested == 100, "Expected 100 tested walkable tiles, got %d" % tested)
	csv.close()
	print("STAGE_04_6_2_GRID_PASS: 8 directions, diagonal 5/5 turns, same-tile no-op, 900/900 exact centers")
	floor.free()
	quit(0)
