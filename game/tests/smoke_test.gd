extends SceneTree

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var game: Node2D = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game._start_run()
    if not _check(game.running, "Koşu başlamadı"): return
    if not _check(game.enemy_nodes.size() == 5, "Beş düşman oluşmadı"): return
    var archetypes: Array[String] = []
    for enemy in game.enemy_nodes: archetypes.append(enemy.archetype)
    if not _check(archetypes.has("crawler") and archetypes.has("cultist"), "Düşman çeşitleri eksik"): return
    var target = game.enemy_nodes[0]
    target.position = game.player.position + Vector2(28, -15)
    var initial_hp: float = target.health
    game._attack()
    await create_timer(0.14).timeout
    if not _check(target.health < initial_hp, "Temas karesi hasar vermedi"): return
    game._attack()
    await create_timer(0.38).timeout
    if not _check(game.combo_stage == 2, "Saldırı tamponu ikinci kombo vuruşunu başlatmadı"): return
    var initial_mana: float = game.mana
    game._cast_frost()
    if not _check(game.mana < initial_mana, "Buz becerisi mana harcamadı"): return
    game.invulnerable = 0.0
    game.player.take_damage(11.0)
    if not _check(game.hp < 100.0, "Oyuncu hasarı işlenmedi"): return
    game._toggle_pause()
    if not _check(game.paused, "Duraklatma çalışmadı"): return
    game._toggle_pause()
    if not _check(not game.paused, "Devam et çalışmadı"): return
    print("SMOKE_TEST_PASS: run, five enemy types, melee hit frame, combo buffer, frost mana, player damage, pause/resume")
    # Stop the generated ambience playback before the SceneTree is destroyed.
    if is_instance_valid(game.ambient_player):
        game.ambient_player.stop()
        game.ambient_player.stream = null
    game.queue_free()
    await process_frame
    await process_frame
    quit(0)

func _check(condition: bool, message: String) -> bool:
    if condition: return true
    push_error(message)
    quit(1)
    return false
