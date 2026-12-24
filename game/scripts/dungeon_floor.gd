extends Node2D
class_name LAGDungeonFloor

const ATLAS := preload("res://assets/environments/dungeon/tiles/modular_atlas.png")
const TILE := 32
const BAKED_TILE := 32
const MAP_TILES := Vector2i(100, 100)
const CELL := 24
const STAGE05_THEME_FLOORS := 5
const THEME_TILE_ROOT := "res://assets/environments/dungeon/stage05"
const MAUSOLEUM_ART_ROOT := "res://assets/environments/dungeon/stage05_1/01_mausoleum"
const VAULT_SKIN := preload("res://scripts/vault/skin.gd")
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
var floor_tile_layer: TileMapLayer
var stage05_flames: Array[Sprite2D] = []
var stage05_animation_time := 0.0
var vault_plan: RefCounted
var vault_skin: RefCounted
var vault_skin_sprite: Sprite2D
var vault_skin_origin := Vector2i(-9999, -9999)
var vault_skin_texture: ImageTexture
var vault_fog_sprite: Sprite2D
var vault_fog_texture: ImageTexture
var vault_fog_alpha: Dictionary = {}
var vault_fog_saturation: Dictionary = {}
var vault_fog_target: Dictionary = {}
var vault_rendered_seen: Dictionary = {}
var vault_fog_elapsed := 0.0
var vault_fog_frame_elapsed := 0.0
var vault_fog_animating := false
var vault_lock_open_anim: Dictionary = {}
var vault_last_door_states: Dictionary = {}
var vault_lock_icons: Dictionary = {}
var vault_lock_texture: Texture2D
var vault_pulse_elapsed := 0.0

func _init():
	name = "GeneratedDungeonFloor"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func generate(seed: int = 1, bake_visuals: bool = true, legacy_layout: bool = false, target_floor: int = 1) -> void:
	vault_plan = null
	vault_skin = null
	vault_skin_texture = null
	vault_skin_origin = Vector2i(-9999, -9999)
	if is_instance_valid(vault_skin_sprite): vault_skin_sprite.queue_free()
	vault_skin_sprite = null
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	legacy_layout_generation = legacy_layout
	floor_number = clampi(target_floor, 1, 35)
	seed_value = seed
	rng.seed = seed
	floors.clear()
	rooms.clear()
	room_centers.clear()
	corridors.clear()
	trap_cells.clear()
	decorative_props.clear()
	for flame in stage05_flames:
		if is_instance_valid(flame): flame.queue_free()
	stage05_flames.clear()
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
				room_range = Vector2i(7, 9) if floor_number == 1 else Vector2i(7, 11)
			else:
				room_range = Vector2i(10, 12) if floor_number == 1 else Vector2i(12, 16)
			w = rng.randi_range(room_range.x, room_range.y)
			h = rng.randi_range(room_range.x, room_range.y)
		var rect_origin := Vector2i(p.x * CELL + 4, p.y * CELL + 4)
		if index == 0 and floor_number == 1 and not legacy_layout_generation:
			# A compact, safe landmark room sits within the same connected 14-room floor.
			w = 12
			h = 12
			rect_origin = Vector2i(p.x * CELL + 1, p.y * CELL + 1)
		var rect := Rect2i(rect_origin, Vector2i(w,h))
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
	# Keep the world as logical tile cells and let TileMapLayer/AtlasSources
	# upload source-resolution tiles. No 100x100 baked map texture is created.
	map_texture = null
	_build_floor_tile_layer()
	_build_navigation()
	queue_redraw()

func _build_floor_tile_layer() -> void:
	if vault_plan != null:
		# The legacy floor generator runs before the saved Vault plan is restored.
		# Drop its room props and animated braziers so they cannot cover the Vault
		# painter's biome tiles with oversized, unrelated floor art.
		decorative_props.clear()
		for flame: Node2D in stage05_flames:
			if is_instance_valid(flame): flame.queue_free()
		stage05_flames.clear()
		if is_instance_valid(floor_tile_layer): floor_tile_layer.queue_free()
		floor_tile_layer = null
		if is_instance_valid(vault_skin_sprite): vault_skin_sprite.queue_free()
		vault_skin = VAULT_SKIN.new()
		vault_skin.decorate(vault_plan)
		vault_skin_sprite = Sprite2D.new()
		vault_skin_sprite.name = "VaultSkin"
		vault_skin_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		vault_skin_sprite.centered = false
		vault_skin_sprite.z_index = -2
		vault_skin_sprite.scale = Vector2.ONE * float(TILE) / float(vault_skin.T)
		add_child(vault_skin_sprite)
		vault_fog_sprite = Sprite2D.new()
		vault_fog_sprite.name = "VaultFogOfWar"
		vault_fog_sprite.centered = false
		vault_fog_sprite.z_index = -1
		vault_fog_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		vault_fog_sprite.scale = Vector2.ONE * float(TILE) / 8.0
		add_child(vault_fog_sprite)
		vault_fog_texture = null
		vault_fog_alpha.clear()
		vault_fog_saturation.clear()
		vault_fog_target.clear()
		vault_rendered_seen.clear()
		vault_fog_animating = false
		vault_last_door_states.clear()
		for door: Vector2i in vault_plan.doors: vault_last_door_states[door] = vault_plan.doors[door]
		for icon: Sprite2D in vault_lock_icons.values():
			if is_instance_valid(icon): icon.queue_free()
		vault_lock_icons.clear()
		update_vault_view(vault_plan.start, false, true)
		_build_navigation()
		return
	if is_instance_valid(floor_tile_layer):
		floor_tile_layer.queue_free()
	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(TILE,TILE)
	var floor_layer := TileMapLayer.new()
	floor_layer.name = "FloorTileLayer"
	floor_layer.z_index = -2
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_layer.tile_set = tileset
	add_child(floor_layer)
	floor_tile_layer = floor_layer
	var themes: Array[String] = ["01_mausoleum", "02_cistern", "03_archive", "04_hanging_cells", "05_threshold"]
	var selected_theme: String = themes[mini(floor_number-1,4)]
	var texture_count := 16 if floor_number == 1 else 8
	var source_ids: Array[int] = []
	var floor_pixel_atlas := floor_number == 1
	var atlas_texture := load(MAUSOLEUM_ART_ROOT + "/floor_pixel_atlas.png") as Texture2D if floor_pixel_atlas else null
	if floor_pixel_atlas and atlas_texture != null:
		var atlas_source := TileSetAtlasSource.new()
		atlas_source.texture = atlas_texture
		atlas_source.texture_region_size = Vector2i(TILE,TILE)
		for index in texture_count:
			atlas_source.create_tile(Vector2i(index % 4,index / 4))
		var atlas_source_id := tileset.add_source(atlas_source)
		for _index in texture_count: source_ids.append(atlas_source_id)
	else:
		for index in range(8):
			var path := "%s/%s/floor_%02d.png" % [THEME_TILE_ROOT,selected_theme,index]
			var texture := load(path) as Texture2D
			if texture == null: continue
			var source := TileSetAtlasSource.new()
			source.texture = texture
			source.texture_region_size = Vector2i(texture.get_width(), texture.get_height())
			source.create_tile(Vector2i.ZERO)
			source_ids.append(tileset.add_source(source))
	if source_ids.is_empty(): return
	var floor_cells: Array[Vector2i] = []
	for key in floors: floor_cells.append(key)
	floor_cells.sort_custom(func(a: Vector2i,b: Vector2i): return a.y == b.y and a.x < b.x or a.y < b.y)
	var variation_rng := RandomNumberGenerator.new()
	variation_rng.seed = seed_value
	var chosen_variants: Dictionary = {}
	for cell in floor_cells:
		var choice := 0
		if floor_number == 1:
			var available: Array[int] = []
			for variant in source_ids.size():
				if chosen_variants.get(cell + Vector2i.LEFT,-1) != variant and chosen_variants.get(cell + Vector2i.UP,-1) != variant:
					available.append(variant)
			choice = available[variation_rng.randi_range(0,available.size()-1)] if not available.is_empty() else variation_rng.randi_range(0,source_ids.size()-1)
			chosen_variants[cell] = choice
		else:
			choice = absi(cell.x * 13 + cell.y * 7 + seed_value) % source_ids.size()
		var atlas_coords := Vector2i(choice % 4,choice / 4) if floor_pixel_atlas else Vector2i.ZERO
		floor_layer.set_cell(cell,source_ids[choice],atlas_coords)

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
	if floor_number == 1:
		_place_mausoleum_reference_room()
		return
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
	var ids := _navigation_path_allowing_interactions(start_cell,goal)
	if ids.is_empty(): return PackedVector2Array()
	var path := PackedVector2Array()
	for index in range(1, ids.size()): path.append(cell_to_world_center(ids[index]))
	return path

func _navigation_path_allowing_interactions(start_cell: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	if vault_plan == null: return navigation.get_id_path(start_cell,goal)
	var closed_doors: Array[Vector2i] = []
	for door_cell: Vector2i in vault_plan.doors:
		if vault_plan.blocked(door_cell):
			navigation.set_point_solid(door_cell,false)
			closed_doors.append(door_cell)
	var result := navigation.get_id_path(start_cell,goal)
	for door_cell: Vector2i in closed_doors: navigation.set_point_solid(door_cell,true)
	return result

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
	# A door is an interaction target before it is a navigation target. Resolve
	# taps on closed doors to a reachable tile on the player's side first.
	if vault_plan != null and vault_plan.doors.has(target_cell) and vault_plan.blocked(target_cell):
		var approach := _resolve_door_approach_cell(start_cell, target_cell)
		if approach.x < 0: return Vector2(-1.0, -1.0)
		return cell_to_world_center(approach)
	if not _is_open(target_cell): return Vector2(-1.0, -1.0)
	if not is_world_position_walkable(cell_to_world_center(target_cell)): return Vector2(-1.0, -1.0)
	if start_cell != target_cell and _navigation_path_allowing_interactions(start_cell,target_cell).is_empty(): return Vector2(-1.0, -1.0)
	return cell_to_world_center(target_cell)

func _resolve_door_approach_cell(start_cell: Vector2i, door_cell: Vector2i) -> Vector2i:
	var best_cell := Vector2i(-1, -1)
	var best_length := 2147483647
	for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		var candidate := door_cell + direction
		if not _is_open(candidate): continue
		var path := _navigation_path_allowing_interactions(start_cell, candidate)
		if path.is_empty() and start_cell != candidate: continue
		if path.size() < best_length:
			best_length = path.size()
			best_cell = candidate
	return best_cell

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
	if vault_plan != null: return not vault_plan.blocked(cell)
	return floors.has(cell)

func _process(delta: float) -> void:
	stage05_animation_time += delta
	for index in stage05_flames.size():
		var flame := stage05_flames[index]
		if not is_instance_valid(flame): continue
		var phase := stage05_animation_time * (8.0 + float(index % 3)) + float(index) * 2.13
		flame.scale = Vector2(0.040 * (0.92 + 0.08 * sin(phase)),0.055 * (0.96 + 0.12 * sin(phase * 1.37)))
		flame.rotation = 0.035 * sin(phase * 0.73)
		flame.modulate = Color(1.0,0.79 + 0.15 * sin(phase * 1.9),0.59 + 0.13 * sin(phase * 1.31),0.93)
	if vault_plan == null:
		vault_fog_animating = false
	elif vault_fog_animating:
		vault_fog_frame_elapsed += delta
		vault_fog_elapsed = minf(0.28, vault_fog_elapsed + delta)
		var amount := minf(1.0, vault_fog_elapsed / 0.28)
		if vault_fog_frame_elapsed >= 0.035 or amount >= 1.0:
			vault_fog_frame_elapsed = 0.0
			var next: Dictionary = {}
			var next_saturation: Dictionary = {}
			for cell: Vector2i in vault_fog_target:
				var start := float(vault_fog_alpha.get(cell, float(vault_fog_target[cell])))
				next[cell] = lerpf(start, float(vault_fog_target[cell]), amount)
				var sat_goal := _vault_fog_saturation(cell)
				var sat_start := float(vault_fog_saturation.get(cell,sat_goal))
				next_saturation[cell] = lerpf(sat_start,sat_goal,amount)
			vault_fog_alpha = next
			vault_fog_saturation = next_saturation
			_update_vault_fog_texture()
			if amount >= 1.0: vault_fog_animating = false
	for cell: Vector2i in vault_lock_open_anim.keys():
		vault_lock_open_anim[cell] = maxf(0.0,float(vault_lock_open_anim[cell])-delta)
		if float(vault_lock_open_anim[cell]) <= 0.0:
			if vault_lock_icons.has(cell) and is_instance_valid(vault_lock_icons[cell]): vault_lock_icons[cell].queue_free()
			vault_lock_icons.erase(cell)
			vault_lock_open_anim.erase(cell)
		elif vault_lock_icons.has(cell) and is_instance_valid(vault_lock_icons[cell]):
			var icon: Sprite2D = vault_lock_icons[cell]
			var open_amount := clampf(float(vault_lock_open_anim[cell]) / 0.28,0.0,1.0)
			icon.scale = Vector2(1.2,1.2*lerpf(0.45,1.0,open_amount))
			icon.modulate.a = open_amount
	vault_pulse_elapsed += delta
	if vault_pulse_elapsed >= 0.08:
		vault_pulse_elapsed = 0.0
		if vault_plan != null and bool(get_meta("vault_key_taken",false)):
			for door: Vector2i in vault_plan.doors:
				if vault_plan.doors[door] == "locked" and vault_plan.visible.has(door):
					if vault_lock_icons.has(door):
						var phase := 0.5 + 0.5*sin(Time.get_ticks_msec()*0.004)
						vault_lock_icons[door].modulate = Color(1.0,0.82+phase*0.13,0.58+phase*0.14,1.0)
					break
	# Static floor and wall geometry is drawn once. Torch animation lives on
	# child sprites, so gameplay updates do not invalidate the entire dungeon.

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
	if vault_plan == null: _draw_connected_walls()
	else: _draw_vault_markers()
	var visible_bounds := _visible_local_bounds().grow(TILE * 2)
	for prop: Dictionary in decorative_props:
		var texture := prop.get("texture") as Texture2D
		var rect: Rect2 = prop.get("rect",Rect2(cell_to_world_center(prop.get("cell",Vector2i.ZERO))-Vector2(32,38),Vector2(64,64)))
		var region: Rect2 = prop.get("region",Rect2(Vector2.ZERO,Vector2(32,32)))
		if texture != null and visible_bounds.intersects(rect): draw_texture_rect_region(texture,rect,region,Color.WHITE)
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
	_draw_mausoleum_motes()

func _draw_vault_markers() -> void:
	var atlas := load("res://assets/environments/dungeon/vault/theme0.png") as Texture2D
	if atlas == null: return
	var visible_bounds := _visible_local_bounds().grow(TILE)
	for door_cell: Vector2i in vault_plan.doors:
		if not vault_plan.seen.has(door_cell): continue
		var state: String = vault_plan.doors[door_cell]
		if state == "hidden": continue
		var rect := Rect2(Vector2(door_cell*TILE),Vector2(TILE,TILE))
		if visible_bounds.intersects(rect):
			var remembered := not bool(vault_plan.visible.get(door_cell, false))
			draw_texture_rect_region(atlas,rect,Rect2(Vector2(10 if state == "locked" else 9,0)*TILE,Vector2(TILE,TILE)),Color(0.38,0.39,0.40,1.0) if remembered else Color.WHITE)
	var stair_rect := Rect2(Vector2(vault_plan.stairs*TILE),Vector2(TILE,TILE))
	if visible_bounds.intersects(stair_rect): draw_texture_rect_region(atlas,stair_rect,Rect2(Vector2(11,0)*TILE,Vector2(TILE,TILE)))
	if vault_plan.key != Vector2i.ZERO and bool(vault_plan.visible.get(vault_plan.key,false)) and not bool(get_meta("vault_key_taken",false)):
		var key_rect := Rect2(Vector2(vault_plan.key*TILE),Vector2(TILE,TILE))
		if visible_bounds.intersects(key_rect): draw_texture_rect_region(atlas,key_rect,Rect2(Vector2(12,0)*TILE,Vector2(TILE,TILE)))

func update_vault_view(center: Vector2i, key_taken: bool, force: bool = false) -> void:
	if vault_plan == null or vault_skin == null or not is_instance_valid(vault_skin_sprite): return
	var span := Vector2i(13,25)
	var origin := center - span / 2
	var same_origin := origin == vault_skin_origin
	for door: Vector2i in vault_plan.doors:
		if vault_last_door_states.get(door,"locked") == "locked" and vault_plan.doors[door] == "open": vault_lock_open_anim[door] = 0.28
		vault_last_door_states[door] = vault_plan.doors[door]
	if not force and origin == vault_skin_origin and vault_fog_target.size() > 0:
		var changed := false
		var newly_seen := false
		for cell: Vector2i in vault_fog_target:
			var goal := _vault_fog_value(cell)
			if not is_equal_approx(float(vault_fog_target[cell]), goal): changed = true
			if vault_plan.seen.has(cell) and not vault_rendered_seen.has(cell): newly_seen = true
			vault_fog_target[cell] = goal
		if changed:
			vault_fog_elapsed = 0.0
			vault_fog_frame_elapsed = 0.0
			vault_fog_animating = true
			if newly_seen:
				var refreshed: Image = vault_skin.render(vault_plan,origin,span,false,key_taken,FLOOR_IS_BOSS())
				if vault_skin_texture != null: vault_skin_texture.update(refreshed)
				for cell: Vector2i in vault_fog_target:
					if vault_plan.seen.has(cell): vault_rendered_seen[cell] = true
			_refresh_vault_lock_icons()
			queue_redraw()
		return
	vault_skin_origin = origin
	var image: Image = vault_skin.render(vault_plan, origin, span, false, key_taken, FLOOR_IS_BOSS())
	if vault_skin_texture == null:
		vault_skin_texture = ImageTexture.create_from_image(image)
		vault_skin_sprite.texture = vault_skin_texture
	else:
		vault_skin_texture.update(image)
	vault_skin_sprite.position = Vector2(origin * TILE)
	vault_fog_sprite.position = vault_skin_sprite.position
	vault_rendered_seen.clear()
	for y in span.y:
		for x in span.x:
			var seen_cell := origin + Vector2i(x,y)
			if vault_plan.seen.has(seen_cell): vault_rendered_seen[seen_cell] = true
	vault_fog_target.clear()
	for y in span.y:
		for x in span.x:
			var cell := origin + Vector2i(x,y)
			vault_fog_target[cell] = _vault_fog_value(cell)
	vault_fog_elapsed = 0.0
	vault_fog_frame_elapsed = 0.0
	vault_fog_animating = true
	_update_vault_fog_texture(vault_fog_alpha.is_empty())
	_refresh_vault_lock_icons()

func _vault_fog_value(cell: Vector2i) -> float:
	if vault_plan == null: return 1.0
	if not vault_plan.seen.has(cell): return 1.0
	return 0.0 if vault_plan.visible.has(cell) else 0.65

func _vault_fog_saturation(cell: Vector2i) -> float:
	if vault_plan == null: return 0.0
	return 0.55 if vault_plan.seen.has(cell) and not vault_plan.visible.has(cell) else 0.0

func _update_vault_fog_texture(immediate := false) -> void:
	if not is_instance_valid(vault_fog_sprite): return
	var span := Vector2i(13,25)
	var origin := vault_skin_origin
	if origin.x < -1000: return
	var image := Image.create(span.x * 8,span.y * 8,false,Image.FORMAT_RGBA8)
	image.fill(Color.TRANSPARENT)
	for y in span.y:
		for x in span.x:
			var cell := origin + Vector2i(x,y)
			var goal := float(vault_fog_target.get(cell,1.0))
			var start := float(vault_fog_alpha.get(cell,goal))
			var amount := 1.0 if immediate else minf(1.0,vault_fog_elapsed/0.28)
			var alpha := goal if immediate else lerpf(start,goal,amount)
			vault_fog_alpha[cell] = alpha
			var sat_goal := _vault_fog_saturation(cell)
			var sat_start := float(vault_fog_saturation.get(cell,sat_goal))
			var saturation := sat_goal if immediate else lerpf(sat_start,sat_goal,amount)
			vault_fog_saturation[cell] = saturation
			var gray := 0.12 * saturation
			image.fill_rect(Rect2i(x*8,y*8,8,8),Color(gray,gray,gray,alpha))
	if vault_fog_texture == null:
		vault_fog_texture = ImageTexture.create_from_image(image)
		vault_fog_sprite.texture = vault_fog_texture
	else: vault_fog_texture.update(image)

func _refresh_vault_lock_icons() -> void:
	if vault_plan == null: return
	if vault_lock_texture == null:
		var pattern := ["..####..",".##hh##.","##....##","##....##","##....##","########","#gggggg#","#gg#h##g","#gg#h##g","########"]
		var image := Image.create(8,10,false,Image.FORMAT_RGBA8)
		image.fill(Color.TRANSPARENT)
		for y in pattern.size():
			for x in 8:
				var px: String = pattern[y].substr(x,1)
				if px == "#": image.set_pixel(x,y,Color("171317"))
				elif px == "g": image.set_pixel(x,y,Color("b18b4c"))
				elif px == "h": image.set_pixel(x,y,Color("d9b66d"))
		vault_lock_texture = ImageTexture.create_from_image(image)
	for door: Vector2i in vault_plan.doors:
		if vault_plan.doors[door] != "locked" or not vault_plan.seen.has(door): continue
		var icon: Sprite2D = vault_lock_icons.get(door)
		if not is_instance_valid(icon):
			icon = Sprite2D.new()
			icon.name = "LockedDoorPadlock"
			icon.texture = vault_lock_texture
			icon.centered = true
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.z_index = 2
			icon.scale = Vector2.ONE*2.4
			icon.position = Vector2(door*TILE)+Vector2(TILE*0.5,TILE*0.25)
			add_child(icon)
			vault_lock_icons[door] = icon
		if vault_lock_open_anim.has(door): continue
		if vault_plan.visible.has(door):
			icon.modulate = Color(1.0,0.88,0.7,1.0) if bool(get_meta("vault_key_taken",false)) else Color.WHITE
		else: icon.modulate = Color(0.43,0.44,0.45,1.0)

func FLOOR_IS_BOSS() -> bool:
	return floor_number % 5 == 0

func _draw_connected_walls() -> void:
	if vault_plan != null: return
	if floor_number == 1:
		_draw_mausoleum_pixel_walls()
		return
	var path := "%s/%s/wall_00.png" % [THEME_TILE_ROOT,["01_mausoleum","02_cistern","03_archive","04_hanging_cells","05_threshold"][mini(floor_number-1,4)]]
	var wall := load(path) as Texture2D
	if wall == null: return
	var visible_bounds := _visible_local_bounds().grow(TILE * 2)
	var rendered_segments: Dictionary = {}
	for key in floors:
		var cell: Vector2i = key
		var cell_center := cell_to_world_center(cell)
		if not visible_bounds.has_point(cell_center): continue
		for side in 4:
			var direction: Vector2i = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][side]
			if _is_open(cell + direction): continue
			var horizontal := side == 0 or side == 2
			var axis_cell := cell.x if horizontal else cell.y
			var segment := floori(float(axis_cell) / 4.0)
			var segment_key := _wall_segment_key(side,segment,cell)
			if rendered_segments.has(segment_key): continue
			rendered_segments[segment_key] = true
			var anchor_axis := segment * 4
			var anchor_cell := Vector2i(anchor_axis,cell.y) if horizontal else Vector2i(cell.x,anchor_axis)
			var center := cell_to_world_center(anchor_cell) + (Vector2.RIGHT if horizontal else Vector2.DOWN) * (TILE*2.0) - Vector2(direction) * (TILE*0.65)
			var rotation := float(side) * PI * 0.5
			draw_set_transform(center,rotation,Vector2.ONE)
			draw_texture_rect(wall,Rect2(-TILE*2.0,-TILE*0.65,TILE*4.0,TILE*1.3),false,Color.WHITE)
	draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

func _wall_segment_key(side: int, segment: int, cell: Vector2i) -> Vector3i:
	var transverse_cell := cell.y if side == 0 or side == 2 else cell.x
	return Vector3i(side,segment,transverse_cell)

func _draw_mausoleum_pixel_walls() -> void:
	var visible_bounds := _visible_local_bounds().grow(TILE)
	for key in floors:
		var cell: Vector2i = key
		var world := Vector2(cell * TILE)
		if not visible_bounds.intersects(Rect2(world,Vector2(TILE,TILE))): continue
		for side in 4:
			var direction: Vector2i = [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT][side]
			if _is_open(cell + direction): continue
			_draw_pixel_wall_edge(world,side)

func _draw_pixel_wall_edge(world: Vector2, side: int) -> void:
	# A continuous 32px masonry module: dark vertical face, narrow cap,
	# chipped upper highlight, and a recessed joint every other block.
	var rect := Rect2()
	match side:
		0: rect = Rect2(world + Vector2(0,-13),Vector2(32,16))
		1: rect = Rect2(world + Vector2(25,0),Vector2(16,32))
		2: rect = Rect2(world + Vector2(0,27),Vector2(32,16))
		3: rect = Rect2(world + Vector2(-13,0),Vector2(16,32))
	draw_rect(rect,Color("111923"),true)
	var cap := Rect2()
	var face := Rect2()
	match side:
		0:
			cap = Rect2(rect.position,Vector2(32,5)); face = Rect2(rect.position + Vector2(0,5),Vector2(32,8))
		1:
			cap = Rect2(rect.position,Vector2(5,32)); face = Rect2(rect.position + Vector2(5,0),Vector2(8,32))
		2:
			cap = Rect2(rect.position + Vector2(0,3),Vector2(32,5)); face = Rect2(rect.position + Vector2(0,8),Vector2(32,8))
		3:
			cap = Rect2(rect.position + Vector2(3,0),Vector2(5,32)); face = Rect2(rect.position + Vector2(8,0),Vector2(8,32))
	draw_rect(face,Color("29343d"),true)
	draw_rect(cap,Color("46535b"),true)
	if side == 0 or side == 2:
		draw_rect(Rect2(rect.position + Vector2(2,cap.size.y-1),Vector2(28,1)),Color("68747a",0.6),true)
		draw_rect(Rect2(rect.position + Vector2(15,cap.size.y),Vector2(1,7)),Color("182129"),true)
	else:
		draw_rect(Rect2(rect.position + Vector2(cap.size.x-1,2),Vector2(1,28)),Color("68747a",0.6),true)
		draw_rect(Rect2(rect.position + Vector2(cap.size.x,15),Vector2(7,1)),Color("182129"),true)

func _visible_local_bounds() -> Rect2:
	var inverse := get_global_transform_with_canvas().affine_inverse()
	var screen := get_viewport_rect()
	var points := [inverse * screen.position,inverse * (screen.position+Vector2(screen.size.x,0)),inverse * (screen.position+screen.size),inverse * (screen.position+Vector2(0,screen.size.y))]
	var bounds := Rect2(points[0],Vector2.ZERO)
	for point: Vector2 in points: bounds = bounds.expand(point)
	return bounds

func _place_mausoleum_reference_room() -> void:
	if rooms.is_empty(): return
	var room := rooms[0]
	# Compact room dressing: one-tile props keep the floor and combat silhouettes clear.
	var placements: Array[Dictionary] = [
		{"file":"moss_pixel.png","cell":room.position + Vector2i(1,1)},
		{"file":"moss_pixel.png","cell":room.position + Vector2i(room.size.x-2,1)},
		{"file":"urn_pixel.png","cell":room.position + Vector2i(1,room.size.y-2)},
		{"file":"bones_pixel.png","cell":room.position + Vector2i(room.size.x-2,room.size.y-2)},
	]
	for placement: Dictionary in placements:
		var texture := load(MAUSOLEUM_ART_ROOT + "/props_pixel_atlas.png") as Texture2D
		if texture != null:
			var cell: Vector2i = placement.cell
			var prop_index := ["moss_pixel.png","urn_pixel.png","bones_pixel.png","torch_pixel.png"].find(str(placement.file))
			decorative_props.append({"texture":texture,"region":Rect2(prop_index*TILE,0,TILE,TILE),"rect":Rect2(Vector2(cell*TILE),Vector2(TILE,TILE))})
	var props_atlas := load(MAUSOLEUM_ART_ROOT + "/props_pixel_atlas.png") as Texture2D
	if props_atlas != null:
		for offset in [Vector2i(2,2),Vector2i(room.size.x-3,2)]:
			var flame := Sprite2D.new()
			var atlas_texture := AtlasTexture.new()
			atlas_texture.atlas = props_atlas
			atlas_texture.region = Rect2(3*TILE,0,TILE,TILE)
			flame.texture = atlas_texture
			flame.position = cell_to_world_center(room.position + offset)
			flame.scale = Vector2(0.78,0.82)
			flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			flame.z_index = 1
			add_child(flame)
			stage05_flames.append(flame)

func _draw_mausoleum_motes() -> void:
	if floor_number != 1 or rooms.is_empty(): return
	var room := rooms[0]
	var origin := Vector2(room.position * TILE)
	for index in range(18):
		var t := stage05_animation_time * (0.10 + float(index % 5) * 0.013) + float(index) * 19.17
		var x := fposmod(t * (17.0 + float(index % 4) * 4.0),float(room.size.x*TILE))
		var y := fposmod(t * (9.0 + float(index % 3) * 3.0) + float(index * 41),float(room.size.y*TILE))
		var alpha := 0.16 + 0.12 * sin(t * 1.8)
		draw_circle(origin + Vector2(x,y),1.0 if index % 3 else 1.5,Color(0.56,0.86,0.83,alpha))
