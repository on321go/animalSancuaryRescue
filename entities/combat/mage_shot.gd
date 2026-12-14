class_name MageShot
extends Node2D
## What the Mage sends from her staff on the attack test's ground (Design
## Bible: 'The Mage's powers on the test ground'): the staff's weak bolt, and
## Ice's shard. One sent at a straw dummy follows it and always lands. A
## shard can also be sent to a place on the ground: beside an animal, which
## it freezes for a moment and never touches, or where an aimed Ice bursts
## into frost. It can hurt nothing but a PracticeDummy. The animals it may
## freeze are PlayerAttack.animals(), and all it does to one is hold it
## still: nothing is taken, not even from its ring.
## The pictures are the PVFX Foundry pack's, at twice their size.

const BOLT: Texture2D = preload("res://art/effects/pixel/arcane_bolt.png")
const SHARD: Texture2D = preload("res://art/effects/pixel/ice_shard.png")
const FRAME: Vector2 = Vector2(68, 32)
const TIP: Vector2 = Vector2(50, 16)
const FRAME_SECONDS: float = 0.06
const BIG: float = 2.0
const SPEED: float = 700.0

## True for Ice's shard, false for the staff's bolt.
var ice: bool = false
## The dummy it was sent at, what a hit takes, and the seconds it freezes.
var target: PracticeDummy
var damage: int = 1
var freeze: float = 0.0
## Sent to a place on the ground instead.
var to_ground: bool = false
var ground: Vector2
## An animal beside that place, frozen for `hold` seconds as it lands.
var beside: Node2D
var hold: float = 0.0
## More than 0: it bursts into frost there, and every dummy and animal
## within this many cells is frozen.
var burst_cells: float = 0.0

var _heading: Vector2 = Vector2.RIGHT
var _time: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 1


func _process(delta: float) -> void:
	_time += delta
	var step: float = SPEED * delta
	var goal: Vector2 = ground
	if not to_ground:
		if not is_instance_valid(target) or not target.is_up():
			queue_free()
			return
		goal = target.chest()
	var gap: Vector2 = goal - position
	_heading = gap.normalized() if gap.length() > 0.01 else _heading
	if gap.length() > step:
		position += _heading * step
		rotation = _heading.angle()
		queue_redraw()
		return
	position = goal
	if to_ground:
		_land_on_ground()
	else:
		_land_on(target)
	queue_free()


func _land_on(dummy: PracticeDummy) -> void:
	if freeze > 0.0:
		dummy.freeze(freeze, damage)
		return
	dummy.hit(damage, _heading)
	var hit: OnceFx = OnceFx.new()
	hit.kind = OnceFx.Kind.BOLT_HIT
	hit.position = PracticeDummy.CHEST
	hit.rotation = _heading.angle()
	dummy.add_child(hit)


func _land_on_ground() -> void:
	if burst_cells <= 0.0:
		if is_instance_valid(beside):
			beside.call(&"freeze", hold)
		return
	var frost: OnceFx = OnceFx.new()
	frost.kind = OnceFx.Kind.NOVA
	frost.position = position
	frost.scale = Vector2.ONE * (burst_cells * Biome.CELL / 100.0)
	frost.z_index = 1
	get_parent().add_child(frost)
	for node: Node in get_tree().get_nodes_in_group(&"practice_dummy"):
		var dummy: PracticeDummy = node as PracticeDummy
		if dummy != null and dummy.is_up() and not dummy.is_queued_for_deletion() and dummy.position.distance_to(position) <= burst_cells * Biome.CELL:
			dummy.freeze(freeze, damage)
	for animal: Node2D in PlayerAttack.animals(get_tree()):
		if animal.has_method(&"freeze") and animal.position.distance_to(position) <= burst_cells * Biome.CELL:
			animal.call(&"freeze", hold)


func _draw() -> void:
	var frames: int = 6 if ice else 8
	var at: int = int(_time / FRAME_SECONDS) % frames
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(BIG, BIG))
	draw_texture_rect_region(SHARD if ice else BOLT, Rect2(-TIP, FRAME), Rect2(Vector2(at * FRAME.x, 0), FRAME))
