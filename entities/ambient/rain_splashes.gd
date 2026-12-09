class_name RainSplashes
extends Node2D
## Where the rain lands: small splashes on the ground round the view, in the
## world's pixels. They lie on the ground under everything that stands on it,
## and are lit like anything else, so a lamp or the hand lantern shows them
## at night. Not drawn indoors.

## Splashes come round on a patch of ground this big, which repeats: bigger
## than any view, so one never jumps while it can be seen.
const PATCH: Vector2 = Vector2(2560.0, 1600.0)
## How many on a patch at full rain.
const COUNT: int = 340
const LIFE: float = 0.3
const EVERY: float = 0.55
const INK: Color = Color(0.92, 0.96, 1.0, 0.9)
## World units to one of the world's pixels.
const PX: float = 2.0

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var amount: float = RainStreaks.showing(get_tree())
	if amount <= 0.0:
		return
	var view: Rect2 = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(16.0)
	var middle: Vector2 = view.get_center()
	for i: int in int(COUNT * amount):
		var clock: float = _time + chance(i, 0.5) * EVERY
		var turn: float = floorf(clock / EVERY)
		var age: float = clock - turn * EVERY
		if age > LIFE:
			continue
		var at: Vector2 = Vector2(chance(i, turn), chance(i + 0.5, turn)) * PATCH
		# The copy of this patch's splash nearest the middle of the view.
		at += ((middle - at) / PATCH).round() * PATCH
		if not view.has_point(at):
			continue
		at = (at / PX).floor() * PX
		if age < LIFE / 3.0:
			draw_rect(Rect2(at, Vector2(PX, PX)), INK)
		else:
			# It jumps apart: two pixels, then further out and fainter.
			var out: float = PX if age < LIFE * 2.0 / 3.0 else PX * 2.0
			var colour: Color = INK
			colour.a *= 1.0 if out == PX else 0.55
			draw_rect(Rect2(at + Vector2(-out, -PX), Vector2(PX, PX)), colour)
			draw_rect(Rect2(at + Vector2(out, -PX), Vector2(PX, PX)), colour)


static func chance(a: float, b: float) -> float:
	return RainStreaks.chance(a, b)
