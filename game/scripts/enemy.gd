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
var cooldown := 0.5
var hit_flash := 0.0
var dead := false
var art: Sprite2D
var home_position := Vector2.ZERO
var route: PackedVector2Array = PackedVector2Array()
var waypoint_index := 0
var update_timer := 0.0
var attack_timer := 0.0
var lost_target_timer := 0.0
var separation_timer := 0.0
var detection_range := 192.0
var last_seen_target_position := Vector2.ZERO
var target_radius := 22.0
var selected_for_player := false
var target_pulse := 0.0

func configure(enemy_record: Dictionary, world: LAGDungeonFloor, player: Node2D, nearby: Callable) -> void:
	record = enemy_record
	dungeon = world
	target = player
	nearby_provider = nearby
	archetype = str(record.get("enemy_type", "rat"))
	position = _record_position("current_position", _record_position("initial_position", Vector2.ZERO))
	home_position = _record_position("initial_position", position)
	health = float(record.get("current_health", 42.0))
	if bool(record.get("is_elite", false)): detection_range = 256.0

func _ready() -> void:
	art = Sprite2D.new()
	var path := "res://assets/enemies/hollow_rat.png"
	if archetype == "guard": path = "res://assets/enemies/fallen_guard.png"
	if archetype == "wraith": path = "res://assets/enemies/chain_wraith.png"
	if archetype == "crawler": path = "res://assets/enemies/bone_crawler.png"
	if archetype == "cultist": path = "res://assets/enemies/lantern_cultist.png"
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
	art.texture = load(path) as Texture2D
	art.scale = Vector2(0.56, 0.56)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(art)
	z_index = 0
	_sync_record()

func _process(delta: float) -> void:
	var game := get_parent()
	if game != null and (bool(game.get("paused")) or not bool(game.get("running")) or bool(game.get("game_over"))): return
	if dead or not is_instance_valid(target) or not is_instance_valid(dungeon): return
	target_pulse += delta
	cooldown = maxf(0.0, cooldown - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	if windup > 0.0:
		windup -= delta
		if windup <= 0.0 and global_position.distance_to(target.global_position) <= attack_range + 12.0 and dungeon.has_line_of_sight(dungeon.to_local(global_position), dungeon.to_local(target.global_position)):
			state = State.ATTACK
			if target.has_method("take_damage"): target.take_damage(damage)
			cooldown = 1.1
			attack_timer = 0.45
		_sync_record()
		queue_redraw()
		return
	if attack_timer > 0.0:
		attack_timer -= delta
		if attack_timer <= 0.0: state = State.CHASE
	update_timer -= delta
	separation_timer -= delta
	if update_timer <= 0.0:
		update_timer = 0.55 if global_position.distance_to(target.global_position) < 420.0 else 0.9
		_update_ai_state()
	var move_direction := Vector2.ZERO
	if state == State.CHASE or state == State.RETURN or state == State.PATROL:
		move_direction = _path_direction()
	if move_direction.length_squared() > 0.001:
		var before := global_position
		var step := move_direction * speed * delta
		if dungeon.is_world_position_walkable(dungeon.to_local(global_position + step)):
			global_position += step
		if separation_timer <= 0.0:
			separation_timer = 0.28
			_separate_from_neighbors()
		if global_position.distance_to(before) > 0.2: _sync_record()
	queue_redraw()

func _update_ai_state() -> void:
	var to_player := target.global_position - global_position
	var distance := to_player.length()
	var leash := 440.0
	var visible_to_player := distance <= detection_range and dungeon.has_line_of_sight(dungeon.to_local(global_position), dungeon.to_local(target.global_position))
	if visible_to_player:
		lost_target_timer = 0.0
		last_seen_target_position = target.global_position
		state = State.ALERT
		if distance <= attack_range:
			state = State.ATTACK
			if cooldown <= 0.0 and windup <= 0.0: windup = 0.82 if archetype == "cultist" else (0.58 if archetype == "guard" else 0.34)
		elif distance <= leash:
			state = State.CHASE
			_rebuild_path(last_seen_target_position)
		else:
			state = State.RETURN
			_rebuild_path(home_position)
		return
	if state == State.CHASE or state == State.ALERT or state == State.ATTACK:
		lost_target_timer += update_timer + 0.22
		if distance > leash or lost_target_timer >= 1.5:
			state = State.RETURN
			_rebuild_path(home_position)
		else:
			state = State.CHASE
			_rebuild_path(last_seen_target_position)
	elif state == State.RETURN:
		if global_position.distance_to(home_position) <= 12.0:
			state = State.IDLE
			route.clear()
			waypoint_index = 0
		_sync_record()

func _rebuild_path(destination: Vector2) -> void:
	route = dungeon.get_world_path(dungeon.to_local(global_position), dungeon.to_local(destination))
	waypoint_index = 0

func _path_direction() -> Vector2:
	if route.is_empty() or waypoint_index >= route.size(): return Vector2.ZERO
	var waypoint := dungeon.to_global(route[waypoint_index])
	while waypoint_index < route.size() - 1 and global_position.distance_to(waypoint) <= 18.0:
		waypoint_index += 1
		waypoint = dungeon.to_global(route[waypoint_index])
	if global_position.distance_to(waypoint) <= 10.0:
		if state == State.RETURN:
			state = State.IDLE
		route.clear()
		return Vector2.ZERO
	return global_position.direction_to(waypoint)

func _separate_from_neighbors() -> void:
	if not nearby_provider.is_valid(): return
	var neighbors: Array = nearby_provider.call(global_position, 46.0)
	for other in neighbors:
		if other == self or not is_instance_valid(other) or other.dead: continue
		var away: Vector2 = global_position - other.global_position
		var distance := away.length()
		if distance > 0.0 and distance < 46.0:
			var push := away / distance * (46.0 - distance) * 0.18
			var candidate := global_position + push
			if dungeon.is_world_position_walkable(dungeon.to_local(candidate)): global_position = candidate

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead: return
	health -= amount
	hit_flash = 0.14
	var pushed := global_position + knockback
	if dungeon.is_world_position_walkable(dungeon.to_local(pushed)): global_position = pushed
	_sync_record()
	if health <= 0.0:
		dead = true
		state = State.DEAD
		_sync_record(true)
		defeated.emit(self)
		queue_free()
	queue_redraw()

func set_targeted(value: bool) -> void:
	selected_for_player = value
	queue_redraw()

func _sync_record(is_dead: bool = false) -> void:
	if record.is_empty(): return
	record["current_position"] = [global_position.x, global_position.y]
	record["current_health"] = maxf(0.0, health)
	record["is_alive"] = not is_dead
	record["current_state"] = _state_name()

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
		draw_arc(Vector2(0,38), 26.0 * pulse, 0.0, TAU, 28, ring_color, 2.0, true)
		for index in range(4):
			var axis := Vector2.RIGHT.rotated(float(index) * TAU / 4.0)
			draw_line(Vector2(0,38) + axis * 22.0, Vector2(0,38) + axis * 29.0, Color(0.88,0.68,0.38,0.96), 2.0, true)
	if windup > 0.0:
		var ratio := 1.0 - windup / 0.48
		draw_arc(Vector2(0,-18), 30.0, -PI*0.85, -PI*0.15, 24, Color(1.0,0.25+ratio*0.4,0.18,0.85), 3.0, true)
	var maximum := float(record.get("maximum_health", 42.0)) if not record.is_empty() else 42.0
	var w := 42.0
	draw_rect(Rect2(-w/2,-70,w,5), Color(0.035,0.045,0.06,0.9))
	draw_rect(Rect2(-w/2,-70,w*clampf(health/maxf(1.0,maximum),0.0,1.0),5), Color(0.68,0.24,0.26,0.95))

func _draw_shadow() -> void:
	draw_set_transform(Vector2(0, 38), 0.0, Vector2(1.0,0.34))
	draw_circle(Vector2.ZERO, 29.0, Color(0.01,0.015,0.03,0.5))
	draw_set_transform(Vector2.ZERO)
