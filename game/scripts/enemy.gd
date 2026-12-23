extends Node2D
class_name DungeonEnemy

signal defeated(enemy: DungeonEnemy)

enum State { IDLE, PATROL, ALERT, CHASE, RETURN, ATTACK, DEAD }

@export var archetype := "rat"
@export var health := 42.0
@export var speed := 42.0
@export var damage := 8.0
@export var attack_range := 42.0
@export var defense := 0.0
var target: Node2D
var dungeon: LAGDungeonFloor
var record: Dictionary = {}
var nearby_provider: Callable
var state := State.IDLE
var windup := 0.0
var hit_flash := 0.0
var dead := false
var art: Sprite2D
var home_position := Vector2.ZERO
var detection_range := 192.0
var last_seen_target_position := Vector2.ZERO
var target_radius := 22.0
var selected_for_player := false
var target_pulse := 0.0
var telegraph_turns := 0
var skip_next_action := false
var visual_height_tiles := 1.0
var visual_height_pixels := 32.0
var art_home_position := Vector2.ZERO
var art_default_scale := Vector2.ONE
var motion_elapsed := 0.0
var motion_tween: Tween
var boss_attack_kind := ""
var boss_marked_cells: Array[Vector2i] = []
var boss_turn_index := 0
var boss_variant := 0
const BOSS_NAMES := ["Çan Muhafızı", "Kök Yiyen", "Son Vaiz", "Mezarların Kralı", "Kül Taciri", "İlk Nöbetçi"]

func configure(enemy_record: Dictionary, world: LAGDungeonFloor, player: Node2D, nearby: Callable) -> void:
	record = enemy_record
	dungeon = world
	target = player
	nearby_provider = nearby
	archetype = str(record.get("enemy_type", "rat"))
	var saved_position := _record_position("current_position", _record_position("initial_position", Vector2.ZERO))
	position = world.cell_to_world_center(world.world_to_cell(saved_position))
	home_position = _record_position("initial_position", position)
	health = float(record.get("current_health", 42.0))
	telegraph_turns = int(record.get("telegraph_turns", 0))
	boss_attack_kind = str(record.get("boss_attack_kind", ""))
	for saved_cell: Variant in record.get("boss_marked_cells", []):
		if saved_cell is Array and saved_cell.size() >= 2:
			boss_marked_cells.append(Vector2i(int(saved_cell[0]),int(saved_cell[1])))
	windup = 1.0 if telegraph_turns > 0 else 0.0
	boss_variant = clampi(int(record.get("boss_variant", 0)),0,BOSS_NAMES.size()-1)
	if bool(record.get("is_elite", false)): detection_range = 256.0

func _ready() -> void:
	set_process(false)
	art = Sprite2D.new()
	var path := "res://assets/enemies/hollow_rat.png"
	if archetype == "guard": path = "res://assets/enemies/fallen_guard.png"
	if archetype == "wraith": path = "res://assets/enemies/chain_wraith.png"
	if archetype == "crawler": path = "res://assets/enemies/bone_crawler.png"
	if archetype == "cultist": path = "res://assets/enemies/lantern_cultist.png"
	if _is_boss(): path = "res://assets/enemies/lag_run_bosses.png"
	if archetype == "crawler":
		speed = 72.0; damage = 7.0; attack_range = 34.0
	elif archetype == "guard":
		speed = 30.0; damage = 13.0
	elif archetype == "wraith":
		speed = 39.0; damage = 10.0; attack_range = 82.0
	elif archetype == "cultist":
		speed = 26.0; damage = 7.0; attack_range = 142.0
	else:
		speed = 63.0; damage = 8.0
	if _is_boss():
		speed = 0.0; damage = 25.0 + float(boss_variant) * 1.5; attack_range = 180.0; defense = 5.0 + float(boss_variant) * 0.8
	if _is_boss():
		var atlas := AtlasTexture.new()
		atlas.atlas = load(path) as Texture2D
		atlas.region = Rect2(Vector2(boss_variant % 3,boss_variant / 3) * 512.0,Vector2.ONE * 512.0)
		art.texture = atlas
	else:
		art.texture = load(path) as Texture2D
	visual_height_tiles = _visual_height_for_record()
	visual_height_pixels = float(dungeon.TILE) * visual_height_tiles
	var art_scale := visual_height_pixels / maxf(1.0, float(art.texture.get_height()))
	art.scale = Vector2.ONE * art_scale
	art_default_scale = art.scale
	art.centered = false
	art_home_position = Vector2(-float(art.texture.get_width()) * art_scale * 0.5, -float(art.texture.get_height()) * art_scale)
	art.position = art_home_position
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(art)
	z_index = 0
	_sync_record()

func _is_boss() -> bool:
	return bool(record.get("is_boss", false)) or archetype == "bell_warden"

func boss_name() -> String:
	return BOSS_NAMES[boss_variant]

func _visual_height_for_record() -> float:
	if bool(record.get("is_boss", false)): return 2.5
	if bool(record.get("is_elite", false)): return 1.6
	match archetype:
		"crawler": return 0.6
		"rat": return 0.7
		"wraith": return 0.95
		"guard": return 1.05
		"cultist": return 1.0
		_: return 1.0

func _process(delta: float) -> void:
	if dead:
		set_process(false)
		return
	# Only animate visual states that are visible. Logical AI remains turn-driven.
	if selected_for_player or telegraph_turns > 0:
		target_pulse += delta
		motion_elapsed += delta
		if telegraph_turns > 0 and not _is_boss():
			var bob := float(_motion_profile().get("bob",1.0))
			art.position.y = art_home_position.y + sin(motion_elapsed*5.0)*bob
		queue_redraw()
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
		queue_redraw()
	if not selected_for_player and telegraph_turns <= 0 and hit_flash <= 0.0:
		set_process(false)

func perform_turn_action() -> Variant:
	if dead or not is_instance_valid(target) or not is_instance_valid(dungeon): return null
	if skip_next_action:
		skip_next_action = false
		return null
	var distance := global_position.distance_to(target.global_position)
	var has_sight := distance <= detection_range and dungeon.has_line_of_sight(dungeon.to_local(global_position), dungeon.to_local(target.global_position))
	if telegraph_turns > 0:
		if _is_boss():
			_resolve_boss_attack()
			return null
		telegraph_turns = 0
		windup = 0.0
		if distance <= attack_range + 12.0 and has_sight:
			state = State.ATTACK
			var timer := get_tree().create_timer(0.12)
			timer.timeout.connect(func():
				if not dead and is_instance_valid(target) and global_position.distance_to(target.global_position) <= attack_range + 12.0 and dungeon.has_line_of_sight(dungeon.to_local(global_position), dungeon.to_local(target.global_position)):
					target.take_damage(damage, target.global_position.direction_to(global_position))
				state = State.CHASE
				_sync_record()
				if not selected_for_player and hit_flash <= 0.0: set_process(false)
			)
			return timer.timeout
		state = State.CHASE
		return null
	if not has_sight:
		state = State.IDLE
		return null
	last_seen_target_position = target.global_position
	if _is_boss() and distance <= attack_range:
		_begin_boss_telegraph()
		return null
	if distance <= attack_range + 12.0:
		state = State.ATTACK
		telegraph_turns = 1
		windup = 1.0
		_animate_attack_prep()
		set_process(true)
		queue_redraw()
		_sync_record()
		return null
	state = State.CHASE
	var path := dungeon.get_world_path(dungeon.to_local(global_position), dungeon.to_local(target.global_position))
	if path.is_empty(): return null
	var next_local: Vector2 = path[0]
	for point: Vector2 in path:
		if dungeon.to_global(point).distance_to(global_position) > 5.0:
			next_local = point
			break
	var destination := dungeon.to_global(next_local)
	# A diagonal neighbor is 45.25 px away; it is still one adjacent tile/turn.
	if destination.distance_to(global_position) > float(dungeon.TILE) * 1.42: return null
	if not dungeon.is_world_position_walkable(dungeon.to_local(destination)): return null
	var nearby: Array = nearby_provider.call(destination, 20.0) if nearby_provider.is_valid() else []
	for other in nearby:
		if other != self and is_instance_valid(other) and not other.dead and other.global_position.distance_to(destination) < 20.0: return null
	var previous_position := global_position
	global_position = destination
	_sync_record()
	art.position = art_home_position + previous_position - destination
	var tween := create_tween()
	var motion := _motion_profile()
	tween.tween_property(art,"scale",art_default_scale*Vector2(float(motion.get("move_squash",1.0)),float(motion.get("move_stretch",1.0))),0.045)
	tween.parallel().tween_property(art,"rotation",float(motion.get("move_rotation",0.0)),0.045)
	tween.tween_property(art,"position",art_home_position,0.09).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(art,"scale",art_default_scale,0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(art,"rotation",0.0,0.09)
	return tween.finished

func _begin_boss_telegraph() -> void:
	boss_turn_index += 1
	var health_ratio := health / maxf(1.0,float(record.get("maximum_health",540.0)))
	var pattern := posmod(boss_variant + boss_turn_index - 1,6)
	if health_ratio <= 0.5 and boss_turn_index % 3 == 0: pattern = posmod(boss_variant + 3,6)
	boss_attack_kind = ["hammer","root_bloom","sermon_fan","grave_cross","ash_tide","first_watch"][pattern]
	boss_marked_cells.clear()
	var boss_cell := dungeon.world_to_cell(dungeon.to_local(global_position))
	var player_cell := dungeon.world_to_cell(dungeon.to_local(target.global_position))
	var step := Vector2i(signi(player_cell.x-boss_cell.x),signi(player_cell.y-boss_cell.y))
	for y in range(-6,7):
		for x in range(-6,7):
			var offset := Vector2i(x,y)
			var radius := maxi(absi(x),absi(y))
			var marked := false
			match pattern:
				0: marked = offset == Vector2i.ZERO or (radius <= 3 and (x == 0 or y == 0))
				1: marked = radius == 1 or (radius == 3 and (absi(x) == 3 or absi(y) == 3))
				2:
					var forward: int = offset.x * step.x + offset.y * step.y
					var side := absi(offset.x * step.y - offset.y * step.x)
					marked = forward >= 1 and forward <= 5 and side <= int(forward / 2)
				3: marked = radius == 0 or radius <= 4 and (x == 0 or y == 0 or absi(x) == absi(y))
				4: marked = absi(x) + absi(y) <= 4 and (x+y+boss_turn_index) % 2 == 0
				5: marked = (x == 0 or y == 0) and radius <= 5 or radius == 2 and (absi(x) == 2 or absi(y) == 2)
			if marked:
				var cell := boss_cell + offset
				if dungeon.floors.has(cell): boss_marked_cells.append(cell)
	telegraph_turns = 1
	windup = 1.0
	state = State.ATTACK
	_animate_attack_prep()
	set_process(true)
	queue_redraw()
	_sync_record()

func _resolve_boss_attack() -> void:
	var player_cell := dungeon.world_to_cell(dungeon.to_local(target.global_position))
	if boss_marked_cells.has(player_cell):
		var amount := damage + float(boss_variant * 2)
		_animate_attack_contact()
		target.take_damage(amount,target.global_position.direction_to(global_position))
	else:
		_animate_attack_recovery()
	telegraph_turns = 0
	windup = 0.0
	boss_attack_kind = ""
	boss_marked_cells.clear()
	state = State.CHASE
	_sync_record()
	queue_redraw()

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead: return
	health -= amount
	hit_flash = 0.14
	set_process(true)
	if is_instance_valid(art) and knockback.length_squared() > 0.01:
		var home := art.position
		var reaction := create_tween()
		var motion := _motion_profile()
		reaction.tween_property(art,"position",home+knockback*float(motion.get("hit_push",0.45)),0.045)
		reaction.parallel().tween_property(art,"scale",art_default_scale*Vector2(1.13,0.88),0.045)
		reaction.tween_property(art,"position",home,0.075)
		reaction.parallel().tween_property(art,"scale",art_default_scale,0.075)
	_sync_record()
	if health <= 0.0:
		dead = true
		state = State.DEAD
		_spawn_death_burst()
		_sync_record(true)
		defeated.emit(self)
		queue_free()
	queue_redraw()

func _motion_profile() -> Dictionary:
	match archetype:
		"rat": return {"bob":1.5,"move_squash":1.18,"move_stretch":0.84,"move_rotation":0.08,"hit_push":0.68,"wind_scale":Vector2(0.78,1.18),"wind_offset":Vector2(-3,-5),"contact_scale":Vector2(1.25,0.75),"contact_offset":Vector2(9,0),"death_color":Color("b88b56")}
		"guard": return {"bob":0.45,"move_squash":0.93,"move_stretch":1.07,"move_rotation":-0.03,"hit_push":0.34,"wind_scale":Vector2(1.16,0.88),"wind_offset":Vector2(-5,0),"contact_scale":Vector2(0.84,1.17),"contact_offset":Vector2(12,-2),"death_color":Color("9b8270")}
		"wraith": return {"bob":2.5,"move_squash":1.04,"move_stretch":1.12,"move_rotation":-0.12,"hit_push":0.82,"wind_scale":Vector2(0.86,1.2),"wind_offset":Vector2(0,-8),"contact_scale":Vector2(1.18,0.88),"contact_offset":Vector2(7,-3),"death_color":Color("82c9cf")}
		"crawler": return {"bob":0.35,"move_squash":1.28,"move_stretch":0.74,"move_rotation":0.14,"hit_push":0.58,"wind_scale":Vector2(1.22,0.76),"wind_offset":Vector2(-4,4),"contact_scale":Vector2(1.36,0.7),"contact_offset":Vector2(10,4),"death_color":Color("b9b19a")}
		"cultist": return {"bob":1.2,"move_squash":0.92,"move_stretch":1.08,"move_rotation":0.06,"hit_push":0.5,"wind_scale":Vector2(0.9,1.14),"wind_offset":Vector2(-2,-9),"contact_scale":Vector2(1.12,0.9),"contact_offset":Vector2(8,-7),"death_color":Color("d6a352")}
		_: return {"bob":0.8,"move_squash":1.0,"move_stretch":1.0,"move_rotation":0.0,"hit_push":0.45,"wind_scale":Vector2(0.86,1.2),"wind_offset":Vector2(0,-8),"contact_scale":Vector2(1.2,0.84),"contact_offset":Vector2(8,0),"death_color":Color("d2a46b")}

func _animate_attack_prep() -> void:
	if not is_instance_valid(art): return
	var motion := _motion_profile()
	if _is_boss():
		var tilt: float = [-0.04,0.05,-0.07,0.03,0.08,-0.05][boss_variant]
		motion["wind_scale"] = Vector2(1.0+float(boss_variant%3)*0.08,1.15-float(boss_variant%3)*0.06)
		motion["wind_offset"] = Vector2(tilt*40.0,-8.0-float(boss_variant%2)*4.0)
	var tween := create_tween()
	tween.tween_property(art,"scale",art_default_scale*motion.wind_scale,0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(art,"position",art_home_position+motion.wind_offset,0.14)
	tween.parallel().tween_property(art,"rotation",float(motion.get("move_rotation",0.0)),0.14)

func _animate_attack_contact() -> void:
	if not is_instance_valid(art): return
	var motion := _motion_profile()
	var tween := create_tween()
	tween.tween_property(art,"position",art_home_position+motion.contact_offset,0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(art,"scale",art_default_scale*motion.contact_scale,0.07)
	tween.tween_property(art,"position",art_home_position,0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(art,"scale",art_default_scale,0.12)
	tween.parallel().tween_property(art,"rotation",0.0,0.12)

func _animate_attack_recovery() -> void:
	if not is_instance_valid(art): return
	var tween := create_tween()
	tween.tween_property(art,"position",art_home_position,0.09)
	tween.parallel().tween_property(art,"scale",art_default_scale,0.09)
	tween.parallel().tween_property(art,"rotation",0.0,0.09)

func _spawn_death_burst() -> void:
	var burst := Node2D.new()
	burst.position = global_position
	burst.set_script(preload("res://scripts/enemy_death_fx.gd"))
	burst.color = _motion_profile().get("death_color",Color.WHITE)
	burst.variant = boss_variant if _is_boss() else (0 if archetype=="rat" else 1 if archetype=="guard" else 2 if archetype=="wraith" else 3 if archetype=="crawler" else 4)
	get_parent().add_child(burst)

func set_targeted(value: bool) -> void:
	selected_for_player = value
	set_process(value or telegraph_turns > 0 or hit_flash > 0.0)
	queue_redraw()

func _sync_record(is_dead: bool = false) -> void:
	if record.is_empty(): return
	record["current_position"] = [global_position.x, global_position.y]
	record["current_health"] = maxf(0.0, health)
	record["is_alive"] = not is_dead
	record["current_state"] = _state_name()
	record["telegraph_turns"] = telegraph_turns
	if _is_boss():
		record["boss_attack_kind"] = boss_attack_kind
		record["boss_marked_cells"] = boss_marked_cells.map(func(cell: Vector2i): return [cell.x,cell.y])

func _record_position(key: String, fallback: Vector2) -> Vector2:
	var value: Variant = record.get(key, null)
	if value is Array and value.size() >= 2: return Vector2(float(value[0]), float(value[1]))
	if value is Vector2: return value
	return fallback

func _state_name() -> String:
	return ["IDLE","PATROL","ALERT","CHASE","RETURN","ATTACK","DEAD"][state]

func _draw() -> void:
	_draw_shadow()
	if selected_for_player:
		var pulse := 1.0 + sin(target_pulse * 4.0) * 0.04
		var ring_color := Color(0.72,0.24,0.20,0.88)
		var ring_radius := maxf(9.0, visual_height_pixels * 0.34)
		draw_arc(Vector2(0,2), ring_radius * pulse, 0.0, TAU, 28, ring_color, 2.0, true)
		for index in range(4):
			var axis := Vector2.RIGHT.rotated(float(index) * TAU / 4.0)
			draw_line(Vector2(0,2) + axis * ring_radius * 0.84, Vector2(0,2) + axis * ring_radius * 1.1, Color(0.88,0.68,0.38,0.96), 2.0, true)
	if windup > 0.0:
		var ratio := 0.78
		draw_arc(Vector2(0,-visual_height_pixels - 10.0), maxf(13.0, visual_height_pixels * 0.4), -PI*0.85, -PI*0.15, 24, Color(1.0,0.25+ratio*0.4,0.18,0.85), 3.0, true)
	if _is_boss() and telegraph_turns > 0:
		var telegraph_color := Color(1.0,0.32,0.12,0.58) if boss_attack_kind != "resonance" else Color(0.32,0.92,0.92,0.58)
		for cell in boss_marked_cells:
			var center := dungeon.to_global(dungeon.cell_to_world_center(cell)) - global_position
			draw_rect(Rect2(center-Vector2(14,14),Vector2(28,28)),Color(telegraph_color.r,telegraph_color.g,telegraph_color.b,0.14),true)
			draw_rect(Rect2(center-Vector2(14,14),Vector2(28,28)),telegraph_color,false,1.4,true)
	var maximum := float(record.get("maximum_health", 42.0)) if not record.is_empty() else 42.0
	var w := maxf(26.0, visual_height_pixels * 0.9)
	var bar_y := -visual_height_pixels - 8.0
	var bar_height := 4.0
	draw_rect(Rect2(-w/2,bar_y,w,bar_height), Color(0.035,0.045,0.06,0.9))
	draw_rect(Rect2(-w/2,bar_y,w*clampf(health/maxf(1.0,maximum),0.0,1.0),bar_height), Color(0.68,0.24,0.26,0.95))

func _draw_shadow() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0,0.34))
	var shadow_radius := maxf(9.0, visual_height_pixels * 0.31)
	draw_circle(Vector2.ZERO, shadow_radius, Color(0.01,0.015,0.03,0.48))
	draw_circle(Vector2.ZERO, shadow_radius * 0.62, Color(0.025,0.035,0.052,0.34))
	draw_set_transform(Vector2.ZERO)
