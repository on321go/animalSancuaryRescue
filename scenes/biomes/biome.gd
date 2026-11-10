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
@export var obstacle_scene: PackedScene

var grid: AStarGrid2D = AStarGrid2D.new()

@onready var entities: Node2D = $Entities
@onready var player: Player = $Entities/Player
@onready var tap_marker: TapMarker = $TapMarker


func _ready() -> void:
	grid.region = Rect2i(Vector2i.ZERO, size_cells)
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	_scatter_obstacles()
	player.setup(self)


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


func _scatter_obstacles() -> void:
	if obstacle_scene == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed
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
		obstacle.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
		entities.add_child(obstacle)
		placed += 1
