class_name TapMarker
extends Node2D
## Ring that shows where the player tapped, then fades.

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0


func _draw() -> void:
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 4.0, true)


func show_at(world_pos: Vector2) -> void:
	position = world_pos
	if _tween:
		_tween.kill()
	modulate.a = 1.0
	scale = Vector2(0.6, 0.6)
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, 0.6).set_delay(0.2)
