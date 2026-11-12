class_name FoundPlan
extends Interactable
## A rolled-up plan lying out in the world. It twinkles so it can be spotted.
## Tapping it picks it up, and the player then knows how to build the thing.

@export var plan: StringName

var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -10)
	pick_radius = 52.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	if GameState.find_plan(plan):
		queue_free()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO, -0.25)
	# A blue roll of paper tied with a ribbon.
	draw_rect(Rect2(-22, -16, 44, 16), Color("3f6fa8"))
	draw_circle(Vector2(-22, -8), 8.0, Color("5a8fd0"))
	draw_circle(Vector2(-22, -8), 4.0, Color("fffaf0"))
	draw_circle(Vector2(22, -8), 8.0, Color("3f6fa8"))
	draw_rect(Rect2(-4, -17, 8, 18), Color("ff8fa8"))
	draw_set_transform(Vector2.ZERO)
	# Twinkles going round it.
	for i: int in 3:
		var angle: float = _time * 1.6 + TAU * i / 3.0
		var at: Vector2 = Vector2(0, -14) + Vector2(cos(angle) * 30.0, sin(angle) * 16.0)
		var size: float = 3.0 + sin(_time * 5.0 + i * 2.0) * 1.5
		draw_line(at - Vector2(size * 2.0, 0), at + Vector2(size * 2.0, 0), Color("ffe27a"), 2.0)
		draw_line(at - Vector2(0, size * 2.0), at + Vector2(0, size * 2.0), Color("ffe27a"), 2.0)
