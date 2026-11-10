class_name NeedIcons
extends RefCounted
## The picture for each need, shared by world bubbles and UI cards.


static func draw(canvas: CanvasItem, need: String, center: Vector2) -> void:
	match need:
		"hungry":
			# An empty bowl.
			canvas.draw_colored_polygon(
				PackedVector2Array(
					[
						center + Vector2(-13, -3), center + Vector2(13, -3),
						center + Vector2(8, 9), center + Vector2(-8, 9),
					]
				),
				Color("e8674f")
			)
			canvas.draw_rect(Rect2(center + Vector2(-14, -6), Vector2(28, 4)), Color("c94f3b"))
		"lonely":
			# A broken-line heart: wants company.
			Emote.draw_heart(canvas, center + Vector2(0, -3), 16.0, Color("9fb4c9"))
		"dirty":
			for offset: Vector2 in [Vector2(-6, 2), Vector2(5, -4), Vector2(3, 6)]:
				canvas.draw_circle(center + offset, 5.0, Color("8a6a4a"))
		"hurt":
			canvas.draw_rect(Rect2(center + Vector2(-12, -5), Vector2(24, 10)), Color("f3c9a8"))
			canvas.draw_rect(Rect2(center + Vector2(-4, -5), Vector2(8, 10)), Color("fff7e8"))
		_:
			canvas.draw_circle(center, 5.0, Color("9fb4c9"))
