class_name OnceFx
extends Node2D
## A small effect that plays once and is gone: the dust at a charging pal's
## heels, and the shock lines of its noise. The two pictures are from the
## PVFX Foundry effects pack (CC0), its hard-edged versions, drawn at twice
## their size like the packs' other pieces.

enum Kind { DUST, SHOCK }

const SHEETS: Dictionary[Kind, Texture2D] = {
	Kind.DUST: preload("res://art/effects/pixel/skid_dust.png"),
	Kind.SHOCK: preload("res://art/effects/pixel/shock_lines.png"),
}
## A frame's size in its sheet, the frames in it, seconds a frame, and the
## point of the frame that sits on this node.
const SIZES: Dictionary[Kind, Vector2] = {Kind.DUST: Vector2(58, 36), Kind.SHOCK: Vector2(48, 48)}
const FRAMES: Dictionary[Kind, int] = {Kind.DUST: 12, Kind.SHOCK: 8}
const SECONDS: Dictionary[Kind, float] = {Kind.DUST: 0.06, Kind.SHOCK: 0.065}
const PIVOTS: Dictionary[Kind, Vector2] = {Kind.DUST: Vector2(44, 30), Kind.SHOCK: Vector2(24, 30)}
## Both sheets are eight frames across.
const ACROSS: int = 8
## A pack pixel is two of the world's.
const BIG: float = 2.0

var kind: Kind = Kind.DUST
## Drawn the other way round: dust behind a pal running left.
var flipped: bool = false
var _time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func frame() -> int:
	return int(_time / SECONDS[kind])


func _process(delta: float) -> void:
	_time += delta
	if frame() >= FRAMES[kind]:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var at: int = mini(frame(), FRAMES[kind] - 1)
	var extent: Vector2 = SIZES[kind]
	var source: Rect2 = Rect2(Vector2(at % ACROSS, at / ACROSS) * extent, extent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-BIG if flipped else BIG, BIG))
	draw_texture_rect_region(SHEETS[kind], Rect2(-PIVOTS[kind], extent), source)
