class_name Emote
extends Node2D
## A small heart or question mark that floats up from an animal and fades.

enum Kind { HEART, BIG_HEART, UNSURE }

var kind: Kind = Kind.HEART


func _ready() -> void:
	z_index = 10
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", position.y - 36.0, 0.9).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tween.chain().tween_callback(queue_free)


func _draw() -> void:
	if kind == Kind.UNSURE:
		draw_circle(Vector2.ZERO, 16.0, Color(1, 1, 1, 0.95))
		draw_arc(Vector2(0, -4), 6.0, -PI, PI * 0.5, 12, Color("5b6b7a"), 3.5, true)
		draw_line(Vector2(0, 2), Vector2(0, 5), Color("5b6b7a"), 3.5, true)
		draw_circle(Vector2(0, 10), 2.2, Color("5b6b7a"))
		return
	draw_heart(self, Vector2.ZERO, 22.0 if kind == Kind.BIG_HEART else 13.0, Color("ff6f8f"))


static func draw_heart(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	var r: float = size * 0.5
	canvas.draw_circle(center + Vector2(-r * 0.9, -r * 0.4), r, color)
	canvas.draw_circle(center + Vector2(r * 0.9, -r * 0.4), r, color)
	canvas.draw_colored_polygon(
		PackedVector2Array(
			[
				center + Vector2(-r * 1.82, 0.0),
				center + Vector2(r * 1.82, 0.0),
				center + Vector2(0.0, r * 2.1),
			]
		),
		color
	)
