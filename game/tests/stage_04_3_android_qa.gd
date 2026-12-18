extends Node2D

const MAIN_SCENE := preload("res://scenes/main.tscn")
const HERO_VISUAL_PROFILE := preload("res://scripts/core/hero_visual_profile.gd")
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
var selected_weapon := "YUMRUK"
var selected_direction := "e"
const DIRECTION_VECTORS := {"n":Vector2.UP,"ne":Vector2(1,-1),"e":Vector2.RIGHT,"se":Vector2(1,1),"s":Vector2.DOWN,"sw":Vector2(-1,1),"w":Vector2.LEFT,"nw":Vector2(-1,-1)}

func _exit_tree() -> void:
	if metrics_file != null:
		metrics_file.close()

func _ready() -> void:
	if OS.is_debug_build():
		get_tree().root.set_meta("stage_46_qa", true)
		Engine.time_scale = 2.0
		metrics_file = FileAccess.open("user://qa_stage046_metrics.csv", FileAccess.WRITE)
		if metrics_file != null:
			metrics_file.store_line("elapsed_s,fps,process_ms,physics_ms,nodes,objects,draw_calls,render_objects,texture_mib,static_mib,target_distance,target_health")
	game = MAIN_SCENE.instantiate()
	add_child(game)
	await get_tree().process_frame
	game.call("_start_run", 43043)
	_prepare_target()
	_build_controls()

func _process(delta: float) -> void:
	combat_trace_elapsed += delta
	if combat_trace_elapsed >= 0.1 and OS.is_debug_build() and is_instance_valid(game):
		combat_trace_elapsed = 0.0
		var target_id := str(game.combat_controller.selected_enemy_id) if is_instance_valid(game.combat_controller) else ""
		var pending := str(game.pending_player_command.get("kind", ""))
		print("STAGE45_TRACE anim=%s move=(%.2f,%.2f) nav=%s target=%s turn=%s pending=%s" % [game.hero_sprite.animation, game.move_dir.x, game.move_dir.y, str(game.navigation.active), target_id, str(game.turn_manager.state), pending])
	perf_elapsed += delta
	metrics_elapsed += delta
	if perf_elapsed < 0.5 or not is_instance_valid(perf_status):
		if metrics_elapsed >= 1.0:
			metrics_elapsed = 0.0
			_write_metrics()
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

func _write_metrics() -> void:
	if metrics_file == null or not is_instance_valid(game): return
	var target_distance := -1.0
	var target_health := -1.0
	if is_instance_valid(target):
		target_distance = game.player.global_position.distance_to(target.global_position)
		target_health = target.health
	var row := [Time.get_ticks_msec() / 1000.0, Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, target_distance, target_health]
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
	target = game.enemy_nodes[0] as DungeonEnemy
	secondary_target = game.enemy_nodes[1] as DungeonEnemy if game.enemy_nodes.size() > 1 else null
	for enemy: DungeonEnemy in game.enemy_nodes:
		if enemy == target or enemy == secondary_target: continue
		enemy.queue_free()
	game.enemy_nodes.clear()
	game.enemy_nodes.append(target)
	if is_instance_valid(secondary_target): game.enemy_nodes.append(secondary_target)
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
	game.turn_manager.register_enemies([target])
	# QA fixture marks the benchmark blade as a one-handed sword only in this
	# temporary process, because production definitions currently classify the
	# warrior weapon pool as heavy_melee.
	for item: Dictionary in GameState._equipment_catalog:
		if item.id == "moonlight_sword" and not item.tags.has("sword"):
			item.tags.append("sword")

func _build_controls() -> void:
	var layer := CanvasLayer.new(); layer.layer = 20; add_child(layer)
	var panel := PanelContainer.new(); panel.position = Vector2(6, 102); panel.size = Vector2(468, 158); panel.mouse_filter = Control.MOUSE_FILTER_STOP; layer.add_child(panel)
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
	var damage_test := Button.new(); damage_test.text = "QA · CANI 18'E İNDİR (ÖLÜM TESTİ)"; damage_test.custom_minimum_size = Vector2(220, 25); damage_test.add_theme_font_size_override("font_size", 9); damage_test.pressed.connect(_set_death_test_health); rows.add_child(damage_test)
	status = Label.new(); status.position = Vector2(14, 264); status.size = Vector2(450, 22); status.text = "QA DÜZENEĞİ · Düşmana dokun, test silahını üstten seç"; status.add_theme_font_size_override("font_size", 10); status.add_theme_color_override("font_color", Color(0.92,0.78,0.48)); layer.add_child(status)
	perf_status = Label.new(); perf_status.position = Vector2(14, 284); perf_status.size = Vector2(450, 18); perf_status.add_theme_font_size_override("font_size", 8); perf_status.add_theme_color_override("font_color", Color(0.58,0.75,0.78)); layer.add_child(perf_status)

func _set_death_test_health() -> void:
	game.call("_on_health_changed", 18.0, Vector2.LEFT)
	status.text = "QA · Can 18 · sıradaki düşman hamlesi gerçek ölüm animasyonunu doğrular"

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
	var minimum_radius := maxi(3, ceili(96.0 / tile))
	var preferred_radius := clampi(roundi(reach * 0.78 / tile), minimum_radius, 8)
	for radius in range(preferred_radius, minimum_radius - 1, -1):
		var cell := player_cell + Vector2i(roundi(vector.x * radius), roundi(vector.y * radius))
		var local_candidate := (Vector2(cell) + Vector2.ONE * 0.5) * tile
		var candidate: Vector2 = game.dungeon.to_global(local_candidate)
		if not game.dungeon.is_world_position_walkable(local_candidate): continue
		if not game.dungeon.has_line_of_sight(local_player, local_candidate): continue
		target.global_position = candidate
		target.home_position = candidate
		target.visible = true
		target._sync_record()
		var viewport_point: Vector2 = get_viewport().get_canvas_transform() * target.global_position
		print("QA_TARGET_SCREEN dir=%s world=(%.1f,%.1f) viewport=(%.1f,%.1f) viewport_size=(%.1f,%.1f)" % [selected_direction,target.global_position.x,target.global_position.y,viewport_point.x,viewport_point.y,get_viewport_rect().size.x,get_viewport_rect().size.y])
		return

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
