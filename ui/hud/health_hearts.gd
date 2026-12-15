class_name HealthHearts
extends Control
## The player's pool of health as hearts, top left where the settings' gear
## was (Design Bible: 'The health pool'): a heart is two of the pool, so a
## skeleton's swipe is a heart and a bandana skeleton's half of one. Always
## shown. Hearts just lost flash before they empty. Rows of ROW.

const AT: Vector2 = Vector2(14, 10)
const STEP: Vector2 = Vector2(30, 28)
const ROW: int = 6
const BIG: float = 13.0
const FLASH: float = 0.35

## Points of the pool shown as filled, and the pool's size, for whoever is
## counting.
var shown: int = -1
var top: int = 0

var _lost_from: int = 0
var _flash: float = 0.0
var _half: Control


## How far right the hearts reach for a pool of `points`.
static func reach(points: int) -> float:
	return AT.x + mini(ceili(points / 2.0), ROW) * STEP.x


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The left half of a heart, for an odd count: a heart drawn in a box
	# half as wide that cuts off the rest.
	_half = Control.new()
	_half.clip_contents = true
	_half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_half.size = Vector2(STEP.x / 2.0, STEP.y)
	_half.draw.connect(func() -> void: Emote.draw_heart(_half, STEP / 2.0, BIG, Color("ff5a7a")))
	add_child(_half)


func _centre(i: int) -> Vector2:
	return AT + Vector2((i % ROW + 0.5) * STEP.x, (i / ROW + 0.5) * STEP.y)


func _process(delta: float) -> void:
	var who: Node = get_tree().get_first_node_in_group(&"player")
	var pool: PlayerHealth = who.get_node_or_null(^"Health") as PlayerHealth if who != null else null
	visible = pool != null
	if pool == null:
		return
	var now: int = 0 if pool.out else int(floorf(pool.health + 0.001))
	if now != shown or pool.top() != top:
		if now < shown:
			_lost_from = shown
			_flash = FLASH
		shown = now
		top = pool.top()
		queue_redraw()
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta)
		queue_redraw()


func _draw() -> void:
	_half.visible = false
	for i: int in ceili(top / 2.0):
		var c: Vector2 = _centre(i)
		Emote.draw_heart(self, c, BIG + 3.5, Color("5a4a42"))
		var lost: bool = _flash > 0.0 and i * 2 < _lost_from and (i + 1) * 2 > shown
		if shown >= (i + 1) * 2:
			Emote.draw_heart(self, c, BIG, Color("ff5a7a"))
		else:
			Emote.draw_heart(self, c, BIG, Color.WHITE if lost else Color("e9dcc6"))
			if shown == i * 2 + 1:
				_half.position = c - STEP / 2.0
				_half.visible = true
				_half.queue_redraw()
