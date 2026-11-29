extends Control
## A row of filled / empty pips (attempts, turns, lives).

var total := 3
var filled := 3
var color := Color("f4c542")
var radius := 9.0
var gap := 6.0


func configure(p_total: int, p_filled: int, p_color: Color, p_radius: float = 9.0) -> void:
	total = p_total
	filled = p_filled
	color = p_color
	radius = p_radius
	custom_minimum_size = Vector2(total * (radius * 2.0 + gap), radius * 2.0 + 4.0)
	queue_redraw()


func _draw() -> void:
	for i in total:
		var c := Vector2(radius + i * (radius * 2.0 + gap), radius + 2.0)
		if i < filled:
			draw_circle(c, radius, color)
			draw_arc(c, radius, 0.0, TAU, 24, color.darkened(0.4), 2.0)
		else:
			draw_arc(c, radius - 1.0, 0.0, TAU, 24, color.darkened(0.2), 2.0)
