class_name PlanShop
extends Interactable
## The plan shop: a market stall in town. Tapping it opens the shop, where
## Heart Tokens buy plans for things to build at the sanctuary.

var _wiggle: float = 0.0
var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -44)
	pick_radius = 64.0


func _process(delta: float) -> void:
	if _wiggle <= 0.0:
		return
	_time += delta
	_wiggle = maxf(0.0, _wiggle - delta * 2.5)
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	_wiggle = 1.0
	Events.shop_opened.emit()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 52.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO, sin(_time * 30.0) * 0.03 * _wiggle)
	# A counter, two poles and a striped awning, with a rolled plan on show.
	var wood: Color = Color("b9895a")
	draw_rect(Rect2(-44, -34, 88, 34), wood)
	draw_rect(Rect2(-48, -40, 96, 8), wood.darkened(0.2))
	for x: float in [-42.0, 36.0]:
		draw_rect(Rect2(x, -84, 6, 46), wood.darkened(0.25))
	for i: int in 6:
		draw_rect(Rect2(-54 + i * 18, -100, 18, 22), Color("5a8fd0") if i % 2 == 0 else Color("fffaf0"))
	draw_rect(Rect2(-54, -80, 108, 4), Color("3f6fa8"))
	# The plan: a blue sheet with a house drawn on it.
	draw_rect(Rect2(-16, -66, 32, 24), Color("3f6fa8"))
	draw_polyline(
		PackedVector2Array([Vector2(-8, -47), Vector2(-8, -55), Vector2(0, -62), Vector2(8, -55), Vector2(8, -47), Vector2(-8, -47)]),
		Color.WHITE, 2.0, true
	)
	draw_set_transform(Vector2.ZERO)
