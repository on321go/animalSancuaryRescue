class_name OnceFx
extends Node2D
## A small effect that plays once and is gone: the dust at a charging pal's
## heels, and the shock lines of its noise; an arrow sticking where it hit, a
## spark and a burst of splinters, a shock trap going off and the crackle on
## what it stuns (the attack test). The pictures are from the
## PVFX Foundry effects pack (CC0), its hard-edged versions, drawn at twice
## their size like the packs' other pieces.

enum Kind { DUST, SHOCK, ARROW_HIT, SPARK, SPLINTER, BURST, ELECTRIFIED }

const SHEETS: Dictionary[Kind, Texture2D] = {
	Kind.DUST: preload("res://art/effects/pixel/skid_dust.png"),
	Kind.SHOCK: preload("res://art/effects/pixel/shock_lines.png"),
	Kind.ARROW_HIT: preload("res://art/effects/pixel/arrow_hit.png"),
	Kind.SPARK: preload("res://art/effects/pixel/hit_spark.png"),
	Kind.SPLINTER: preload("res://art/effects/pixel/wood_splinter.png"),
	Kind.BURST: preload("res://art/effects/pixel/static_burst.png"),
	Kind.ELECTRIFIED: preload("res://art/effects/pixel/electrified.png"),
}
## A frame's size in its sheet, the frames in it, seconds a frame, and the
## point of the frame that sits on this node.
const SIZES: Dictionary[Kind, Vector2] = {Kind.DUST: Vector2(58, 36), Kind.SHOCK: Vector2(48, 48), Kind.ARROW_HIT: Vector2(64, 32), Kind.SPARK: Vector2(64, 64), Kind.SPLINTER: Vector2(50, 40), Kind.BURST: Vector2(112, 112), Kind.ELECTRIFIED: Vector2(48, 56)}
const FRAMES: Dictionary[Kind, int] = {Kind.DUST: 12, Kind.SHOCK: 8, Kind.ARROW_HIT: 17, Kind.SPARK: 8, Kind.SPLINTER: 14, Kind.BURST: 13, Kind.ELECTRIFIED: 14}
const SECONDS: Dictionary[Kind, float] = {Kind.DUST: 0.06, Kind.SHOCK: 0.065, Kind.ARROW_HIT: 0.06, Kind.SPARK: 0.08, Kind.SPLINTER: 0.06, Kind.BURST: 0.06, Kind.ELECTRIFIED: 0.065}
const PIVOTS: Dictionary[Kind, Vector2] = {Kind.DUST: Vector2(44, 30), Kind.SHOCK: Vector2(24, 30), Kind.ARROW_HIT: Vector2(50, 17), Kind.SPARK: Vector2(32, 32), Kind.SPLINTER: Vector2(22, 26), Kind.BURST: Vector2(56, 58), Kind.ELECTRIFIED: Vector2(24, 47)}
## Every sheet is eight frames across.
const ACROSS: int = 8
## A pack pixel is two of the world's.
const BIG: float = 2.0

var kind: Kind = Kind.DUST
## Drawn the other way round: dust behind a pal running left.
var flipped: bool = false
## More than 0: it plays round and round for this many seconds, then goes
## (the crackle on something a shock trap has stunned).
var lasts: float = 0.0
var _time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func frame() -> int:
	return int(_time / SECONDS[kind])


func _process(delta: float) -> void:
	_time += delta
	if _time >= lasts if lasts > 0.0 else frame() >= FRAMES[kind]:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var at: int = frame() % FRAMES[kind] if lasts > 0.0 else mini(frame(), FRAMES[kind] - 1)
	var extent: Vector2 = SIZES[kind]
	var source: Rect2 = Rect2(Vector2(at % ACROSS, at / ACROSS) * extent, extent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-BIG if flipped else BIG, BIG))
	draw_texture_rect_region(SHEETS[kind], Rect2(-PIVOTS[kind], extent), source)
