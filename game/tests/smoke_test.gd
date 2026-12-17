extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var game: Node2D = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game._start_run()
    if not _check(game.running, "Koşu başlamadı"): return
    for direction in ["n", "ne", "e", "se", "s", "sw", "w", "nw"]:
        if not _check(game.hero_sprite.sprite_frames.has_animation(game._locomotion_animation(direction)), "Sekiz yön animasyonu eksik: " + direction): return
    if not _check(game.enemy_nodes.size() == 15, "İlk katın kalıcı 15 düşmanı oluşmadı"): return
    var archetypes: Array[String] = []
    for enemy in game.enemy_nodes: archetypes.append(enemy.archetype)
    if not _check(archetypes.all(func(kind: String): return ["rat","guard","wraith","crawler","cultist"].has(kind)), "Bilinmeyen düşman türü oluştu"): return
    var target = game.enemy_nodes[0]
    target.position = game.player.position + Vector2(16, 0)
    var initial_hp: float = target.health
    game._attack()
    # L1 unarmed contact is authored at frame 7 of an 18 fps clip (~0.39 s).
    await create_timer(0.43).timeout
    if not _check(target.health < initial_hp, "Temas karesi hasar vermedi"): return
    game._attack()
    await create_timer(0.65).timeout
    if not _check(game.combo_stage == 2, "Saldırı tamponu ikinci kombo vuruşunu başlatmadı"): return
    var initial_mana: float = game.mana
    game._cast_frost()
    if not _check(game.mana < initial_mana, "Buz becerisi mana harcamadı"): return
    # Exercise an equipment-free catalog ability through its real authored pose,
    # animation event, unique cue and level-specific texture.
    var state: Node = root.get_node("GameState")
    state.run_data["active_slots"] = ["W03", ""]
    state.run_data["ability_levels"]["W03"] = 3
    var ability_target = game.enemy_nodes[1]
    ability_target.position = game.player.position + Vector2(38, 0)
    var ability_hp: float = ability_target.health
    var animation_started: bool = game._start_active_ability_animation("W03")
    if not _check(animation_started and game.hero_sprite.sprite_frames.has_animation("ability_W03"), "Yeteneğe özel animasyon başlamadı"): return
    var level_texture: Texture2D = game.hero_sprite.sprite_frames.get_frame_texture("ability_W03", 2)
    if not _check(level_texture != null and level_texture.resource_path.ends_with("W03_L3.png"), "Yeteneğin seviye 3 pozu yüklenmedi"): return
    await create_timer(game.ability_animation_event_time + 0.03).timeout
    if not _check(ability_target.health < ability_hp, "Gerçek animasyon olayında yetenek hasarı uygulanmadı"): return
    if not _check(game.ability_sfx_player.playing and game.ability_sfx_player.stream != null, "Yeteneğe özgü ses olayı çalmadı"): return
    game.invulnerable = 0.0
    game.player.take_damage(11.0)
    if not _check(game.hp < 100.0, "Oyuncu hasarı işlenmedi"): return
    game._toggle_pause()
    if not _check(game.paused, "Duraklatma çalışmadı"): return
    game._toggle_pause()
    if not _check(not game.paused, "Devam et çalışmadı"): return
    print("SMOKE_TEST_PASS: run, 15 persistent enemies, melee hit frame, combo buffer, frost mana, ability pose L3, animation-event damage, unique cue, player damage, pause/resume")
    # Stop the generated ambience playback before the SceneTree is destroyed.
    if is_instance_valid(game.ambient_player):
        game.ambient_player.stop()
        game.ambient_player.stream = null
    if is_instance_valid(game.ability_sfx_player):
        game.ability_sfx_player.stop()
        game.ability_sfx_player.stream = null
    game.queue_free()
    await process_frame
    await process_frame
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition: return true
    push_error(message)
    quit(1)
    return false
