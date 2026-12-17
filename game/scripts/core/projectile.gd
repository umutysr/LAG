extends Node2D
class_name LAGCombatProjectile

signal finished(projectile: LAGCombatProjectile)
var velocity := Vector2.ZERO
var remaining := 2.4
var projectile_type := "arrow"
var target: DungeonEnemy
var game: Node
var damage := 1.0
var critical := false
var previous_position := Vector2.ZERO
var speed := 520.0
var resolved := false

func setup(game_node: Node, target_enemy: DungeonEnemy, profile: Dictionary, hit_damage: float, is_critical: bool) -> void:
	game = game_node
	target = target_enemy
	projectile_type = str(profile.get("projectile", "arrow"))
	damage = hit_damage
	critical = is_critical
	if projectile_type == "arcane": speed = 390.0
	if is_instance_valid(target): velocity = global_position.direction_to(target.global_position) * speed
	previous_position = global_position
	z_index = 8
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	if resolved or not is_instance_valid(game) or not game.running or game.paused or game.game_over: return
	remaining -= delta
	if remaining <= 0.0: _finish(); return
	if not is_instance_valid(target) or target.dead: _finish(); return
	if is_instance_valid(target) and not target.dead:
		var desired := global_position.direction_to(target.global_position) * speed
		velocity = velocity.lerp(desired, minf(1.0, delta * 2.5))
	previous_position = global_position
	var step := velocity * delta
	var samples := maxi(1, ceili(step.length() / 6.0))
	for index in range(1, samples + 1):
		var point := previous_position + step * (float(index) / float(samples))
		if not game.dungeon.is_world_walkable(game.dungeon.to_local(point)):
			game._impact(point, false)
			_finish(); return
		if is_instance_valid(target) and not target.dead and point.distance_to(target.global_position) <= target.target_radius:
			game._apply_projectile_damage(target, damage, critical, projectile_type)
			_finish(); return
	global_position = previous_position + step
	rotation = velocity.angle()
	queue_redraw()

func _finish() -> void:
	if not resolved:
		resolved = true
		finished.emit(self)
	queue_free()

func _draw() -> void:
	if projectile_type == "arrow":
		var color := Color(0.93,0.81,0.56)
		draw_line(Vector2(-10,0), Vector2(4,0), color, 2.0, true)
		draw_line(Vector2(-10,-3),Vector2(-6,0),Color(0.6,0.76,0.78),1.0,true)
		draw_line(Vector2(-10,3),Vector2(-6,0),Color(0.6,0.76,0.78),1.0,true)
	else:
		draw_circle(Vector2.ZERO, 7.0, Color(0.24,0.84,0.96,0.24))
		draw_circle(Vector2.ZERO, 3.5, Color(0.58,0.96,1.0,0.95))
