class_name AmbientLife
extends Node2D
## Small living things that make the island feel alive: butterflies over the
## flower fields, birds that fly up from trees as the player passes, fish in
## the ponds, and fireflies round hiding places at dusk. None of it affects
## play. Everything is drawn by this one node, near the player only.

const BUTTERFLIES: int = 9
## Butterflies appear within this many cells of the player and are let go
## when the player is further away than the second number.
const NEAR_CELLS: float = 11.0
const FAR_CELLS: float = 16.0
## A bird flies up when the player comes this close to its tree.
const STARTLE_CELLS: float = 2.3
## Seconds before a bird is back in its tree.
const BIRD_RETURN_SECONDS: float = 90.0
## Share of trees that have a bird in them.
const BIRD_SHARE: float = 0.35
## Ripples on the ponds: seconds between them (shortest, longest), the share
## of them a fish jumps out of, and how many pond cells are tried to find one
## near the player.
const RIPPLE_WAIT: Vector2 = Vector2(0.8, 2.2)
const FISH_SHARE: float = 0.65
const RIPPLE_TRIES: int = 40
## How long a fish's jump lasts.
const FISH_SECONDS: float = 0.8
const WING_COLOURS: Array[Color] = [
	Color("ffb347"), Color("ff8fb0"), Color("9ad6ee"), Color("fff1a8"), Color("c9b6ff"),
]
const BIRD_COLOURS: Array[Color] = [Color("5b8fd9"), Color("d9634f"), Color("8a6a4a")]

var _island: Island
var _flower_cells: Array = []
var _pond_cells: Array = []
var _trees: Array[Vector2] = []
## When each tree's bird is next at home (game seconds). Only trees with a bird.
var _bird_home_at: Dictionary[int, float] = {}
var _butterflies: Array[Dictionary] = []
var _birds: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _next_ripple: float = 2.0
var _check_wait: float = 0.0
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(island: Island, flower_cells: Array, pond_cells: Array, trees: Array[Vector2]) -> void:
	_island = island
	_flower_cells = flower_cells
	_pond_cells = pond_cells
	_trees = trees
	_rng.randomize()
	z_index = 40
	for i: int in _trees.size():
		# The same trees have birds every day.
		if fposmod(_trees[i].x * 0.0137 + _trees[i].y * 0.0071, 1.0) < BIRD_SHARE:
			_bird_home_at[i] = 0.0


func _process(delta: float) -> void:
	_time += delta
	var player_pos: Vector2 = _island.player.position
	_check_wait -= delta
	if _check_wait <= 0.0:
		_check_wait = 0.25
		_keep_butterflies(player_pos)
		_startle_birds(player_pos)
	for butterfly: Dictionary in _butterflies:
		# Drift towards a spot near its flowers, picking a new spot now and then.
		butterfly.turn -= delta
		if butterfly.turn <= 0.0:
			butterfly.turn = _rng.randf_range(0.8, 2.2)
			butterfly.goal = (butterfly.home as Vector2) + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-70, 50))
		butterfly.at = (butterfly.at as Vector2).move_toward(butterfly.goal, 46.0 * delta)
	for bird: Dictionary in _birds:
		bird.at = (bird.at as Vector2) + (bird.velocity as Vector2) * delta
		bird.life -= delta
	_birds = _birds.filter(func(bird: Dictionary) -> bool: return bird.life > 0.0)
	_next_ripple -= delta
	if _next_ripple <= 0.0:
		_next_ripple = _rng.randf_range(RIPPLE_WAIT.x, RIPPLE_WAIT.y)
		_add_ripple(player_pos)
	for ripple: Dictionary in _ripples:
		ripple.age += delta
	_ripples = _ripples.filter(func(ripple: Dictionary) -> bool: return ripple.age < 1.8)
	queue_redraw()


func _keep_butterflies(player_pos: Vector2) -> void:
	_butterflies = _butterflies.filter(
		func(butterfly: Dictionary) -> bool:
			return (butterfly.home as Vector2).distance_to(player_pos) < FAR_CELLS * Biome.CELL
	)
	if _flower_cells.is_empty():
		return
	for attempt: int in 6:
		if _butterflies.size() >= BUTTERFLIES:
			return
		var cell: Vector2i = _flower_cells[_rng.randi_range(0, _flower_cells.size() - 1)]
		var home: Vector2 = _island.cell_to_world(cell)
		if home.distance_to(player_pos) > NEAR_CELLS * Biome.CELL:
			continue
		_butterflies.append({
			"home": home, "at": home + Vector2(0, -30), "goal": home + Vector2(0, -30), "turn": 0.0,
			"colour": WING_COLOURS[_rng.randi_range(0, WING_COLOURS.size() - 1)],
			"phase": _rng.randf() * TAU,
		})


func _startle_birds(player_pos: Vector2) -> void:
	var now: float = GameState.play_seconds
	for index: int in _bird_home_at:
		if now < _bird_home_at[index]:
			continue
		var tree: Vector2 = _trees[index]
		if tree.distance_to(player_pos) > STARTLE_CELLS * Biome.CELL:
			continue
		_bird_home_at[index] = now + BIRD_RETURN_SECONDS
		var away: float = signf(tree.x - player_pos.x)
		if away == 0.0:
			away = 1.0
		_birds.append({
			"at": tree + Vector2(0, -96),
			"velocity": Vector2(away * _rng.randf_range(150, 230), _rng.randf_range(-170, -110)),
			"life": 2.6,
			"colour": BIRD_COLOURS[index % BIRD_COLOURS.size()],
		})


func _add_ripple(player_pos: Vector2) -> void:
	if _pond_cells.is_empty():
		return
	for attempt: int in RIPPLE_TRIES:
		var cell: Vector2i = _pond_cells[_rng.randi_range(0, _pond_cells.size() - 1)]
		var at: Vector2 = _island.cell_to_world(cell)
		if at.distance_to(player_pos) < FAR_CELLS * Biome.CELL:
			_ripples.append({
				"at": at + Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-16, 16)),
				"age": 0.0, "jump": _rng.randf() < FISH_SHARE,
			})
			return


func _draw() -> void:
	for ripple: Dictionary in _ripples:
		var t: float = float(ripple.age) / 1.8
		var at: Vector2 = ripple.at
		draw_set_transform(at, 0.0, Vector2(1.0, 0.5))
		draw_arc(Vector2.ZERO, 6.0 + t * 26.0, 0.0, TAU, 28, Color(1, 1, 1, 0.7 * (1.0 - t)), 2.5, true)
		draw_arc(Vector2.ZERO, 2.0 + t * 15.0, 0.0, TAU, 20, Color(1, 1, 1, 0.5 * (1.0 - t)), 2.0, true)
		draw_set_transform(Vector2.ZERO)
		if ripple.jump and ripple.age < FISH_SECONDS:
			# A fish jumps out and back: nine pictures, one after another.
			PixelLook.draw(self, StringName("fish_%d" % mini(8, int(float(ripple.age) / FISH_SECONDS * 9.0))), at + Vector2(0, 44), 0.0)
	for butterfly: Dictionary in _butterflies:
		var at: Vector2 = (butterfly.at as Vector2) + Vector2(0, sin(_time * 5.0 + float(butterfly.phase)) * 5.0)
		var flap: float = absf(sin(_time * 13.0 + float(butterfly.phase)))
		var wing: Color = butterfly.colour
		for side: float in [-1.0, 1.0]:
			draw_set_transform(at, 0.0, Vector2(side * (0.25 + 0.75 * flap), 1.0))
			draw_circle(Vector2(6, -3), 6.0, wing)
			draw_circle(Vector2(5, 4), 4.2, wing.darkened(0.12))
		draw_set_transform(Vector2.ZERO)
		draw_line(at + Vector2(0, -5), at + Vector2(0, 6), Color("4a3a32"), 2.0, true)
	for bird: Dictionary in _birds:
		var at: Vector2 = bird.at
		var fade: float = clampf(float(bird.life) / 0.8, 0.0, 1.0)
		var body: Color = bird.colour
		body.a = fade
		var flap: float = sin(_time * 22.0) * 9.0
		var heading: float = signf((bird.velocity as Vector2).x)
		draw_circle(at, 6.0, body)
		draw_circle(at + Vector2(6 * heading, -3), 4.0, body)
		# The beak, drawn from the bird's own place: so small a shape cannot
		# be made out of numbers as large as the east of the island's.
		draw_set_transform(at)
		draw_colored_polygon(
			PackedVector2Array([Vector2(9 * heading, -3), Vector2(14 * heading, -2), Vector2(9 * heading, -1)]),
			Color(0.95, 0.7, 0.2, fade)
		)
		draw_set_transform(Vector2.ZERO)
		draw_line(at, at + Vector2(-10, -flap - 4), body.darkened(0.15), 4.0, true)
		draw_line(at, at + Vector2(10, -flap - 4), body.darkened(0.15), 4.0, true)
	if DayClock.is_dusk():
		_draw_fireflies()


## At dusk, fireflies circle each bush that still has an animal hiding in it.
func _draw_fireflies() -> void:
	var player_pos: Vector2 = _island.player.position
	for node: Node in get_tree().get_nodes_in_group(&"hiding_place"):
		var bush: RustlingBush = node as RustlingBush
		if bush == null or bush.is_found() or bush.position.distance_to(player_pos) > FAR_CELLS * Biome.CELL:
			continue
		for i: int in 6:
			var angle: float = _time * (0.5 + 0.13 * i) + i * 1.9
			var at: Vector2 = bush.position + Vector2(
				cos(angle) * (46.0 + 14.0 * sin(_time * 0.7 + i)), -40.0 + sin(angle * 1.3) * 34.0
			)
			var glow: float = 0.55 + 0.45 * sin(_time * 3.0 + i * 2.1)
			draw_circle(at, 13.0, Color(1.0, 0.95, 0.5, 0.28 * glow))
			draw_circle(at, 4.2, Color(1.0, 0.98, 0.7, glow))
