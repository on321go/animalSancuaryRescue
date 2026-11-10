class_name Obstacle
extends Node2D
## Placeholder bush or rock, drawn in code. Its origin is its base, for Y-sorting.

enum Kind { BUSH, ROCK }

var kind: Kind = Kind.BUSH
var variation: float = 0.0


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	if kind == Kind.BUSH:
		var green: Color = Color("3f8f4a").lerp(Color("4fa35a"), variation)
		draw_circle(Vector2(-14, -18), 20.0, green.darkened(0.08))
		draw_circle(Vector2(14, -18), 20.0, green.darkened(0.08))
		draw_circle(Vector2(0, -32), 24.0, green)
		draw_circle(Vector2(-6, -38), 5.0, green.lightened(0.18))
	else:
		var grey: Color = Color("9aa3a8").lerp(Color("b3b9bc"), variation)
		draw_circle(Vector2(0, -16), 24.0, grey.darkened(0.1))
		draw_circle(Vector2(8, -22), 16.0, grey)
		draw_circle(Vector2(10, -28), 5.0, grey.lightened(0.2))
