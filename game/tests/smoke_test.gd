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
    if not _check(game.running and game.enemy_nodes.size() == 15, "Run or first-floor population failed"): return
    for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
        if not _check(game.hero_sprite.sprite_frames.has_animation(game._locomotion_animation(direction)), "Missing eight-way locomotion: " + direction): return
    var target: DungeonEnemy = game.enemy_nodes[0]
    target.global_position = game.player.global_position + Vector2(24, 0)
    target.health = 10000.0
    target.record["maximum_health"] = 10000.0
    target._sync_record()
    for enemy in game.enemy_nodes:
        if enemy != target: enemy.detection_range = 0.0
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
    print("SMOKE_TEST_PASS: run, hero locomotion, animation-synchronized one-hit attack, no repeat, v3 ability body, level retention, action gating")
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
