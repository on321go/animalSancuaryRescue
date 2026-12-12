class_name RainSplashes
extends Node2D
## Where the rain lands: on land a small splash that opens into a crown, on
## water a ring that widens and fades, round the view and in the world's
## pixels. They lie on the ground under everything that stands on it, and
## are lit like anything else, so a lamp or the hand lantern shows them at
## night. Not drawn indoors.

## Splashes come round on a patch of ground this big, which repeats: bigger
## than any view, so one never jumps while it can be seen.
const PATCH: Vector2 = Vector2(2560.0, 1600.0)
## How many on a patch at full rain.
const COUNT: int = 340
const LIFE: float = 0.5
const EVERY: float = 0.8
const INK: Color = Color(0.92, 0.96, 1.0, 0.9)
## World units to one of the world's pixels, and to one square of a splash.
const PX: float = 2.0
const BIG: float = 4.0

## The island they fall on: it knows where the water is.
var island: Island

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
	# A storm lands half as many again.
	for i: int in int(COUNT * amount * (1.0 + 0.5 * Weather.storm_amount)):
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
		at = (at / BIG).floor() * BIG
		# A third of its life in each of three shapes.
		var stage: int = mini(int(age / LIFE * 3.0), 2)
		if island and Island.PIXEL_WET.has(island.terrain_at(Vector2i((at / Biome.CELL).floor()))):
			_draw_ring(at, stage)
		else:
			_draw_splash(at, stage)


## On land: a square two pixels across, then a crown jumping up and apart.
func _draw_splash(at: Vector2, stage: int) -> void:
	var square: Vector2 = Vector2(BIG, BIG)
	if stage == 0:
		draw_rect(Rect2(at, square), INK)
		return
	draw_rect(Rect2(at + Vector2(-BIG, -BIG), square), INK)
	draw_rect(Rect2(at + Vector2(BIG, -BIG), square), INK)
	if stage == 2:
		var faint: Color = INK
		faint.a *= 0.55
		draw_rect(Rect2(at + Vector2(-BIG * 2.0, -BIG), square), faint)
		draw_rect(Rect2(at + Vector2(BIG * 2.0, -BIG), square), faint)


## On water: a flat ring a pixel thick that widens and fades.
func _draw_ring(at: Vector2, stage: int) -> void:
	var wide: float = [3.0, 4.0, 6.0][stage] * PX
	var tall: float = [2.0, 3.0, 3.0][stage] * PX
	var colour: Color = INK
	colour.a *= [0.85, 0.6, 0.35][stage]
	draw_rect(Rect2(at + Vector2(-wide + PX, -tall), Vector2(wide * 2.0 - PX * 2.0, PX)), colour)
	draw_rect(Rect2(at + Vector2(-wide + PX, tall - PX), Vector2(wide * 2.0 - PX * 2.0, PX)), colour)
	draw_rect(Rect2(at + Vector2(-wide, -tall + PX), Vector2(PX, tall * 2.0 - PX * 2.0)), colour)
	draw_rect(Rect2(at + Vector2(wide - PX, -tall + PX), Vector2(PX, tall * 2.0 - PX * 2.0)), colour)


static func chance(a: float, b: float) -> float:
	return RainStreaks.chance(a, b)
