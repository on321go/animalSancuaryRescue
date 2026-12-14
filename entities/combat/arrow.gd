class_name Arrow
extends Node2D
## An arrow in flight (the attack test). One sent at a dummy follows it and
## always lands. An aimed one flies straight, as far as it reaches, and goes
## through every dummy on its line. It can only ever hit a PracticeDummy.
## Towards an animal it has only its harmless form (Design Bible: 'The animal
## dummy and the Whistling arrow's harmless form'): sent at one, it lands in
## the ground beside it; aimed, it startles one it passes near, and drops
## into the ground short of one that stands on its line. The animals it may
## startle are PlayerAttack.animals(): the test's stand-in, and for a player
## who has learned the class a real bear or wolf. All it can do to one is
## startle it.
## The picture is the PVFX Foundry pack's arrow, at twice its size.

const SHEET: Texture2D = preload("res://art/effects/pixel/arrow_flight.png")
const FRAME: Vector2 = Vector2(51, 15)
const FRAMES: int = 8
const FRAME_SECONDS: float = 0.06
## The arrow's point in its frame.
const TIP: Vector2 = Vector2(45, 7)
const BIG: float = 2.0
const SPEED: float = 900.0

## What a hit takes, and how many cells it pushes the dummy back.
var damage: int = 1
var knock: float = 0.0
## The dummy it was sent at, or null for an aimed one.
var target: PracticeDummy
## An aimed one: its direction and how far it has left to fly.
var heading: Vector2 = Vector2.RIGHT
var reach: float = 0.0
var pierce: bool = false
## Sent at an animal: the animal, and the place on the ground beside it
## where the arrow lands.
var beside: Node2D
var ground: Vector2
## An aimed one startles animals near its line (the Whistling arrow does;
## nothing else is aimed yet).
var whistles: bool = false
## What its startle takes from an animal's ring, in parts.
var scare: float = 1.0

## An aimed arrow startles an animal this near its line as it passes, and
## one on its line stops it this far short.
const NEAR_CELLS: float = 1.5
const SHORT_CELLS: float = 0.75

var _struck: Array[PracticeDummy] = []
var _startled: Array[Node2D] = []
var _time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1


func _process(delta: float) -> void:
	_time += delta
	var step: float = SPEED * delta
	if beside != null:
		var gap: Vector2 = ground - position
		heading = gap.normalized() if gap.length() > 0.01 else heading
		if gap.length() <= step:
			position = ground
			_stick()
			if is_instance_valid(beside):
				beside.call(&"startle", ground, scare)
			queue_free()
			return
		position += heading * step
	elif target != null:
		if not is_instance_valid(target) or not target.is_up():
			queue_free()
			return
		var to: Vector2 = target.chest() - position
		heading = to.normalized() if to.length() > 0.01 else heading
		if to.length() <= step:
			position = target.chest()
			_land(target)
			queue_free()
			return
		position += heading * step
	else:
		var from: Vector2 = position
		step = minf(step, reach)
		if whistles and _past_animals(step):
			queue_free()
			return
		position += heading * step
		reach -= step
		for node: Node in get_tree().get_nodes_in_group(&"practice_dummy"):
			var dummy: PracticeDummy = node as PracticeDummy
			if dummy == null or not dummy.is_up() or _struck.has(dummy):
				continue
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(dummy.chest(), from, position)
			if near.distance_to(dummy.chest()) <= PracticeDummy.HIT_RADIUS:
				_struck.append(dummy)
				_land(dummy)
				if not pierce:
					queue_free()
					return
		if reach <= 0.0:
			queue_free()
			return
	rotation = heading.angle()
	queue_redraw()


## An aimed arrow and the animals, for the step it is about to fly. One that
## stands on its line: the arrow drops into the ground short of it and the
## animal is startled (true: the arrow has ended). One near its line: it is
## startled once, as the arrow comes level with it, away from the line.
func _past_animals(step: float) -> bool:
	for animal: Node2D in PlayerAttack.animals(get_tree()):
		if _startled.has(animal):
			continue
		var middle: Vector2 = animal.call(&"body")
		var to: Vector2 = middle - position
		var along: float = to.dot(heading)
		var off: float = absf(to.cross(heading))
		if along < 0.0:
			continue
		# From its middle down to its feet: noises are places on the ground.
		var feet: Vector2 = animal.position - middle
		if off <= ((animal as Bear).body_radius() if animal is Bear else AnimalDummy.BODY_RADIUS):
			var stop: float = maxf(0.0, along - SHORT_CELLS * Biome.CELL)
			if stop <= step:
				position += heading * stop
				rotation = heading.angle()
				_stick()
				animal.call(&"startle", position + feet, scare)
				return true
		elif off <= NEAR_CELLS * Biome.CELL and along <= step:
			_startled.append(animal)
			animal.call(&"startle", position + heading * along + feet, scare)
	return false


## The arrow stuck in the ground where it is, for a second.
func _stick() -> void:
	var stuck: OnceFx = OnceFx.new()
	stuck.kind = OnceFx.Kind.ARROW_HIT
	stuck.position = position
	stuck.rotation = heading.angle()
	stuck.z_index = z_index
	get_parent().add_child(stuck)


func _land(dummy: PracticeDummy) -> void:
	dummy.hit(damage, heading, knock)
	# The arrow that stuck, on the dummy so that it goes where the dummy goes.
	var stuck: OnceFx = OnceFx.new()
	stuck.kind = OnceFx.Kind.ARROW_HIT
	stuck.position = PracticeDummy.CHEST
	stuck.rotation = heading.angle()
	dummy.add_child(stuck)


func _draw() -> void:
	var at: int = int(_time / FRAME_SECONDS) % FRAMES
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(BIG, BIG))
	draw_texture_rect_region(SHEET, Rect2(-TIP, FRAME), Rect2(Vector2(at * FRAME.x, 0), FRAME))
