class_name Island
extends Biome
## The whole world on one map: an island with the sanctuary in the middle,
## the town and its lighthouse on the east coast, and the wild meadow across
## the river to the west, all joined by roads.
##
## The geography is fixed, so it is a place the player can learn. Only where
## the animals hide and where the berries grow changes each morning.

enum Terrain { SEA, SAND, GRASS, MEADOW, WATER, ROAD, BRIDGE, PAVED, HOME }

## The shoreline, in cells. Everything outside it is sea.
const COAST: Array[Vector2] = [
	Vector2(8, 15), Vector2(15, 9), Vector2(30, 6), Vector2(48, 8), Vector2(62, 5), Vector2(76, 7),
	Vector2(86, 5), Vector2(97, 5), Vector2(101, 10), Vector2(99, 17), Vector2(93, 21),
	Vector2(92, 36), Vector2(90, 46), Vector2(80, 56), Vector2(62, 60), Vector2(46, 57),
	Vector2(32, 60), Vector2(18, 55), Vector2(10, 46), Vector2(6, 30),
]
## The wild part of the island, west of the sanctuary.
const MEADOW: Array[Vector2] = [
	Vector2(5, 13), Vector2(15, 7), Vector2(30, 4), Vector2(48, 6), Vector2(49, 24), Vector2(47, 40),
	Vector2(46, 58), Vector2(32, 61), Vector2(18, 56), Vector2(9, 47), Vector2(5, 30),
]
const BEACH: Array[Vector2] = [
	Vector2(50, 53), Vector2(70, 53), Vector2(76, 56), Vector2(62, 61), Vector2(46, 58),
]
const RIVER: Array[Vector2] = [
	Vector2(27, 4), Vector2(28, 12), Vector2(25, 19), Vector2(28, 27), Vector2(33, 33),
	Vector2(31, 41), Vector2(36, 48), Vector2(38, 61),
]
const STREAM: Array[Vector2] = [Vector2(17, 27), Vector2(25, 21)]
const POND_CENTRE: Vector2 = Vector2(14, 27)
const POND_RADII: Vector2 = Vector2(4.2, 3.0)
## Roads are two cells wide; trails are one.
const ROADS: Array[Array] = [
	[Vector2(13, 41), Vector2(20, 37), Vector2(34, 37), Vector2(72, 37)],
	[Vector2(36, 37), Vector2(39, 27), Vector2(45, 17), Vector2(58, 14), Vector2(70, 17), Vector2(78, 21)],
	[Vector2(60, 37), Vector2(60, 54)],
	[Vector2(84, 21), Vector2(87, 17.5), Vector2(96, 17)],
]
const TRAILS: Array[Array] = [
	[Vector2(38.5, 30.5), Vector2(30.5, 23.5), Vector2(22.5, 21.5), Vector2(15.5, 22.5)],
]
## Thick woods: centre (x, y) and radius, in cells.
const WOODS: Array[Vector3] = [Vector3(19, 15, 8), Vector3(38, 12, 6), Vector3(15, 46, 7), Vector3(40, 50, 6)]
## Where a fast-travel sign puts the player down.
const ARRIVALS: Dictionary[StringName, Vector2i] = {
	&"home": Vector2i(60, 35), &"town": Vector2i(73, 37), &"meadow": Vector2i(16, 39),
}
const COLOURS: Dictionary[int, Array] = {
	Terrain.SAND: [Color("f1e3b0"), Color("ecdda8")],
	Terrain.GRASS: [Color("9ad37a"), Color("94cd74")],
	Terrain.MEADOW: [Color("86c96c"), Color("80c366")],
	Terrain.WATER: [Color("5fb0e0"), Color("59aadb")],
	Terrain.ROAD: [Color("e3d3a6"), Color("dccb9d")],
	Terrain.BRIDGE: [Color("b98556"), Color("ae7b4e")],
	Terrain.PAVED: [Color("dbe6c4"), Color("d5e0bd")],
	Terrain.HOME: [Color("a6dc84"), Color("a0d67e")],
}

@export var sanctuary_origin: Vector2i = Vector2i(50, 27)
@export var meadow_sign_cell: Vector2i = Vector2i(15, 38)
## Chance of a bush or rock on a meadow cell: in the open, and in thick woods.
@export var open_density: float = 0.055
@export var woods_density: float = 0.3
## Wild animals keep at least this far from the sanctuary.
@export var wild_min_distance_cells: int = 14

var sanctuary: Sanctuary
var town: Town

var _terrain: PackedByteArray = PackedByteArray()
var _meadow_cells: Array[Vector2i] = []
var _deliver_wait: float = 0.0


func _build(rng: RandomNumberGenerator) -> void:
	_make_terrain()
	sanctuary = Sanctuary.new()
	add_child(sanctuary)
	move_child(sanctuary, 0)
	sanctuary.setup(self, sanctuary_origin)
	town = Town.new()
	add_child(town)
	move_child(town, 1)
	town.setup(self)
	var home_sign: Signpost = Signpost.new()
	home_sign.destination = &"home"
	grid.set_point_solid(meadow_sign_cell, true)
	home_sign.position = cell_to_world(meadow_sign_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(home_sign)
	_grow_meadow(rng)
	# Hiding places and berries are different each morning.
	var today: RandomNumberGenerator = RandomNumberGenerator.new()
	today.seed = layout_seed + GameState.day * 7919
	_hide_animals(today)
	_grow_berries(today)
	Events.fast_travel_requested.connect(fast_travel)


func terrain_at(cell: Vector2i) -> Terrain:
	if not grid.is_in_boundsv(cell):
		return Terrain.SEA
	return _terrain[cell.y * size_cells.x + cell.x] as Terrain


func actions_allowed_at(world_pos: Vector2) -> bool:
	return not sanctuary.contains(world_pos) and not town.contains(world_pos)


## A sign takes the player, the wagon, its riders and any followers together.
func fast_travel(destination: StringName) -> void:
	if not ARRIVALS.has(destination):
		return
	var cell: Vector2i = ARRIVALS[destination]
	player.stop()
	player.position = cell_to_world(nearest_walkable(cell))
	if wagon:
		wagon.position = cell_to_world(nearest_walkable(cell + Vector2i(2, 1)))
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal and animal.befriended and animal.get_parent() == entities:
			animal.teleport(cell_to_world(nearest_walkable(cell + Vector2i(-1, 1))))
	player.camera.reset_smoothing()


func _process(delta: float) -> void:
	_deliver_wait -= delta
	if _deliver_wait > 0.0:
		return
	_deliver_wait = 0.4
	# Riders get out when the wagon is parked at the sanctuary; a friend on
	# foot is welcomed as it walks in.
	if wagon and wagon.is_parked() and sanctuary.contains(wagon.position):
		for rider: Animal in wagon.riders.duplicate():
			_bring_home(rider)
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal and animal.befriended and animal.get_parent() == entities:
			if sanctuary.contains(animal.position):
				_bring_home(animal)


## Bedtime: nobody is left out overnight. Everyone in the wagon or following
## comes home, as long as there is room.
func bring_everyone_home() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal and animal.befriended and is_ancestor_of(animal):
			_bring_home(animal)


## A befriended animal becomes a resident of the sanctuary.
func _bring_home(animal: Animal) -> void:
	if GameState.room_left() <= 0:
		return
	var from: Vector2 = animal.global_position
	var uid: String = GameState.add_rescued(animal.species, animal.identity)
	if wagon and wagon.riders.has(animal):
		wagon.riders.erase(animal)
		wagon.unseat(animal)
	animal.remove_from_group(&"animal")
	animal.queue_free()
	sanctuary.welcome(GameState.animals[uid], from)


# --- Building the map -------------------------------------------------------


func _make_terrain() -> void:
	_terrain.resize(size_cells.x * size_cells.y)
	var coast: PackedVector2Array = PackedVector2Array(COAST)
	var meadow: PackedVector2Array = PackedVector2Array(MEADOW)
	var beach: PackedVector2Array = PackedVector2Array(BEACH)
	var home: Rect2i = Rect2i(sanctuary_origin, Vector2i(20, 15))
	var streets: Rect2i = Rect2i(72, 21, 18, 18)
	for y: int in size_cells.y:
		for x: int in size_cells.x:
			var cell: Vector2i = Vector2i(x, y)
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var kind: Terrain = Terrain.SEA
			if Geometry2D.is_point_in_polygon(at, coast):
				kind = Terrain.GRASS
				if Geometry2D.is_point_in_polygon(at, meadow):
					kind = Terrain.MEADOW
				if _near(at, COAST, 1.6, true) or Geometry2D.is_point_in_polygon(at, beach):
					kind = Terrain.SAND
				var wet: bool = (
					_near(at, RIVER, 1.0)
					or _near(at, STREAM, 0.6)
					or ((at - POND_CENTRE) / POND_RADII).length() < 1.0
				)
				if wet and kind != Terrain.SAND:
					kind = Terrain.WATER
				if home.has_point(cell):
					kind = Terrain.HOME
				elif streets.has_point(cell):
					kind = Terrain.PAVED
					if x % 6 == 5 or x % 6 == 0 or y == 28 or y == 29 or y == 36 or y == 37:
						kind = Terrain.ROAD
				var on_road: bool = false
				for road: Array in ROADS:
					on_road = on_road or _near(at, road, 1.05)
				for trail: Array in TRAILS:
					on_road = on_road or _near(at, trail, 0.75)
				if on_road:
					kind = Terrain.BRIDGE if kind == Terrain.WATER else Terrain.ROAD
			_terrain[y * size_cells.x + x] = kind
			if kind == Terrain.SEA or kind == Terrain.WATER:
				grid.set_point_solid(cell, true)
			elif kind == Terrain.MEADOW:
				_meadow_cells.append(cell)


## Whether a point is within a distance of a line of points (or a closed ring).
func _near(at: Vector2, points: Array, distance: float, closed: bool = false) -> bool:
	var count: int = points.size() if closed else points.size() - 1
	for i: int in count:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < distance:
			return true
	return false


## Bushes and rocks across the meadow, thick in the woods. Same every day.
func _grow_meadow(rng: RandomNumberGenerator) -> void:
	if obstacle_scene == null:
		return
	for cell: Vector2i in _meadow_cells:
		var chance: float = open_density
		for wood: Vector3 in WOODS:
			if Vector2(cell).distance_to(Vector2(wood.x, wood.y)) < wood.z:
				chance = woods_density
		if rng.randf() >= chance or _beside_a_way(cell):
			continue
		grid.set_point_solid(cell, true)
		var obstacle: Obstacle = obstacle_scene.instantiate()
		obstacle.kind = Obstacle.Kind.BUSH if rng.randf() < 0.72 else Obstacle.Kind.ROCK
		obstacle.variation = rng.randf()
		obstacle.cell = cell
		obstacle.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
		entities.add_child(obstacle)
		if obstacle.kind == Obstacle.Kind.BUSH:
			bushes.append(obstacle)


## Keep the verges of roads and bridges clear, so driving is never fiddly.
func _beside_a_way(cell: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var kind: Terrain = terrain_at(cell + Vector2i(dx, dy))
			if kind == Terrain.ROAD or kind == Terrain.BRIDGE:
				return true
	return false


func _free_meadow_cell(rng: RandomNumberGenerator) -> Vector2i:
	return _meadow_cells[rng.randi_range(0, _meadow_cells.size() - 1)]


func _hide_animals(rng: RandomNumberGenerator) -> void:
	if clue_scene == null or species_pool.is_empty():
		return
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: Array[Vector2i] = []
	var out: Array[StringName] = []
	for attempt: int in 600:
		if placed.size() >= animals_per_trip:
			return
		var cell: Vector2i = _free_meadow_cell(rng)
		if grid.is_point_solid(cell) or _beside_a_way(cell):
			continue
		if (cell - start_cell).length() < wild_min_distance_cells:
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


func _grow_berries(rng: RandomNumberGenerator) -> void:
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: int = 0
	for attempt: int in berry_bush_count * 60:
		if placed >= berry_bush_count:
			return
		var cell: Vector2i = _free_meadow_cell(rng)
		if grid.is_point_solid(cell) or _beside_a_way(cell):
			continue
		if grid.get_id_path(start_cell, cell).is_empty():
			continue
		grid.set_point_solid(cell, true)
		var bush: BerryBush = BerryBush.new()
		bush.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
		entities.add_child(bush)
		placed += 1


func _draw() -> void:
	draw_rect(Rect2(Vector2(-2000, -2000), Vector2(size_cells * CELL) + Vector2(4000, 4000)), Color("7cc4e8"))
	for y: int in size_cells.y:
		for x: int in size_cells.x:
			var kind: int = _terrain[y * size_cells.x + x]
			if kind == Terrain.SEA:
				continue
			var shades: Array = COLOURS[kind]
			var cell_rect: Rect2 = Rect2(x * CELL, y * CELL, CELL, CELL)
			draw_rect(cell_rect, shades[(x + y) % 2])
			if kind == Terrain.BRIDGE:
				# Planks, and a rail down each side.
				for plank: int in 4:
					draw_rect(Rect2(x * CELL + plank * 16.0, y * CELL, 2.0, CELL), Color(0, 0, 0, 0.12))
