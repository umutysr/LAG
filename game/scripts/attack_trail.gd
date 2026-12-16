extends Node2D
var strength := 0
func _ready() -> void: queue_redraw()
func _draw() -> void:
    var radius := 60.0 + float(strength)*10.0
    var points := PackedVector2Array()
    points.append(Vector2.ZERO)
    for i in range(17):
        var angle := deg_to_rad(-118.0 + float(i)/16.0*236.0)
        points.append(Vector2(cos(angle),sin(angle))*radius)
    draw_colored_polygon(points, Color(0.38,0.88,0.92,0.27))
    draw_arc(Vector2.ZERO,radius,deg_to_rad(-118),deg_to_rad(118),22,Color(0.72,0.96,0.92,0.86),3.5,true)
    draw_arc(Vector2.ZERO,radius-7,deg_to_rad(-90),deg_to_rad(90),18,Color(0.42,0.75,0.87,0.58),1.5,true)
