extends Node2D
var heavy := false
var life := 0.17
func _ready() -> void: queue_redraw()
func _process(delta: float) -> void:
    life -= delta
    if life <= 0.0: queue_free()
    queue_redraw()
func _draw() -> void:
    var t := 1.0 - life/0.17
    var radius := (8.0 if heavy else 5.0) + t*(22.0 if heavy else 13.0)
    var c := Color(1.0,0.76,0.42,1.0-t) if heavy else Color(0.64,0.91,0.94,1.0-t)
    draw_arc(Vector2.ZERO,radius,0,TAU,18,c,2.0,true)
    for i in range(5):
        var a := float(i)*TAU/5.0 + t
        draw_line(Vector2(cos(a),sin(a))*radius*0.55,Vector2(cos(a),sin(a))*radius*1.25,c,1.5)
