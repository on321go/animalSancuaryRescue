class_name Glow
extends PointLight2D
## A warm light that comes on by itself as it gets dark: a window, a lantern,
## the lighthouse lamp. It follows DayClock.darkness(), so it is off all day.

## One soft round patch of light, shared by every glow.
static var _patch: GradientTexture2D

## How far the light reaches, in pixels.
var reach: float = 180.0
## How bright it is at full night.
var strength: float = 1.0


## A glow at a spot, ready to be added to whatever it lights from.
static func make(at: Vector2, how_far: float, how_bright: float = 1.0) -> Glow:
	var glow: Glow = Glow.new()
	glow.position = at
	glow.reach = how_far
	glow.strength = how_bright
	return glow


func _init() -> void:
	if _patch == null:
		var fade: Gradient = Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1, 1, 1, 0))
		_patch = GradientTexture2D.new()
		_patch.gradient = fade
		_patch.width = 256
		_patch.height = 256
		_patch.fill = GradientTexture2D.FILL_RADIAL
		_patch.fill_from = Vector2(0.5, 0.5)
		_patch.fill_to = Vector2(1.0, 0.5)
	texture = _patch
	color = Color(1.0, 0.84, 0.58)
	energy = 0.0
	enabled = false


func _ready() -> void:
	texture_scale = reach / 128.0


func _process(_delta: float) -> void:
	energy = strength * DayClock.darkness()
	enabled = energy > 0.01
