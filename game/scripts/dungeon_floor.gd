extends Node2D
class_name LAGDungeonFloor

const ATLAS := preload("res://assets/environments/dungeon/tiles/modular_atlas.png")
const TILE := 32
const MAP_TILES := Vector2i(100, 100)
const CELL := 24
var rng := RandomNumberGenerator.new()
var floors: Dictionary = {}
var rooms: Array[Rect2i] = []
var room_centers: Array[Vector2] = []
var corridors: Array[Dictionary] = []
var trap_cells: Array[Vector2i] = []
var seed_value := 1
var map_texture: ImageTexture
var route_loops := 0
var navigation := AStarGrid2D.new()
var stairs_position := Vector2.ZERO
var trap_visual_elapsed := 0.0

func _init():
	name = "GeneratedDungeonFloor"

func generate(seed: int = 1, bake_visuals: bool = true) -> void:
	seed_value = seed
	rng.seed = seed
	floors.clear()
	rooms.clear()
	room_centers.clear()
	corridors.clear()
	trap_cells.clear()
	route_loops = 0
	stairs_position = Vector2.ZERO
	var lattice: Array[Vector2i] = []
	for y in range(4):
		for x in range(4): lattice.append(Vector2i(x,y))
	_shuffle_with_rng(lattice)
	lattice = lattice.slice(0, 14)
	lattice.sort_custom(func(a: Vector2i, b: Vector2i): return a.y * 4 + a.x < b.y * 4 + b.x)
	for index in range(lattice.size()):
		var p := lattice[index]
		# Phone-height rooms need enough physical depth to fill the local camera view.
		var w := rng.randi_range(17, 20)
		var h := rng.randi_range(17, 20)
		var rect := Rect2i(Vector2i(p.x * CELL + 4, p.y * CELL + 4), Vector2i(w,h))
		rooms.append(rect)
		room_centers.append(Vector2(rect.position + rect.size / 2) * TILE)
		_carve_rect(rect)
		if index > 0:
			var nearest := 0
			var best := INF
			for j in range(index):
				var d: float = room_centers[index].distance_squared_to(room_centers[j])
				if d < best: best = d; nearest = j
			_carve_corridor(Vector2i(room_centers[nearest] / TILE), Vector2i(room_centers[index] / TILE))
	# Add loops to create meaningful alternate routes.
	var loop_candidates: Array[Vector2i] = []
	for i in range(rooms.size()):
		for j in range(i + 1, rooms.size()):
			if abs(rooms[i].position.x - rooms[j].position.x) + abs(rooms[i].position.y - rooms[j].position.y) <= CELL * 2:
				loop_candidates.append(Vector2i(i,j))
	_shuffle_with_rng(loop_candidates)
	for loop_index in range(mini(loop_candidates.size(), rng.randi_range(2,4))):
		var pair: Vector2i = loop_candidates[loop_index]
		_carve_corridor(Vector2i(room_centers[pair.x] / TILE), Vector2i(room_centers[pair.y] / TILE))
		route_loops += 1
	var candidates: Array[Vector2i] = []
	for key in floors:
		var cell: Vector2i = key
		if _is_open(cell) and _is_open(cell + Vector2i.RIGHT) and _is_open(cell + Vector2i.LEFT) and _is_open(cell + Vector2i.UP) and _is_open(cell + Vector2i.DOWN): candidates.append(cell)
	_shuffle_with_rng(candidates)
	for cell in candidates:
		if trap_cells.size() >= 7: break
		if cell.distance_to(Vector2i(room_centers[0] / TILE)) > 8:
			trap_cells.append(cell)
	if bake_visuals: _bake_map_texture()
	_select_stairs_position()
	queue_redraw()

func _shuffle_with_rng(values: Array) -> void:
	for index in range(values.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var value: Variant = values[index]
		values[index] = values[other]
		values[other] = value

func _select_stairs_position() -> void:
	if room_centers.size() < 2: return
	var start := room_centers[0]
	var best_distance := -1.0
	for index in range(1, room_centers.size()):
		var distance := start.distance_squared_to(room_centers[index])
		if distance > best_distance:
			best_distance = distance
			stairs_position = room_centers[index]

func room_index_at(world_position: Vector2) -> int:
	var cell := Vector2i(floori(world_position.x / TILE), floori(world_position.y / TILE))
	for index in range(rooms.size()):
		if rooms[index].has_point(cell): return index
	return -1

func has_line_of_sight(from_world: Vector2, to_world: Vector2) -> bool:
	var distance := from_world.distance_to(to_world)
	var samples := maxi(1, ceili(distance / 12.0))
	for index in range(1, samples):
		if not is_world_walkable(from_world.lerp(to_world, float(index) / float(samples))): return false
	return true

func _bake_map_texture() -> void:
	var atlas_image := ATLAS.get_image()
	var cell_size := 1254.0 / 8.0
	var floor_tiles: Array[Image] = []
	for index in range(12):
		var atlas_cell := Vector2i(index % 6, index / 6)
		floor_tiles.append(_extract_tile(atlas_image, atlas_cell, cell_size))
	var wall_tile := _extract_tile(atlas_image, Vector2i(0,2), cell_size)
	var baked := Image.create(MAP_TILES.x * TILE, MAP_TILES.y * TILE, false, Image.FORMAT_RGBA8)
	baked.fill(Color(0.018,0.026,0.043,1))
	for key in floors:
		var c: Vector2i = key
		var tile_index: int = abs(c.x * 13 + c.y * 7 + seed_value) % floor_tiles.size()
		baked.blit_rect(floor_tiles[tile_index], Rect2i(0,0,TILE,TILE), c * TILE)
	for key in floors:
		var c: Vector2i = key
		var pos := c * TILE
		if not _is_open(c + Vector2i.UP): baked.blit_rect(wall_tile, Rect2i(0,0,TILE,TILE), pos + Vector2i(0,-TILE))
		if not _is_open(c + Vector2i.LEFT): baked.blit_rect(wall_tile, Rect2i(0,0,TILE,TILE), pos + Vector2i(-TILE,0))
		if not _is_open(c + Vector2i.RIGHT): baked.blit_rect(wall_tile, Rect2i(0,0,TILE,TILE), pos + Vector2i(TILE,0))
		if not _is_open(c + Vector2i.DOWN): baked.blit_rect(wall_tile, Rect2i(0,0,TILE,TILE), pos + Vector2i(0,TILE))
	map_texture = ImageTexture.create_from_image(baked)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_navigation()

func _build_navigation() -> void:
	navigation.region = Rect2i(Vector2i.ZERO, MAP_TILES)
	navigation.cell_size = Vector2(TILE,TILE)
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	navigation.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	navigation.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	navigation.update()
	for y in range(MAP_TILES.y):
		for x in range(MAP_TILES.x):
			var cell := Vector2i(x,y)
			navigation.set_point_solid(cell, not _is_open(cell))
	for trap_cell: Vector2i in trap_cells:
		navigation.set_point_weight_scale(trap_cell, 6.0)

func get_world_path(start: Vector2, destination: Vector2) -> PackedVector2Array:
	if navigation.region.size == Vector2i.ZERO: _build_navigation()
	var start_cell := Vector2i(floori(start.x / TILE), floori(start.y / TILE))
	if not _is_open(start_cell): return PackedVector2Array()
	var resolved_destination := resolve_walkable_destination(start, destination)
	if resolved_destination.x < 0.0: return PackedVector2Array()
	var goal := Vector2i(floori(resolved_destination.x / TILE), floori(resolved_destination.y / TILE))
	var ids := navigation.get_id_path(start_cell,goal)
	if ids.is_empty(): return PackedVector2Array()
	var path := PackedVector2Array()
	var start_center := Vector2(start_cell * TILE) + Vector2(TILE * 0.5, TILE * 0.5)
	if start.distance_to(start_center) > 3.0: path.append(start_center)
	for index in range(1,ids.size()): path.append(Vector2(ids[index] * TILE) + Vector2(TILE*0.5,TILE*0.5))
	if path.is_empty() or path[path.size()-1].distance_to(resolved_destination) > 3.0:
		path.append(resolved_destination)
	return path

func resolve_walkable_destination(start: Vector2, destination: Vector2) -> Vector2:
	var start_cell := Vector2i(floori(start.x / TILE), floori(start.y / TILE))
	if not _is_open(start_cell): return Vector2(-1.0, -1.0)
	var target_cell := Vector2i(floori(destination.x / TILE), floori(destination.y / TILE))
	if is_world_position_walkable(destination) and not navigation.get_id_path(start_cell, target_cell).is_empty():
		return destination
	for radius in range(1, 5):
		var candidates: Array[Vector2i] = []
		for y in range(-radius, radius + 1):
			for x in range(-radius, radius + 1):
				if maxi(absi(x), absi(y)) != radius: continue
				var candidate := target_cell + Vector2i(x, y)
				if _is_open(candidate): candidates.append(candidate)
		candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return Vector2(a * TILE).distance_squared_to(destination) < Vector2(b * TILE).distance_squared_to(destination)
		)
		for candidate in candidates:
			var candidate_center := Vector2(candidate * TILE) + Vector2(TILE * 0.5, TILE * 0.5)
			if is_world_position_walkable(candidate_center) and not navigation.get_id_path(start_cell, candidate).is_empty():
				return candidate_center
	return Vector2(-1.0, -1.0)

func _extract_tile(source: Image, atlas_cell: Vector2i, cell_size: float) -> Image:
	var origin := Vector2i(roundi(atlas_cell.x * cell_size) + 5, roundi(atlas_cell.y * cell_size) + 5)
	var extent := Vector2i(roundi(cell_size) - 10, roundi(cell_size) - 10)
	var tile := source.get_region(Rect2i(origin, extent))
	tile.resize(TILE,TILE,Image.INTERPOLATE_NEAREST)
	return tile

func _carve_rect(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x): floors[Vector2i(x,y)] = true

func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	corridors.append({"from": [a.x,a.y], "to": [b.x,b.y]})
	var p := a
	var horizontal_first := rng.randf() < 0.5
	var points = [Vector2i(b.x,p.y), b] if horizontal_first else [Vector2i(p.x,b.y),b]
	for point in points:
		var horizontal: bool = p.y == point.y
		while p != point:
			for offset in range(-1,2):
				floors[Vector2i(p.x, p.y + offset) if horizontal else Vector2i(p.x + offset, p.y)] = true
			p += Vector2i(signi(point.x-p.x), signi(point.y-p.y))
		for offset in range(-1,2): floors[point + (Vector2i(0,offset) if horizontal else Vector2i(offset,0))] = true

func _is_open(cell: Vector2i) -> bool:
	return floors.has(cell)

func _process(delta: float) -> void:
	if trap_cells.is_empty(): return
	trap_visual_elapsed += delta
	if trap_visual_elapsed >= 0.10:
		trap_visual_elapsed = fmod(trap_visual_elapsed, 0.10)
		queue_redraw()

func is_world_walkable(point: Vector2) -> bool:
	var c := Vector2i(floori(point.x / TILE), floori(point.y / TILE))
	return _is_open(c)

func is_world_position_walkable(point: Vector2) -> bool:
	const NAVIGATION_FOOTPRINT := 7.0
	for offset in [Vector2.ZERO, Vector2.LEFT * NAVIGATION_FOOTPRINT, Vector2.RIGHT * NAVIGATION_FOOTPRINT, Vector2.UP * NAVIGATION_FOOTPRINT, Vector2.DOWN * NAVIGATION_FOOTPRINT]:
		if not is_world_walkable(point + offset): return false
	return true

func nearest_room_center(index: int) -> Vector2:
	return room_centers[clampi(index, 0, room_centers.size()-1)]

func map_size_pixels() -> Vector2:
	return Vector2(MAP_TILES * TILE)

func _draw() -> void:
	if map_texture != null: draw_texture(map_texture, Vector2.ZERO)
	if stairs_position != Vector2.ZERO:
		var base := stairs_position + Vector2(0, 8)
		for index in range(3):
			var x := float(index - 1) * 10.0
			draw_line(base + Vector2(x, 8), base + Vector2(x, -8), Color(0.72,0.65,0.46,0.85), 2.0, true)
		draw_line(base + Vector2(-12, 8), base + Vector2(12, 8), Color(0.72,0.65,0.46,0.85), 2.0, true)
	for index in range(trap_cells.size()):
		var cell: Vector2i = trap_cells[index]
		var alpha := 0.34 + 0.18 * sin(Time.get_ticks_msec() * 0.002 + index)
		draw_circle(Vector2(cell * TILE) + Vector2(16,16), 8.0, Color(0.24,0.79,0.89,alpha))
		draw_circle(Vector2(cell * TILE) + Vector2(16,16), 3.0, Color(0.74,0.95,0.96,alpha))

