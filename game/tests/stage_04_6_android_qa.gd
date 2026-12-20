extends Node2D

const MAIN_SCENE := preload("res://scenes/main.tscn")
const HERO_VISUAL_PROFILE := preload("res://scripts/core/hero_visual_profile.gd")
const TARGET_SELECTOR := preload("res://scripts/core/target_selector.gd")
const WEAPONS := {
	"YUMRUK": "", "KILIÇ": "moonlight_sword", "AĞIR": "crimson_guard",
	"HANÇER": "lag_item_041", "YAY": "lag_item_021", "ASA": "lag_item_061"
}
var game: Node
var target: DungeonEnemy
var secondary_target: DungeonEnemy
var status: Label
var perf_status: Label
var perf_elapsed := 0.0
var metrics_elapsed := 0.0
var combat_trace_elapsed := 0.0
var metrics_file: FileAccess
var frame_times_file: FileAccess
var last_frame_tick_usec := 0
var frame_timing_buffer := PackedStringArray()
var selected_weapon := "YUMRUK"
var selected_direction := "e"
var qa_start_position := Vector2.ZERO
var qa_control_server := TCPServer.new()
var qa_control_peer: StreamPeerTCP
var qa_control_buffer := ""
var qa_control_busy := false
var qa_control_panel: Control
var qa_scenario := ""
var qa_iteration := 0
var qa_enemy_a: DungeonEnemy
var qa_enemy_b: DungeonEnemy
var qa_enemy_c: DungeonEnemy
var qa_enemy_pool: Array[DungeonEnemy] = []
var qa_fixture_origin := Vector2.ZERO
var qa_move_targets: Array[Vector2] = []
var qa_event := "launch"
var qa_event_started_msec := 0
var qa_last_tapped_enemy_id := ""
var qa_touch_count := 0
var qa_touch_history: Array[Dictionary] = []
const DIRECTION_VECTORS := {"n":Vector2.UP,"ne":Vector2(1,-1),"e":Vector2.RIGHT,"se":Vector2(1,1),"s":Vector2.DOWN,"sw":Vector2(-1,1),"w":Vector2.LEFT,"nw":Vector2(-1,-1)}

func _exit_tree() -> void:
	if metrics_file != null:
		metrics_file.close()
	if frame_times_file != null:
		_flush_frame_times()
		frame_times_file.close()
	qa_control_server.stop()
	if qa_control_peer != null: qa_control_peer.disconnect_from_host()
	if get_tree().root.has_meta("stage_46_qa_node"): get_tree().root.remove_meta("stage_46_qa_node")

func _ready() -> void:
	if OS.is_debug_build():
		get_tree().root.set_meta("stage_46_qa", true)
		get_tree().root.set_meta("stage_46_qa_node", self)
		Engine.time_scale = 2.0
		metrics_file = _open_qa_metrics_file("user://qa_stage046_metrics.csv", "elapsed_s,fps,process_ms,physics_ms,nodes,objects,draw_calls,render_objects,texture_mib,static_mib,target_distance,target_health,event,event_elapsed_ms")
		frame_times_file = _open_qa_metrics_file("user://qa_stage048_frame_times.csv", "elapsed_s,frame_time_ms,engine_fps,process_ms")
		last_frame_tick_usec = Time.get_ticks_usec()
	game = MAIN_SCENE.instantiate()
	add_child(game)
	await get_tree().process_frame
	game.call("_start_run", 43043)
	qa_start_position = game.player.global_position
	_prepare_target()
	_build_controls()
	if qa_control_server.listen(27841, "0.0.0.0") != OK:
		push_error("Stage 04.6.1 QA control server could not listen on tcp/27841")
	else:
		print("QA_CONTROL_READY port=27841 scene=production_main")
	qa_event = "scene_ready"
	qa_event_started_msec = Time.get_ticks_msec()

func _process(delta: float) -> void:
	var frame_tick_usec := Time.get_ticks_usec()
	if last_frame_tick_usec > 0:
		var frame_time_ms := float(frame_tick_usec - last_frame_tick_usec) / 1000.0
		frame_timing_buffer.append("%.3f,%.4f,%d,%.4f" % [float(frame_tick_usec) / 1000000.0, frame_time_ms, Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])
	last_frame_tick_usec = frame_tick_usec
	_poll_qa_control()
	combat_trace_elapsed += delta
	if combat_trace_elapsed >= 0.1 and OS.is_debug_build() and is_instance_valid(game):
		combat_trace_elapsed = 0.0
		var target_id := str(game.combat_controller.selected_enemy_id) if is_instance_valid(game.combat_controller) else ""
		var pending := str(game.pending_player_command.get("kind", ""))
		print("STAGE45_TRACE anim=%s frame=%d attack=%s timer=%.2f move=(%.2f,%.2f) nav=%s target=%s turn=%s pending=%s player=(%.1f,%.1f)" % [game.hero_sprite.animation, game.hero_sprite.frame, str(game.attack_action_active), game.attack_animation_time, game.move_dir.x, game.move_dir.y, str(game.navigation.active), target_id, str(game.turn_manager.state), pending, game.player.global_position.x, game.player.global_position.y])
	perf_elapsed += delta
	metrics_elapsed += delta
	if perf_elapsed < 0.5 or not is_instance_valid(perf_status):
		if metrics_elapsed >= 1.0:
			metrics_elapsed = 0.0
			_write_metrics()
			_flush_frame_times()
		return
	perf_elapsed = 0.0
	var fps := Engine.get_frames_per_second()
	var memory_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var cpu_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var target_state := "hedef yok"
	if is_instance_valid(target):
		target_state = "hedef %.0f px · can %.0f" % [game.player.global_position.distance_to(target.global_position), target.health]
	perf_status.text = "QA · %d FPS · CPU %.1f ms · %d draw · %.1f MiB doku · %s" % [fps, cpu_ms, draw_calls, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, target_state]
	if metrics_elapsed >= 1.0:
		metrics_elapsed = 0.0
		_write_metrics()
		_flush_frame_times()

func _flush_frame_times() -> void:
	if frame_times_file == null or frame_timing_buffer.is_empty(): return
	frame_times_file.store_line("\n".join(frame_timing_buffer))
	frame_times_file.flush()
	frame_timing_buffer.clear()

func _open_qa_metrics_file(path: String, header: String) -> FileAccess:
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null: return null
	if file.get_length() == 0: file.store_line(header)
	else: file.seek_end()
	return file

func _write_metrics() -> void:
	if metrics_file == null or not is_instance_valid(game): return
	var target_distance := -1.0
	var target_health := -1.0
	if is_instance_valid(target):
		target_distance = game.player.global_position.distance_to(target.global_position)
		target_health = target.health
	var row := [Time.get_ticks_msec() / 1000.0, Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, target_distance, target_health, qa_event, (Time.get_ticks_msec()-qa_event_started_msec)/1000.0]
	var fields: PackedStringArray = []
	for value: Variant in row: fields.append(str(value))
	metrics_file.store_line(",".join(fields))
	metrics_file.flush()

func _prepare_target() -> void:
	if not OS.is_debug_build():
		push_error("Stage 04.3 QA scene is debug-only")
		return
	if game.enemy_nodes.is_empty():
		push_error("No real dungeon enemy available for QA")
		return
	qa_enemy_pool.clear()
	for enemy: DungeonEnemy in game.enemy_nodes: qa_enemy_pool.append(enemy)
	target = qa_enemy_pool[0] as DungeonEnemy
	secondary_target = qa_enemy_pool[1] as DungeonEnemy if qa_enemy_pool.size() > 1 else null
	qa_enemy_c = qa_enemy_pool[2] as DungeonEnemy if qa_enemy_pool.size() > 2 else null
	for index in range(3, qa_enemy_pool.size()):
		qa_enemy_pool[index].visible = false
		qa_enemy_pool[index].set_process(false)
	game.enemy_nodes.clear()
	game.enemy_nodes.append(target)
	if is_instance_valid(secondary_target): game.enemy_nodes.append(secondary_target)
	if is_instance_valid(qa_enemy_c): game.enemy_nodes.append(qa_enemy_c)
	var directions: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2(1,1), Vector2(-1,1), Vector2(1,-1), Vector2(-1,-1)]
	var positions: Array[Vector2] = []
	for radius in range(2, 8):
		for direction: Vector2 in directions:
			var destination: Vector2 = game.player.global_position + direction.normalized() * float(game.dungeon.TILE * radius)
			if not game.dungeon.is_world_position_walkable(game.dungeon.to_local(destination)): continue
			var separated := true
			for placed: Vector2 in positions:
				if placed.distance_to(destination) < 80.0: separated = false
			if separated: positions.append(destination)
			if positions.size() >= game.enemy_nodes.size(): break
		if positions.size() >= game.enemy_nodes.size(): break
	for index in range(mini(positions.size(), game.enemy_nodes.size())):
		var fixture: DungeonEnemy = game.enemy_nodes[index]
		fixture.global_position = positions[index]
		fixture.home_position = positions[index]
		fixture.visible = true
		fixture.health = 1000000.0
		fixture.record["maximum_health"] = 1000000.0
		fixture.record["current_health"] = 1000000.0
		fixture.detection_range = 0.0
		fixture.attack_range = 62.0
		fixture.damage = 18.0
		fixture._sync_record()
	if positions.size() < game.enemy_nodes.size(): push_error("Could not locate two accessible separated QA enemies")
	game.call("_rebuild_enemy_spatial_index")
	game.turn_manager.register_enemies(game.enemy_nodes)
	# QA fixture marks the benchmark blade as a one-handed sword only in this
	# temporary process, because production definitions currently classify the
	# warrior weapon pool as heavy_melee.
	for item: Dictionary in GameState._equipment_catalog:
		if item.id == "moonlight_sword" and not item.tags.has("sword"):
			item.tags.append("sword")

func _build_controls() -> void:
	var layer := CanvasLayer.new(); layer.layer = 20; add_child(layer)
	var panel := PanelContainer.new(); panel.position = Vector2(6, 102); panel.size = Vector2(468, 178); panel.mouse_filter = Control.MOUSE_FILTER_STOP; layer.add_child(panel)
	qa_control_panel = panel
	var rows := VBoxContainer.new(); rows.add_theme_constant_override("separation", 2); panel.add_child(rows)
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 3); rows.add_child(row)
	for label: String in WEAPONS:
		var button := Button.new(); button.text = label; button.custom_minimum_size = Vector2(73, 44); button.size_flags_horizontal = Control.SIZE_EXPAND_FILL; button.add_theme_font_size_override("font_size", 10); button.pressed.connect(_select_weapon.bind(label)); row.add_child(button)
	var direction_row := HBoxContainer.new(); direction_row.add_theme_constant_override("separation", 2); rows.add_child(direction_row)
	for direction: String in ["n","ne","e","se","s","sw","w","nw"]:
		var direction_button := Button.new(); direction_button.text = direction.to_upper(); direction_button.custom_minimum_size = Vector2(48, 22); direction_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL; direction_button.add_theme_font_size_override("font_size", 8); direction_button.pressed.connect(_select_direction.bind(direction)); direction_row.add_child(direction_button)
	var size_row := HBoxContainer.new(); size_row.add_theme_constant_override("separation", 4); rows.add_child(size_row)
	for pair: Array in [["74 px · baz", 1.0], ["81 px · +10%", 1.1], ["89 px · +20%", 1.2]]:
		var size_button := Button.new(); size_button.text = pair[0]; size_button.custom_minimum_size = Vector2(82, 25); size_button.add_theme_font_size_override("font_size", 9); size_button.pressed.connect(_set_size.bind(float(pair[1]))); size_row.add_child(size_button)
	var anchor_button := Button.new(); anchor_button.text = "PİVOT"; anchor_button.custom_minimum_size = Vector2(82, 25); anchor_button.add_theme_font_size_override("font_size", 9); anchor_button.pressed.connect(_toggle_anchor); size_row.add_child(anchor_button)
	var lifecycle_button := Button.new(); lifecycle_button.text = "20× SAHNE"; lifecycle_button.custom_minimum_size = Vector2(82, 25); lifecycle_button.add_theme_font_size_override("font_size", 9); lifecycle_button.pressed.connect(_run_lifecycle_test); size_row.add_child(lifecycle_button)
	var test_action_row := HBoxContainer.new(); test_action_row.add_theme_constant_override("separation", 4); rows.add_child(test_action_row)
	var damage_test := Button.new(); damage_test.text = "QA · CANI 18'E İNDİR (ÖLÜM TESTİ)"; damage_test.custom_minimum_size = Vector2(220, 25); damage_test.size_flags_horizontal = Control.SIZE_EXPAND_FILL; damage_test.add_theme_font_size_override("font_size", 9); damage_test.pressed.connect(_set_death_test_health); test_action_row.add_child(damage_test)
	var combat_death_test := Button.new(); combat_death_test.text = "GERÇEK DÜŞMAN ÖLÜMÜ"; combat_death_test.custom_minimum_size = Vector2(170, 25); combat_death_test.size_flags_horizontal = Control.SIZE_EXPAND_FILL; combat_death_test.add_theme_font_size_override("font_size", 9); combat_death_test.pressed.connect(_trigger_combat_death); test_action_row.add_child(combat_death_test)
	var reset_test := Button.new(); reset_test.text = "DÜZENEĞİ SIFIRLA"; reset_test.custom_minimum_size = Vector2(180, 25); reset_test.size_flags_horizontal = Control.SIZE_EXPAND_FILL; reset_test.add_theme_font_size_override("font_size", 9); reset_test.pressed.connect(_reset_fixture); test_action_row.add_child(reset_test)
	status = Label.new(); status.position = Vector2(14, 284); status.size = Vector2(450, 22); status.text = "QA DÜZENEĞİ · Düşmana dokun, test silahını üstten seç"; status.add_theme_font_size_override("font_size", 10); status.add_theme_color_override("font_color", Color(0.92,0.78,0.48)); layer.add_child(status)
	perf_status = Label.new(); perf_status.position = Vector2(14, 304); perf_status.size = Vector2(450, 18); perf_status.add_theme_font_size_override("font_size", 8); perf_status.add_theme_color_override("font_color", Color(0.58,0.75,0.78)); layer.add_child(perf_status)

func _reset_fixture() -> void:
	if not is_instance_valid(target) or game.attack_action_active: return
	game.navigation.cancel_movement()
	game.combat_controller.clear_target()
	game.pending_player_command.clear()
	game.auto_walk = false
	game.attack_after_approach = false
	game.manual_escape_step = false
	game.move_dir = Vector2.ZERO
	game.player.global_position = qa_start_position
	game.turn_manager.reset_floor_queue()
	target.dead = false
	target.health = 1000000.0
	target.telegraph_turns = 0
	target.windup = 0.0
	target.detection_range = 0.0
	target.visible = true
	target.state = DungeonEnemy.State.IDLE
	target.home_position = qa_start_position
	target.record["maximum_health"] = 1000000.0
	target.record["current_health"] = 1000000.0
	target.record["is_alive"] = true
	target.record["telegraph_turns"] = 0
	target._sync_record()
	selected_direction = "e"
	game.turn_manager.register_enemies([target])
	game.call("_rebuild_enemy_spatial_index")
	_position_target_for_direction()
	game.hero_animation_controller.finish_action()
	game.hero_visual_state = 0
	game._update_hero_animation()
	status.text = "QA düzeni sıfırlandı · oyuncu konumu ve hedef hazır"

func _set_death_test_health() -> void:
	game.call("_on_health_changed", 18.0, Vector2.LEFT)
	status.text = "QA · Can 18 · sıradaki düşman hamlesi gerçek ölüm animasyonunu doğrular"

func _trigger_combat_death() -> void:
	if not is_instance_valid(target): return
	qa_control_panel.visible = false
	status.visible = false
	perf_status.visible = false
	var death_spot := Vector2.ZERO
	for direction: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var candidate: Vector2 = game.player.global_position + direction.normalized() * float(game.dungeon.TILE)
		if game.dungeon.is_world_position_walkable(game.dungeon.to_local(candidate)) and game.dungeon.has_line_of_sight(game.dungeon.to_local(game.player.global_position), game.dungeon.to_local(candidate)):
			death_spot = candidate
			break
	if death_spot == Vector2.ZERO:
		status.text = "QA · Komşu geçerli hücre bulunamadı"
		return
	target.global_position = death_spot
	target.home_position = death_spot
	target.detection_range = 180.0
	target.attack_range = 78.0
	target.damage = 35.0
	target.telegraph_turns = 1
	target.windup = 1.0
	target.state = DungeonEnemy.State.ATTACK
	target.set_process(true)
	game.call("_rebuild_enemy_spatial_index")
	game.call("_on_health_changed", 18.0, Vector2.LEFT)
	game.call("_wait_turn")
	status.text = "QA · Gerçek düşman saldırısı ve ölüm akışı başladı"

func _set_size(value: float) -> void:
	game.hero_sprite.scale = Vector2.ONE * value
	game.hero_sprite.position = HERO_VISUAL_PROFILE.ROOT_OFFSET * game.hero_sprite.scale
	game.equipment_attachment.scale = game.hero_sprite.scale
	game.equipment_attachment.position = HERO_VISUAL_PROFILE.ROOT_OFFSET * game.hero_sprite.scale
	status.text = "Karakter görünür yüksekliği: yaklaşık %d px" % roundi(74.0 * value)

func _toggle_anchor() -> void:
	game.set_meta("stage43_force_debug", not bool(game.get_meta("stage43_force_debug", false)))
	game.queue_redraw()
	status.text = "F3 pivot/çarpışma/gölge sınırları: %s" % ("açık" if game.get_meta("stage43_force_debug") else "kapalı")

func _run_lifecycle_test() -> void:
	if not OS.is_debug_build(): return
	var before_static := Performance.get_monitor(Performance.MEMORY_STATIC)
	var before_nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var csv := FileAccess.open("user://stage_04_4_lifecycle.csv", FileAccess.WRITE)
	if csv == null:
		status.text = "Döngü testi kaydı açılamadı"
		return
	csv.store_line("cycle,static_mib,node_count,object_count")
	for cycle in range(1, 21):
		if is_instance_valid(game): game.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		game = MAIN_SCENE.instantiate()
		add_child(game)
		await get_tree().process_frame
		game.call("_start_run", 44000 + cycle)
		await get_tree().process_frame
		game.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		csv.store_line("%d,%.3f,%d,%d" % [cycle, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
		csv.flush()
	game = MAIN_SCENE.instantiate()
	add_child(game)
	await get_tree().process_frame
	game.call("_start_run", 43043)
	_prepare_target()
	csv.store_line("summary_before,%.3f,%d,%d" % [before_static / 1048576.0, before_nodes, int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	csv.store_line("summary_after,%.3f,%d,%d" % [Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT))])
	csv.close()
	status.text = "20 sahne yükleme/kapatma döngüsü tamamlandı · user://stage_04_4_lifecycle.csv"

func _select_weapon(label: String) -> void:
	if not is_instance_valid(target): return
	selected_weapon = label
	var definition_id: String = WEAPONS[label]
	GameState.unequip_slot("weapon")
	if not definition_id.is_empty():
		var instance_id := ""
		for item: Dictionary in GameState.run_data.get("inventory", []):
			if str(item.get("definition_id", "")) == definition_id:
				instance_id = str(item.get("instance_id", "")); break
		if instance_id.is_empty(): instance_id = GameState.add_item(definition_id)
		if instance_id.is_empty() or not GameState.equip_item(instance_id):
			status.text = "Ekipman yüklenemedi: " + label
			return
		if label == "KILIÇ":
			for item: Dictionary in GameState._equipment_catalog:
				if item.id == definition_id:
					item.tags.erase("heavy_melee")
					if not item.tags.has("sword"): item.tags.append("sword")
	_position_target_for_direction()
	game._refresh_ability_buttons()
	status.text = "Kuşanıldı: %s · Hedef uzaklığı %.0f px · düşmana dokun" % ["Silahsız" if label == "YUMRUK" else label, game.player.global_position.distance_to(target.global_position)]

func _select_direction(direction: String) -> void:
	selected_direction = direction
	# The QA-only direction control also selects the hero's real idle facing so
	# each authored runtime clip can be verified without advancing a turn.
	Engine.time_scale = 1.0
	game.navigation.cancel_movement()
	game.move_dir = Vector2.ZERO
	game.facing = DIRECTION_VECTORS.get(direction, Vector2.RIGHT).normalized()
	game.hero_visual_state = 0
	game._update_hero_animation()
	print("QA_IDLE_DIRECTION dir=%s animation=%s armed=%s position=%s turn=%d" % [direction, game.hero_sprite.animation, str(GameState.run_data.get("equipment", {}).get("weapon", "") != ""), str(game.player.global_position), game.turn_manager.action_number])
	_position_target_for_direction()
	status.text = "QA yön: %s · hedef %.0f px" % [direction.to_upper(), game.player.global_position.distance_to(target.global_position)]

func _position_target_for_direction() -> void:
	if not is_instance_valid(target): return
	if is_instance_valid(secondary_target): secondary_target.visible = false
	var vector: Vector2 = DIRECTION_VECTORS.get(selected_direction, Vector2.RIGHT)
	vector = vector.normalized()
	var reach := float(game.combat_controller.current_profile().get("range", 32.0)) + target.target_radius
	var tile := float(game.dungeon.TILE)
	var local_player: Vector2 = game.dungeon.to_local(game.player.global_position)
	var player_cell := Vector2i(floori(local_player.x / tile), floori(local_player.y / tile))
	# Place the fixture within each profile's actual attack envelope. The old
	# three-tile minimum forced unarmed tests to spend turns approaching and
	# made a nominal "attack" sample test movement instead.
	var minimum_radius := 1
	# Keep all fixture sprites below the on-screen QA panel so Android taps
	# address the enemy itself. Range maxima are covered separately by combat tests.
	var preferred_radius := clampi(roundi(reach * 0.78 / tile), minimum_radius, 6)
	var perpendicular := Vector2i(roundi(-vector.y), roundi(vector.x))
	var candidate_cells: Array[Vector2i] = []
	# Search the requested sector first, with one-tile lateral offsets so a wall
	# in the cardinal centerline does not leave the fixture at its old heading.
	for radius in range(preferred_radius, minimum_radius - 1, -1):
		for lateral in [0, 1, -1, 2, -2]:
			candidate_cells.append(player_cell + Vector2i(roundi(vector.x * radius), roundi(vector.y * radius)) + perpendicular * lateral)
	for cell in candidate_cells:
		var local_candidate := (Vector2(cell) + Vector2.ONE * 0.5) * tile
		var candidate: Vector2 = game.dungeon.to_global(local_candidate)
		if not game.dungeon.is_world_position_walkable(local_candidate): continue
		if not game.dungeon.has_line_of_sight(local_player, local_candidate): continue
		var delta: Vector2 = candidate - game.player.global_position
		var actual_direction := "e"
		var octant := wrapi(roundi(rad_to_deg(delta.angle()) / 45.0), -4, 4)
		actual_direction = ["e", "se", "s", "sw", "w", "nw", "n", "ne"][posmod(octant, 8)]
		if actual_direction != selected_direction: continue
		target.global_position = candidate
		target.home_position = candidate
		target.visible = true
		target._sync_record()
		var viewport_point: Vector2 = get_viewport().get_canvas_transform() * target.global_position
		print("QA_TARGET_SCREEN dir=%s world=(%.1f,%.1f) viewport=(%.1f,%.1f) viewport_size=(%.1f,%.1f)" % [selected_direction,target.global_position.x,target.global_position.y,viewport_point.x,viewport_point.y,get_viewport_rect().size.x,get_viewport_rect().size.y])
		return
	push_error("No accessible QA fixture position for direction %s" % selected_direction)

func _move_target_to_test_range(range_tiles: int) -> void:
	if not is_instance_valid(target): return
	var directions: Array[Vector2] = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2(1,1), Vector2(-1,1), Vector2(1,-1), Vector2(-1,-1)]
	for direction: Vector2 in directions:
		var destination: Vector2 = game.player.global_position + direction.normalized() * float(game.dungeon.TILE * range_tiles)
		if game.dungeon.is_world_position_walkable(game.dungeon.to_local(destination)) and game.dungeon.has_line_of_sight(game.dungeon.to_local(game.player.global_position), game.dungeon.to_local(destination)):
			target.global_position = destination
			target.home_position = destination
			target._sync_record()
			return

func _poll_qa_control() -> void:
	if not OS.is_debug_build(): return
	if qa_control_busy: return
	if qa_control_peer == null and qa_control_server.is_connection_available():
		qa_control_peer = qa_control_server.take_connection()
		qa_control_buffer = ""
	if qa_control_peer == null: return
	qa_control_peer.poll()
	if qa_control_peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		qa_control_peer = null
		return
	var available := qa_control_peer.get_available_bytes()
	if available <= 0: return
	qa_control_buffer += qa_control_peer.get_utf8_string(available)
	if not qa_control_buffer.contains("\n"): return
	var parsed: Variant = JSON.parse_string(qa_control_buffer.get_slice("\n", 0))
	var response: Dictionary = {"ok": false, "error": "invalid request"}
	if parsed is Dictionary:
		var request: Dictionary = parsed
		if str(request.get("command", "")) == "prepare":
			qa_control_busy = true
			response = await _qa_prepare_scenario(str(request.get("scenario", "")), int(request.get("iteration", 0)))
			qa_control_busy = false
		else:
			match str(request.get("command", "")):
				"status": response = _qa_status()
				"locomotion_start_stop":
					qa_control_busy = true
					response = await _qa_locomotion_start_stop(int(request.get("cycles", 100)))
					qa_control_busy = false
				"capture_scene": response = _prepare_scene_capture(str(request.get("name", "")))
				"set_stage05_floor":
					var requested_floor := clampi(int(request.get("floor",1)),1,5)
					if is_instance_valid(game):
						game.navigation.cancel_movement()
						game._clear_modal()
						game.paused = false
						game.floor_number = requested_floor
						GameState.run_data["floor"] = requested_floor
						game.call("_create_or_load_floor",requested_floor,false)
						game._refresh_combat_controls()
						game.game_camera.force_update_scroll()
						response = {"ok":true,"floor":requested_floor,"rooms":game.dungeon.rooms.size(),"props":game.dungeon.decorative_props.size(),"enemies":game.enemy_nodes.size(),"boss":str(game.floor_state.get("boss",{}).get("enemy_type",""))}
				"stage05_boss_fixture":
					if game.floor_number != 5: game.call("_create_or_load_floor",5,false)
					var boss: DungeonEnemy
					for enemy: DungeonEnemy in game.enemy_nodes:
						if bool(enemy.record.get("is_boss",false)): boss = enemy
						else: enemy.visible=false; enemy.set_process(false)
					if is_instance_valid(boss):
						game.enemy_nodes.clear(); game.enemy_nodes.append(boss); game.turn_manager.register_enemies(game.enemy_nodes)
						boss.health=180.0; boss.record["current_health"]=180.0; boss.telegraph_turns=0; boss.boss_attack_kind=""; boss.boss_marked_cells.clear(); boss._sync_record()
						var cell: Vector2i = game.dungeon.world_to_cell(game.dungeon.to_local(boss.global_position)) + Vector2i(0,1)
						if not game.dungeon.is_world_position_walkable(game.dungeon.cell_to_world_center(cell)): cell += Vector2i(1,0)
						game.player.global_position=game.dungeon.to_global(game.dungeon.cell_to_world_center(cell)); game.facing=Vector2.DOWN
						game._update_hero_animation(); game.game_camera.force_update_scroll()
						response={"ok":true,"boss":boss.record.get("enemy_id",""),"boss_position":[boss.global_position.x,boss.global_position.y],"player_position":[game.player.global_position.x,game.player.global_position.y],"health":boss.health}
					else: response={"ok":false,"error":"Floor 05 boss record missing"}
				"boss_status":
					var found: DungeonEnemy
					for enemy: DungeonEnemy in game.enemy_nodes:
						if bool(enemy.record.get("is_boss",false)): found=enemy
					if is_instance_valid(found): response={"ok":true,"health":found.health,"attack":found.boss_attack_kind,"telegraph":found.telegraph_turns,"marked":found.record.get("boss_marked_cells",[]),"player_hp":game.hp,"boss_position":[found.global_position.x,found.global_position.y],"player_position":[game.player.global_position.x,game.player.global_position.y]}
					else: response={"ok":false,"error":"no live boss"}
				"hide_qa_overlay":
					if is_instance_valid(qa_control_panel): qa_control_panel.hide()
					if is_instance_valid(status): status.hide()
					if is_instance_valid(perf_status): perf_status.hide()
					response = {"ok":true}
				"stage05_prop_positions":
					var landmarks: Array[Dictionary] = []
					for prop: Dictionary in game.dungeon.decorative_props:
						var rect: Rect2 = prop.get("rect",Rect2())
						landmarks.append({"path":str((prop.get("texture") as Texture2D).resource_path) if prop.get("texture") is Texture2D else "","world_rect":[rect.position.x,rect.position.y,rect.size.x,rect.size.y],"screen_origin":_project_world(game.dungeon.to_global(rect.position))})
					response = {"ok":true,"room":[game.dungeon.rooms[0].position.x,game.dungeon.rooms[0].position.y,game.dungeon.rooms[0].size.x,game.dungeon.rooms[0].size.y],"player":_vec(game.player.global_position),"landmarks":landmarks}
				"stage05_hide_fog":
					if is_instance_valid(game.fog_overlay): game.fog_overlay.hide()
					response = {"ok":true}
				"stage05_hide_backdrop":
					if is_instance_valid(game.game_backdrop_layer): game.game_backdrop_layer.hide()
					response = {"ok":true}
				"stage05_hide_hud":
					if is_instance_valid(game.hud): game.hud.hide()
					response = {"ok":true}
				"stage05_lighting_off":
					for light: PointLight2D in game.torch_lights: light.visible=false
					response = {"ok":true}
				"stage05_lighting_on":
					for light: PointLight2D in game.torch_lights: light.visible=true
					response = {"ok":true}
				"stage05_normal_time":
					Engine.time_scale=1.0
					response = {"ok":true}
				"pose": response = _prepare_pose(str(request.get("name", "")))
				"set_zoom":
					game._apply_camera_columns(float(request.get("columns",10.0)),true)
					response = {"ok":true,"camera_columns":game._current_camera_columns(),"camera_setting":float(GameState.settings.get("camera_columns",10.0))}
				"spawn_video_item":
					var player_cell: Vector2i = game.dungeon.world_to_cell(game.player.global_position)
					var item_cell: Vector2i = player_cell + Vector2i(int(request.get("dx",1)),int(request.get("dy",0)))
					if not game.dungeon.floors.has(item_cell): item_cell = player_cell + Vector2i(0,1)
					var item_world: Vector2 = game.dungeon.cell_to_world_center(item_cell)
					game.call("_spawn_pickup", {"definition_id":"moonlight_sword","loot_id":"QA_VIDEO_LOOT_%d" % Time.get_ticks_msec(),"position":_vec(item_world),"collected":false})
					response = {"ok":true,"cell":[item_cell.x,item_cell.y],"position":_vec(item_world),"project":_project_world(item_world)}
				"walkable_neighbors":
					var origin_cell: Vector2i = game.dungeon.world_to_cell(game.player.global_position)
					var neighbors: Array[Dictionary] = []
					for step: Vector2i in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i(1,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(-1,-1)]:
						var destination_cell: Vector2i = origin_cell + step
						if game.dungeon.can_step_between_cells(origin_cell,destination_cell): neighbors.append({"cell":[destination_cell.x,destination_cell.y],"world":_vec(game.dungeon.cell_to_world_center(destination_cell))})
					response = {"ok":true,"neighbors":neighbors}
				"project":
					var world := Vector2(float(request.get("x", 0.0)), float(request.get("y", 0.0)))
					var point: Vector2 = get_viewport().get_canvas_transform() * world
					response = {"ok": true, "x": point.x, "y": point.y, "viewport_w": get_viewport_rect().size.x, "viewport_h": get_viewport_rect().size.y}
				"project_points":
					var projected: Array[Dictionary] = []
					for item: Variant in request.get("points", []):
						if not item is Array or item.size() < 2: continue
						var world := Vector2(float(item[0]), float(item[1]))
						var point: Vector2 = get_viewport().get_canvas_transform() * world
						projected.append({"x":point.x,"y":point.y})
					response = {"ok":true,"points":projected,"viewport_w":get_viewport_rect().size.x,"viewport_h":get_viewport_rect().size.y}
				"walk_to":
					var destination := Vector2(float(request.get("x",0.0)),float(request.get("y",0.0)))
					var path: PackedVector2Array = game.navigation.calculate_path(destination)
					game.combat_controller.clear_target()
					game.auto_walk = game.navigation.request_move_to(destination)
					game._continue_auto_walk()
					response = {"ok":game.auto_walk,"destination":_vec(destination),"steps":path.size()}
				"face":
					var direction := str(request.get("direction","s"))
					game.navigation.cancel_movement()
					game.move_dir = Vector2.ZERO
					game.facing = DIRECTION_VECTORS.get(direction,Vector2.DOWN).normalized()
					game.hero_visual_state = 0
					game.hero_animation_controller.finish_action()
					game._update_hero_animation()
					response = {"ok":true,"direction":direction,"animation":game.hero_sprite.animation,"position":_vec(game.player.global_position)}
				"attack_direction":
					var direction := str(request.get("direction","s"))
					_select_direction(direction)
					if bool(request.get("perform", false)) and is_instance_valid(target):
						game.combat_controller.select_target(target)
						game._attack()
					var point := _project_world(target.global_position)
					response = {"ok":true,"direction":direction,"target":_vec(target.global_position),"project_target":point,"player":_vec(game.player.global_position),"range":float(game.combat_controller.current_profile().get("range",32.0)),"animation":game.hero_sprite.animation}
				"death_combat":
					if is_instance_valid(target):
						var death_spot := Vector2.ZERO
						for direction: Vector2 in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP,Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]:
							var candidate: Vector2 = game.player.global_position + direction.normalized() * float(game.dungeon.TILE)
							if game.dungeon.is_world_position_walkable(game.dungeon.to_local(candidate)) and game.dungeon.has_line_of_sight(game.dungeon.to_local(game.player.global_position),game.dungeon.to_local(candidate)):
								death_spot = candidate
								break
						if death_spot != Vector2.ZERO:
							target.global_position = death_spot
							target.home_position = death_spot
							target.detection_range = 180.0
							target.attack_range = 78.0
							target.damage = 35.0
							target.telegraph_turns = 1
							target.windup = 1.0
							target.state = DungeonEnemy.State.ATTACK
							target.set_process(true)
							game.call("_rebuild_enemy_spatial_index")
							game.call("_on_health_changed",18.0,Vector2.LEFT)
							game.call("_wait_turn")
							response = {"ok":true,"method":"enemy_turn_damage","target":_vec(death_spot),"prepared_health":game.hp}
						else:
							response = {"ok":false,"error":"no adjacent walkable combat cell"}
					else:
						response = {"ok":false,"error":"combat target unavailable"}
				"dash":
					var direction := str(request.get("direction", "e"))
					game.facing = DIRECTION_VECTORS.get(direction, Vector2.RIGHT).normalized()
					game.dash_cooldown = 0.0
					game._dash()
					response = {"ok":true,"direction":direction,"position":_vec(game.player.global_position),"animation":game.hero_sprite.animation}
				"weapon":
					var label := str(request.get("weapon", "YUMRUK"))
					if label in WEAPONS and is_instance_valid(target): _select_weapon(label)
					response = {"ok":label in WEAPONS,"weapon":label,"profile":game.combat_controller.current_profile()}
				"wall_attack_check":
					var wall_target := qa_enemy_a
					if is_instance_valid(wall_target): game.combat_controller.select_target(wall_target)
					var visible: bool = is_instance_valid(wall_target) and game.dungeon.has_line_of_sight(game.dungeon.to_local(game.player.global_position), game.dungeon.to_local(wall_target.global_position))
					var can_attack: bool = is_instance_valid(wall_target) and game.combat_controller.in_attack_range()
					response = {"ok":is_instance_valid(wall_target) and not visible and not can_attack,"visible":visible,"can_attack":can_attack,"target":_vec(wall_target.global_position) if is_instance_valid(wall_target) else []}
				"obstacle_course":
					for y in range(38, 55): game.dungeon.floors.erase(Vector2i(47, y))
					game.dungeon.floors[Vector2i(47, 54)] = true
					game.dungeon._bake_map_texture()
					var start_world := _cell_to_world(Vector2i(42, 45))
					game.player.global_position = start_world
					qa_fixture_origin = start_world
					game.navigation.cancel_movement()
					game._rebuild_enemy_spatial_index()
					var route: PackedVector2Array = game.navigation.calculate_path(_cell_to_world(Vector2i(52, 45)))
					response = {"ok":route.size() > 10,"steps":route.size(),"start":_vec(start_world),"destination":_vec(_cell_to_world(Vector2i(52,45))),"wall_gap":_vec(_cell_to_world(Vector2i(47,54)))}
				"enemy_motion_fixture":
					var motion_enemy := qa_enemy_a
					var enemy_world := _cell_to_world(Vector2i(57, 45))
					if is_instance_valid(motion_enemy):
						motion_enemy.global_position = enemy_world; motion_enemy.home_position = enemy_world; motion_enemy.visible = true; motion_enemy.set_process(true); motion_enemy.detection_range = 0.0
						if not game.enemy_nodes.has(motion_enemy): game.enemy_nodes.append(motion_enemy)
						game._rebuild_enemy_spatial_index(); game.turn_manager.register_enemies(game.enemy_nodes)
					response = {"ok":is_instance_valid(motion_enemy),"position":_vec(enemy_world)}
				"escape_target":
					var direction := str(request.get("direction","s"))
					var vector: Vector2 = DIRECTION_VECTORS.get(direction,Vector2.DOWN)
					var cell := _world_to_cell(game.player.global_position) + Vector2i(roundi(vector.x),roundi(vector.y))
					var world := _cell_to_world(cell)
					var point := _project_world(world)
					response = {"ok":game.dungeon.can_step_between_cells(_world_to_cell(game.player.global_position),cell),"direction":direction,"target":_vec(world),"project_target":point,"player":_vec(game.player.global_position)}
				"event":
					qa_event = str(request.get("name", "event"))
					qa_event_started_msec = Time.get_ticks_msec()
					response = {"ok": true}
				"occupy":
					var cell := Vector2i(int(request.get("cell_x",0)), int(request.get("cell_y",0)))
					var world := _cell_to_world(cell)
					if is_instance_valid(qa_enemy_b):
						qa_enemy_b.global_position = world
						qa_enemy_b.home_position = world
						qa_enemy_b._sync_record()
						response = {"ok":true,"enemy_id":str(qa_enemy_b.record.get("enemy_id","")),"world":_vec(world)}
					else: response = {"ok":false,"error":"secondary enemy unavailable"}
				"kill_a":
					if is_instance_valid(qa_enemy_a):
						var dead_enemy := qa_enemy_a
						dead_enemy.take_damage(2000000.0)
						qa_enemy_pool.erase(dead_enemy)
						qa_enemy_a = null
					response = {"ok":true,"killed":not is_instance_valid(qa_enemy_a)}
				"place_item":
					if is_instance_valid(qa_enemy_a):
						var loot_direction := (qa_enemy_a.global_position - qa_fixture_origin).normalized()
						var loot_position: Vector2 = qa_enemy_a.global_position + loot_direction * 24.0
						game.call("_spawn_pickup", {"definition_id":"moonlight_sword", "loot_id":"QA_ITEM_%s_%02d" % [qa_scenario,qa_iteration], "position":[loot_position.x,loot_position.y], "collected":false})
						response = {"ok":true,"world":_vec(loot_position)}
					else: response = {"ok":false,"error":"target unavailable"}
	qa_control_peer.put_data((JSON.stringify(response) + "\n").to_utf8_buffer())
	qa_control_peer.disconnect_from_host()
	qa_control_peer = null
	qa_control_buffer = ""

func _qa_locomotion_start_stop(cycles: int) -> Dictionary:
	if not is_instance_valid(game) or not is_instance_valid(game.hero_sprite): return {"ok":false,"error":"hero unavailable"}
	cycles = clampi(cycles, 1, 100)
	if is_instance_valid(qa_control_panel): qa_control_panel.hide()
	if is_instance_valid(status): status.hide()
	if is_instance_valid(perf_status): perf_status.hide()
	Engine.time_scale = 1.0
	game.navigation.cancel_movement()
	game.auto_walk = false
	game.attack_after_approach = false
	var origin: Vector2 = game.player.global_position
	var starting_turn: int = game.turn_manager.action_number
	var fixed_scale: Vector2 = game.hero_sprite.scale
	var samples: Array[Dictionary] = []
	var directions: Array[String] = ["n","ne","e","se","s","sw","w","nw"]
	for cycle in range(cycles):
		var direction: String = directions[cycle % directions.size()]
		var run_cycle := cycle % 3 == 2
		game.facing = DIRECTION_VECTORS[direction].normalized()
		game.move_dir = game.facing
		game.dash_time = 0.2 if run_cycle else 0.0
		if run_cycle:
			game.hero_animation_controller.play_run(direction)
		else:
			game._update_hero_animation()
		await get_tree().create_timer(0.08).timeout
		var moving_animation := str(game.hero_sprite.animation)
		game.dash_time = 0.0
		game.move_dir = Vector2.ZERO
		game.hero_visual_state = 0
		game._update_hero_animation()
		await get_tree().create_timer(0.08).timeout
		var idle_animation := str(game.hero_sprite.animation)
		var sample := {"cycle":cycle+1,"direction":direction,"moving":moving_animation,"motion":"run" if run_cycle else "walk","idle":idle_animation,"scale_x":game.hero_sprite.scale.x,"scale_y":game.hero_sprite.scale.y,"turn":game.turn_manager.action_number,"root_error":game.player.global_position.distance_to(origin)}
		samples.append(sample)
		if game.hero_sprite.scale != fixed_scale or game.turn_manager.action_number != starting_turn or game.player.global_position.distance_to(origin) > 0.01:
			return {"ok":false,"failed_at":cycle+1,"sample":sample,"fixed_scale":_vec(fixed_scale)}
	game.move_dir = Vector2.ZERO
	game.hero_visual_state = 0
	game._update_hero_animation()
	qa_event = "100_locomotion_start_stop_complete"
	qa_event_started_msec = Time.get_ticks_msec()
	print("QA_LOCOMOTION_START_STOP cycles=%d directions=8 root_locked=true turns_unchanged=true scale=(%.3f,%.3f)" % [cycles,fixed_scale.x,fixed_scale.y])
	return {"ok":true,"cycles":cycles,"directions":directions,"scale":_vec(fixed_scale),"turns_unchanged":game.turn_manager.action_number==starting_turn,"root_locked":game.player.global_position.distance_to(origin)<=0.01,"samples":samples}

func _qa_prepare_scenario(scenario: String, iteration: int) -> Dictionary:
	if not is_instance_valid(game) or not OS.is_debug_build(): return {"ok": false, "error": "debug game scene unavailable"}
	if game.attack_action_active: game.call("_complete_basic_attack_action")
	qa_scenario = scenario
	qa_iteration = iteration
	qa_last_tapped_enemy_id = ""
	qa_touch_count = 0
	qa_touch_history.clear()
	qa_event = "fixture_setup"
	qa_event_started_msec = Time.get_ticks_msec()
	if qa_control_panel != null: qa_control_panel.hide()
	if is_instance_valid(status): status.hide()
	if is_instance_valid(perf_status): perf_status.hide()
	game.navigation.cancel_movement()
	game.combat_controller.clear_target()
	game.pending_player_command.clear()
	game.auto_walk = false
	game.attack_after_approach = false
	game.manual_escape_step = false
	game.move_dir = Vector2.ZERO
	game.stairs_requested = false
	game.paused = false
	game.game_over = false
	game.running = true
	game.turn_manager.reset_floor_queue()
	game.turn_manager.action_number = 0
	game.turn_manager.state = LAGTurnManager.State.WAITING_FOR_PLAYER
	for pickup: Node2D in game.loot_nodes.duplicate():
		if str(pickup.get("loot_id")).begins_with("QA_ITEM_"):
			game.loot_nodes.erase(pickup)
			pickup.queue_free()
	qa_fixture_origin = _qa_pick_origin(iteration, scenario == "corridor_retreat")
	if qa_fixture_origin == Vector2.ZERO: return {"ok": false, "error": "no valid starting cell"}
	game.player.global_position = qa_fixture_origin
	qa_start_position = qa_fixture_origin
	var qa_camera := game.player.get_node_or_null("Camera2D") as Camera2D
	if qa_camera == null:
		for camera_node: Node in game.player.find_children("*", "Camera2D", true, false):
			if camera_node is Camera2D:
				qa_camera = camera_node as Camera2D
				break
	if qa_camera == null: qa_camera = game.get_viewport().get_camera_2d()
	if qa_camera != null:
		qa_camera.position_smoothing_enabled = false
		qa_camera.reset_smoothing()
		qa_camera.force_update_scroll()
	var active: Array[DungeonEnemy] = []
	for candidate: Variant in [qa_enemy_a, qa_enemy_b, qa_enemy_c]:
		if is_instance_valid(candidate) and candidate is DungeonEnemy and not active.has(candidate): active.append(candidate as DungeonEnemy)
	for enemy: DungeonEnemy in qa_enemy_pool:
		if active.size() >= 3: break
		if is_instance_valid(enemy) and not active.has(enemy): active.append(enemy)
	if active.size() >= 3:
		qa_enemy_a = active[0]; qa_enemy_b = active[1]; qa_enemy_c = active[2]
		game.enemy_nodes.clear(); game.enemy_nodes.append_array(active)
	if not is_instance_valid(qa_enemy_a) or not is_instance_valid(qa_enemy_b) or not is_instance_valid(qa_enemy_c):
		return {"ok": false, "error": "three production enemy nodes unavailable"}
	for candidate: Variant in [qa_enemy_a, qa_enemy_b, qa_enemy_c]:
		if is_instance_valid(candidate) and candidate is DungeonEnemy: _reset_qa_enemy(candidate as DungeonEnemy)
	var weapon := "bow" if scenario == "ranged_attack_then_retreat" else "unarmed"
	_select_weapon("YAY" if weapon == "bow" else "YUMRUK")
	var a_offset: Vector2i = [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][posmod(iteration,4)]
	var b_offset: Vector2i = [Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT][posmod(iteration,4)]
	var c_offset: Vector2i = [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN][posmod(iteration,4)]
	var a_radius := 1
	if scenario in ["escape_during_approach", "enemy_dies_during_approach", "walk_to_attack_transition"]: a_radius = 6
	if scenario == "ranged_attack_then_retreat": a_radius = 7
	if scenario == "select_enemy_through_wall":
		# Some otherwise valid origins have no nearby LOS-blocked floor cell
		# with a navigable route. Retry different real map origins rather than
		# treating fixture scarcity as a gameplay failure.
		var wall_target := _qa_find_wall_enemy(qa_fixture_origin)
		var origin_attempt := 0
		while wall_target == Vector2.ZERO and origin_attempt < 32:
			origin_attempt += 1
			var alternate_origin := _qa_pick_origin(iteration + origin_attempt, false)
			if alternate_origin == Vector2.ZERO or alternate_origin == qa_fixture_origin: continue
			qa_fixture_origin = alternate_origin
			game.player.global_position = qa_fixture_origin
			qa_start_position = qa_fixture_origin
			wall_target = _qa_find_wall_enemy(qa_fixture_origin)
		if wall_target == Vector2.ZERO:
			return {"ok": false, "error": "no navigable wall-blocked target after 32 valid origins"}
	var a_pos := _qa_find_wall_enemy(qa_fixture_origin) if scenario == "select_enemy_through_wall" else _qa_find_enemy_cell(qa_fixture_origin, a_offset, a_radius, false)
	var b_radius := 1 if scenario == "switch_enemy_target" else 2
	var c_radius := 1 if scenario == "escape_between_three_enemies" else 2
	var b_pos := _qa_find_enemy_cell(qa_fixture_origin, b_offset, b_radius, false)
	var c_pos := _qa_find_enemy_cell(qa_fixture_origin, c_offset, c_radius, false)
	if a_pos == Vector2.ZERO or b_pos == Vector2.ZERO or c_pos == Vector2.ZERO or a_pos.distance_to(b_pos) < 26.0 or a_pos.distance_to(c_pos) < 26.0 or b_pos.distance_to(c_pos) < 26.0:
		return {"ok": false, "error": "unable to place separated enemy fixtures a=%s b=%s c=%s" % [str(a_pos),str(b_pos),str(c_pos)]}
	qa_enemy_a.global_position = a_pos; qa_enemy_a.home_position = a_pos; qa_enemy_a._sync_record()
	qa_enemy_b.global_position = b_pos; qa_enemy_b.home_position = b_pos; qa_enemy_b._sync_record()
	qa_enemy_c.global_position = c_pos; qa_enemy_c.home_position = c_pos; qa_enemy_c._sync_record()
	qa_enemy_a.visible = true; qa_enemy_b.visible = true; qa_enemy_c.visible = true
	if qa_enemy_a.global_position.distance_to(qa_enemy_b.global_position) < 26.0 or qa_enemy_a.global_position.distance_to(qa_enemy_c.global_position) < 26.0 or qa_enemy_b.global_position.distance_to(qa_enemy_c.global_position) < 26.0:
		return {"ok":false,"error":"enemy placements overlap"}
	if scenario == "enemy_near_item_selection":
		game.call("_spawn_pickup", {"definition_id":"moonlight_sword", "loot_id":"QA_ITEM_%s_%02d" % [scenario,iteration], "position":[a_pos.x+20.0,a_pos.y], "collected":false})
	game.call("_rebuild_enemy_spatial_index")
	game.turn_manager.register_enemies([qa_enemy_a, qa_enemy_b, qa_enemy_c])
	if scenario == "tile_center_automation":
		game.enemy_nodes.clear()
		for enemy: Variant in [qa_enemy_a,qa_enemy_b,qa_enemy_c]:
			if is_instance_valid(enemy): enemy.visible = false; enemy.set_process(false)
		game._rebuild_enemy_spatial_index()
		game.turn_manager.register_enemies([])
	if scenario == "long_motion_automation":
		var motion_room := Rect2i(Vector2i(30, 30), Vector2i(32, 40))
		game.dungeon.floors.clear()
		game.dungeon.rooms.clear()
		game.dungeon.rooms.append(motion_room)
		game.dungeon.room_centers.clear()
		game.dungeon.room_centers.append(game.dungeon.cell_to_world_center(motion_room.position + motion_room.size / 2))
		game.dungeon.corridors.clear()
		game.dungeon.trap_cells.clear()
		game.dungeon._carve_rect(motion_room)
		game.dungeon._bake_map_texture()
		qa_fixture_origin = _cell_to_world(Vector2i(34, 45))
		game.player.global_position = qa_fixture_origin
		game.enemy_nodes.clear()
		for enemy: Variant in [qa_enemy_a,qa_enemy_b,qa_enemy_c]:
			if is_instance_valid(enemy): enemy.visible = false; enemy.set_process(false)
		game._rebuild_enemy_spatial_index()
		game.turn_manager.register_enemies([])
	game.facing = Vector2.RIGHT
	game.hero_animation_controller.finish_action()
	game.hero_visual_state = 0
	game._update_hero_animation()
	await get_tree().process_frame
	await get_tree().process_frame
	if qa_camera != null:
		qa_camera.make_current()
		qa_camera.global_position = qa_fixture_origin
		qa_camera.reset_smoothing()
		await get_tree().physics_frame
		qa_camera.force_update_scroll()
		await get_tree().process_frame
		qa_camera.force_update_scroll()
	qa_event = "await_touch"
	qa_event_started_msec = Time.get_ticks_msec()
	qa_move_targets.clear()
	var center_cells: Array[Array] = []
	if scenario == "tile_center_automation":
		Engine.time_scale = 1.0
		var room_index: int = game.dungeon.room_index_at(game.dungeon.to_local(qa_fixture_origin))
		if room_index < 0: return {"ok":false,"error":"tile automation origin is outside a room"}
		var room: Rect2i = game.dungeon.rooms[room_index]
		for row in range(10):
			var columns: Array[int] = []
			for column in range(10): columns.append(column)
			if row % 2 == 1: columns.reverse()
			for column in columns:
				var cell := room.position + Vector2i(2 + column, 2 + row)
				if not game.dungeon.is_world_position_walkable(_cell_to_world(cell)): continue
				center_cells.append([cell.x,cell.y])
		if center_cells.size() != 100: return {"ok":false,"error":"room does not provide 100 walkable center-test cells","count":center_cells.size()}
	var escape_world := _qa_escape_position(a_pos)
	var opposite_world := _qa_move_position(Vector2.LEFT * 2.0)
	var walk_world := _qa_move_position(Vector2.RIGHT * 2.0)
	var corridor_world := _qa_move_position(Vector2.LEFT * 3.0)
	var rapid_first_world := _qa_move_position(Vector2.UP * 3.0)
	var rapid_last_world := _qa_move_position(Vector2.DOWN * 3.0)
	return {"ok": true, "scenario": scenario, "iteration": iteration, "origin": _vec(qa_fixture_origin), "center_cells":center_cells, "a": _vec(a_pos), "b": _vec(b_pos), "c": _vec(c_pos), "escape_world":_vec(escape_world), "opposite_world":_vec(opposite_world), "walk_world":_vec(walk_world), "corridor_world":_vec(corridor_world), "rapid_first_world":_vec(rapid_first_world), "rapid_last_world":_vec(rapid_last_world), "rapid_last_cell":_vec(Vector2(_world_to_cell(rapid_last_world))), "target_a": str(qa_enemy_a.record.get("enemy_id", "")), "target_b": str(qa_enemy_b.record.get("enemy_id", "")), "project_a": _project_world(a_pos), "project_player": _project_world(game.player.global_position), "camera_position":_vec(qa_camera.global_position) if qa_camera != null else [], "camera_center":_vec(qa_camera.get_screen_center_position()) if qa_camera != null else [], "camera_current":qa_camera.is_current() if qa_camera != null else false, "project_b": _project_world(b_pos), "escape": _vec(escape_world), "project_escape": _project_world(escape_world), "project_opposite": _project_world(opposite_world), "project_walk": _project_world(walk_world), "project_corridor": _project_world(corridor_world), "project_rapid_first": _project_world(rapid_first_world), "project_rapid_last": _project_world(rapid_last_world), "los_a": game.dungeon.has_line_of_sight(game.dungeon.to_local(qa_fixture_origin), game.dungeon.to_local(a_pos)), "weapon": weapon, "viewport_w": get_viewport_rect().size.x, "viewport_h": get_viewport_rect().size.y}

func _reset_qa_enemy(enemy: DungeonEnemy) -> void:
	enemy.dead = false; enemy.health = 1000000.0; enemy.telegraph_turns = 0; enemy.windup = 0.0
	enemy.detection_range = 0.0; enemy.attack_range = 62.0; enemy.damage = 18.0; enemy.state = DungeonEnemy.State.IDLE; enemy.visible = true; enemy.set_process(true)
	enemy.record["maximum_health"] = 1000000.0; enemy.record["current_health"] = 1000000.0; enemy.record["is_alive"] = true; enemy.record["telegraph_turns"] = 0
	enemy._sync_record()

func _qa_pick_origin(iteration: int, corridor_only: bool = false) -> Vector2:
	var choices: Array[Vector2] = []
	if corridor_only:
		for key: Variant in game.dungeon.floors:
			if not key is Vector2i: continue
			var cell: Vector2i = key
			if not _qa_cell_open(cell): continue
			var degree := 0
			for direction: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if game.dungeon.is_world_walkable(Vector2(cell+direction)*float(game.dungeon.TILE)+Vector2.ONE*16.0): degree += 1
			if degree == 2: choices.append(_cell_to_world(cell))
		if not choices.is_empty(): return choices[posmod(iteration*7+3,choices.size())]
	for room: Rect2i in game.dungeon.rooms:
		var center := room.position + room.size / 2
		for offset: Vector2i in [Vector2i.ZERO,Vector2i(3,0),Vector2i(-3,0),Vector2i(0,3),Vector2i(0,-3)]:
			var cell := center + offset
			if not _qa_cell_open(cell): continue
			var world := _cell_to_world(cell)
			var spaced := true
			for prior: Vector2 in choices:
				if prior.distance_to(world) < float(game.dungeon.TILE)*2.0: spaced = false
			if spaced: choices.append(world)
	if choices.is_empty(): return qa_start_position
	return choices[posmod(iteration + 3, choices.size())]

func _qa_cell_open(cell: Vector2i) -> bool:
	for offset: Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		if not game.dungeon.is_world_position_walkable(game.dungeon.to_local(_cell_to_world(cell + offset))): return false
	return true

func _qa_find_enemy_cell(origin: Vector2, direction: Vector2i, radius: int, wall_required: bool) -> Vector2:
	var base := _world_to_cell(origin) + direction * radius
	for ring in range(0,5):
		for y in range(-ring,ring+1):
			for x in range(-ring,ring+1):
				if ring > 0 and maxi(absi(x),absi(y)) != ring: continue
				var cell := base + Vector2i(x,y)
				if not _qa_cell_open(cell): continue
				var world := _cell_to_world(cell)
				if world.distance_to(origin) < 18.0: continue
				if game.navigation.calculate_path(world).is_empty(): continue
				var local_origin: Vector2 = game.dungeon.to_local(origin); var local_world: Vector2 = game.dungeon.to_local(world)
				var los: bool = game.dungeon.has_line_of_sight(local_origin,local_world)
				if wall_required == los: continue
				return world
	return Vector2.ZERO

func _qa_move_position(offset: Vector2) -> Vector2:
	var origin_cell := _world_to_cell(qa_fixture_origin)
	var direction := Vector2i(signi(roundi(offset.x)),signi(roundi(offset.y)))
	if direction == Vector2i.ZERO: direction = Vector2i.LEFT
	var distance := maxi(1,roundi(offset.length()))
	var around: Array[Vector2i] = [direction, Vector2i(direction.y,-direction.x), Vector2i(-direction.y,direction.x), -direction, Vector2i(direction.x+direction.y,direction.y-direction.x),Vector2i(direction.x-direction.y,direction.y+direction.x)]
	for index in range(around.size()): around[index] = Vector2i(signi(around[index].x),signi(around[index].y))
	var candidates: Array[Vector2i] = []
	for radius in range(distance, distance+3):
		for candidate: Vector2i in around: candidates.append(origin_cell+candidate*radius)
	for cell: Vector2i in candidates:
		var world := _cell_to_world(cell)
		if not _qa_cell_open(cell) or _enemy_occupies_qa(cell): continue
		if world.distance_to(qa_fixture_origin) < 25.0 or qa_move_targets.has(world): continue
		var too_close := false
		for candidate: Variant in [qa_enemy_a,qa_enemy_b,qa_enemy_c]:
			if is_instance_valid(candidate) and candidate is DungeonEnemy:
				var enemy := candidate as DungeonEnemy
				if world.distance_to(enemy.global_position) <= enemy.target_radius + 10.0: too_close = true
		if too_close: continue
		var path: PackedVector2Array = game.navigation.calculate_path(world)
		if path.is_empty(): continue
		var first_step := 0
		while first_step < path.size() and path[first_step].distance_to(qa_fixture_origin) <= 5.0: first_step += 1
		if first_step < path.size() and _enemy_occupies_qa(_world_to_cell(path[first_step])): continue
		qa_move_targets.append(world)
		return world
	return qa_fixture_origin

func _qa_escape_position(enemy_position: Vector2) -> Vector2:
	return _qa_move_position((qa_fixture_origin-enemy_position).normalized()*3.0)

func _qa_find_wall_enemy(origin: Vector2) -> Vector2:
	var candidates: Array[Dictionary] = []
	for key: Variant in game.dungeon.floors:
		if not key is Vector2i: continue
		var cell: Vector2i = key
		if not _qa_cell_open(cell): continue
		var world := _cell_to_world(cell)
		var distance := world.distance_to(origin)
		if distance < float(game.dungeon.TILE)*3.0 or distance > float(game.dungeon.TILE)*18.0: continue
		if game.dungeon.has_line_of_sight(game.dungeon.to_local(origin),game.dungeon.to_local(world)): continue
		candidates.append({"position":world,"distance":distance})
	candidates.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return float(left.distance) < float(right.distance))
	for candidate: Dictionary in candidates:
		var world: Vector2 = candidate.position
		if not game.navigation.calculate_path(world).is_empty(): return world
	return Vector2.ZERO

func _enemy_occupies_qa(cell: Vector2i) -> bool:
	var world := _cell_to_world(cell)
	for candidate: Variant in [qa_enemy_a,qa_enemy_b,qa_enemy_c]:
		if is_instance_valid(candidate) and candidate is DungeonEnemy:
			var enemy := candidate as DungeonEnemy
			if not enemy.dead and enemy.global_position.distance_to(world) < 24.0: return true
	return false

func _world_to_cell(world: Vector2) -> Vector2i:
	var local: Vector2 = game.dungeon.to_local(world)
	return Vector2i(floori(local.x/float(game.dungeon.TILE)),floori(local.y/float(game.dungeon.TILE)))

func _cell_to_world(cell: Vector2i) -> Vector2:
	return game.dungeon.to_global((Vector2(cell)+Vector2.ONE*0.5)*float(game.dungeon.TILE))

func _vec(value: Vector2) -> Array: return [value.x,value.y]

func _project_world(world: Vector2) -> Dictionary:
	var point: Vector2 = get_viewport().get_canvas_transform()*world
	return {"x":point.x,"y":point.y}

func _qa_status() -> Dictionary:
	var enemies: Array[Dictionary] = []
	for candidate: Variant in [qa_enemy_a,qa_enemy_b,qa_enemy_c]:
		if is_instance_valid(candidate) and candidate is DungeonEnemy:
			var enemy := candidate as DungeonEnemy
			enemies.append({"id":str(enemy.record.get("enemy_id","")),"alive":not enemy.dead,"hp":enemy.health,"position":_vec(enemy.global_position),"cell":_vec(Vector2(_world_to_cell(enemy.global_position)))})
	var selected_id := str(game.combat_controller.selected_enemy_id) if is_instance_valid(game.combat_controller) else ""
	var center: Vector2 = game.dungeon.to_global(game.dungeon.cell_to_world_center(game.dungeon.world_to_cell(game.dungeon.to_local(game.player.global_position))))
	return {"ok":true,"scenario":qa_scenario,"iteration":qa_iteration,"event":qa_event,"event_elapsed_ms":Time.get_ticks_msec()-qa_event_started_msec,"position":_vec(game.player.global_position),"cell":_vec(Vector2(_world_to_cell(game.player.global_position))),"center_error":game.player.global_position.distance_to(center),"facing":_vec(game.facing),"target_id":selected_id,"last_tapped_enemy_id":qa_last_tapped_enemy_id,"touch_count":qa_touch_count,"touch_history":qa_touch_history.duplicate(true),"attack_target":str(game.pending_attack_enemy.record.get("enemy_id","") if is_instance_valid(game.pending_attack_enemy) else ""),"animation":str(game.hero_sprite.animation),"frame":game.hero_sprite.frame,"move_dir":_vec(game.move_dir),"nav_active":game.navigation.active,"auto_walk":game.auto_walk,"attack_approach":game.attack_after_approach,"attack_active":game.attack_action_active,"turn_state":str(game.turn_manager.state),"turn_number":game.turn_manager.action_number,"pending_kind":str(game.pending_player_command.get("kind","")),"pending_enemy_id":str(game.pending_player_command.get("enemy_id","")),"player_hp":game.hp,"game_over":game.game_over,"living_save":GameState.has_living_run(),"history_count":(GameState.permanent.get("history",[]) as Array).size(),"enemies":enemies,"live_pickups":game.loot_nodes.size(),"viewport_w":get_viewport_rect().size.x,"viewport_h":get_viewport_rect().size.y,"camera_columns":game._current_camera_columns(),"camera_zoom":_vec(game.game_camera.zoom),"camera_setting":float(GameState.settings.get("camera_columns",10.0))}

func _prepare_scene_capture(scene_name: String) -> Dictionary:
	print("QA_CAPTURE_BEGIN scene=" + scene_name)
	if not is_instance_valid(game): return {"ok":false,"error":"game unavailable"}
	if not is_instance_valid(qa_enemy_a) and is_instance_valid(target): qa_enemy_a = target
	game.navigation.cancel_movement()
	game.auto_walk = false
	game.move_dir = Vector2.ZERO
	game.combat_controller.clear_target()
	game.paused = false
	game.game_over = false
	game._apply_camera_columns(10.0, false)
	for enemy: Variant in game.enemy_nodes:
		if is_instance_valid(enemy): enemy.visible = false; enemy.set_process(false)
	var cell: Vector2i = game.dungeon.world_to_cell(game.player.global_position)
	var scene_data: Dictionary = {"scene":scene_name}
	if scene_name in ["small_room", "normal_room", "large_room"]:
		var selected_room := -1
		var selected_area := 0x7fffffff if scene_name == "small_room" else (-1 if scene_name == "large_room" else 0x7fffffff)
		for i in range(game.dungeon.rooms.size()):
			var candidate: Rect2i = game.dungeon.rooms[i]
			var area := candidate.size.x * candidate.size.y
			var matches := (scene_name == "small_room" and candidate.size.x <= 7 and candidate.size.y <= 7) or (scene_name == "normal_room" and candidate.size.x >= 7 and candidate.size.x <= 11 and candidate.size.y >= 7 and candidate.size.y <= 11) or (scene_name == "large_room" and candidate.size.x >= 12 and candidate.size.y >= 12)
			if not matches: continue
			if scene_name == "large_room" and area > selected_area or scene_name != "large_room" and area < selected_area:
				selected_room = i
				selected_area = area
		if selected_room < 0: return {"ok":false,"error":"room class not generated: " + scene_name}
		var room: Rect2i = game.dungeon.rooms[selected_room]
		cell = room.position + room.size / 2
		scene_data["room_index"] = selected_room
		scene_data["room_bounds"] = [room.position.x,room.position.y,room.size.x,room.size.y]
	elif scene_name in ["narrow_corridor", "wide_corridor"]:
		var selected_width := 4 if scene_name == "narrow_corridor" else 0
		var selected_corridor: Dictionary = {}
		for corridor: Dictionary in game.dungeon.corridors:
			var width := int(corridor.get("width", 3))
			if scene_name == "narrow_corridor" and width < selected_width or scene_name == "wide_corridor" and width > selected_width:
				selected_corridor = corridor
				selected_width = width
		if selected_corridor.is_empty(): return {"ok":false,"error":"corridor width unavailable"}
		var from_data: Array = selected_corridor["from"]
		var to_data: Array = selected_corridor["to"]
		var a := Vector2i(int(from_data[0]),int(from_data[1]))
		var b := Vector2i(int(to_data[0]),int(to_data[1]))
		var candidates: Array[Vector2i] = []
		if absi(b.x-a.x) >= absi(b.y-a.y):
			candidates.append(Vector2i((a.x+b.x)/2,a.y))
			candidates.append(Vector2i((a.x+b.x)/2,b.y))
		else:
			candidates.append(Vector2i(a.x,(a.y+b.y)/2))
			candidates.append(Vector2i(b.x,(a.y+b.y)/2))
		for candidate: Vector2i in candidates:
			if game.dungeon.floors.has(candidate): cell = candidate; break
		scene_data["corridor_width"] = selected_width
		scene_data["corridor_from"] = [a.x,a.y]
		scene_data["corridor_to"] = [b.x,b.y]
	elif scene_name == "stairs_room":
		cell = game.dungeon.world_to_cell(game.dungeon.stairs_position) - Vector2i(2,0)
		scene_data["stairs"] = _vec(game.dungeon.stairs_position)
	elif scene_name == "enemy_room":
		var room: Rect2i = game.dungeon.rooms[3]
		for candidate_room: Rect2i in game.dungeon.rooms:
			if candidate_room.size.x >= 7 and candidate_room.size.x <= 11 and candidate_room.size.y >= 7 and candidate_room.size.y <= 11:
				room = candidate_room; break
		cell = room.position + room.size / 2 - Vector2i(2,0)
		if is_instance_valid(qa_enemy_a):
			var enemy_cell: Vector2i = cell + Vector2i(2,0)
			qa_enemy_a.global_position = game.dungeon.cell_to_world_center(enemy_cell)
			qa_enemy_a.home_position = qa_enemy_a.global_position
			qa_enemy_a.health = 40.0
			qa_enemy_a.record["current_health"] = 40.0
			qa_enemy_a.record["maximum_health"] = 40.0
			qa_enemy_a.visible = true
			qa_enemy_a.set_process(true)
			qa_enemy_a._sync_record()
			game.enemy_nodes.clear(); game.enemy_nodes.append(qa_enemy_a)
			game.turn_manager.register_enemies(game.enemy_nodes)
			scene_data["enemy_position"] = _vec(qa_enemy_a.global_position)
	elif scene_name == "item_room":
		var room: Rect2i = game.dungeon.rooms[3]
		for candidate_room: Rect2i in game.dungeon.rooms:
			if candidate_room.size.x >= 7 and candidate_room.size.x <= 11 and candidate_room.size.y >= 7 and candidate_room.size.y <= 11:
				room = candidate_room; break
		cell = room.position + room.size / 2
		var item_cell: Vector2i = cell + Vector2i(2,0)
		game.call("_spawn_pickup", {"definition_id":"moonlight_sword","loot_id":"QA_SCENE_ITEM","position":_vec(game.dungeon.cell_to_world_center(item_cell)),"collected":false})
		scene_data["item_cell"] = [item_cell.x,item_cell.y]
	else:
		return {"ok":false,"error":"unknown scene"}
	if not game.dungeon.floors.has(cell): return {"ok":false,"error":"capture cell is not walkable: %s" % str(cell)}
	game.player.global_position = game.dungeon.cell_to_world_center(cell)
	game.facing = Vector2.DOWN
	game.hero_visual_state = 0
	game.hero_animation_controller.finish_action()
	game._update_hero_animation()
	game._rebuild_enemy_spatial_index()
	if is_instance_valid(status): status.hide()
	if is_instance_valid(perf_status): perf_status.hide()
	if is_instance_valid(qa_control_panel): qa_control_panel.hide()
	scene_data["cell"] = [cell.x,cell.y]
	scene_data["position"] = _vec(game.player.global_position)
	scene_data["camera_columns"] = game._current_camera_columns()
	if is_instance_valid(game.game_camera): game.game_camera.force_update_scroll()
	print("QA_CAPTURE_DONE scene=" + scene_name)
	return {"ok":true,"capture":scene_data}

func _prepare_pose(pose_name: String) -> Dictionary:
	if not is_instance_valid(game): return {"ok":false,"error":"game unavailable"}
	if pose_name == "idle":
		game.navigation.cancel_movement(); game.auto_walk = false; game.move_dir = Vector2.ZERO
		game.hero_visual_state = 0; game.hero_animation_controller.finish_action(); game._update_hero_animation()
	elif pose_name == "walk":
		var origin: Vector2 = game.player.global_position
		var destination := Vector2.ZERO
		for direction: Vector2 in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
			var candidate: Vector2 = origin + direction * float(game.dungeon.TILE * 3)
			if game.dungeon.get_world_path(origin,candidate).size() >= 2:
				destination = candidate; break
		if destination == Vector2.ZERO: return {"ok":false,"error":"no 3-step walk route"}
		game.auto_walk = game.navigation.request_move_to(destination)
		game._continue_auto_walk()
	elif pose_name == "attack":
		if not is_instance_valid(qa_enemy_a): return {"ok":false,"error":"attack fixture missing"}
		game.navigation.cancel_movement(); game.auto_walk = false; game.move_dir = Vector2.ZERO
		var player_cell: Vector2i = game.dungeon.world_to_cell(game.player.global_position)
		var enemy_cell: Vector2i = player_cell + Vector2i.RIGHT
		var found_enemy_cell := false
		for direction: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP,Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
			var candidate_cell: Vector2i = player_cell + direction
			if game.dungeon.floors.has(candidate_cell): enemy_cell = candidate_cell; found_enemy_cell = true; break
		if not found_enemy_cell: return {"ok":false,"error":"adjacent attack tile missing"}
		qa_enemy_a.global_position = game.dungeon.cell_to_world_center(enemy_cell)
		qa_enemy_a.home_position = qa_enemy_a.global_position
		qa_enemy_a.health = 80.0; qa_enemy_a.record["current_health"] = 80.0; qa_enemy_a.record["maximum_health"] = 80.0
		qa_enemy_a.visible = true; qa_enemy_a._sync_record()
		if not game.enemy_nodes.has(qa_enemy_a): game.enemy_nodes.append(qa_enemy_a)
		game.combat_controller.select_target(qa_enemy_a)
		game._attack()
	else:
		return {"ok":false,"error":"unknown pose"}
	if is_instance_valid(status): status.hide()
	if is_instance_valid(perf_status): perf_status.hide()
	if is_instance_valid(qa_control_panel): qa_control_panel.hide()
	return {"ok":true,"pose":pose_name,"animation":game.hero_sprite.animation,"frame":game.hero_sprite.frame,"position":_vec(game.player.global_position),"turn":game.turn_manager.action_number}

func _record_touch(world_position: Vector2) -> void:
	qa_event = "android_world_touch"
	qa_event_started_msec = Time.get_ticks_msec()
	var selected: DungeonEnemy = TARGET_SELECTOR.select_at(world_position, game.player, game.enemy_nodes, game.dungeon)
	qa_last_tapped_enemy_id = str(selected.record.get("enemy_id", "") if is_instance_valid(selected) else "")
	qa_touch_count += 1
	qa_touch_history.append({"id":qa_last_tapped_enemy_id,"world":_vec(world_position),"player":_vec(game.player.global_position),"animation":str(game.hero_sprite.animation),"turn":game.turn_manager.action_number,"state":str(game.turn_manager.state)})
	print("QA_ANDROID_TOUCH scenario=%s iteration=%d world=(%.2f,%.2f) player=(%.2f,%.2f) tapped_enemy=%s animation=%s turn=%d state=%s" % [qa_scenario,qa_iteration,world_position.x,world_position.y,game.player.global_position.x,game.player.global_position.y,str(selected.record.get("enemy_id","") if is_instance_valid(selected) else ""),game.hero_sprite.animation,game.turn_manager.action_number,str(game.turn_manager.state)])
