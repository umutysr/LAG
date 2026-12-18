extends Node2D
class_name LAGPlayerNavigation

signal destination_rejected(world_position: Vector2)
signal destination_reached(world_position: Vector2)

const ARRIVAL_DISTANCE := 5.0
const STUCK_TIMEOUT := 0.75
const MARKER_CLOSE_TIME := 0.22

var player: Node2D
var dungeon: LAGDungeonFloor
var route := PackedVector2Array()
var waypoint_index := 0
var destination := Vector2.ZERO
var active := false
var stuck_time := 0.0
var marker_visible := false
var marker_closing := false
var marker_elapsed := 0.0
var marker_phase := 0.0
var marker_failed := false

func configure(player_node: Node2D, dungeon_node: LAGDungeonFloor) -> void:
	player = player_node
	dungeon = dungeon_node
	z_index = 3
	set_process(false)

func request_move_to(world_position: Vector2) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(dungeon):
		cancel_movement()
		return false
	var local_start := dungeon.to_local(player.global_position)
	var local_target := dungeon.to_local(world_position)
	if dungeon.world_to_cell(local_start) == dungeon.world_to_cell(local_target):
		cancel_movement()
		return true
	var candidate_path := dungeon.get_world_path(local_start, local_target)
	if candidate_path.is_empty():
		cancel_movement()
		marker_failed = true
		marker_visible = true
		marker_closing = true
		marker_elapsed = 0.0
		global_position = world_position
		destination_rejected.emit(world_position)
		queue_redraw()
		return false
	route = PackedVector2Array()
	for waypoint: Vector2 in candidate_path:
		route.append(dungeon.to_global(waypoint))
	waypoint_index = 0
	destination = route[route.size() - 1]
	active = player.global_position.distance_to(destination) > ARRIVAL_DISTANCE
	stuck_time = 0.0
	marker_visible = active
	marker_closing = not active
	marker_failed = false
	marker_elapsed = 0.0
	global_position = destination
	set_process(marker_visible or marker_closing)
	if not active:
		destination_reached.emit(destination)
	queue_redraw()
	return true

func cancel_movement() -> void:
	active = false
	route.clear()
	waypoint_index = 0
	stuck_time = 0.0
	_close_marker(false)

func calculate_path(world_position: Vector2) -> PackedVector2Array:
	if not is_instance_valid(player) or not is_instance_valid(dungeon): return PackedVector2Array()
	var local_path := dungeon.get_world_path(dungeon.to_local(player.global_position), dungeon.to_local(world_position))
	var world_path := PackedVector2Array()
	for point: Vector2 in local_path: world_path.append(dungeon.to_global(point))
	return world_path

func update_navigation(_delta: float) -> Vector2:
	if not active or not is_instance_valid(player): return Vector2.ZERO
	advance_waypoint()
	if not active or waypoint_index >= route.size(): return Vector2.ZERO
	return (route[waypoint_index] - player.global_position).normalized()

func advance_waypoint() -> void:
	if not active or not is_instance_valid(player): return
	while waypoint_index < route.size() and player.global_position.distance_to(route[waypoint_index]) <= ARRIVAL_DISTANCE:
		waypoint_index += 1
	if waypoint_index >= route.size():
		active = false
		stuck_time = 0.0
		_close_marker(false)
		destination_reached.emit(destination)

func is_destination_reached() -> bool:
	return not active

func detect_stuck_state(delta: float, moved_distance: float) -> bool:
	if not active: return false
	if moved_distance > 0.1:
		stuck_time = 0.0
		return false
	stuck_time += delta
	if stuck_time < STUCK_TIMEOUT: return false
	var failed_destination := destination
	cancel_movement()
	marker_failed = true
	marker_visible = true
	marker_closing = true
	marker_elapsed = 0.0
	global_position = failed_destination
	destination_rejected.emit(failed_destination)
	return true

func _close_marker(failed: bool) -> void:
	if marker_visible and not marker_closing:
		marker_closing = true
		marker_elapsed = 0.0
		marker_failed = failed
	set_process(marker_visible or marker_closing)
	if marker_visible: queue_redraw()

func _process(delta: float) -> void:
	if not marker_visible:
		set_process(false)
		return
	marker_phase += delta
	if marker_closing and marker_visible:
		marker_elapsed += delta
		if marker_elapsed >= MARKER_CLOSE_TIME:
			marker_visible = false
			marker_closing = false
		set_process(marker_visible or marker_closing)
	queue_redraw()

func _draw() -> void:
	if not marker_visible: return
	var progress := clampf(marker_elapsed / MARKER_CLOSE_TIME, 0.0, 1.0) if marker_closing else 0.0
	var alpha := 1.0 - progress
	var radius := (9.0 + sin(marker_phase * 4.0) * 0.7) * (1.0 - progress * 0.42)
	var primary := Color(0.32, 0.86, 0.88, 0.78 * alpha)
	var secondary := Color(0.84, 0.71, 0.42, 0.76 * alpha)
	if marker_failed:
		primary = Color(0.91, 0.43, 0.36, 0.86 * alpha)
		draw_line(Vector2(-3,-3), Vector2(3,3), primary, 1.5, true)
		draw_line(Vector2(3,-3), Vector2(-3,3), primary, 1.5, true)
		return
	draw_arc(Vector2.ZERO, radius, 0.1, TAU - 0.1, 24, primary, 1.2, true)
	draw_arc(Vector2.ZERO, radius - 2.2, marker_phase * 0.45, marker_phase * 0.45 + PI * 0.72, 16, secondary, 0.8, true)
	for index in range(4):
		var angle := marker_phase * 0.12 + float(index) * TAU / 4.0
		var axis := Vector2.RIGHT.rotated(angle)
		var inner := axis * (radius - 2.0)
		var outer := axis * (radius + 1.0)
		draw_line(inner, outer, secondary, 1.0, true)
		draw_line(outer, outer + axis.rotated(PI * 0.68) * 2.0, secondary, 1.0, true)
	draw_circle(Vector2.ZERO, 1.5, primary)
