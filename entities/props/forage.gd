class_name Forage
extends Interactable
## Something lying on the ground that can be gathered: a fallen branch, a
## loose stone, a dropped feather, a mushroom. Tap it to walk over and pick
## it up; it goes in the bag. If the bag has no room it stays where it is.

## The pictures a mushroom can have, from the sheet of pixel pictures.
const MUSHROOMS: Array[StringName] = [&"mushroom", &"mushroom_red", &"mushroom_gold"]

var item: StringName = &"wood"
## For a mushroom: which of MUSHROOMS it looks like.
var picture: StringName = &"mushroom"

var _time: float = 0.0
## Counts up from 0 once picked, for the hop into the bag.
var _pop: float = -1.0
var _refused: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -8)
	pick_radius = 38.0


func _ready() -> void:
	_time = randf() * 6.0


func _process(delta: float) -> void:
	_time += delta
	_refused = maxf(0.0, _refused - delta * 2.5)
	if _pop >= 0.0:
		_pop += delta
		if _pop > 0.45:
			queue_free()
			return
	queue_redraw()


func _on_interact(by: Player) -> void:
	if _pop >= 0.0:
		return
	by.reach(position, 0.5)
	if not GameState.add_item(item):
		# No room: it stays here, and shakes its head.
		_refused = 1.0
		return
	_pop = 0.0
	remove_from_group(&"interactable")


func _draw() -> void:
	super._draw()
	var at: Vector2 = Vector2(sin(_time * 34.0) * 4.0 * _refused, -8.0)
	var size_by: float = 0.85
	if _pop >= 0.0:
		# Hop up and shrink away into the bag.
		var t: float = _pop / 0.45
		at += Vector2(0, -70.0 * t + 30.0 * t * t)
		size_by *= 1.0 - t * 0.7
	else:
		draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.13))
		draw_set_transform(Vector2.ZERO)
	if item == &"mushroom":
		# A mushroom growing: its own picture, standing on the ground.
		draw_set_transform(at + Vector2(0, 8), 0.0, Vector2.ONE * (size_by / 0.85))
		PixelLook.draw(self, picture, Vector2.ZERO, 4.0)
		draw_set_transform(Vector2.ZERO)
	else:
		ItemIcons.draw(self, item, at, size_by)
	# A glint now and then, so it reads as something to pick up.
	var glint: float = fmod(_time, 3.4)
	if _pop < 0.0 and glint < 0.5:
		var arm: float = sin(glint / 0.5 * PI) * 6.0
		var spot: Vector2 = at + Vector2(10, -12)
		draw_line(spot - Vector2(arm, 0), spot + Vector2(arm, 0), Color(1, 1, 1, 0.9), 2.0, true)
		draw_line(spot - Vector2(0, arm), spot + Vector2(0, arm), Color(1, 1, 1, 0.9), 2.0, true)
