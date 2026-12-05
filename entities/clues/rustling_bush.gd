class_name RustlingBush
extends Interactable
## A bush with an animal hiding in it. It shakes and sends out rings (so the
## clue is never sound-only). The animal hops out when the player gets close.

signal revealed(animal: Animal)

@export var animal_scene: PackedScene
@export var reveal_distance: float = 130.0
@export var rustle_every: float = 2.2
@export var rustle_length: float = 0.8
## The animal peeks over the bush when the player is within this many cells
## (but not yet close enough to startle it).
@export var peek_range_cells: float = 7.0
@export var peek_seconds: float = 1.3

var species: SpeciesData

var _biome: Biome
var _cell: Vector2i
var _revealed: bool = false
var _time: float = 0.0
## The trail of prints leading here, if one was laid.
var trail: PawTrail
## Counts down to the next peek, then 0..1 through the peek itself.
var _peek_wait: float = 3.0
var _peek: float = -1.0


func setup(biome: Biome, cell: Vector2i, hidden_species: SpeciesData) -> void:
	_biome = biome
	_cell = cell
	species = hidden_species
	position = biome.cell_to_world(cell) + Vector2(0, Biome.CELL * 0.3)
	add_to_group(&"hiding_place")
	_peek_wait = randf_range(2.0, 5.0)


## True once the animal has come out.
func is_found() -> bool:
	return _revealed


func _process(delta: float) -> void:
	if _revealed:
		return
	_time += delta
	queue_redraw()
	if _biome == null:
		return
	var distance: float = _biome.player.position.distance_to(position)
	if distance <= reveal_distance:
		reveal()
		return
	# A careful look is rewarded: every few seconds it peeks out.
	if _peek >= 0.0:
		_peek += delta / peek_seconds
		if _peek >= 1.0:
			_peek = -1.0
			_peek_wait = randf_range(3.0, 6.0)
	elif distance <= peek_range_cells * Biome.CELL:
		_peek_wait -= delta
		if _peek_wait <= 0.0:
			_peek = 0.0


func _on_interact(_by: Player) -> void:
	reveal()


## The animal leaves without being found, as daytime animals do at nightfall.
## The bush stays as an ordinary bush and the paw prints go.
func slip_away() -> void:
	if _revealed:
		return
	_revealed = true
	_peek = -1.0
	highlighted = false
	remove_from_group(&"interactable")
	remove_from_group(&"hiding_place")
	if is_instance_valid(trail):
		trail.queue_free()
	queue_redraw()


func reveal() -> void:
	if _revealed:
		return
	_revealed = true
	_peek = -1.0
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
	if _peek >= 0.0 and species:
		_draw_peek(sin(_peek * PI))
	draw_set_transform(Vector2(shake, 0))
	if PixelLook.on():
		PixelLook.draw(self, &"bush_0", Vector2.ZERO)
	else:
		var green: Color = Color("479a52")
		draw_circle(Vector2(-14, -18), 20.0, green.darkened(0.08))
		draw_circle(Vector2(14, -18), 20.0, green.darkened(0.08))
		draw_circle(Vector2(0, -32), 24.0, green)
		draw_circle(Vector2(-6, -38), 5.0, green.lightened(0.18))
	draw_set_transform(Vector2.ZERO)

	if rustling and GameState.helper_on(&"rings"):
		var t: float = phase / rustle_length
		for i: int in 2:
			var ring_t: float = clampf(t - i * 0.25, 0.0, 1.0)
			if ring_t > 0.0:
				draw_arc(
					Vector2(0, -26), 34.0 + ring_t * 40.0, 0.0, TAU, 40,
					Color(1, 1, 1, (1.0 - ring_t) * 0.8), 3.0, true
				)


## The animal's head coming up behind the bush. `up` runs 0..1..0.
func _draw_peek(up: float) -> void:
	# Still grey, like every animal in the wild, with only a hint of its colour.
	var fur: Color = Color("b9b4ac").lerp(species.body_color, 0.25)
	var head: Vector2 = Vector2(4, -34.0 - 30.0 * up)
	var ink: Color = Color("3a2e2a")
	draw_set_transform(Vector2.ZERO)
	match species.ear_shape:
		SpeciesData.EarShape.LONG:
			for x: float in [-6.0, 7.0]:
				draw_line(head + Vector2(x, -6), head + Vector2(x * 1.3, -30), fur, 8.0, true)
				draw_line(head + Vector2(x, -8), head + Vector2(x * 1.25, -25), Color("e3b9b9"), 3.0, true)
		SpeciesData.EarShape.POINTY:
			for x: float in [-1.0, 1.0]:
				draw_colored_polygon(
					PackedVector2Array([
						head + Vector2(x * 15, -4), head + Vector2(x * 13, -23), head + Vector2(x * 2, -11),
					]),
					fur
				)
		_:
			draw_line(head + Vector2(0, -13), head + Vector2(3, -21), fur, 3.0, true)
	draw_circle(head, 15.0, fur)
	draw_circle(head + Vector2(-6, -3), 2.6, ink)
	draw_circle(head + Vector2(6, -3), 2.6, ink)
	if species.beak:
		draw_colored_polygon(
			PackedVector2Array([head + Vector2(-6, 3), head + Vector2(6, 3), head + Vector2(0, 11)]),
			Color("d9a05a")
		)
