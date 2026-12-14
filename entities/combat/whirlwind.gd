class_name Whirlwind
extends Node2D
## The Mage's Wind on the attack test's ground (Design Bible: 'The Mage's
## powers on the test ground'): a whirlwind that sets off from her, grows as
## it goes, and takes what it passes over. A straw dummy is pushed back and
## loses a little (PlayerAttack.push). An animal is blown back and startled,
## which takes a part of its ring and nothing else: only the animals of
## PlayerAttack.animals() that answer blow, the test's stand-in.
## The picture is the PVFX Foundry pack's tornado.

const SHEET: Texture2D = preload("res://art/effects/pixel/tornado.png")
const FRAME: Vector2 = Vector2(84, 112)
const PIVOT: Vector2 = Vector2(42, 102)
const FRAMES: int = 16
const ACROSS: int = 8
const FRAME_SECONDS: float = 0.07
const SPEED: float = 620.0
## Its size as it sets off and as it ends, in the pack's pixels to the
## world's.
const SMALL: float = 0.5
const GROWN: float = 1.5
## Seconds it stands and fades where it ends.
const FADE: float = 0.25

var attack: PlayerAttack
var way: Vector2 = Vector2.RIGHT
var reach: float = 0.0

var _from: Vector2
var _gone: float = 0.0
var _time: float = 0.0
var _fade: float = 0.0
var _taken: Array[Node2D] = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1


func _ready() -> void:
	_from = position


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(attack):
		queue_free()
		return
	if _gone < reach:
		_gone = minf(reach, _gone + SPEED * delta)
		position = _from + way * _gone
		_take()
	else:
		_fade += delta
		modulate.a = clampf(1.0 - _fade / FADE, 0.0, 1.0)
		if _fade >= FADE:
			queue_free()
			return
	queue_redraw()


## Everything it has now come level with, within its width, once each.
func _take() -> void:
	var half: float = PlayerAttack.WIND_HALF_CELLS * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"practice_dummy"):
		var dummy: PracticeDummy = node as PracticeDummy
		if dummy != null and dummy.is_up() and not dummy.is_queued_for_deletion() and not _taken.has(dummy) and _over(dummy.position, half):
			_taken.append(dummy)
			attack.push(dummy, way)
	for animal: Node2D in PlayerAttack.animals(get_tree()):
		if animal.has_method(&"blow") and not _taken.has(animal) and _over(animal.position, half):
			_taken.append(animal)
			animal.call(&"blow", way, PlayerAttack.WIND_PUSH, PlayerAttack.WIND_SCARE)


func _over(at: Vector2, half: float) -> bool:
	var to: Vector2 = at - _from
	var along: float = to.dot(way)
	return along >= -half and along <= _gone and absf(to.cross(way)) <= half


func _draw() -> void:
	var at: int = int(_time / FRAME_SECONDS) % FRAMES
	var big: float = lerpf(SMALL, GROWN, _gone / maxf(reach, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(big, big))
	draw_texture_rect_region(SHEET, Rect2(-PIVOT, FRAME), Rect2(Vector2(at % ACROSS, at / ACROSS) * FRAME, FRAME))
