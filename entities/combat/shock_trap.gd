class_name ShockTrap
extends Node2D
## The Hunter's shock trap (Design Bible: 'The shock trap, in place of the
## snap trap'), on the attack test's ground. It is thrown, lands, and lies
## crackling until a straw dummy or the stand-in animal comes near; then it
## goes off once and is gone. A straw dummy is stunned and loses a little.
## An animal is never hurt: it is held still for a moment and startled, which
## takes two parts of its ring, and that is all.
## It finds dummies in the group "practice_dummy" and animals in the group
## "animal_dummy", and nothing else.
## The picture is the PVFX Foundry pack's static burst, at twice its size:
## its device-on-the-ground frames while it flies and lies armed, the whole
## sheet (OnceFx.Kind.BURST) as it goes off.

enum State { FLYING, ARMED }

const SHEET: Texture2D = preload("res://art/effects/pixel/static_burst.png")
const FRAME: Vector2 = Vector2(112, 112)
const ACROSS: int = 8
const PIVOT: Vector2 = Vector2(56, 58)
const BIG: float = 2.0
## The frames it shows lying armed, round and round, and the one in flight.
const ARMED_FRAMES: Array[int] = [5, 6, 7, 6]
const FLY_FRAME: int = 7
const FRAME_SECONDS: float = 0.12
## The throw: how long it is in the air and how high it goes, in pixels.
const FLY_SECONDS: float = 0.35
const ARC: float = 70.0
## How near, in cells, a straw dummy or an animal sets it off.
const DUMMY_CELLS: float = 0.75
const ANIMAL_CELLS: float = 1.0
## A straw dummy: seconds stunned and what is taken. An animal: seconds held
## still and the parts of its ring that go. Nothing is taken from an animal.
const STUN_SECONDS: float = 3.0
const DAMAGE: int = 2
const HOLD_SECONDS: float = 1.5
const SCARE: float = 2.0

var state: State = State.FLYING
## What it went off at, for whoever is counting: set as it goes.
var went_off: bool = false

var _from: Vector2
var _to: Vector2
var _time: float = 0.0
var _lift: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group(&"shock_trap")


## Thrown from `from` (her hand) to `to`, a place on the ground.
func throw(from: Vector2, to: Vector2) -> void:
	_from = from
	_to = to
	position = from
	state = State.FLYING
	_time = 0.0


func is_armed() -> bool:
	return state == State.ARMED and not went_off


func _process(delta: float) -> void:
	_time += delta
	if state == State.FLYING:
		var along: float = clampf(_time / FLY_SECONDS, 0.0, 1.0)
		position = _from.lerp(_to, along)
		_lift = sin(along * PI) * ARC
		if along >= 1.0:
			position = _to
			_lift = 0.0
			state = State.ARMED
			_time = 0.0
	if state == State.ARMED:
		_look()
	queue_redraw()


## Is anything near enough to set it off? The nearest straw dummy first, then
## an animal.
func _look() -> void:
	if went_off:
		return
	var best: PracticeDummy = null
	var best_away: float = DUMMY_CELLS * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"practice_dummy"):
		var dummy: PracticeDummy = node as PracticeDummy
		if dummy == null or not dummy.is_up() or dummy.is_queued_for_deletion():
			continue
		var away: float = dummy.position.distance_to(position)
		if away <= best_away:
			best = dummy
			best_away = away
	if best != null:
		best.shock(STUN_SECONDS, DAMAGE)
		_go_off()
		return
	for node: Node in get_tree().get_nodes_in_group(&"animal_dummy"):
		var animal: AnimalDummy = node as AnimalDummy
		if animal == null or not animal.is_about() or animal.is_queued_for_deletion():
			continue
		if animal.position.distance_to(position) <= ANIMAL_CELLS * Biome.CELL:
			# Beside it, never on it: the noise comes from the trap's place.
			animal.shock(position, SCARE, HOLD_SECONDS)
			_go_off()
			return


func _go_off() -> void:
	went_off = true
	var burst: OnceFx = OnceFx.new()
	burst.kind = OnceFx.Kind.BURST
	burst.position = position
	burst.z_index = 1
	get_parent().add_child(burst)
	queue_free()


## Taken away unsprung: a third was thrown, or the test was switched off.
func fizzle() -> void:
	went_off = true
	queue_free()


func _draw() -> void:
	var at: int = FLY_FRAME
	if state == State.ARMED:
		at = ARMED_FRAMES[int(_time / FRAME_SECONDS) % ARMED_FRAMES.size()]
	else:
		# Its shadow on the ground under the throw.
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -roundf(_lift)), 0.0, Vector2(BIG, BIG))
	draw_texture_rect_region(SHEET, Rect2(-PIVOT, FRAME), Rect2(Vector2(at % ACROSS, at / ACROSS) * FRAME, FRAME))
	draw_set_transform(Vector2.ZERO)
