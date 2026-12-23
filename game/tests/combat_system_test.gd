extends SceneTree

const PROFILE := preload("res://scripts/core/weapon_profile.gd")
const SELECTOR := preload("res://scripts/core/target_selector.gd")

var failures: Array[String] = []
var range_rows: Array[String] = ["case,weapon,range_px,range_tiles,start_distance_px,end_distance_px,actions"]

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    var state: Node = root.get_node("GameState")
    var saved_run: Dictionary = state.run_data.duplicate(true)
    var saved_permanent: Dictionary = state.permanent.duplicate(true)
    var save_path := "user://lag_run_save.json"
    var backup_path := "user://lag_run_save.bak"
    var old_save := FileAccess.get_file_as_string(save_path) if FileAccess.file_exists(save_path) else ""
    var old_backup := FileAccess.get_file_as_string(backup_path) if FileAccess.file_exists(backup_path) else ""
    var game: Node2D = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    game._start_run(314159)
    await process_frame
    # Combat range and line-of-sight checks use an isolated open test chamber.
    # Production vault rooms intentionally vary in size and include closed doors.
    game.dungeon.vault_plan = null
    var combat_room := Rect2i(Vector2i(65,65),Vector2i(23,23))
    game.dungeon.rooms.append(combat_room)
    game.dungeon.room_centers.append(game.dungeon.cell_to_world_center(combat_room.get_center()))
    for y in range(combat_room.position.y,combat_room.end.y):
        for x in range(combat_room.position.x,combat_room.end.x): game.dungeon.floors[Vector2i(x,y)] = true
    game.dungeon._build_navigation()
    if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream = null
    if is_instance_valid(game.ability_sfx_player): game.ability_sfx_player.stop(); game.ability_sfx_player.stream = null
    var profiles := {
        "unarmed": PROFILE.from_equipment({}, {}),
        "dagger": PROFILE.from_equipment({"tags":["dagger"]}, {}),
        "sword": PROFILE.from_equipment({"tags":["sword"]}, {}),
        "heavy": PROFILE.from_equipment({"tags":["heavy_melee"]}, {}),
        "bow": PROFILE.from_equipment({"tags":["bow"]}, {}),
        "staff": PROFILE.from_equipment({"tags":["staff"]}, {})
    }
    var expected := {"unarmed":32.0,"dagger":41.6,"sword":57.6,"heavy":73.6,"bow":320.0,"staff":224.0}
    for kind: String in expected:
        if not is_equal_approx(float(profiles[kind].range), float(expected[kind])): failures.append("%s weapon range profile mismatch" % kind)
    var target: DungeonEnemy = game.enemy_nodes[0]
    for enemy in game.enemy_nodes:
        enemy.visible = false
        enemy.detection_range = 0.0
    target.visible = true
    target.health = 10000.0
    target.record["maximum_health"] = 10000.0
    var diagonal_origin := Vector2.ZERO
    for room: Rect2i in game.dungeon.rooms:
        var from_cell := room.position + Vector2i.ONE
        var to_cell := from_cell + Vector2i(10, 10)
        var from_world: Vector2 = game.dungeon.to_global(game.dungeon.cell_to_world_center(from_cell))
        var to_world: Vector2 = game.dungeon.to_global(game.dungeon.cell_to_world_center(to_cell))
        if game.dungeon.is_world_position_walkable(game.dungeon.to_local(from_world)) and game.dungeon.is_world_position_walkable(game.dungeon.to_local(to_world)) and game.dungeon.has_line_of_sight(game.dungeon.to_local(from_world), game.dungeon.to_local(to_world)):
            diagonal_origin = from_world
            break
    if diagonal_origin == Vector2.ZERO:
        failures.append("Unable to locate an open diagonal range lane")
    else:
        game.player.global_position = diagonal_origin
        target.global_position = diagonal_origin + Vector2(320.0, 320.0)
        var bow_profile: Dictionary = profiles["bow"]
        var staff_profile: Dictionary = profiles["staff"]
        if not SELECTOR.can_attack(game.player.global_position, target, bow_profile, game.dungeon): failures.append("Bow rejected a clear ten-tile diagonal at its Chebyshev maximum range")
        target.global_position = diagonal_origin + Vector2(224.0, 224.0)
        if not SELECTOR.can_attack(game.player.global_position, target, staff_profile, game.dungeon): failures.append("Staff rejected a clear seven-tile diagonal at its Chebyshev maximum range")
        target.global_position = diagonal_origin + Vector2(352.0, 352.0)
        if SELECTOR.can_attack(game.player.global_position, target, bow_profile, game.dungeon): failures.append("Bow accepted a clear eleven-tile diagonal beyond maximum range")
        target.global_position = diagonal_origin + Vector2(256.0, 256.0)
        if SELECTOR.can_attack(game.player.global_position, target, staff_profile, game.dungeon): failures.append("Staff accepted a clear eight-tile diagonal beyond maximum range")
    var pair := _straight_pair(game.dungeon, 5)
    if pair.size() < 2: failures.append("Unable to locate walkable five tile range lane")
    else:
        game.player.global_position = pair[0]
        target.global_position = pair[1]
        target._sync_record()
        game.game_camera.force_update_scroll()
        var distance_start: float = game.player.global_position.distance_to(target.global_position)
        game.combat_controller.select_target(target)
        var pos: Vector2 = game.combat_controller.best_approach_position()
        if pos == Vector2.ZERO: failures.append("Unarmed target approach did not find a valid attack point")
        else:
            game.navigation.request_move_to(pos)
            game.auto_walk = true
            game._continue_auto_walk()
            for _frame in range(500):
                if not game.navigation.active and game.turn_manager.is_waiting(): break
                await process_frame
            var distance_end: float = game.player.global_position.distance_to(target.global_position)
            range_rows.append("unarmed_5_tile,unarmed,32,1,%.1f,%.1f,%d" % [distance_start,distance_end,game.turn_manager.action_number])
            if distance_end > 58.0 or distance_end < 10.0: failures.append("Unarmed movement did not stop at its one tile range: %.1f" % distance_end)
    var bow_id: String = state.add_item("lag_item_021")
    if bow_id.is_empty(): failures.append("Test bow item missing from catalog")
    else:
        state.equip_item(bow_id)
        var bow_profile: Dictionary = PROFILE.from_equipment(game._equipped_weapon_definition(), state.stat_totals())
        if bow_profile.get("kind", "") != "bow" or not is_equal_approx(float(bow_profile.range),320.0): failures.append("Equipped bow did not enable ten tile range")
        else:
            var pair15 := _straight_pair(game.dungeon,15)
            if pair15.size() >= 2:
                game.player.global_position = pair15[0]
                target.global_position = pair15[1]
                var start15: float = game.player.global_position.distance_to(target.global_position)
                game.game_camera.force_update_scroll()
                game.combat_controller.clear_target()
                var actions_before: int = game.turn_manager.action_number
                game._attack()
                range_rows.append("bow_15_tile,bow,320,10,%.1f,0,0" % start15)
                if game.navigation.active or game.player.global_position != pair15[0] or game.turn_manager.action_number != actions_before: failures.append("Ranged manual attack moved toward an out-of-range target")
                if SELECTOR.select_best_attack_target(game.player,[target],bow_profile,game.navigation,game.dungeon) != null: failures.append("Manual ranged target selector accepted an offscreen/out-of-range enemy")
            var pair7 := _straight_pair(game.dungeon,7)
            if pair7.size() >= 2:
                game.player.global_position=pair7[0]; target.global_position=pair7[1]
                if not SELECTOR.can_attack(game.player.global_position,target,bow_profile,game.dungeon): failures.append("Bow failed to attack inside seven tile distance")
                if game.player.global_position != pair7[0]: failures.append("Bow target range check moved the player")
    var wall_lane := _straight_pair(game.dungeon,3)
    if wall_lane.size() >= 2:
        var wall_cell := Vector2i(floori(wall_lane[0].x/32.0)+1,floori(wall_lane[0].y/32.0))
        game.dungeon.floors.erase(wall_cell)
        if game.dungeon.has_line_of_sight(game.dungeon.to_local(wall_lane[0]),game.dungeon.to_local(wall_lane[1])): failures.append("Wall line of sight remained open")
        var hp_before := target.health
        game.player.global_position=wall_lane[0]; target.global_position=wall_lane[1]
        game._spawn_combat_projectile(target,profiles.bow)
        await create_timer(0.7).timeout
        if not is_equal_approx(target.health,hp_before): failures.append("Projectile passed through wall or dealt damage before impact")
    _restore(state,saved_run,saved_permanent,save_path,backup_path,old_save,old_backup)
    _stop_game(game)
    await process_frame
    await create_timer(0.25).timeout
    if failures.is_empty():
        print("COMBAT_SYSTEM_PASS: weapon range profiles, max range approach, LOS wall and projectile impact timing")
        _write_ranges()
        quit(0)
        return
    for failure in failures: push_error(failure)
    _write_ranges()
    quit(1)

func _straight_pair(dungeon: LAGDungeonFloor, tile_count: int) -> PackedVector2Array:
    var centers := dungeon.room_centers
    for center: Vector2 in centers:
        var start := center
        for direction in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
            var clear := true
            for step in range(tile_count+1):
                if not dungeon.is_world_walkable(start+direction*float(step*32)): clear=false; break
            if clear: return PackedVector2Array([dungeon.to_global(start),dungeon.to_global(start+direction*float(tile_count*32))])
    return PackedVector2Array()

func _write_ranges() -> void:
    var file := FileAccess.open("user://combat_range_results.csv",FileAccess.WRITE)
    if file != null: file.store_string("\n".join(range_rows))

func _restore(state: Node, run: Dictionary, permanent: Dictionary, path: String, backup: String, old_save: String, old_backup: String) -> void:
    state.run_data=run; state.permanent=permanent
    _restore_file(path,old_save); _restore_file(backup,old_backup)

func _restore_file(path: String, contents: String) -> void:
    if contents.is_empty():
        if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    else:
        var file:=FileAccess.open(path,FileAccess.WRITE); file.store_string(contents)

func _stop_game(game: Node) -> void:
    if is_instance_valid(game.ambient_player): game.ambient_player.stop(); game.ambient_player.stream=null
    game.queue_free()

func _check(condition: bool, message: String) -> void:
    if not condition: failures.append(message)
