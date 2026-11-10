class_name Obstacle
extends Node2D
## Placeholder bush or rock, drawn in code. Its origin is its base, for Y-sorting.

enum Kind { BUSH, ROCK }

var kind: Kind = Kind.BUSH
var variation: float = 0.0
var cell: Vector2i
## True while an animal is hiding inside: the bush shakes and sends out rings.
var rustling: bool = false:
	set(value):
		rustling = value
		_time = 0.0
		set_process(value)
		queue_redraw()

var _time: float = 0.0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.15))
	var phase: float = fmod(_time, 2.2)
	var shaking: bool = rustling and phase < 0.8
	draw_set_transform(Vector2(sin(_time * 30.0) * 3.0 if shaking else 0.0, 0))
	if shaking:
		var t: float = phase / 0.8
		for i: int in 2:
			var ring_t: float = clampf(t - i * 0.25, 0.0, 1.0)
			if ring_t > 0.0:
				draw_arc(
					Vector2(0, -26), 34.0 + ring_t * 40.0, 0.0, TAU, 40,
					Color(1, 1, 1, (1.0 - ring_t) * 0.8), 3.0, true
				)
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
