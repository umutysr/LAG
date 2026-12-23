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
    game._start_run(12121)
    await process_frame
    if not _check(game.running and game.enemy_nodes.size() == 15, "Run or first-floor population failed"): return
    for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
        if not _check(game.hero_sprite.sprite_frames.has_animation(game._locomotion_animation(direction)), "Missing eight-way locomotion: " + direction): return
    var target: DungeonEnemy = game.enemy_nodes[0]
    target.global_position = game.player.global_position + Vector2(24, 0)
    target.health = 10000.0
    target.record["maximum_health"] = 10000.0
    target._sync_record()
    target.visible = true
    for enemy in game.enemy_nodes:
        if enemy != target: enemy.detection_range = 0.0
    if not _check(game.TARGET_SELECTOR.select_at(target.global_position + Vector2(32, 0), game.player, [target], game.dungeon) == null, "Adjacent empty floor tap selected the enemy"): return
    game.combat_controller.select_target(target)
    var before := target.health
    var action_done := false
    game.turn_manager.turn_finished.connect(func(_number: int): action_done = true, CONNECT_ONE_SHOT)
    game.turn_manager.submit("attack", Callable(game, "_perform_target_attack"))
    for _frame in range(180):
        if action_done: break
        await process_frame
    if not _check(target.health < before, "Single action attack failed to resolve at animation contact"): return
    var after := target.health
    await create_timer(0.8).timeout
    if not _check(is_equal_approx(target.health, after), "Basic attack repeated without a new player command"): return
    if not _check(game.player.get_node_or_null("AttackTrail") == null and not FileAccess.file_exists("res://scripts/attack_trail.gd"), "Legacy blue attack area still exists"): return
    for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
        for profile in ["unarmed", "warrior", "heavy_melee", "assassin", "archer", "mage"]:
            if not _check(game.hero_animation_controller.can_play_attack(profile, 1, direction), "Missing attack clip %s/%s" % [profile, direction]): return
    var attack_timing: Dictionary = game.hero_animation_controller.begin_attack("unarmed", 1, "n")
    if not _check(not attack_timing.is_empty(), "North facing unarmed attack failed to start"): return
    for iteration in range(50): game.hero_animation_controller.play_locomotion(["n", "ne", "e", "se", "s", "sw", "w", "nw"][iteration % 8], true, 165.0)
    if not _check(game.hero_sprite.animation == "unarmed_attack_1_n", "Locomotion replaced active attack animation"): return
    game.hero_animation_controller.finish_action()
    target.visible = false
    target.detection_range = 0.0
    var destination_one := _walkable_world_point(game, Vector2(1,0))
    var destination_two := _walkable_world_point(game, Vector2(0,1))
    if not _check(destination_one != Vector2.ZERO and destination_two != Vector2.ZERO, "Could not find pending tap destinations"): return
    game.combat_controller.select_target(target)
    game.auto_walk = true
    game.attack_after_approach = true
    game.navigation.request_move_to(target.global_position)
    game.turn_manager.state = 4 # PLAYING_ANIMATION
    game._handle_world_tap(destination_one)
    game._handle_world_tap(destination_two)
    if not _check(game.pending_player_command.get("kind", "") == "move" and game.pending_player_command.get("position", Vector2.ZERO) == destination_two and not game.auto_walk and not game.attack_after_approach and not game.navigation.active and not game.combat_controller.target_is_valid(), "Latest tap did not replace and cancel the old target intent"): return
    game.turn_manager.state = 0 # WAITING_FOR_PLAYER
    game._on_turn_finished(0)
    if not _check(game.navigation.active and game.navigation.destination.distance_to(destination_two) < 5.0, "Queued movement did not apply on the next player turn"): return
    game.navigation.cancel_movement()
    game.turn_manager.state = 4 # Simulate another action resolving while a movement tap is queued.
    game._handle_world_tap(destination_two)
    var tile := float(game.dungeon.TILE)
    var local_blocked: Vector2 = game.dungeon.to_local(destination_two)
    var blocked_cell := Vector2i(floori(local_blocked.x / tile), floori(local_blocked.y / tile))
    var occupied_world: Vector2 = game.dungeon.to_global((Vector2(blocked_cell) + Vector2.ONE * 0.5) * tile)
    target.global_position = occupied_world
    target.home_position = occupied_world
    target.visible = true
    target._sync_record()
    game.turn_manager.state = 0
    game._on_turn_finished(0)
    if not _check(game.pending_player_command.is_empty() and not game.combat_controller.target_is_valid() and (not game.navigation.active or game.navigation.destination.distance_to(occupied_world) > 5.0), "Queued move intent became an attack when an enemy occupied its destination"): return
    game.navigation.cancel_movement()
    target.visible = false
    for _frame in range(360):
        if game.turn_manager.is_waiting() and not game.navigation.active: break
        await process_frame
    var escape_origin: Vector2 = game.player.global_position
    var escape_target := escape_origin + Vector2(96,0)
    if not _check(game.dungeon.is_world_position_walkable(game.dungeon.to_local(escape_target)) and game.dungeon.has_line_of_sight(game.dungeon.to_local(escape_origin), game.dungeon.to_local(escape_target)), "Could not establish nearby-threat escape fixture"): return
    target.visible = true
    target.global_position = escape_target
    target.home_position = escape_target
    target.detection_range = 500.0
    target.damage = 0.0
    target._sync_record()
    var escape_destination := escape_origin + Vector2(-float(game.dungeon.TILE),0)
    if not game.dungeon.is_world_position_walkable(game.dungeon.to_local(escape_destination)): escape_destination = escape_origin + Vector2(0,float(game.dungeon.TILE))
    if not _check(game.dungeon.is_world_position_walkable(game.dungeon.to_local(escape_destination)), "Could not find safe first escape tile"): return
    game._handle_world_tap(escape_destination)
    if not _check(not game.turn_manager.is_waiting(), "Known nearby enemy blocked the intentional first escape step"): return
    for _frame in range(360):
        if game.turn_manager.is_waiting(): break
        await process_frame
    if not _check(game.player.global_position.distance_to(escape_origin) >= float(game.dungeon.TILE) - 1.0, "First escape action did not move one tile"): return
    var state: Node = root.get_node("GameState")
    state.run_data["active_slots"] = ["W03", ""]
    state.run_data["ability_levels"]["W03"] = 3
    var ability := EquipmentRules.get_ability("W03")
    if not _check(not ability.is_empty(), "Expected equipment-independent W03 test ability"): return
    if not _check(game._start_active_ability_animation("W03"), "W03 animation did not start"): return
    if not _check(game.hero_animation_controller.active_clip.begins_with("unarmed_attack_"), "W03 did not preserve the hero_v3 body animation"): return
    var ability_frame: Texture2D = game.hero_sprite.sprite_frames.get_frame_texture(game.hero_sprite.animation, 0)
    var uses_hero_v3_texture := ability_frame.resource_path.contains("hero_v3")
    if ability_frame is AtlasTexture:
        var atlas := (ability_frame as AtlasTexture).atlas
        uses_hero_v3_texture = atlas != null and atlas.resource_path.contains("hero_v3/atlases/")
    if not _check(game.ability_animation_level == 3 and uses_hero_v3_texture, "Ability level or hero_v3 texture was lost"): return
    if game.ability_sfx_player.playing:
        await game.ability_sfx_player.finished
    game.ability_sfx_player.stream = null
    game.turn_manager.submit("wait", Callable(game, "_do_wait"))
    game._toggle_pause()
    if not _check(not game.paused, "Pause was allowed while an action was resolving"): return
    print("SMOKE_TEST_PASS: run, 8-way attack clips, locomotion lock, no attack area, one-hit attack, last-tap-wins, next-turn movement, escape step, v3 ability body and level retention")
    guard.restore()
    if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
    if is_instance_valid(game.combat_sfx_player): game.combat_sfx_player.stop(); game.combat_sfx_player.stream = null
    if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
    await create_timer(0.5).timeout
    game.queue_free()
    for _frame in range(4): await process_frame
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition: return true
    push_error(message)
    quit(1)
    return false

func _walkable_world_point(game: Node2D, direction: Vector2) -> Vector2:
    for distance in range(1, 10):
        var candidate: Vector2 = game.player.global_position + direction * float(game.dungeon.TILE * distance)
        if game.dungeon.is_world_position_walkable(game.dungeon.to_local(candidate)) and not game._enemy_occupies_position(candidate): return candidate
    return Vector2.ZERO
