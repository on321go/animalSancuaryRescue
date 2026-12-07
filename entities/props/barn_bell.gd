class_name BarnBell
extends Interactable
## A bell on a bracket. The one by the barn's doors outside calls every
## animal in care into the barn; the one in the barn sends them back out to
## their beds. Its origin is the ground in front of the wall it hangs on.

## How close the player has to be for the bell to show it can be rung.
const NEAR: float = 170.0
## How long a ring swings for, in seconds.
const RING_SECONDS: float = 1.4
## How far up the wall the bell hangs, to the pin it swings from.
const HANG: Vector2 = Vector2(0, -92)
## One drawn pixel, in the game's pixels.
const DOT: float = 3.0
## The bracket: a plate on the wall and an arm out over the bell.
const BRACKET: Array[String] = [
	"wwwwwwwww",
	"wkkkkkkkw",
	"wk.....kw",
	"wk......k",
	"kk.......",
]
## The bell, hung from the pin at the middle of its top row.
const BELL: Array[String] = [
	"....k....",
	"...kkk...",
	"..kyyyk..",
	".kyhyyyk.",
	".kyhyyyk.",
	".kyyyyok.",
	".kyyyyok.",
	"kyyyyyyok",
	"kkkkkkkkk",
	"...kok...",
	"...kkk...",
]
const INK: Dictionary[String, Color] = {
	"k": Color("4a3226"), "w": Color("8a5a34"), "y": Color("f2c14e"), "h": Color("fff1b8"), "o": Color("c98a2b"),
}

## The bell in the barn (true) or the one outside by its doors (false).
var indoors: bool = false
var island: Island
## How many animals the last ring sent on their way.
var last_called: int = 0

var _time: float = 0.0
var _ring: float = 0.0
var _near: float = 0.0


static func make(inside: bool, where: Island) -> BarnBell:
	var bell: BarnBell = BarnBell.new()
	bell.indoors = inside
	bell.island = where
	return bell


func _init() -> void:
	pick_offset = HANG + Vector2(0, 22)
	pick_radius = 56.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Whether the bell is swinging from a ring.
func ringing() -> bool:
	return _ring > 0.0


func _process(delta: float) -> void:
	_time += delta
	_ring = maxf(0.0, _ring - delta)
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var here: bool = island != null and island.in_barn() == indoors and (indoors or not island.indoors())
	var wanted: float = 1.0 if player and here and player.global_position.distance_to(global_position) <= NEAR else 0.0
	_near = move_toward(_near, wanted, delta * 5.0)
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position + HANG, 0.5)
	_ring = RING_SECONDS
	last_called = island.sanctuary.ring_bell(indoors) if island and island.sanctuary else 0


func _draw() -> void:
	super._draw()
	var top: Vector2 = HANG - Vector2(BRACKET[0].length() * DOT / 2.0, BRACKET.size() * DOT)
	_dots(BRACKET, top)
	# The bell swings from its pin, less and less, after a ring.
	var swing: float = sin(_time * 16.0) * 0.45 * (_ring / RING_SECONDS)
	draw_set_transform(HANG, swing)
	_dots(BELL, Vector2(-BELL[0].length() * DOT / 2.0, 0))
	draw_set_transform(Vector2.ZERO)
	var middle: Vector2 = HANG + Vector2(0, BELL.size() * DOT / 2.0)
	if _ring > 0.0:
		# Rings of sound, in the same big pixels.
		var out: float = 1.0 - _ring / RING_SECONDS
		for side: float in [-1.0, 1.0]:
			for i: int in 2:
				var away: float = 26.0 + i * 12.0 + out * 14.0
				for step: int in range(-2, 3):
					var at: Vector2 = middle + Vector2(side * (away - absf(step) * DOT), step * DOT * 2.0)
					draw_rect(Rect2((at / DOT).round() * DOT, Vector2(DOT, DOT)), Color(1.0, 0.95, 0.7, (1.0 - out) * 0.9))
	elif _near > 0.01:
		# Near enough to ring: the bell glints.
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
		draw_arc(middle, 30.0 + pulse * 4.0, 0.0, TAU, 28, Color(1.0, 0.86, 0.35, (0.55 + 0.35 * pulse) * _near), 4.0)
		draw_arc(middle, 30.0 + pulse * 4.0, 0.0, TAU, 28, Color(1, 1, 1, 0.8 * _near), 1.5)


func _dots(rows: Array[String], corner: Vector2) -> void:
	for y: int in rows.size():
		for x: int in rows[y].length():
			var ink: String = rows[y][x]
			if INK.has(ink):
				draw_rect(Rect2(corner + Vector2(x, y) * DOT, Vector2(DOT, DOT)), INK[ink])
