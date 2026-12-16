extends Node2D
var strength := 0
func _ready() -> void: queue_redraw()
func _draw() -> void:
    var radius := 48.0 + float(strength)*8.0
    var half_angle := deg_to_rad(48.0 + float(strength)*5.0)
    var points := PackedVector2Array()
    points.append(Vector2.ZERO)
    for i in range(17):
        var angle := -half_angle + float(i)/16.0*half_angle*2.0
        points.append(Vector2(cos(angle),sin(angle))*radius)
    draw_colored_polygon(points, Color(0.34,0.77,0.85,0.20 if strength < 3 else 0.31))
    draw_arc(Vector2.ZERO,radius,-half_angle,half_angle,22,Color(0.72,0.96,0.92,0.82),2.4 if strength < 3 else 3.2,true)
    draw_arc(Vector2.ZERO,radius-5,-half_angle*0.72,half_angle*0.72,18,Color(0.42,0.75,0.87,0.52),1.2,true)
