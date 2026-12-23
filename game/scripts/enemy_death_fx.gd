extends Node2D

var color := Color.WHITE
var variant := 0
var elapsed := 0.0
var duration := 0.34

func _ready() -> void:
	z_index = 8
	set_process(true)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= duration:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var progress := elapsed / duration
	var alpha := 1.0 - progress
	var count := 5 if variant < 5 else 8
	var base := 7.0 + progress * 18.0
	for index in range(count):
		var angle := TAU * float(index) / float(count) + float(variant) * 0.37
		var direction := Vector2.RIGHT.rotated(angle)
		var inner := direction * base * 0.35
		var outer := direction * base * (0.75 + float((index + variant) % 3) * 0.18)
		var particle_color := color
		particle_color.a = alpha
		draw_line(inner, outer, particle_color, 2.0 if variant == 5 else 1.5, true)
		draw_circle(outer, maxf(1.2, 2.4 * alpha), particle_color)
