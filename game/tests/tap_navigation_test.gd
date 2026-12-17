extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game: Node2D = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game._start_run()
	if not _check(not bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true)), "Touch-to-mouse emulation may duplicate tap commands"): return
	if not _check(_find_script_node(game.hud, "LAGJoystick") == null, "HUD still contains a joystick"): return
	for enemy in game.enemy_nodes:
		if is_instance_valid(enemy): enemy.queue_free()
	game.enemy_nodes.clear()
	var start: Vector2 = game.player.global_position
	var left_target := start + Vector2(-140.0, 0.0)
	var right_target := start + Vector2(140.0, 0.0)
	if not _check(game.dungeon.is_world_walkable(left_target) and game.dungeon.is_world_walkable(right_target), "Test destinations must be walkable"): return
	_send_touch(game, left_target)
	if not _check(game.navigation.active, "Left-screen touch did not create a route"): return
	if not await _wait_for_arrival(game, 180): return
	if not _check(game.player.global_position.distance_to(left_target) <= 10.0, "Left destination was overshot"): return
	if not _check(game.hero_sprite.animation.begins_with("idle_") and game.hero_sprite.is_playing(), "Hero did not return to the breathing idle loop after arrival"): return
	_send_touch(game, right_target)
	if not await _wait_for_arrival(game, 180): return
	if not _check(game.player.global_position.distance_to(right_target) <= 10.0, "Right destination was overshot"): return
	var mouse_event := InputEventMouseButton.new()
	mouse_event.button_index = MOUSE_BUTTON_LEFT
	mouse_event.pressed = true
	mouse_event.position = game.get_viewport().get_canvas_transform() * left_target
	game._unhandled_input(mouse_event)
	if not _check(game.navigation.active, "Desktop left-click did not create a route"): return
	if not await _wait_for_arrival(game, 180): return
	var blocked_target := _find_nearby_wall(game.dungeon, game.player.global_position)
	if not _check(blocked_target.x >= 0.0, "Could not find a nearby wall test target"): return
	_send_touch(game, blocked_target)
	if not _check(game.navigation.active and game.navigation.destination.distance_to(blocked_target) <= 160.0, "Blocked tap did not resolve to a nearby walkable point"): return
	if not await _wait_for_arrival(game, 240): return
	_send_touch(game, left_target)
	for _frame in range(12): await physics_frame
	var retarget: Vector2 = game.player.global_position + Vector2(130.0, 0.0)
	_send_touch(game, retarget)
	if not _check(game.navigation.active and game.navigation.destination.distance_to(retarget) <= 2.0, "New tap did not replace the prior route"): return
	if not await _wait_for_arrival(game, 180): return
	var wall_target: Vector2 = game.dungeon.room_centers[13]
	var route: PackedVector2Array = game.navigation.calculate_path(wall_target)
	if not _check(not route.is_empty() and route.size() > 4, "Room route did not use connecting corridors"): return
	if not _check(_route_is_walkable(game.dungeon, game.player.global_position, route), "Path crosses a wall or cuts through a diagonal corner"): return
	var nav_button := game.hud.get_child(0).get_child(0).get_child(3) as Button
	var player_before_ui: Vector2 = game.player.global_position
	await _tap_control(nav_button)
	if not _check(game.paused and not game.navigation.active, "Inventory button was not consumed by UI or paused motion"): return
	for _frame in range(10): await physics_frame
	if not _check(game.player.global_position.distance_to(player_before_ui) < 0.1, "Player moved while inventory was open"): return
	var inventory: Control = game.hud.get_child(game.hud.get_child_count()-1) as Control
	var close_button := _find_button(inventory, "KAPAT")
	if not _check(close_button != null, "Inventory close button missing"): return
	await _tap_control(close_button)
	var skill_button: Button = game.ability_buttons[0]
	player_before_ui = game.player.global_position
	await _tap_control(skill_button)
	if not _check(game.player.global_position.distance_to(player_before_ui) < 0.1, "Ability UI tap moved the player"): return
	_send_touch(game, left_target)
	for _frame in range(6): await physics_frame
	player_before_ui = game.player.global_position
	game.paused = true
	for _frame in range(12): await physics_frame
	if not _check(game.player.global_position.distance_to(player_before_ui) < 0.1, "Player kept moving while paused"): return
	game.paused = false
	var pause_button := game.hud.get_child(0).get_child(0).get_child(4) as Button
	await _tap_control(pause_button)
	if not _check(game.paused, "Pause UI input was not consumed"): return
	game._toggle_pause()
	game._return_to_menu()
	game._continue_run()
	if not _check(game.running and not game.paused and _find_script_node(game.hud, "LAGJoystick") == null, "Continue restored a joystick or failed to resume"): return
	for screen_point in [Vector2(35, 300), Vector2(445, 500), Vector2(240, 700)]:
		var world_point: Vector2 = game.get_viewport().get_canvas_transform().affine_inverse() * screen_point
		var round_trip: Vector2 = game.get_viewport().get_canvas_transform() * world_point
		if not _check(round_trip.distance_to(screen_point) < 0.01, "Canvas coordinate conversion failed at %s" % screen_point): return
	print("TAP_NAVIGATION_PASS: joystick removed; left/right taps, route replacement, corridor path, arrival/idle, inventory/skill/pause UI consumption, pause/resume, continue and canvas-coordinate round trips")
	if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
	if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
	game.queue_free()
	await process_frame
	await process_frame
	quit(0)

func _wait_for_arrival(game: Node2D, max_frames: int) -> bool:
	for _frame in range(max_frames):
		if not game.navigation.active: return true
		await physics_frame
	return _check(false, "Tap route did not arrive within %d physics frames" % max_frames)

func _send_touch(game: Node2D, world_position: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.pressed = true
	event.position = game.get_viewport().get_canvas_transform() * world_position
	game._unhandled_input(event)

func _tap_control(button: Button) -> void:
	button.pressed.emit()
	await process_frame

func _route_is_walkable(dungeon: LAGDungeonFloor, start: Vector2, route: PackedVector2Array) -> bool:
	var previous := start
	for point in route:
		var distance := previous.distance_to(point)
		var samples := maxi(1, ceili(distance / 4.0))
		for sample in range(samples + 1):
			var position := previous.lerp(point, float(sample) / float(samples))
			if not dungeon.is_world_walkable(dungeon.to_local(position)): return false
		previous = point
	return true

func _find_nearby_wall(dungeon: LAGDungeonFloor, origin: Vector2) -> Vector2:
	var cell := Vector2i(floori(origin.x / 32.0), floori(origin.y / 32.0))
	for radius in range(6, 13):
		for offset in [Vector2i(radius, 0), Vector2i(-radius, 0), Vector2i(0, radius), Vector2i(0, -radius)]:
			var candidate: Vector2i = cell + offset
			if not dungeon.floors.has(candidate): return Vector2(candidate * 32) + Vector2(16,16)
	return Vector2(-1,-1)

func _find_button(node: Node, label: String) -> Button:
	if node is Button and (node as Button).text == label: return node as Button
	for child in node.get_children():
		var found := _find_button(child, label)
		if found != null: return found
	return null

func _find_script_node(node: Node, script_class: String) -> Node:
	if node.get_script() is Script and (node.get_script() as Script).get_global_name() == script_class: return node
	for child in node.get_children():
		var found := _find_script_node(child, script_class)
		if found != null: return found
	return null

func _check(condition: bool, message: String) -> bool:
	if condition: return true
	push_error(message)
	quit(1)
	return false
