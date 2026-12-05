class_name PlanShop
extends Interactable
## The plan shop: the hall by the town square. Tapping the hall or the board
## at its door opens the shop, where
## Heart Tokens buy plans for things to build at the sanctuary.

var _wiggle: float = 0.0
var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -130)
	pick_radius = 150.0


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
	draw_set_transform(Vector2.ZERO, sin(_time * 30.0) * 0.03 * _wiggle)
	# A board by the hall's door: a blue sheet with a house drawn on it.
	draw_rect(Rect2(-3, -30, 6, 32), Color("8a5a34"))
	draw_rect(Rect2(-20, -62, 40, 32), Color("3f6fa8"))
	draw_rect(Rect2(-20, -62, 40, 32), Color("8a5a34"), false, 3.0)
	draw_polyline(
		PackedVector2Array([Vector2(-8, -39), Vector2(-8, -47), Vector2(0, -54), Vector2(8, -47), Vector2(8, -39), Vector2(-8, -39)]),
		Color.WHITE, 2.0, true
	)
	draw_set_transform(Vector2.ZERO)
