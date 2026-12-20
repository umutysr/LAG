extends SceneTree

const STATE_GUARD := preload("res://tests/state_guard.gd")

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var guard: LAGTestStateGuard = STATE_GUARD.new()
    guard.capture(root.get_node("GameState"))
    var game: Node2D = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game._start_run(55331)
    if not _check(not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true), "Touch emulation can duplicate clicks"): return
    if not _check(_find_script_node(game.hud, "LAGJoystick") == null, "Joystick exists"): return
    for enemy in game.enemy_nodes: enemy.queue_free()
    game.enemy_nodes.clear()
    var start: Vector2 = game.player.global_position
    var target := start + Vector2(96.0, 0.0)
    if not _check(game.dungeon.is_world_position_walkable(target), "Tap destination must be walkable"): return
    var before_actions: int = game.turn_manager.action_number
    var expected_route: PackedVector2Array = game.navigation.calculate_path(target)
    _send_touch(game, target)
    if not _check(game.navigation.active, "Tap did not create a route"): return
    if not await _wait_for_arrival(game, 240): return
    if not _check(game.player.global_position.distance_to(target) < 24.0, "Tap movement failed to arrive at its grid destination"): return
    var steps: int = game.turn_manager.action_number - before_actions
    if not _check(steps == expected_route.size(), "Movement did not resolve as separate tile actions: %d actions for %d waypoints" % [steps, expected_route.size()]): return
    var far_route: PackedVector2Array = game.navigation.calculate_path(game.dungeon.to_global(game.dungeon.room_centers[13]))
    if not _check(far_route.size() > 10, "Could not find a route longer than ten tiles"): return
    var ten_step_target: Vector2 = far_route[9]
    before_actions = game.turn_manager.action_number
    _send_touch(game, ten_step_target)
    if not await _wait_for_arrival(game, 1200): return
    if not _check(game.turn_manager.action_number - before_actions == 10, "Ten waypoints did not cost ten movement actions"): return
    if not _check(game.hero_sprite.animation.begins_with("idle_") and game.hero_sprite.is_playing(), "Hero did not idle after arrival"): return
    var action_before_ui: int = game.turn_manager.action_number
    var inventory_button := _find_node(game.hud, "Action_inventory") as Button
    await _tap_control(inventory_button)
    if not _check(not game.paused and game.turn_manager.action_number == action_before_ui, "Opening inventory consumed time or paused the view"): return
    for _frame in range(6): await process_frame
    var inventory: Control = game.hud.get_child(game.hud.get_child_count()-1) as Control
    var close_button := _find_button(inventory, "KAPAT")
    if not _check(close_button != null, "Inventory close button missing"): return
    await _tap_control(close_button)
    var screen_point := Vector2(75, 375)
    var world_point: Vector2 = game.get_viewport().get_canvas_transform().affine_inverse() * screen_point
    if not _check((game.get_viewport().get_canvas_transform() * world_point).distance_to(screen_point) < 0.01, "Canvas-to-world tap conversion changed"): return
    var pause_button := _find_button(game.hud, "Ⅱ")
    await _tap_control(pause_button)
    if not _check(game.paused, "Pause menu did not open at a player decision"): return
    game._toggle_pause()
    if not _check(not game.paused, "Pause menu failed to resume"): return
    game._return_to_menu()
    print("TAP_NAVIGATION_PASS: no joystick, tap route, one action per tile, idle arrival, free inventory and pause regression")
    guard.restore()
    if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
    if is_instance_valid(game.combat_sfx_player): game.combat_sfx_player.stop(); game.combat_sfx_player.stream = null
    if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
    game.queue_free()
    for _frame in range(4): await process_frame
    quit(0)

func _wait_for_arrival(game: Node2D, max_frames: int) -> bool:
    for _frame in range(max_frames):
        if not game.navigation.active and game.turn_manager.is_waiting(): return true
        await process_frame
    return _check(false, "Tap route did not finish within %d frames" % max_frames)

func _send_touch(game: Node2D, world_position: Vector2) -> void:
    var event := InputEventScreenTouch.new()
    event.index = 0
    # World taps resolve on release so a second finger can turn the gesture
    # into a pinch without first issuing a movement command.
    event.pressed = false
    event.position = game.get_viewport().get_canvas_transform() * world_position
    game._unhandled_input(event)

func _tap_control(button: Button) -> void:
    button.pressed.emit()
    await process_frame

func _find_button(node: Node, label: String) -> Button:
    if node is Button and (node as Button).text == label: return node as Button
    for child in node.get_children():
        var found := _find_button(child, label)
        if found != null: return found
    return null

func _find_node(node: Node, node_name: String) -> Node:
    if node.name == node_name: return node
    for child in node.get_children():
        var found := _find_node(child, node_name)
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
