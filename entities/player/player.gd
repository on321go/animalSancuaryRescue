class_name Player
extends Node2D
## Tap (or click) to walk along a grid path. A controller stick or the
## arrow keys move directly. Logic only; the look lives in the Visual child.

@export var speed: float = 280.0

var _biome: Biome
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _target: Interactable

@onready var visual: PlayerVisual = $Visual
@onready var camera: Camera2D = $Camera


func setup(biome: Biome) -> void:
	_biome = biome
	position = biome.cell_to_world(biome.nearest_walkable(biome.world_to_cell(position)))
	var rect: Rect2i = biome.pixel_rect()
	camera.limit_left = rect.position.x
	camera.limit_top = rect.position.y
	camera.limit_right = rect.end.x
	camera.limit_bottom = rect.end.y
	camera.reset_smoothing()


func _unhandled_input(event: InputEvent) -> void:
	# Touches arrive as mouse events through Godot's touch-to-mouse emulation.
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		var world_pos: Vector2 = get_canvas_transform().affine_inverse() * click.position
		var hit: Interactable = _biome.interactable_at(world_pos) if _biome else null
		if hit:
			approach(hit)
		else:
			move_to(world_pos)


func move_to(world_pos: Vector2) -> void:
	if _biome == null:
		return
	_clear_target()
	_path = _biome.find_path(position, world_pos)
	_path_index = 0
	if not _path.is_empty():
		_biome.tap_marker.show_at(_path[_path.size() - 1])


## Walk next to an interactable, then use it.
func approach(target: Interactable) -> void:
	if _biome == null:
		return
	_clear_target()
	_target = target
	target.highlighted = true
	target.on_targeted()
	var cell: Vector2i = _biome.approach_cell(target.global_position, position)
	_path = _biome.find_path(position, _biome.cell_to_world(cell))
	_path_index = 0


func stop() -> void:
	_clear_target()
	_path = PackedVector2Array()
	_path_index = 0


func _clear_target() -> void:
	if is_instance_valid(_target):
		_target.highlighted = false
		_target.on_untargeted()
	_target = null


func _arrive() -> void:
	var target: Interactable = _target
	_target = null
	if is_instance_valid(target) and target.is_inside_tree():
		target.interact(self)


func _process(delta: float) -> void:
	var stick: Vector2 = Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")
	var before: Vector2 = position
	if stick != Vector2.ZERO:
		stop()
		_move_direct(stick * speed * delta)
	else:
		_follow_path(speed * delta)
		if _target and _path_index >= _path.size():
			_arrive()
	visual.set_motion(position - before)


func _follow_path(step: float) -> void:
	while step > 0.0 and _path_index < _path.size():
		var target: Vector2 = _path[_path_index]
		var distance: float = position.distance_to(target)
		if distance <= step:
			position = target
			step -= distance
			_path_index += 1
		else:
			position = position.move_toward(target, step)
			step = 0.0


func _move_direct(motion: Vector2) -> void:
	if _biome == null:
		return
	# Try the full move, then slide along each axis.
	for attempt: Vector2 in [motion, Vector2(motion.x, 0), Vector2(0, motion.y)]:
		if attempt == Vector2.ZERO:
			continue
		var next: Vector2 = position + attempt
		if _biome.is_walkable(_biome.world_to_cell(next)):
			position = next
			return
