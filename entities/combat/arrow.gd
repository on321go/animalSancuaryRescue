class_name Arrow
extends Node2D
## An arrow in flight (the attack test). One sent at a dummy follows it and
## always lands. An aimed one flies straight, as far as it reaches, and goes
## through every dummy on its line. It can only ever hit a PracticeDummy.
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

var _struck: Array[PracticeDummy] = []
var _time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1


func _process(delta: float) -> void:
	_time += delta
	var step: float = SPEED * delta
	if target != null:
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
