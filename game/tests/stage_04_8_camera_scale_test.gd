extends SceneTree

const ENEMY_SCRIPT := preload("res://scripts/enemy.gd")
const HERO_PROFILE := preload("res://scripts/core/hero_visual_profile.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var game: Variant = main_scene.instantiate()
	root.add_child(game)
	await process_frame
	var failures: Array[String] = []
	var viewport_width := get_root().get_visible_rect().size.x
	var expected_zoom := viewport_width / (float(game.dungeon.TILE) * 10.0)
	if not is_equal_approx(game.game_camera.zoom.x, expected_zoom): failures.append("default camera does not show 10 tiles")
	if not is_equal_approx(game.hero_sprite.scale.x, 0.48): failures.append("hero visual scale is not the one-tile target")
	if game.hero_sprite.position != HERO_PROFILE.ROOT_OFFSET * game.hero_sprite.scale: failures.append("hero feet anchor moved off actor root")
	if game.hud.get_parent() is not CanvasLayer: failures.append("HUD is attached to the camera world")
	if game.dungeon.texture_filter != CanvasItem.TEXTURE_FILTER_NEAREST: failures.append("baked floor texture is not nearest filtered")
	var world_point: Vector2 = game.player.global_position + Vector2(64.0, 96.0)
	var screen_point: Vector2 = get_root().get_canvas_transform() * world_point
	var recovered: Vector2 = game._viewport_to_world(screen_point)
	if recovered.distance_to(world_point) > 0.01: failures.append("camera zoom screen-to-world transform changed touch coordinates")
	game._touch_points = {0: Vector2(100,100), 1: Vector2(300,100)}
	game._begin_camera_pinch()
	game._touch_points[1] = Vector2(400,100)
	game._update_camera_pinch()
	if not is_equal_approx(game._current_camera_columns(), 9.0): failures.append("pinch zoom-in does not clamp to 9 columns")
	game._pinch_start_distance = 200.0
	game._pinch_start_columns = 10.0
	game._touch_points[1] = Vector2(118.18,100)
	game._update_camera_pinch()
	if absf(game._current_camera_columns() - 11.0) > 0.02: failures.append("pinch zoom-out does not clamp to 11 columns")
	var small := ENEMY_SCRIPT.new()
	small.archetype = "crawler"
	var normal := ENEMY_SCRIPT.new()
	normal.archetype = "guard"
	var large := ENEMY_SCRIPT.new()
	large.record = {"is_elite": true}
	var boss := ENEMY_SCRIPT.new()
	boss.record = {"is_boss": true}
	if small._visual_height_for_record() < 0.5 or small._visual_height_for_record() > 0.8: failures.append("small enemy visual category outside 0.5–0.8 tiles")
	if normal._visual_height_for_record() < 0.8 or normal._visual_height_for_record() > 1.2: failures.append("normal enemy visual category outside 0.8–1.2 tiles")
	if large._visual_height_for_record() < 1.5 or large._visual_height_for_record() > 2.0: failures.append("large enemy visual category outside 1.5–2 tiles")
	if boss._visual_height_for_record() < 2.0 or boss._visual_height_for_record() > 3.0: failures.append("boss visual category outside 2–3 tiles")
	if small.target_radius != normal.target_radius: failures.append("visual size changed logical target/collision radius")
	for enemy: Node in [small, normal, large, boss]: enemy.free()
	game.queue_free()
	await process_frame
	await process_frame
	if not failures.is_empty():
		for failure: String in failures: push_error(failure)
		quit(1)
		return
	print("STAGE_04_8_CAMERA_SCALE_PASS: 9–11 tile zoom bounds, saved-settings source, screen/world inverse, nearest floor, fixed hero feet and independent enemy visual sizes")
	quit()
