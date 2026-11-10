class_name RustlingBush
extends Interactable
## A bush with an animal hiding in it. It shakes and sends out rings (so the
## clue is never sound-only). The animal hops out when the player gets close.

signal revealed(animal: Animal)

@export var animal_scene: PackedScene
@export var reveal_distance: float = 130.0
@export var rustle_every: float = 2.2
@export var rustle_length: float = 0.8

var species: SpeciesData

var _biome: Biome
var _cell: Vector2i
var _revealed: bool = false
var _time: float = 0.0


func setup(biome: Biome, cell: Vector2i, hidden_species: SpeciesData) -> void:
	_biome = biome
	_cell = cell
	species = hidden_species
	position = biome.cell_to_world(cell) + Vector2(0, Biome.CELL * 0.3)


func _process(delta: float) -> void:
	if _revealed:
		return
	_time += delta
	queue_redraw()
	if _biome and _biome.player.position.distance_to(position) <= reveal_distance:
		reveal()


func _on_interact(_by: Player) -> void:
	reveal()


func reveal() -> void:
	if _revealed:
		return
	_revealed = true
	highlighted = false
	remove_from_group(&"interactable")
	var animal: Animal = animal_scene.instantiate()
	animal.species = species
	_biome.entities.add_child(animal)
	# Skittish: it bolts out of the far side of the bush, away from the player.
	var away: Vector2 = (position - _biome.player.position).normalized()
	var landing: Vector2 = position + away * Biome.CELL * 2.0
	animal.setup(_biome, _biome.nearest_walkable(_biome.world_to_cell(landing)))
	animal.pop_out_from(position + Vector2(0, -10))
	revealed.emit(animal)
	Events.animal_found.emit(species.id)
	queue_redraw()


func _draw() -> void:
	super._draw()
	var phase: float = fmod(_time, rustle_every)
	var rustling: bool = not _revealed and phase < rustle_length
	var shake: float = sin(_time * 30.0) * 3.0 if rustling else 0.0

	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2(shake, 0))
	var green: Color = Color("479a52")
	draw_circle(Vector2(-14, -18), 20.0, green.darkened(0.08))
	draw_circle(Vector2(14, -18), 20.0, green.darkened(0.08))
	draw_circle(Vector2(0, -32), 24.0, green)
	draw_circle(Vector2(-6, -38), 5.0, green.lightened(0.18))
	draw_set_transform(Vector2.ZERO)

	if rustling:
		var t: float = phase / rustle_length
		for i: int in 2:
			var ring_t: float = clampf(t - i * 0.25, 0.0, 1.0)
			if ring_t > 0.0:
				draw_arc(
					Vector2(0, -26), 34.0 + ring_t * 40.0, 0.0, TAU, 40,
					Color(1, 1, 1, (1.0 - ring_t) * 0.8), 3.0, true
				)
