extends SceneTree

const SCHEDULER := preload("res://scripts/core/action_scheduler.gd")
const STATE_GUARD := preload("res://tests/state_guard.gd")

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var failures: Array[String] = []
    _check_scheduler(failures)
    var guard: LAGTestStateGuard = STATE_GUARD.new()
    guard.capture(root.get_node("GameState"))
    var game: Node2D = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game._start_run(448822)
    await process_frame
    var enemy: DungeonEnemy = game.enemy_nodes[0]
    enemy.global_position = game.player.global_position + Vector2(24, 0)
    enemy._sync_record()
    enemy.detection_range = 240.0
    var start_position: Vector2 = enemy.global_position
    game.invulnerable = 0.0
    var start_hp: float = game.hp
    var start_actions: int = game.turn_manager.action_number
    await create_timer(60.0).timeout
    if enemy.global_position.distance_to(start_position) > 0.1: failures.append("60 saniyelik beklemede düşman konum değiştirdi")
    if not is_equal_approx(game.hp, start_hp): failures.append("60 saniyelik beklemede oyuncu hasar aldı")
    if game.turn_manager.action_number != start_actions: failures.append("Bekleme eylemsizken mantıksal zamanı ilerletti")
    if game.turn_manager.scheduler.logical_time != 0.0: failures.append("Bekleme sırasında sıra saati ilerledi")
    # A valid wait command is exactly one player action and the nearby enemy prepares, not attacks immediately.
    var wait_done := false
    game.turn_manager.turn_finished.connect(func(_number: int): wait_done = true, CONNECT_ONE_SHOT)
    game._wait_turn()
    await _wait_until(func(): return wait_done, 120)
    if game.turn_manager.action_number != start_actions + 1: failures.append("Bekle komutu bir eylem tüketmedi")
    if enemy.telegraph_turns != 1: failures.append("Düşman bir eylem hakkıyla saldırı hazırlamadı")
    var health_before_attack: float = game.hp
    wait_done = false
    game.turn_manager.turn_finished.connect(func(_number: int): wait_done = true, CONNECT_ONE_SHOT)
    game._wait_turn()
    await _wait_until(func(): return wait_done, 120)
    if not is_equal_approx(game.hp, health_before_attack - enemy.damage): failures.append("Hazırlanmış düşman saldırısı sonraki eylemde çözülmedi")
    # One tap selects and performs one attack; it never repeats on its own.
    enemy.global_position = game.player.global_position + Vector2(24, 0)
    enemy.visible = true
    enemy._sync_record()
    enemy.health = 10000.0
    enemy.record["maximum_health"] = 10000.0
    game.combat_controller.select_target(enemy)
    var target_health := enemy.health
    wait_done = false
    game.turn_manager.turn_finished.connect(func(_number: int): wait_done = true, CONNECT_ONE_SHOT)
    game.turn_manager.submit("attack", Callable(game, "_perform_target_attack"))
    await _wait_until(func(): return wait_done, 180)
    var after_one_attack := enemy.health
    await create_timer(1.0).timeout
    if not (after_one_attack < target_health and is_equal_approx(enemy.health, after_one_attack)): failures.append("Tek saldırı dokunuşu otomatik tekrarlandı")
    # Poison advances on a player action, never by waiting in wall time.
    for stale_enemy in game.enemy_nodes:
        if is_instance_valid(stale_enemy): stale_enemy.queue_free()
    game.enemy_nodes.clear()
    game.turn_manager.register_enemies([])
    var poison_before: float = game.hp
    game.apply_turn_effect("player", "poison", 1, 4.0)
    wait_done = false
    game.turn_manager.turn_finished.connect(func(_number: int): wait_done = true, CONNECT_ONE_SHOT)
    game._wait_turn()
    await _wait_until(func(): return wait_done, 120)
    if not is_equal_approx(game.hp, poison_before - 4.0): failures.append("Zehir hasarı oyuncu aksiyonunda ilerlemedi")
    # Invalid or locked abilities must not enter the scheduler.
    var state: Node = root.get_node("GameState")
    state.run_data["active_slots"] = ["W03", ""]
    game.mana = 0.0
    var actions_before_invalid: int = game.turn_manager.action_number
    game._activate_assigned_slot(0)
    if game.turn_manager.action_number != actions_before_invalid: failures.append("Yetersiz manalı yetenek tur tüketti")
    state.run_data["active_slots"] = ["R01", ""]
    game.mana = 100.0
    game._activate_assigned_slot(0)
    if game.turn_manager.action_number != actions_before_invalid: failures.append("Ekipman kilitli yetenek tur tüketti")
    # Cooldown values are turn-based and do not change during real time.
    game.ability_cooldowns["TEST"] = 5
    await create_timer(60.0).timeout
    if int(game.ability_cooldowns["TEST"]) != 5: failures.append("Yetenek bekleme süresi gerçek zamanla azaldı")
    var snapshot: Dictionary = game.turn_manager.save_state()
    var restored = SCHEDULER.new()
    restored.restore(snapshot)
    if restored.logical_time != float(snapshot.logical_time) or restored.actor_energy != snapshot.actor_energy or restored.player_energy != float(snapshot.player_energy): failures.append("Sıra enerjisi kayıttan aynı şekilde yüklenmedi")
    if not failures.is_empty():
        for failure in failures: push_error(failure)
        guard.restore()
        _cleanup(game)
        quit(1)
        return
    print("TURN_SYSTEM_PASS: no idle time, one-action waits, enemy telegraph, one attack per command, turn cooldown and scheduler save/restore")
    guard.restore()
    _cleanup(game)
    quit(0)

func _check_scheduler(failures: Array[String]) -> void:
    var baseline = SCHEDULER.new()
    baseline.register_actor("F01_E001", 100.0)
    var baseline_actions := baseline.consume_player_action().size()
    if baseline_actions != 1: failures.append("100 hız düşmanı standart oyuncu eyleminde bir kez hareket etmedi")
    var fast_player = SCHEDULER.new()
    fast_player.player_speed = 150.0
    fast_player.register_actor("F01_E001", 100.0)
    var slow_player_enemy_actions := 0
    for _index in range(3):
        var aa := fast_player.consume_player_action()
        slow_player_enemy_actions += aa.size()
    if slow_player_enemy_actions != 2: failures.append("150 oyuncu hızı / 100 düşman oranı 3:2 olmadı: %d" % slow_player_enemy_actions)
    var fast_enemy = SCHEDULER.new()
    fast_enemy.register_actor("F01_E001", 150.0)
    var accelerated_enemy_actions := 0
    for _index in range(2): accelerated_enemy_actions += fast_enemy.consume_player_action().size()
    if accelerated_enemy_actions != 3: failures.append("150 düşman hızı iki oyuncu eyleminde üç eylem olmadı: %d" % accelerated_enemy_actions)
    var slow_enemy = SCHEDULER.new()
    slow_enemy.register_actor("F01_E001", 50.0)
    var slow_enemy_actions := 0
    for _index in range(2): slow_enemy_actions += slow_enemy.consume_player_action().size()
    if slow_enemy_actions != 1: failures.append("50 düşman hızı yarı aksiyon oranını vermedi: %d" % slow_enemy_actions)

func _wait_until(condition: Callable, frames: int) -> void:
    for _index in range(frames):
        if condition.call(): return
        await process_frame

func _cleanup(game: Node) -> void:
    if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
    if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
    if is_instance_valid(game.combat_sfx_player): game.combat_sfx_player.stop(); game.combat_sfx_player.stream = null
    await create_timer(0.5).timeout
    game.queue_free()
    for _frame in range(4): await process_frame
