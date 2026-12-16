class_name RainStreaks
extends Control
## Rain falling across the view: short slanted streaks in the world's chunky
## pixels, under the HUD's buttons and cards. It follows Weather.amount, is
## fainter at night, and is not drawn indoors. Drawn in code, a few rectangles
## a streak, with no noise shader.

## Streaks on a 1280 by 720 view at full rain; a bigger view has more.
const COUNT: int = 150
## Pixels a second down the screen; a streak leans one pixel left for three down.
const FALL: float = 1150.0
const INK: Color = Color(0.9, 0.95, 1.0, 0.8)
## How much of its strength a streak keeps at full night.
const NIGHT_KEEPS: float = 0.55
## A storm has this many times the streaks, falling this much faster, and
## each leans two pixels left for three down.
const STORM_COUNT: float = 1.9
const STORM_FALL: float = 1.25

## How far a streak of even speed has fallen since the game opened, in
## pixels. Added up a frame at a time at the speed of that moment: a storm
## coming on or clearing changes the speed, and a streak's place must not
## jump, or run backwards, when it does.
var fallen: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	fallen += delta * fall_speed()
	queue_redraw()


## Pixels a second the rain falls now: faster the more of a storm is here.
static func fall_speed() -> float:
	return FALL * lerpf(1.0, STORM_FALL, Weather.storm_amount)


## How much rain shows where the player is: none indoors.
static func showing(tree: SceneTree) -> float:
	if Weather.amount <= 0.0:
		return 0.0
	var island: Island = tree.get_first_node_in_group(&"island") as Island
	return 0.0 if island and island.under_roof() else Weather.amount


## A steady number from 0 to 1 for a streak or a splash.
static func chance(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


func _draw() -> void:
	var amount: float = showing(get_tree())
	if amount <= 0.0:
		return
	# One of the world's pixels, in the HUD's units.
	var stretch: float = maxf(0.01, get_viewport().get_stretch_transform().get_scale().y)
	var px: float = 2.0 * Player.view_zoom(stretch)
	var ink: Color = INK
	ink.a *= lerpf(1.0, NIGHT_KEEPS, DayClock.darkness())
	var storm: float = Weather.storm_amount
	# In a storm the rain is driven: more of a lean.
	var lean: float = 2.0 if storm > 0.5 else 1.0
	var drop: float = size.y + px * 24.0
	var across: float = size.x + drop * lean / 3.0
	var count: int = int(COUNT * lerpf(1.0, STORM_COUNT, storm) * amount * size.x * size.y / (1280.0 * 720.0))
	for i: int in count:
		var y: float = fposmod(chance(i, 1.0) * drop + fallen * (0.85 + 0.3 * chance(i, 2.0)), drop) - px * 12.0
		var x: float = chance(i, 3.0) * across - y * lean / 3.0
		var at: Vector2 = (Vector2(x, y) / px).floor() * px
		var colour: Color = ink
		colour.a *= 0.55 + 0.45 * chance(i, 4.0)
		# Four steps, each a pixel wide and three tall, leaning left.
		for step: int in 4:
			draw_rect(Rect2(at + Vector2(-step * px * lean, step * 3.0 * px), Vector2(px * lean, 3.0 * px)), colour)
