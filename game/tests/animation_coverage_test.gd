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
    game._start_run()
    var state: Node = root.get_node("GameState")
    for enemy in game.enemy_nodes:
        if is_instance_valid(enemy): enemy.queue_free()
    game.enemy_nodes.clear()
    var active_ids: Array[String] = []
    var passive_ids: Array[String] = []
    for id: Variant in game.ability_animation_profiles.keys():
        var profile: Dictionary = game.ability_animation_profiles[id]
        if profile.type == "active": active_ids.append(str(id))
        else: passive_ids.append(str(id))
    active_ids.sort()
    passive_ids.sort()
    var active_frames_tested := 0
    for ability_id in active_ids:
        if not game.hero_sprite.sprite_frames.has_animation("ability_" + ability_id):
            _fail("Missing active SpriteFrames clip: " + ability_id); return
        for level in range(1, 6):
            state.run_data["ability_levels"][ability_id] = level
            var active_def := EquipmentRules.get_ability(ability_id, "active")
            if not _prepare_equipment(state, active_def, "active_test_%s" % ability_id):
                _fail("No test equipment matches active %s" % ability_id); return
            state.run_data["active_slots"] = [ability_id, ""]
            game.mana = 100.0
            game.ability_cooldowns.clear()
            game._activate_assigned_slot(0)
            if game.ability_animation_id != ability_id or game.mana >= 100.0 or float(game.ability_cooldowns.get(ability_id, 0.0)) <= 0.0:
                _fail("Actual activation failed for %s L%d" % [ability_id, level]); return
            await process_frame
            game.ability_animation_elapsed = 0.0
            game._tick_active_ability_animation(0.0)
            if game.hero_sprite.frame != 0:
                _fail("Active anticipation frame missing: %s L%d" % [ability_id, level]); return
            active_frames_tested += 1
            game.ability_animation_elapsed = game.ability_animation_event_time * 0.6
            game._tick_active_ability_animation(0.0)
            if game.hero_sprite.frame != 1:
                _fail("Active windup frame missing: %s L%d" % [ability_id, level]); return
            active_frames_tested += 1
            game.ability_animation_elapsed = game.ability_animation_event_time - 0.001
            game._tick_active_ability_animation(0.001)
            var texture: Texture2D = game.hero_sprite.sprite_frames.get_frame_texture("ability_" + ability_id, 2)
            if texture == null or not texture.resource_path.ends_with("%s_L%d.png" % [ability_id, level]):
                _fail("Active level pose mismatch: %s L%d" % [ability_id, level]); return
            if not game.ability_animation_event_fired or game.hero_sprite.frame != 2:
                _fail("Active contact pose/event not reached: %s L%d" % [ability_id, level]); return
            if not game.ability_sfx_player.playing or not game.ability_sfx_player.stream.resource_path.ends_with("%s.wav" % ability_id):
                _fail("Active ability cue did not play: %s L%d" % [ability_id, level]); return
            active_frames_tested += 1
            var recovery_span: float = game.ability_animation_end_time - game.ability_animation_event_time
            game.ability_animation_elapsed = game.ability_animation_event_time + recovery_span * 0.35
            game._tick_active_ability_animation(0.0)
            if game.hero_sprite.frame != 3:
                _fail("Active follow-through frame missing: %s L%d" % [ability_id, level]); return
            active_frames_tested += 1
            game.ability_animation_elapsed = game.ability_animation_event_time + recovery_span * 0.70
            game._tick_active_ability_animation(0.0)
            if game.hero_sprite.frame != 4:
                _fail("Active recovery frame missing: %s L%d" % [ability_id, level]); return
            active_frames_tested += 1
            game.ability_animation_elapsed = game.ability_animation_end_time
            game._tick_active_ability_animation(0.0)
            for _frame in range(60):
                if game.turn_manager.is_waiting(): break
                await process_frame
    var passive_frames_tested := 0
    for ability_id in passive_ids:
        state.run_data["ability_levels"][ability_id] = 5
        var passive_profile: Dictionary = game.ability_animation_profiles[ability_id]
        state.run_data["passive_slots"] = [ability_id]
        var passive_def := EquipmentRules.get_ability(ability_id, "passive")
        if not _prepare_equipment(state, passive_def, "passive_test_%s" % ability_id):
            _fail("No test equipment matches passive %s" % ability_id); return
        game._emit_passive_event(str(passive_profile.runtime_event))
        if game.passive_animation_id != ability_id:
            _fail("Real event dispatcher did not start passive %s (%s)" % [ability_id, passive_profile.runtime_event]); return
        if not game.ability_sfx_player.playing or not game.ability_sfx_player.stream.resource_path.ends_with("%s.wav" % ability_id):
            _fail("Passive ability cue did not play: " + ability_id); return
        var duration: float = game.passive_animation_duration
        for level in range(1, 6):
            game.passive_animation_elapsed = duration * (0.2 + 0.35 * ((float(level) - 0.5) / 5.0))
            game._tick_passive_animation(0.0)
            if not game.passive_fx.visible or not game.passive_fx.texture.resource_path.ends_with("%s_L%d.png" % [ability_id, level]):
                _fail("Passive level motif mismatch: %s L%d" % [ability_id, level]); return
            passive_frames_tested += 1
            await process_frame
        game.passive_animation_elapsed = duration
        game._tick_passive_animation(0.0)
        if game.passive_fx.visible: _fail("Passive fade-out failed: " + ability_id); return
    if active_frames_tested != 1000 or passive_frames_tested != 400:
        _fail("Expected 200 active and 400 passive level frames; got %d/%d" % [active_frames_tested, passive_frames_tested]); return
    print("ANIMATION_RUNTIME_COVERAGE_PASS: 40 active IDs x 5 levels x all 5 choreography phases (1000 phase checks), real contact events and unique cues; 80 passive IDs x 5 cumulative motif stages and unique cues; 600 runtime visual stages loaded")
    if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
    if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
    game.queue_free()
    await process_frame
    await process_frame
    guard.restore()
    quit(0)

func _fail(message: String) -> void:
    push_error(message)
    quit(1)

func _prepare_equipment(state: Node, ability: Dictionary, test_id: String) -> bool:
    state.run_data["inventory"] = []
    state.run_data["equipment"] = {"weapon":"", "helmet":"", "armor":"", "boots":"", "accessory":""}
    if not ability.get("requires_equipped_item", false): return true
    var requirements: Array = ability.get("required_equipment_tags", [])
    for item: Dictionary in state._equipment_catalog:
        for tag: Variant in requirements:
            if not item.get("tags", []).has(tag): continue
            var slot := str(item.get("slot", ability.get("required_equipment_slot", "weapon")))
            state.run_data["inventory"] = [{"instance_id": test_id, "definition_id": item.id}]
            state.run_data["equipment"][slot] = test_id
            return true
    return false
