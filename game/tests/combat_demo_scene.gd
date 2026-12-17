extends Node2D

const GAME_SCENE := preload("res://scenes/main.tscn")

var game: Node2D
var demo_name := "melee"
var frame_path := ""
var frame_index := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): demo_name = str(args[0]).trim_prefix("--")
	game = GAME_SCENE.instantiate()
	add_child(game)
	call_deferred("_run_demo")

func _run_demo() -> void:
	var state_node := get_tree().root.get_node("GameState")
	var saved_run: Dictionary = state_node.run_data.duplicate(true)
	var saved_permanent: Dictionary = state_node.permanent.duplicate(true)
	var save_path := "user://lag_run_save.json"
	var backup_path := "user://lag_run_save.bak"
	var old_save := FileAccess.get_file_as_string(save_path) if FileAccess.file_exists(save_path) else ""
	var old_backup := FileAccess.get_file_as_string(backup_path) if FileAccess.file_exists(backup_path) else ""
	game._start_run(882031)
	for enemy: DungeonEnemy in game.enemy_nodes:
		enemy.visible = false
		enemy.detection_range = 0.0
	var tile_distance := 5
	var weapon_id := ""
	var camera_zoom := 0.9
	if demo_name == "bow": tile_distance = 15; weapon_id = "lag_item_021"; camera_zoom = 0.72
	elif demo_name == "magic": tile_distance = 12; weapon_id = "lag_item_061"; camera_zoom = 0.78
	elif demo_name == "wall": tile_distance = 5; weapon_id = "lag_item_021"; camera_zoom = 0.8
	var pair := _straight_pair(game.dungeon,tile_distance)
	if pair.is_empty():
		push_error("Combat demo could not find an open test lane")
		_finish(state_node,saved_run,saved_permanent,save_path,backup_path,old_save,old_backup)
		return
	game.player.global_position = pair[0]
	var camera: Camera2D
	for child in game.player.get_children():
		if child is Camera2D: camera = child as Camera2D; break
	if camera == null:
		push_error("Combat demo could not find the gameplay camera")
		_finish(state_node,saved_run,saved_permanent,save_path,backup_path,old_save,old_backup)
		return
	camera.zoom = Vector2.ONE * camera_zoom
	camera.limit_left = -2000
	camera.limit_top = -2000
	camera.limit_right = 5200
	camera.limit_bottom = 5200
	camera.make_current()
	camera.reset_smoothing()
	camera.position_smoothing_enabled = false
	camera.force_update_scroll()
	var target: DungeonEnemy = game.enemy_nodes[0]
	target.global_position = pair[1]
	target.health = 10000.0
	target.record["maximum_health"] = 10000.0
	target.record["current_health"] = 10000.0
	target._sync_record()
	target.visible = demo_name != "wall"
	if not weapon_id.is_empty():
		var instance_id: String = state_node.add_item(weapon_id)
		state_node.equip_item(instance_id)
	if demo_name == "wall":
		var barrier := Vector2i(floori(pair[0].x / 32.0) + 2, floori(pair[0].y / 32.0))
		game.dungeon.floors.erase(barrier)
		var atlas := load("res://assets/environments/dungeon/tiles/modular_atlas.png") as Texture2D
		var wall_image: Image = game.dungeon._extract_tile(atlas.get_image(),Vector2i(0,2),1254.0/8.0)
		var wall_sprite := Sprite2D.new()
		wall_sprite.texture = ImageTexture.create_from_image(wall_image)
		wall_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		wall_sprite.position = Vector2(barrier * 32) + Vector2(16,16)
		wall_sprite.z_index = 3
		game.add_child(wall_sprite)
		game.facing = pair[0].direction_to(pair[1])
		game._spawn_combat_projectile(target,LAGWeaponProfile.from_equipment(game._equipped_weapon_definition(),state_node.stat_totals()))
	else:
		game.combat_controller.select_target(target)
	var root_path := ProjectSettings.globalize_path("res://").trim_suffix("/game/")
	frame_path = "/tmp/lag_stage03/%s" % demo_name
	DirAccess.make_dir_recursive_absolute(frame_path)
	await get_tree().create_timer(0.55).timeout
	if demo_name == "bow":
		var target_preview := get_viewport().get_texture().get_image()
		target_preview.save_png(root_path + "/REVIEW/stage_03/target_selection.png")
	for index in range(72):
		await get_tree().create_timer(1.0 / 12.0).timeout
		var frame := get_viewport().get_texture().get_image()
		frame.save_png(frame_path + "/frame_%04d.png" % index)
	_finish(state_node,saved_run,saved_permanent,save_path,backup_path,old_save,old_backup)

func _straight_pair(dungeon: LAGDungeonFloor, tile_distance: int) -> Array[Vector2]:
	for room: Rect2i in dungeon.rooms:
		var y := room.position.y + room.size.y / 2
		for x in range(room.position.x + 1,room.end.x - tile_distance - 1):
			var clear := true
			for step in range(tile_distance + 1):
				if not dungeon.floors.has(Vector2i(x+step,y)): clear = false; break
			if clear:
				return [Vector2(Vector2i(x,y)*32)+Vector2(16,16),Vector2(Vector2i(x+tile_distance,y)*32)+Vector2(16,16)]
	return []

func _finish(state_node: Node, run: Dictionary, permanent_data: Dictionary, save_path: String, backup_path: String, old_save: String, old_backup: String) -> void:
	state_node.run_data = run
	state_node.permanent = permanent_data
	_restore_file(save_path,old_save)
	_restore_file(backup_path,old_backup)
	get_tree().quit()

func _restore_file(path: String, contents: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if contents.is_empty(): DirAccess.remove_absolute(absolute)
	else:
		var file := FileAccess.open(absolute,FileAccess.WRITE)
		if file != null: file.store_string(contents)
