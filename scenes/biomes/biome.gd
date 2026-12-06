class_name Biome
extends Node2D
## A walkable grid map with code-drawn ground and scattered obstacles.
## Owns the pathfinding grid that the player and animals share.

const CELL: int = 64

@export var size_cells: Vector2i = Vector2i(30, 17)
@export var obstacle_count: int = 30
@export var layout_seed: int = 7
@export var ground_a: Color = Color("8fcf6a")
@export var ground_b: Color = Color("87c764")
## False where there is nothing wild to befriend (the sanctuary): hides the action bar.
@export var allow_actions: bool = true
@export var obstacle_scene: PackedScene
@export var clue_scene: PackedScene
## Animals that can be hiding here.
@export var species_pool: Array[SpeciesData] = []
## How many are hiding on each trip, each in its own rustling bush and of a
## different species where the pool allows.
@export var animals_per_trip: int = 2
## Rustling bushes are kept at least this many cells from each other.
@export var clue_spacing_cells: int = 7
## The clue is placed at least this many cells from the player's start.
@export var clue_min_distance_cells: int = 12
## Bushes with berries to pick on each trip.
@export var berry_bush_count: int = 0

var grid: AStarGrid2D = AStarGrid2D.new()
## The carrot currently on the ground, if any. Only one at a time.
var food: Carrot
## Bushes an animal can hide in.
var bushes: Array[Obstacle] = []

@onready var entities: Node2D = $Entities
@onready var player: Player = $Entities/Player
@onready var wagon: Wagon = get_node_or_null(^"Entities/Wagon")
@onready var signpost: Signpost = get_node_or_null(^"Entities/Signpost")
@onready var tap_marker: TapMarker = $TapMarker


func _ready() -> void:
	grid.region = Rect2i(Vector2i.ZERO, size_cells)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed
	if signpost:
		var sign_cell: Vector2i = world_to_cell(signpost.position)
		grid.set_point_solid(sign_cell, true)
		signpost.position = cell_to_world(sign_cell) + Vector2(0, CELL * 0.3)
	_build(rng)
	player.setup(self)
	if wagon:
		wagon.add_to_group(&"wagon")
		wagon.position = cell_to_world(nearest_walkable(world_to_cell(wagon.position)))


## Fill the map: obstacles, hidden animals, berries. Maps with their own
## geography override this.
func _build(rng: RandomNumberGenerator) -> void:
	_scatter_obstacles(rng)
	_place_clue(rng)
	_place_berry_bushes(rng)


## Whether the wild-animal actions make sense where the player is standing.
func actions_allowed_at(_world_pos: Vector2) -> bool:
	return allow_actions


func _draw() -> void:
	for y: int in size_cells.y:
		for x: int in size_cells.x:
			var color: Color = ground_a if (x + y) % 2 == 0 else ground_b
			draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), color)


func pixel_rect() -> Rect2i:
	return Rect2i(Vector2i.ZERO, size_cells * CELL)


func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i((world_pos / CELL).floor())


func cell_to_world(cell: Vector2i) -> Vector2:
	return grid.get_point_position(cell)


func is_walkable(cell: Vector2i) -> bool:
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)


## Path of cell centres from one world position to another. If the target
## is blocked or off the map, the path ends at the nearest walkable cell.
func find_path(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	var from_cell: Vector2i = world_to_cell(from_world)
	var to_cell: Vector2i = nearest_walkable(world_to_cell(to_world))
	if not is_walkable(from_cell):
		from_cell = nearest_walkable(from_cell)
	return grid.get_point_path(from_cell, to_cell)


func nearest_walkable(cell: Vector2i) -> Vector2i:
	var clamped: Vector2i = cell.clamp(Vector2i.ZERO, size_cells - Vector2i.ONE)
	if is_walkable(clamped):
		return clamped
	for radius: int in range(1, max(size_cells.x, size_cells.y)):
		var best: Vector2i = clamped
		var best_dist: float = INF
		for dy: int in range(-radius, radius + 1):
			for dx: int in range(-radius, radius + 1):
				if max(abs(dx), abs(dy)) != radius:
					continue
				var candidate: Vector2i = clamped + Vector2i(dx, dy)
				if is_walkable(candidate):
					var dist: float = Vector2(dx, dy).length_squared()
					if dist < best_dist:
						best_dist = dist
						best = candidate
		if best_dist < INF:
			return best
	return clamped


## The topmost interactable under a tap, or null.
func interactable_at(world_pos: Vector2) -> Interactable:
	var best: Interactable = null
	var best_dist: float = INF
	for node: Node in get_tree().get_nodes_in_group(&"interactable"):
		var candidate: Interactable = node as Interactable
		if candidate == null or not is_ancestor_of(candidate) or not candidate.is_hit(world_pos):
			continue
		var dist: float = (candidate.global_position + candidate.pick_offset).distance_squared_to(world_pos)
		if dist < best_dist:
			best_dist = dist
			best = candidate
	return best


## The walkable cell next to a target that is closest to where the walker is.
func approach_cell(target_world: Vector2, from_world: Vector2) -> Vector2i:
	var target_cell: Vector2i = world_to_cell(target_world)
	var best: Vector2i = nearest_walkable(target_cell)
	var best_dist: float = INF
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var cell: Vector2i = target_cell + Vector2i(dx, dy)
			if cell == target_cell or not is_walkable(cell):
				continue
			var dist: float = cell_to_world(cell).distance_squared_to(from_world)
			if dist < best_dist:
				best_dist = dist
				best = cell
	return best


## A walkable cell a set number of cells from a target, on the walker's side of it.
func standoff_cell(target_world: Vector2, from_world: Vector2, cells: int) -> Vector2i:
	var direction: Vector2 = from_world - target_world
	if direction.length() < 1.0:
		direction = Vector2.LEFT
	return nearest_walkable(world_to_cell(target_world + direction.normalized() * cells * CELL))


## The nearest wild animal that is out in the open within a range, or null.
func nearest_wild_animal(from_world: Vector2, max_distance: float) -> Animal:
	var best: Animal = null
	var best_distance: float = max_distance
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal == null or not is_ancestor_of(animal) or not animal.is_wild_and_out():
			continue
		var distance: float = animal.position.distance_to(from_world)
		if distance <= best_distance:
			best_distance = distance
			best = animal
	return best


## Put food on the ground (a carrot or a berry), replacing any already out.
func place_food(
	world_pos: Vector2, kind: TrustEncounter.Action = TrustEncounter.Action.TREAT
) -> Carrot:
	if is_instance_valid(food):
		food.queue_free()
	food = Carrot.new()
	food.kind = kind
	food.player = player
	food.position = cell_to_world(nearest_walkable(world_to_cell(world_pos)))
	entities.add_child(food)
	return food


## A bush for an animal to hide in: near the animal, away from whoever it
## is running from. Null if no bush is far enough away.
func hiding_bush(from_world: Vector2, avoid_world: Vector2, min_avoid_cells: float = 5.0) -> Obstacle:
	var best: Obstacle = null
	var best_score: float = INF
	var avoid_direction: Vector2 = (avoid_world - from_world).normalized()
	for bush: Obstacle in bushes:
		if bush.rustling or not _may_hide(from_world, bush):
			continue
		if bush.position.distance_to(avoid_world) < min_avoid_cells * CELL:
			continue
		var offset: Vector2 = bush.position - from_world
		if offset.length() < CELL * 1.5:
			continue
		# Running past the player to reach a bush costs extra.
		var score: float = offset.length() + offset.normalized().dot(avoid_direction) * CELL * 6.0
		if score < best_score:
			best_score = score
			best = bush
	return best


## Whether an animal at `from_world` may hide in this bush: any bush, here.
func _may_hide(_from_world: Vector2, _bush: Obstacle) -> bool:
	return true


func _place_clue(rng: RandomNumberGenerator) -> void:
	if clue_scene == null or species_pool.is_empty():
		return
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: Array[Vector2i] = []
	var out: Array[StringName] = []
	for attempt: int in 400:
		if placed.size() >= animals_per_trip:
			return
		var cell: Vector2i = Vector2i(
			rng.randi_range(1, size_cells.x - 2), rng.randi_range(1, size_cells.y - 2)
		)
		if grid.is_point_solid(cell):
			continue
		if (cell - start_cell).length() < clue_min_distance_cells:
			continue
		var crowded: bool = false
		for other: Vector2i in placed:
			crowded = crowded or (cell - other).length() < clue_spacing_cells
		if crowded:
			continue
		# The player must be able to walk there.
		if grid.get_id_path(start_cell, cell).is_empty():
			continue
		grid.set_point_solid(cell, true)
		var species: SpeciesData = GameState.next_species(species_pool, out)
		var bush: RustlingBush = clue_scene.instantiate()
		entities.add_child(bush)
		bush.setup(self, cell, species)
		placed.append(cell)
		out.append(species.id)


## Berry bushes stand on their own cells, anywhere the player can walk to.
func _place_berry_bushes(rng: RandomNumberGenerator) -> void:
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: int = 0
	for attempt: int in berry_bush_count * 60:
		if placed >= berry_bush_count:
			return
		var cell: Vector2i = Vector2i(
			rng.randi_range(1, size_cells.x - 2), rng.randi_range(1, size_cells.y - 2)
		)
		if grid.is_point_solid(cell) or (cell - start_cell).length() < 4.0:
			continue
		if grid.get_id_path(start_cell, cell).is_empty():
			continue
		grid.set_point_solid(cell, true)
		var bush: BerryBush = BerryBush.new()
		bush.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
		entities.add_child(bush)
		placed += 1


func _scatter_obstacles(rng: RandomNumberGenerator) -> void:
	if obstacle_scene == null:
		return
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: int = 0
	var attempts: int = 0
	while placed < obstacle_count and attempts < obstacle_count * 20:
		attempts += 1
		var cell: Vector2i = Vector2i(
			rng.randi_range(0, size_cells.x - 1), rng.randi_range(0, size_cells.y - 1)
		)
		if grid.is_point_solid(cell):
			continue
		# Keep a clear patch around the player's start.
		if (cell - start_cell).length() < 3.0:
			continue
		grid.set_point_solid(cell, true)
		var obstacle: Obstacle = obstacle_scene.instantiate()
		obstacle.kind = Obstacle.Kind.BUSH if rng.randf() < 0.65 else Obstacle.Kind.ROCK
		obstacle.variation = rng.randf()
		obstacle.cell = cell
		obstacle.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
		entities.add_child(obstacle)
		if obstacle.kind == Obstacle.Kind.BUSH:
			bushes.append(obstacle)
		placed += 1
