extends Node2D
var heavy := false
var critical := false
var life := 0.12
func _ready() -> void:
    z_index = 12
    queue_redraw()
func _process(delta: float) -> void:
    life -= delta
    if life <= 0.0: queue_free()
    queue_redraw()
func _draw() -> void:
    var t := 1.0 - life / 0.12
    var color := Color(0.96, 0.78, 0.49, 1.0 - t) if critical else Color(0.80, 0.72, 0.61, 0.92 - t)
    var reach := (7.0 if heavy else 4.0) * t
    var count := 5 if heavy else 3
    for index in range(count):
        var angle := TAU * float(index) / float(count) + 0.31
        var axis := Vector2.RIGHT.rotated(angle)
        var origin := axis * reach * 0.35
        draw_line(origin, origin + axis * (3.0 if heavy else 2.0), color, 1.2, true)
        if heavy:
            draw_line(origin + axis.rotated(0.55) * 1.5, origin + axis * 4.0, Color(0.60, 0.53, 0.44, 0.85 - t), 1.0, true)
