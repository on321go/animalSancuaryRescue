class_name SupplyShed
extends Interactable
## The supply shed at the sanctuary. Tapping it tips the building materials
## in the bag into the shed and shows what it holds. Build mode draws from it.

var _wiggle: float = 0.0
var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -42)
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
	draw_circle(Vector2.ZERO, 62.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2(0, 0), sin(_time * 30.0) * 0.03 * _wiggle)
	# Joey's picture: a timber shed with a green roof, a lantern and a flower box.
	PixelLook.draw(self, &"shed", Vector2.ZERO, 6.0)
	draw_set_transform(Vector2.ZERO)
