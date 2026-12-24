extends SceneTree

const STATE_GUARD := preload("res://tests/state_guard.gd")
const PLAN := preload("res://scripts/vault/layout.gd")
const BRIDGE := preload("res://scripts/vault/bridge.gd")
const ENEMY := preload("res://scripts/enemy.gd")

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var guard: LAGTestStateGuard = STATE_GUARD.new()
    guard.capture(root.get_node("GameState"))
    var game: Node2D = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game._start_run(55331)
    await process_frame
    game.floor_state["vault_key_taken"] = true
    game.dungeon.set_meta("vault_key_taken", true)
    if not _check(not ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true), "Touch emulation can duplicate clicks"): return
    if not _check(_find_script_node(game.hud, "LAGJoystick") == null, "Joystick exists"): return
    for enemy in game.enemy_nodes: enemy.queue_free()
    game.enemy_nodes.clear()
    var start: Vector2 = game.player.global_position
    var target := Vector2.ZERO
    var expected_route := PackedVector2Array()
    var start_cell: Vector2i = game.dungeon.world_to_cell(game.dungeon.to_local(start))
    for radius in range(2,8):
        for y in range(-radius,radius+1):
            for x in range(-radius,radius+1):
                var candidate: Vector2 = game.dungeon.to_global(game.dungeon.cell_to_world_center(start_cell + Vector2i(x,y)))
                if not game.dungeon.is_world_position_walkable(game.dungeon.to_local(candidate)): continue
                var route: PackedVector2Array = game.navigation.calculate_path(candidate)
                if route.size() >= 2 and route.size() <= 4:
                    target = candidate
                    expected_route = route
                    break
            if target != Vector2.ZERO: break
        if target != Vector2.ZERO: break
    if not _check(target != Vector2.ZERO, "Could not find a short walkable tap destination"): return
    var expected_action_count := expected_route.size()
    if game.dungeon.vault_plan != null:
        for waypoint: Vector2 in expected_route:
            var door_cell: Vector2i = game.dungeon.world_to_cell(game.dungeon.to_local(waypoint))
            if game.dungeon.vault_plan.doors.has(door_cell): expected_action_count += 1
    var before_actions: int = game.turn_manager.action_number
    _send_touch(game, target)
    if not _check(game.navigation.active, "Tap did not create a route"): return
    if not await _wait_for_arrival(game, 240): return
    if not _check(game.player.global_position.distance_to(target) < 24.0, "Tap movement failed to arrive at its grid destination"): return
    var steps: int = game.turn_manager.action_number - before_actions
    if not _check(steps == expected_action_count, "Movement did not resolve as tile and door actions: %d actions for %d expected" % [steps, expected_action_count]): return
    var far_route := PackedVector2Array()
    for room_center: Vector2 in game.dungeon.room_centers:
        var candidate_route: PackedVector2Array = game.navigation.calculate_path(game.dungeon.to_global(room_center))
        if candidate_route.size() > far_route.size(): far_route = candidate_route
    if not _check(far_route.size() > 10, "Could not find a route longer than ten tiles"): return
    var ten_step_target: Vector2 = far_route[9]
    var ten_step_action_count := 10
    for waypoint_index in range(10):
        var route_cell: Vector2i = game.dungeon.world_to_cell(game.dungeon.to_local(far_route[waypoint_index]))
        if game.dungeon.vault_plan.doors.has(route_cell): ten_step_action_count += 1
    before_actions = game.turn_manager.action_number
    _send_touch(game, ten_step_target)
    if not await _wait_for_arrival(game, 1200): return
    if not _check(game.turn_manager.action_number - before_actions == ten_step_action_count, "Ten waypoints and any doors did not cost the expected actions"): return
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
    if not await _test_vault_door_touches(game): return
    game._return_to_menu()
    print("TAP_NAVIGATION_PASS: tap routes; door touch at 1/3/5/10 tiles; diagonal approach; locked key/no-key; cancel on retarget; nearby enemy; secret discovery; wall rejection")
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

func _test_vault_door_touches(game: Node2D) -> bool:
    var plan: Variant = game.dungeon.vault_plan
    if game.dungeon.vault_plan == null:
        plan = PLAN.new().build(55331, 2)
        game.dungeon.vault_plan = plan
        BRIDGE.apply(game.dungeon, plan)
    var door := Vector2i(-1, -1)
    var approach := Vector2i(-1, -1)
    var opposite := Vector2i(-1, -1)
    for candidate: Vector2i in plan.doors:
        for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT]:
            if plan.floors.has(candidate - direction) and plan.floors.has(candidate + direction) and not plan.doors.has(candidate - direction) and not plan.doors.has(candidate + direction):
                door = candidate
                approach = candidate - direction
                opposite = candidate + direction
                break
        if door.x >= 0: break
    if not _check(door.x >= 0, "Could not find a door with walkable tiles on both sides"): return false
    for enemy in game.enemy_nodes: enemy.queue_free()
    game.enemy_nodes.clear()
    game.floor_state["vault_key_taken"] = false
    var before: int = game.turn_manager.action_number
    for distance: int in [1, 3, 5, 10]:
        var remote_case: Dictionary = _find_door_start(game, distance, false)
        if not _check(not remote_case.is_empty(), "No safe %d-tile remote door route exists" % distance): return false
        door = remote_case.door
        approach = remote_case.approach
        opposite = remote_case.opposite
        plan.doors[door] = "closed"
        BRIDGE.sync(game.dungeon, plan)
        _place_player_at_cell(game, remote_case.start)
        before = game.turn_manager.action_number
        _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
        if not _check(game.navigation.active, "Remote door touch at %d tiles did not start walking" % distance): return false
        if not _check(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == remote_case.start, "Remote door touch at %d tiles teleported the player" % distance): return false
        for _frame in range(1200):
            if plan.doors[door] == "open" and game.turn_manager.is_waiting(): break
            await process_frame
        if not _check(plan.doors[door] == "open", "Remote door touch at %d tiles did not open" % distance): return false
        if not _check(game.turn_manager.action_number - before == distance + 1, "Remote door touch at %d tiles used an unexpected turn count" % distance): return false
        if not _check(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == approach, "Remote door touch at %d tiles missed the approach cell" % distance): return false

    var diagonal_case: Dictionary = _find_door_start(game, 5, true)
    if not _check(not diagonal_case.is_empty(), "No diagonal five-tile door approach exists"): return false
    door = diagonal_case.door
    approach = diagonal_case.approach
    opposite = diagonal_case.opposite
    plan.doors[door] = "closed"
    BRIDGE.sync(game.dungeon, plan)
    _place_player_at_cell(game, diagonal_case.start)
    before = game.turn_manager.action_number
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    if not _check(game.navigation.active, "Diagonal door touch did not start walking"): return false
    for _frame in range(900):
        if plan.doors[door] == "open" and game.turn_manager.is_waiting(): break
        await process_frame
    if not _check(plan.doors[door] == "open" and game.turn_manager.action_number - before == 6, "Diagonal door approach should cost five move turns and one open turn"): return false

    var cancel_case: Dictionary = _find_door_start(game, 10, false)
    if not _check(not cancel_case.is_empty(), "No ten-tile route exists for cancellation test"): return false
    door = cancel_case.door
    plan.doors[door] = "closed"
    BRIDGE.sync(game.dungeon, plan)
    var alternate := Vector2i(-1, -1)
    for candidate: Vector2i in plan.floors:
        if candidate == cancel_case.start or plan.doors.has(candidate): continue
        var alternate_path: Array[Vector2i] = game.dungeon._navigation_path_allowing_interactions(cancel_case.start, candidate)
        if alternate_path.size() > 1 and alternate_path.size() <= 4:
            alternate = candidate
            break
    if not _check(alternate.x >= 0, "No nearby alternate movement target exists"): return false
    _place_player_at_cell(game, cancel_case.start)
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    if not _check(game.navigation.active, "Cancellation test did not start walking"): return false
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(alternate)))
    for _frame in range(1200):
        if game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == alternate and not game.navigation.active and game.turn_manager.is_waiting(): break
        await process_frame
    if not _check(plan.doors[door] == "closed" and game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == alternate, "Selecting another target did not cancel the door intent"): return false

    var enemy_case: Dictionary = _find_door_start(game, 5, false)
    if not _check(not enemy_case.is_empty(), "No five-tile route exists for nearby-enemy test"): return false
    door = enemy_case.door
    approach = enemy_case.approach
    opposite = enemy_case.opposite
    plan.doors[door] = "closed"
    BRIDGE.sync(game.dungeon, plan)
    _place_player_at_cell(game, enemy_case.start)
    var enemy_position: Vector2 = game.dungeon.to_global(game.dungeon.cell_to_world_center(approach))
    var enemy_record := {"enemy_id":"door-touch-enemy","enemy_type":"rat","is_alive":true,"initial_position":[enemy_position.x,enemy_position.y],"current_position":[enemy_position.x,enemy_position.y]}
    var enemy := ENEMY.new() as DungeonEnemy
    enemy.configure(enemy_record, game.dungeon, game.player, Callable(game, "_nearby_enemies"))
    game.add_child(enemy)
    game.enemy_nodes.append(enemy)
    game.turn_manager.register_enemies(game.enemy_nodes)
    await process_frame
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    if not _check(game.navigation.active, "Door approach near an enemy did not start"): return false
    for _frame in range(600):
        if not game.navigation.active and game.turn_manager.is_waiting(): break
        await process_frame
    if not _check(plan.doors[door] == "closed" and not game.navigation.active and game.pending_door_interaction.x < 0, "Nearby enemy left the door route or its interaction pending"): return false
    enemy.queue_free()
    game.enemy_nodes.erase(enemy)
    game.turn_manager.register_enemies(game.enemy_nodes)

    game.dungeon.vault_plan.doors[door] = "closed"
    BRIDGE.sync(game.dungeon, plan)
    _place_player_at_cell(game, approach)
    before = game.turn_manager.action_number
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    for _frame in range(240):
        if plan.doors[door] == "open" and game.turn_manager.is_waiting(): break
        await process_frame
    if plan.doors[door] != "open": print("DOOR_TOUCH_DEBUG door=%s approach=%s player=%s active=%s pending=%s turn=%s actions=%d" % [str(door), str(approach), str(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position))), str(game.navigation.active), str(game.pending_door_interaction), str(game.turn_manager.state), game.turn_manager.action_number - before])
    if not _check(plan.doors[door] == "open", "Touching a normal closed door did not open it"): return false
    if not _check(game.turn_manager.action_number - before == 1, "Opening a normal door did not cost exactly one turn"): return false
    if not _check(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == approach, "Opening a door moved the player through it"): return false
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(opposite)))
    if not await _wait_for_arrival(game, 240): return false
    if not _check(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == opposite, "Player could not pass through an opened door"): return false

    var locked_case: Dictionary = _find_door_start(game, 3, false)
    if not _check(not locked_case.is_empty(), "No remote three-tile locked-door route exists"): return false
    door = locked_case.door
    approach = locked_case.approach
    game.dungeon.vault_plan.doors[door] = "locked"
    BRIDGE.sync(game.dungeon, plan)
    _place_player_at_cell(game, locked_case.start)
    before = game.turn_manager.action_number
    game.status_label.text = ""
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    if not _check(game.navigation.active, "Remote locked-door approach did not start"): return false
    for _frame in range(900):
        if game.status_label.text == "Bu kapı için anahtar gerekiyor": break
        await process_frame
    if not _check(game.status_label.text == "Bu kapı için anahtar gerekiyor", "Locked door without a key did not show the required message"): return false
    if not _check(game.turn_manager.action_number - before == 3 and game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position)) == approach, "Unkeyed remote approach did not walk three tiles then stop"): return false
    game.floor_state["vault_key_taken"] = true
    before = game.turn_manager.action_number
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    for _frame in range(240):
        if plan.doors[door] == "open" and game.turn_manager.is_waiting(): break
        await process_frame
    if not _check(plan.doors[door] == "open" and game.turn_manager.action_number - before == 1, "A key did not open the locked door in one turn"): return false

    game.dungeon.vault_plan.doors[door] = "hidden"
    plan.seen.erase(door)
    BRIDGE.sync(game.dungeon, plan)
    _place_player_at_cell(game, approach)
    before = game.turn_manager.action_number
    _send_touch(game, game.dungeon.to_global(game.dungeon.cell_to_world_center(door)))
    for _frame in range(240):
        if plan.doors[door] == "locked" and game.turn_manager.is_waiting(): break
        await process_frame
    if not _check(plan.doors[door] == "locked" and game.turn_manager.action_number - before == 1, "Hidden door discovery transition failed"): return false
    if not _check(plan.seen.has(door), "Discovered hidden door was not recorded"): return false
    var wall_cell := Vector2i(-1, -1)
    if not _check(game.dungeon.resolve_walkable_destination(game.dungeon.cell_to_world_center(approach), game.dungeon.cell_to_world_center(wall_cell)).x < 0.0, "Real wall became a walkable tap destination"): return false
    return true

func _find_door_start(game: Node2D, distance: int, diagonal_end: bool) -> Dictionary:
    var plan: Variant = game.dungeon.vault_plan
    for door_cell: Vector2i in plan.doors:
        for direction: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
            var approach_cell := door_cell + direction
            if not plan.floors.has(approach_cell) or plan.doors.has(approach_cell): continue
            for start_cell: Vector2i in plan.floors:
                if plan.doors.has(start_cell) or start_cell == approach_cell: continue
                var route: Array[Vector2i] = game.dungeon._navigation_path_allowing_interactions(start_cell, approach_cell)
                if route.size() != distance + 1: continue
                var crosses_door := false
                for route_cell: Vector2i in route:
                    if plan.doors.has(route_cell): crosses_door = true
                if crosses_door: continue
                var last_step: Vector2i = route[route.size() - 1] - route[route.size() - 2]
                var is_diagonal := last_step.x != 0 and last_step.y != 0
                if is_diagonal != diagonal_end: continue
                if game.dungeon._resolve_door_approach_cell(start_cell, door_cell) != approach_cell: continue
                var opposite_cell := door_cell + (door_cell - approach_cell)
                if not plan.floors.has(opposite_cell) or plan.doors.has(opposite_cell): continue
                return {"door":door_cell,"approach":approach_cell,"start":start_cell,"opposite":opposite_cell}
    return {}

func _place_player_at_cell(game: Node2D, cell: Vector2i) -> void:
    game.navigation.cancel_movement()
    game.player.global_position = game.dungeon.to_global(game.dungeon.cell_to_world_center(cell))
    game.game_camera.global_position = game.player.global_position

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
