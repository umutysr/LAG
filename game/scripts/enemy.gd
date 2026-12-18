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
	windup = 1.0 if telegraph_turns > 0 else 0.0
	if bool(record.get("is_elite", false)): detection_range = 256.0

func _ready() -> void:
	set_process(false)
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
	if dead:
		set_process(false)
		return
	# Only animate visual states that are visible. Logical AI remains turn-driven.
	if selected_for_player or telegraph_turns > 0:
		target_pulse += delta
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
	if distance <= attack_range + 12.0:
		state = State.ATTACK
		telegraph_turns = 1
		windup = 1.0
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
	art.position = previous_position - destination
	var tween := create_tween()
	tween.tween_property(art, "position", Vector2.ZERO, 0.10).set_trans(Tween.TRANS_SINE)
	return tween.finished

func take_damage(amount: float, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead: return
	health -= amount
	hit_flash = 0.14
	set_process(true)
	if is_instance_valid(art) and knockback.length_squared() > 0.01:
		var home := art.position
		var reaction := create_tween()
		reaction.tween_property(art, "position", home + knockback * 0.45, 0.045)
		reaction.tween_property(art, "position", home, 0.075)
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
	set_process(value or telegraph_turns > 0 or hit_flash > 0.0)
	queue_redraw()

func _sync_record(is_dead: bool = false) -> void:
	if record.is_empty(): return
	record["current_position"] = [global_position.x, global_position.y]
	record["current_health"] = maxf(0.0, health)
	record["is_alive"] = not is_dead
	record["current_state"] = _state_name()
	record["telegraph_turns"] = telegraph_turns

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
		var ratio := 0.78
		draw_arc(Vector2(0,-18), 30.0, -PI*0.85, -PI*0.15, 24, Color(1.0,0.25+ratio*0.4,0.18,0.85), 3.0, true)
	var maximum := float(record.get("maximum_health", 42.0)) if not record.is_empty() else 42.0
	var w := 42.0
	draw_rect(Rect2(-w/2,-70,w,5), Color(0.035,0.045,0.06,0.9))
	draw_rect(Rect2(-w/2,-70,w*clampf(health/maxf(1.0,maximum),0.0,1.0),5), Color(0.68,0.24,0.26,0.95))

func _draw_shadow() -> void:
	draw_set_transform(Vector2(0, 38), 0.0, Vector2(1.0,0.34))
	draw_circle(Vector2.ZERO, 29.0, Color(0.01,0.015,0.03,0.5))
	draw_set_transform(Vector2.ZERO)
