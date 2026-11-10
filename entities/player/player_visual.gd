class_name PlayerVisual
extends Node2D
## Placeholder look for the player, drawn in code. Swap this scene for
## final art later; keep set_motion() so player.gd does not change.

@export var body_color: Color = Color("e8674f")
@export var skin_color: Color = Color("f6d2b0")

var _facing: float = 1.0
var _moving: bool = false
var _time: float = 0.0


func set_motion(motion: Vector2) -> void:
	_moving = motion.length_squared() > 0.0001
	if absf(motion.x) > 0.01:
		_facing = signf(motion.x)


func _process(delta: float) -> void:
	_time += delta * (10.0 if _moving else 2.5)
	queue_redraw()


func _draw() -> void:
	var bob: float = sin(_time) * (3.0 if _moving else 1.0)
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, bob))
	# Body
	draw_circle(Vector2(0, -18), 18.0, body_color)
	draw_rect(Rect2(-18, -18, 36, 14), body_color)
	# Head
	draw_circle(Vector2(0, -46), 16.0, skin_color)
	# Eyes look the way the player is walking.
	var eye_shift: float = 4.0 * _facing
	draw_circle(Vector2(-5 + eye_shift, -47), 2.5, Color("3a2e2a"))
	draw_circle(Vector2(5 + eye_shift, -47), 2.5, Color("3a2e2a"))
	draw_set_transform(Vector2.ZERO)
