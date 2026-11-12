class_name SupplyShed
extends Interactable
## The supply shed at the sanctuary. Tapping it tips the building materials
## in the bag into the shed and shows what it holds. Build mode draws from it.

var _wiggle: float = 0.0
var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -44)
	pick_radius = 62.0


func _process(delta: float) -> void:
	if _wiggle <= 0.0:
		return
	_time += delta
	_wiggle = maxf(0.0, _wiggle - delta * 2.5)
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	_wiggle = 1.0
	Events.shed_opened.emit(GameState.stow_bag())


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 50.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2(0, 0), sin(_time * 30.0) * 0.03 * _wiggle)
	# Plank walls, a slanted roof and an open doorway with a crate inside.
	var wall: Color = Color("b9895a")
	draw_rect(Rect2(-42, -64, 84, 64), wall)
	for x: float in [-21.0, 0.0, 21.0]:
		draw_line(Vector2(x, -64), Vector2(x, 0), wall.darkened(0.18), 2.0)
	draw_rect(Rect2(-16, -44, 32, 44), Color("5c4030"))
	draw_rect(Rect2(-11, -16, 22, 16), Color("d9b98a"))
	draw_rect(Rect2(-11, -16, 22, 16), Color("96673f"), false, 2.0)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-52, -60), Vector2(-40, -92), Vector2(40, -92), Vector2(52, -60)]),
		Color("6f8fa8")
	)
	draw_rect(Rect2(-52, -62, 104, 6), Color("57748c"))
	draw_set_transform(Vector2.ZERO)
