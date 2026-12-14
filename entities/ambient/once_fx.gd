class_name OnceFx
extends Node2D
## A small effect that plays once and is gone: the dust at a charging pal's
## heels, and the shock lines of its noise; an arrow sticking where it hit, a
## spark and a burst of splinters, a shock trap going off and the crackle on
## what it stuns (the attack test); and the Mage's: her bolt landing, ice
## closing over something and breaking off it, a burst of frost, and the
## two ends of a blink; and the Warrior's: her slash, the ring of her Sweep,
## the ground under her Stomp and the lines of her Charge. The pictures are from the
## PVFX Foundry effects pack (CC0), its hard-edged versions, drawn at twice
## their size like the packs' other pieces.

enum Kind { DUST, SHOCK, ARROW_HIT, SPARK, SPLINTER, BURST, ELECTRIFIED, BOLT_HIT, ENCASE, SHATTER, NOVA, BLINK_OUT, TELEPORT_IN, SLASH, SPIN, SLAM, SPEED }

const SHEETS: Dictionary[Kind, Texture2D] = {
	Kind.DUST: preload("res://art/effects/pixel/skid_dust.png"),
	Kind.SHOCK: preload("res://art/effects/pixel/shock_lines.png"),
	Kind.ARROW_HIT: preload("res://art/effects/pixel/arrow_hit.png"),
	Kind.SPARK: preload("res://art/effects/pixel/hit_spark.png"),
	Kind.SPLINTER: preload("res://art/effects/pixel/wood_splinter.png"),
	Kind.BURST: preload("res://art/effects/pixel/static_burst.png"),
	Kind.ELECTRIFIED: preload("res://art/effects/pixel/electrified.png"),
	Kind.BOLT_HIT: preload("res://art/effects/pixel/fireball_hit.png"),
	Kind.ENCASE: preload("res://art/effects/pixel/freeze_encase.png"),
	Kind.SHATTER: preload("res://art/effects/pixel/ice_shatter.png"),
	Kind.NOVA: preload("res://art/effects/pixel/frost_nova.png"),
	Kind.BLINK_OUT: preload("res://art/effects/pixel/blink_out.png"),
	Kind.TELEPORT_IN: preload("res://art/effects/pixel/teleport_in.png"),
	Kind.SLASH: preload("res://art/effects/pixel/sword_slash.png"),
	Kind.SPIN: preload("res://art/effects/pixel/spin_slash.png"),
	Kind.SLAM: preload("res://art/effects/pixel/ground_slam.png"),
	Kind.SPEED: preload("res://art/effects/pixel/speed_lines.png"),
}
## A frame's size in its sheet, the frames in it, seconds a frame, and the
## point of the frame that sits on this node.
const SIZES: Dictionary[Kind, Vector2] = {Kind.DUST: Vector2(58, 36), Kind.SHOCK: Vector2(48, 48), Kind.ARROW_HIT: Vector2(64, 32), Kind.SPARK: Vector2(64, 64), Kind.SPLINTER: Vector2(50, 40), Kind.BURST: Vector2(112, 112), Kind.ELECTRIFIED: Vector2(48, 56), Kind.BOLT_HIT: Vector2(64, 56), Kind.ENCASE: Vector2(56, 64), Kind.SHATTER: Vector2(100, 64), Kind.NOVA: Vector2(120, 76), Kind.BLINK_OUT: Vector2(64, 80), Kind.TELEPORT_IN: Vector2(40, 64), Kind.SLASH: Vector2(104, 64), Kind.SPIN: Vector2(120, 72), Kind.SLAM: Vector2(128, 64), Kind.SPEED: Vector2(78, 56)}
const FRAMES: Dictionary[Kind, int] = {Kind.DUST: 12, Kind.SHOCK: 8, Kind.ARROW_HIT: 17, Kind.SPARK: 8, Kind.SPLINTER: 14, Kind.BURST: 13, Kind.ELECTRIFIED: 14, Kind.BOLT_HIT: 13, Kind.ENCASE: 20, Kind.SHATTER: 23, Kind.NOVA: 18, Kind.BLINK_OUT: 19, Kind.TELEPORT_IN: 19, Kind.SLASH: 14, Kind.SPIN: 14, Kind.SLAM: 19, Kind.SPEED: 12}
const SECONDS: Dictionary[Kind, float] = {Kind.DUST: 0.06, Kind.SHOCK: 0.065, Kind.ARROW_HIT: 0.06, Kind.SPARK: 0.08, Kind.SPLINTER: 0.06, Kind.BURST: 0.06, Kind.ELECTRIFIED: 0.065, Kind.BOLT_HIT: 0.07, Kind.ENCASE: 0.07, Kind.SHATTER: 0.07, Kind.NOVA: 0.08, Kind.BLINK_OUT: 0.06, Kind.TELEPORT_IN: 0.06, Kind.SLASH: 0.035, Kind.SPIN: 0.03, Kind.SLAM: 0.06, Kind.SPEED: 0.04}
const PIVOTS: Dictionary[Kind, Vector2] = {Kind.DUST: Vector2(44, 30), Kind.SHOCK: Vector2(24, 30), Kind.ARROW_HIT: Vector2(50, 17), Kind.SPARK: Vector2(32, 32), Kind.SPLINTER: Vector2(22, 26), Kind.BURST: Vector2(56, 58), Kind.ELECTRIFIED: Vector2(24, 47), Kind.BOLT_HIT: Vector2(42, 32), Kind.ENCASE: Vector2(28, 57), Kind.SHATTER: Vector2(50, 54), Kind.NOVA: Vector2(60, 50), Kind.BLINK_OUT: Vector2(32, 72), Kind.TELEPORT_IN: Vector2(20, 57), Kind.SLASH: Vector2(52, 30), Kind.SPIN: Vector2(60, 34), Kind.SLAM: Vector2(64, 44), Kind.SPEED: Vector2(39, 28)}
## The frame one that stays (`stays`) holds on, where that is not its last:
## the ice whole, before its sheet breaks it up again.
const STAY_AT: Dictionary[Kind, int] = {Kind.ENCASE: 8}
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
## More than 0: it plays once and stays on its last frame until this many
## seconds have gone (the ice round something frozen).
var stays: float = 0.0
## How many times its usual speed it plays at.
var speed: float = 1.0
var _time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func frame() -> int:
	return int(_time * speed / SECONDS[kind])


func _process(delta: float) -> void:
	_time += delta
	if _time >= maxf(lasts, stays) if lasts > 0.0 or stays > 0.0 else frame() >= FRAMES[kind]:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var at: int = frame() % FRAMES[kind] if lasts > 0.0 else mini(frame(), FRAMES[kind] - 1)
	if stays > 0.0:
		at = mini(frame(), STAY_AT.get(kind, FRAMES[kind] - 1))
	var extent: Vector2 = SIZES[kind]
	var source: Rect2 = Rect2(Vector2(at % ACROSS, at / ACROSS) * extent, extent)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-BIG if flipped else BIG, BIG))
	draw_texture_rect_region(SHEETS[kind], Rect2(-PIVOTS[kind], extent), source)
