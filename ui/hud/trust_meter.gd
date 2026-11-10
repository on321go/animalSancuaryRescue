class_name TrustMeter
extends Control
## Heart-capped bar that fills as trust grows.

var value: float = 0.0:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(380, 40)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var bar: Rect2 = Rect2(34, 8, size.x - 34, size.y - 16)
	var radius: float = bar.size.y / 2.0
	_draw_pill(bar, Color("e8dfcf"))
	if value > 0.0:
		var fill: Rect2 = bar
		fill.size.x = maxf(bar.size.y, bar.size.x * value)
		_draw_pill(fill, Color("ff8fa8"))
	Emote.draw_heart(self, Vector2(20, size.y / 2.0 - 4.0), radius * 1.5, Color("ff6f8f"))


func _draw_pill(rect: Rect2, color: Color) -> void:
	var r: float = rect.size.y / 2.0
	draw_rect(Rect2(rect.position.x + r, rect.position.y, rect.size.x - 2.0 * r, rect.size.y), color)
	draw_circle(Vector2(rect.position.x + r, rect.position.y + r), r, color)
	draw_circle(Vector2(rect.end.x - r, rect.position.y + r), r, color)
