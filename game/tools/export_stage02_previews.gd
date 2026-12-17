extends SceneTree

const FLOOR := preload("res://scripts/dungeon_floor.gd")
const FLOOR_MANAGER := preload("res://scripts/core/floor_manager.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var output_dir := ProjectSettings.globalize_path("res://../REVIEW/stage_02")
	DirAccess.make_dir_recursive_absolute(output_dir)
	var run_seed := 20261217
	var population_report := {"run_seed":run_seed,"floor_counts":{},"floors":[]}
	for floor_number in [1,2]:
		var floor_seed := FLOOR_MANAGER.floor_seed_for_run(run_seed,floor_number)
		var dungeon: LAGDungeonFloor = FLOOR.new()
		dungeon.generate(floor_seed,true)
		var state: Dictionary = FLOOR_MANAGER.create_floor_state(floor_number,floor_seed,dungeon)
		population_report.floor_counts[str(floor_number)] = {"normal":FLOOR_MANAGER.floor_enemy_count(floor_number),"boss":FLOOR_MANAGER.is_boss_floor(floor_number)}
		population_report.floors.append(state)
		_save_annotated_map(dungeon,state,output_dir + "/floor_%02d_map.png" % floor_number)
		dungeon.free()
	for floor_number in range(1,31):
		population_report.floor_counts[str(floor_number)] = {"normal":FLOOR_MANAGER.floor_enemy_count(floor_number),"boss":FLOOR_MANAGER.is_boss_floor(floor_number)}
	var file := FileAccess.open(output_dir + "/enemy_persistence.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(population_report,"\t"))
	file.close()
	print("STAGE02_PREVIEWS_EXPORTED: floor maps 01 and 02, persistent population JSON")
	quit(0)

func _save_annotated_map(dungeon: LAGDungeonFloor, state: Dictionary, path: String) -> void:
	var image := dungeon.map_texture.get_image()
	for room: Dictionary in state.rooms:
		var bounds: Array = room.bounds
		var left := int(bounds[0]) * 32
		var top := int(bounds[1]) * 32
		var right := (int(bounds[0]) + int(bounds[2])) * 32 - 1
		var bottom := (int(bounds[1]) + int(bounds[3])) * 32 - 1
		for offset in range(3):
			for x in range(left,right+1):
				image.set_pixel(x,top+offset,Color(0.25,0.74,0.9,0.88))
				image.set_pixel(x,bottom-offset,Color(0.25,0.74,0.9,0.88))
			for y in range(top,bottom+1):
				image.set_pixel(left+offset,y,Color(0.25,0.74,0.9,0.88))
				image.set_pixel(right-offset,y,Color(0.25,0.74,0.9,0.88))
	_paint_marker(image,_vec(state.start_position),Color(0.28,0.98,0.68,1),13)
	_paint_marker(image,_vec(state.stairs_position),Color(1.0,0.78,0.25,1),12)
	for enemy: Dictionary in state.enemies:
		_paint_marker(image,_vec(enemy.initial_position),Color(0.96,0.31,0.32,1),7)
	image.resize(960,960,Image.INTERPOLATE_NEAREST)
	image.save_png(path)

func _paint_marker(image: Image, position: Vector2, color: Color, radius: int) -> void:
	var center := Vector2i(roundi(position.x),roundi(position.y))
	for y in range(-radius,radius+1):
		for x in range(-radius,radius+1):
			if x*x+y*y <= radius*radius:
				var point := center + Vector2i(x,y)
				if point.x >= 0 and point.y >= 0 and point.x < image.get_width() and point.y < image.get_height(): image.set_pixel(point.x,point.y,color)

func _vec(data: Array) -> Vector2:
	return Vector2(float(data[0]),float(data[1]))
