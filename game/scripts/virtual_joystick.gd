extends Control
class_name LAGJoystick
signal direction_changed(value: Vector2)
var value := Vector2.ZERO
var active := false
var pointer := -1
var knob := Vector2.ZERO
func _ready() -> void:
    custom_minimum_size = Vector2(150, 150)
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()
func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and (pointer == -1 or pointer == event.index):
            pointer = event.index
            active = true
            _update_value(event.position)
        elif not event.pressed and pointer == event.index:
            pointer = -1
            active = false
            value = Vector2.ZERO
            knob = size * 0.5
            direction_changed.emit(value)
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == pointer:
        _update_value(event.position)
    elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        active = event.pressed
        if active:
            _update_value(event.position)
        else:
            value = Vector2.ZERO
            knob = size * 0.5
            direction_changed.emit(value)
            queue_redraw()
    elif event is InputEventMouseMotion and active:
        _update_value(event.position)
func _update_value(point: Vector2) -> void:
    var center := size * 0.5
    var delta := point - center
    var radius := minf(size.x, size.y) * 0.34
    value = (delta / radius).limit_length(1.0)
    knob = center + value * radius
    direction_changed.emit(value)
    queue_redraw()
func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, minf(size.x, size.y) * 0.45, Color(0.02,0.035,0.065,0.58))
    draw_arc(center, minf(size.x, size.y) * 0.45, 0.0, TAU, 48, Color(0.45,0.65,0.73,0.35), 2.0, true)
    draw_circle(knob, minf(size.x, size.y) * 0.22, Color(0.22,0.56,0.66,0.5))
    draw_arc(knob, minf(size.x, size.y) * 0.22, 0.0, TAU, 32, Color(0.65,0.88,0.9,0.7), 2.0, true)
