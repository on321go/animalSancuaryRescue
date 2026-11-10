class_name Animal
extends Interactable
## An animal in the world. Logic only: the look is the Visual child, built
## from species.visual_scene so placeholder and final art can be swapped.

@export var species: SpeciesData
@export var wander_radius_cells: int = 2
@export var wander_speed: float = 70.0

var visual: Node2D

var _biome: Biome
var _home: Vector2i
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _wait: float = 1.5
var _held: bool = false


func _ready() -> void:
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.call(&"set_species", species)
	visual.call(&"set_healing", 0.0)
	visual.call(&"play", &"idle")


func setup(biome: Biome, home_cell: Vector2i) -> void:
	_biome = biome
	_home = home_cell
	position = biome.cell_to_world(home_cell)


## Hop out of a hiding place to the home cell.
func pop_out_from(world_pos: Vector2) -> void:
	var target: Vector2 = position
	position = world_pos
	_held = true
	visual.call(&"play", &"happy")
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", target, 0.45).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.6)
	tween.tween_callback(_release)


func on_targeted() -> void:
	_held = true
	_path = PackedVector2Array()
	visual.call(&"play", &"idle")


func on_untargeted() -> void:
	_release()


func _on_interact(_by: Player) -> void:
	# The trust encounter starts here in M1.8. For now the animal says hello.
	_held = true
	visual.call(&"play", &"happy")
	get_tree().create_timer(1.2).timeout.connect(_release)


func _release() -> void:
	_held = false
	_wait = 1.0
	visual.call(&"play", &"idle")


func _process(delta: float) -> void:
	if _held or _biome == null:
		return
	if _path_index < _path.size():
		var target: Vector2 = _path[_path_index]
		position = position.move_toward(target, wander_speed * delta)
		if position.is_equal_approx(target):
			_path_index += 1
			if _path_index >= _path.size():
				visual.call(&"play", &"idle")
				_wait = randf_range(1.5, 4.0)
		return
	_wait -= delta
	if _wait <= 0.0:
		_pick_wander_target()


func _pick_wander_target() -> void:
	var offset: Vector2i = Vector2i(
		randi_range(-wander_radius_cells, wander_radius_cells),
		randi_range(-wander_radius_cells, wander_radius_cells)
	)
	var cell: Vector2i = _home + offset
	_wait = 1.0
	if not _biome.is_walkable(cell):
		return
	_path = _biome.grid.get_point_path(_biome.world_to_cell(position), cell)
	_path_index = 0
	if _path.size() > 1:
		visual.call(&"play", &"hop")
