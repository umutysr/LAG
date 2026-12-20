extends Node2D
class_name LAGDungeonFloor

const ATLAS := preload("res://assets/environments/dungeon/tiles/modular_atlas.png")
const TILE := 32
const BAKED_TILE := 24
const MAP_TILES := Vector2i(100, 100)
const CELL := 24
const STAGE05_THEME_FLOORS := 5
const THEME_TILE_ROOT := "res://assets/environments/dungeon/stage05"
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
var legacy_layout_generation := false
var floor_number := 1
var decorative_props: Array[Dictionary] = []

func _init():
	name = "GeneratedDungeonFloor"

func generate(seed: int = 1, bake_visuals: bool = true, legacy_layout: bool = false, target_floor: int = 1) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	legacy_layout_generation = legacy_layout
	floor_number = clampi(target_floor, 1, 30)
	seed_value = seed
	rng.seed = seed
	floors.clear()
	rooms.clear()
	room_centers.clear()
	corridors.clear()
	trap_cells.clear()
	decorative_props.clear()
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
		var w: int
		var h: int
		if legacy_layout_generation:
			w = rng.randi_range(17, 20)
			h = rng.randi_range(17, 20)
		else:
			var room_range: Vector2i
			if index < 3:
				room_range = Vector2i(5, 7)
			elif index < 9:
				room_range = Vector2i(7, 11)
			else:
				room_range = Vector2i(12, 16)
			w = rng.randi_range(room_range.x, room_range.y)
			h = rng.randi_range(room_range.x, room_range.y)
		var rect := Rect2i(Vector2i(p.x * CELL + 4, p.y * CELL + 4), Vector2i(w,h))
		rooms.append(rect)
		room_centers.append(cell_to_world_center(rect.position + rect.size / 2))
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
	if floor_number <= STAGE05_THEME_FLOORS: _place_stage05_props()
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
	var cell := world_to_cell(from_world)
	var target_cell := world_to_cell(to_world)
	var delta := target_cell - cell
	var step := Vector2i(signi(delta.x),signi(delta.y))
	var absolute := Vector2i(absi(delta.x),absi(delta.y))
	var error := absolute.x - absolute.y
	while cell != target_cell:
		var doubled := error * 2
		var move_x := doubled > -absolute.y
		var move_y := doubled < absolute.x
		var next := cell
		if move_x: next.x += step.x
		if move_y: next.y += step.y
		# A ray that crosses a grid corner must see both side cells open. This
		# matches AStarGrid2D's no-corner-cut diagonal movement rule.
		if move_x and move_y:
			if not _is_open(cell + Vector2i(step.x,0)) or not _is_open(cell + Vector2i(0,step.y)): return false
			error -= absolute.y
			error += absolute.x
		elif move_x:
			error -= absolute.y
		elif move_y:
			error += absolute.x
		cell = next
		if cell != target_cell and not _is_open(cell): return false
	return true

func _bake_map_texture() -> void:
	var bake_started := Time.get_ticks_msec()
	var atlas_image := ATLAS.get_image()
	var cell_size := 1254.0 / 8.0
	var floor_tiles := _load_theme_floor_tiles()
	var wall_tiles := _load_theme_wall_tiles()
	if wall_tiles.is_empty(): wall_tiles.append(_extract_tile(atlas_image, Vector2i(0,2), cell_size, BAKED_TILE))
	var baked := Image.create(MAP_TILES.x * BAKED_TILE, MAP_TILES.y * BAKED_TILE, false, Image.FORMAT_RGBA8)
	baked.fill(Color(0.018,0.026,0.043,1))
	var wall_cells: Dictionary = {}
	for key in floors:
		var c: Vector2i = key
		var tile_index: int = abs(c.x * 13 + c.y * 7 + seed_value) % floor_tiles.size()
		baked.blit_rect(floor_tiles[tile_index], Rect2i(0,0,BAKED_TILE,BAKED_TILE), c * BAKED_TILE)
		for neighbor: Vector2i in [c + Vector2i.UP, c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.DOWN]:
			if not _is_open(neighbor): wall_cells[neighbor] = true
	for key in wall_cells:
		var c: Vector2i = key
		var wall_index: int = abs(c.x * 7 + c.y * 11 + seed_value) % wall_tiles.size()
		baked.blit_rect(wall_tiles[wall_index], Rect2i(0,0,BAKED_TILE,BAKED_TILE), c * BAKED_TILE)
	map_texture = ImageTexture.create_from_image(baked)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_navigation()

func _build_navigation() -> void:
	navigation.region = Rect2i(Vector2i.ZERO, MAP_TILES)
	navigation.cell_size = Vector2(TILE,TILE)
	# Equal cost per turn in all eight directions: Chebyshev heuristic keeps
	# diagonal steps optimal. ONLY_IF_NO_OBSTACLES forbids corner cutting.
	navigation.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navigation.default_compute_heuristic = AStarGrid2D.HEURISTIC_CHEBYSHEV
	navigation.default_estimate_heuristic = AStarGrid2D.HEURISTIC_CHEBYSHEV
	navigation.update()
	navigation.fill_solid_region(Rect2i(Vector2i.ZERO, MAP_TILES), true)
	for key in floors:
		var cell: Vector2i = key
		navigation.set_point_solid(cell, false)
	for trap_cell: Vector2i in trap_cells:
		navigation.set_point_weight_scale(trap_cell, 6.0)

func _load_theme_floor_tiles() -> Array[Image]:
	var themes := ["01_mausoleum", "02_cistern", "03_archive", "04_hanging_cells", "05_threshold"]
	var selected_theme: String = themes[mini(floor_number - 1, themes.size() - 1)]
	var output: Array[Image] = []
	for index in range(8):
		var path := "%s/%s/floor_%02d.png" % [THEME_TILE_ROOT, selected_theme, index]
		var texture := load(path) as Texture2D
		if texture == null:
			push_warning("Stage 05 floor tile unavailable: " + path)
			continue
		var image := texture.get_image()
		image.resize(BAKED_TILE, BAKED_TILE, Image.INTERPOLATE_LANCZOS)
		output.append(image)
	if output.is_empty():
		var source := ATLAS.get_image()
		var cell_size := 1254.0 / 8.0
		for index in range(12):
			output.append(_extract_tile(source, Vector2i(index % 6, index / 6), cell_size, BAKED_TILE))
	return output

func _load_theme_wall_tiles() -> Array[Image]:
	if floor_number > STAGE05_THEME_FLOORS: return []
	var themes := ["01_mausoleum", "02_cistern", "03_archive", "04_hanging_cells", "05_threshold"]
	var theme: String = themes[floor_number-1]
	var output: Array[Image] = []
	for index in range(4):
		var texture := load("%s/%s/wall_%02d.png" % [THEME_TILE_ROOT,theme,index]) as Texture2D
		if texture == null: continue
		var image := texture.get_image()
		image.resize(BAKED_TILE,BAKED_TILE,Image.INTERPOLATE_LANCZOS)
		output.append(image)
	return output

func _place_stage05_props() -> void:
	var themes := ["01_mausoleum", "02_cistern", "03_archive", "04_hanging_cells", "05_threshold"]
	var theme: String = themes[floor_number-1]
	var placements: Array[int] = [maxi(1,rooms.size()/2)]
	for room_index in range(1,rooms.size()):
		if room_index != placements[0] and room_index % 2 == floor_number % 2: placements.append(room_index)
	for placement_index in range(placements.size()):
		var room_index := placements[placement_index]
		var room: Rect2i = rooms[room_index]
		var candidates := [Vector2i(room.position.x-1,room.position.y+room.size.y/2),Vector2i(room.end.x,room.position.y+room.size.y/2),Vector2i(room.position.x+room.size.x/2,room.position.y-1),Vector2i(room.position.x+room.size.x/2,room.end.y)]
		var anchor: Vector2i = Vector2i(-1,-1)
		for candidate: Vector2i in candidates:
			if not floors.has(candidate): anchor = candidate; break
		if anchor.x < 0: continue
		var prop_index: int = 0 if room_index == placements[0] else 1 + abs(room_index * 3 + floor_number) % 3
		var path := "%s/%s/prop_%02d.png" % [THEME_TILE_ROOT,theme,prop_index]
		var texture := load(path) as Texture2D
		if texture != null: decorative_props.append({"texture":texture,"cell":anchor,"room_index":room_index,"landmark":room_index == placements[0]})

func get_world_path(start: Vector2, destination: Vector2) -> PackedVector2Array:
	if navigation.region.size == Vector2i.ZERO: _build_navigation()
	var start_cell := world_to_cell(start)
	if not _is_open(start_cell): return PackedVector2Array()
	var resolved_destination := resolve_walkable_destination(start, destination)
	if resolved_destination.x < 0.0: return PackedVector2Array()
	var goal := world_to_cell(resolved_destination)
	if start_cell == goal: return PackedVector2Array()
	var ids := navigation.get_id_path(start_cell,goal)
	if ids.is_empty(): return PackedVector2Array()
	var path := PackedVector2Array()
	for index in range(1, ids.size()): path.append(cell_to_world_center(ids[index]))
	return path

func world_to_cell(world_position: Vector2) -> Vector2i:
	return Vector2i(floori(world_position.x / float(TILE)), floori(world_position.y / float(TILE)))

func cell_to_world_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2.ONE * 0.5) * float(TILE)

func world_to_cell_center(world_position: Vector2) -> Vector2:
	return cell_to_world_center(world_to_cell(world_position))

func can_step_between_cells(from_cell: Vector2i, to_cell: Vector2i) -> bool:
	var step := to_cell - from_cell
	if maxi(absi(step.x), absi(step.y)) != 1: return false
	if not is_world_position_walkable(cell_to_world_center(to_cell)): return false
	if step.x != 0 and step.y != 0:
		if not _is_open(from_cell + Vector2i(step.x, 0)) or not _is_open(from_cell + Vector2i(0, step.y)): return false
	return true

func resolve_walkable_destination(start: Vector2, destination: Vector2) -> Vector2:
	var start_cell := world_to_cell(start)
	if not _is_open(start_cell): return Vector2(-1.0, -1.0)
	var target_cell := world_to_cell(destination)
	if not _is_open(target_cell): return Vector2(-1.0, -1.0)
	if not is_world_position_walkable(cell_to_world_center(target_cell)): return Vector2(-1.0, -1.0)
	if start_cell != target_cell and navigation.get_id_path(start_cell, target_cell).is_empty(): return Vector2(-1.0, -1.0)
	return cell_to_world_center(target_cell)

func _extract_tile(source: Image, atlas_cell: Vector2i, cell_size: float, output_size: int = TILE) -> Image:
	var origin := Vector2i(roundi(atlas_cell.x * cell_size) + 5, roundi(atlas_cell.y * cell_size) + 5)
	var extent := Vector2i(roundi(cell_size) - 10, roundi(cell_size) - 10)
	var tile := source.get_region(Rect2i(origin, extent))
	tile.resize(output_size,output_size,Image.INTERPOLATE_NEAREST)
	return tile

func _carve_rect(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x): floors[Vector2i(x,y)] = true

func _carve_corridor(a: Vector2i, b: Vector2i) -> void:
	var corridor_width := 3 if legacy_layout_generation else rng.randi_range(1, 3)
	var corridor_data := {"from": [a.x,a.y], "to": [b.x,b.y]}
	if not legacy_layout_generation: corridor_data["width"] = corridor_width
	corridors.append(corridor_data)
	var p := a
	var horizontal_first := rng.randf() < 0.5
	var points = [Vector2i(b.x,p.y), b] if horizontal_first else [Vector2i(p.x,b.y),b]
	for point in points:
		var horizontal: bool = p.y == point.y
		while p != point:
			for offset in _corridor_offsets(corridor_width):
				floors[Vector2i(p.x, p.y + offset) if horizontal else Vector2i(p.x + offset, p.y)] = true
			p += Vector2i(signi(point.x-p.x), signi(point.y-p.y))
		for offset in _corridor_offsets(corridor_width): floors[point + (Vector2i(0,offset) if horizontal else Vector2i(offset,0))] = true

func _corridor_offsets(width: int) -> Array[int]:
	var offsets: Array[int] = []
	var first_offset := -int(width / 2)
	for index in range(width): offsets.append(first_offset + index)
	return offsets

func _is_open(cell: Vector2i) -> bool:
	return floors.has(cell)

func _process(delta: float) -> void:
	if trap_cells.is_empty(): return
	trap_visual_elapsed += delta
	if trap_visual_elapsed >= 0.10:
		trap_visual_elapsed = fmod(trap_visual_elapsed, 0.10)
		queue_redraw()

func is_world_walkable(point: Vector2) -> bool:
	return _is_open(world_to_cell(point))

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
	if map_texture != null: draw_texture_rect(map_texture, Rect2(Vector2.ZERO,map_size_pixels()),false)
	for prop: Dictionary in decorative_props:
		var texture := prop.get("texture") as Texture2D
		var cell: Vector2i = prop.get("cell",Vector2i.ZERO)
		if texture != null: draw_texture_rect(texture,Rect2(cell_to_world_center(cell)-Vector2(32,38),Vector2(64,64)),false)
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

