class_name Island
extends Biome
## The whole world on one map: an island with the sanctuary in the middle,
## the town and its lighthouse on the east coast, and the wild meadow across
## the river to the west, all joined by roads.
##
## The geography is fixed, so it is a place the player can learn. Only where
## the animals hide and where the berries grow changes each morning.

enum Terrain { SEA, SAND, GRASS, MEADOW, WATER, ROAD, BRIDGE, PAVED, HOME, SHALLOWS, FORD, FOREST }
## Parts of the meadow with their own character.
enum Zone { OPEN, WOODS, PINES, FLOWERS, ROCKY }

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
## Narrow water, crossed on stepping stones.
const BROOKS: Array[Array] = [
	[Vector2(17, 27), Vector2(25, 21)],
	[Vector2(11, 51), Vector2(19, 47.5), Vector2(27, 44.5), Vector2(31.5, 41.5)],
	[Vector2(40.5, 53), Vector2(37, 50)],
]
## Ponds: centre (x, y) and radii (z, w), in cells.
const PONDS: Array[Vector4] = [Vector4(14, 27, 4.2, 3.0), Vector4(42, 53.5, 2.6, 1.9)]
## Roads are two cells wide; trails are one.
const ROADS: Array[Array] = [
	[Vector2(13, 41), Vector2(20, 37), Vector2(34, 37), Vector2(72, 37)],
	[Vector2(36, 37), Vector2(39, 27), Vector2(45, 17), Vector2(58, 14), Vector2(70, 17), Vector2(78, 21)],
	[Vector2(60, 37), Vector2(60, 54)],
	[Vector2(84, 21), Vector2(87, 17.5), Vector2(96, 17)],
]
const TRAILS: Array[Array] = [
	[Vector2(38.5, 30.5), Vector2(30.5, 23.5), Vector2(22.5, 21.5), Vector2(15.5, 22.5)],
	[Vector2(22.5, 38.5), Vector2(22.5, 46.5), Vector2(25.5, 55.5)],
	[Vector2(35.5, 38.5), Vector2(38.5, 44.5), Vector2(40.5, 50.5)],
]
## Places with their own character: zone, then centre (x, y) and radius in cells.
const ZONES: Array[Array] = [
	[Zone.WOODS, Vector3(19, 15, 8)], [Zone.WOODS, Vector3(15, 46, 7)], [Zone.WOODS, Vector3(40, 50, 6)],
	[Zone.PINES, Vector3(38, 12, 6)], [Zone.PINES, Vector3(10, 37, 4)],
	[Zone.FLOWERS, Vector3(38, 24, 5)], [Zone.FLOWERS, Vector3(24, 32, 5)],
	[Zone.FLOWERS, Vector3(27, 53, 4)], [Zone.FLOWERS, Vector3(43, 42, 4)],
	[Zone.ROCKY, Vector3(9, 21, 3.5)], [Zone.ROCKY, Vector3(44, 31, 3)],
]
## For each zone: the chance of something growing on a cell, then what it
## might be as [kind, weight] pairs.
const GROWTH: Dictionary[int, Array] = {
	Zone.OPEN: [0.11, [[Obstacle.Kind.BUSH, 56], [Obstacle.Kind.TREE, 17], [Obstacle.Kind.ROCK, 13], [Obstacle.Kind.FLOWER_BUSH, 12], [Obstacle.Kind.LOG, 4], [Obstacle.Kind.STUMP, 4]]],
	Zone.WOODS: [0.3, [[Obstacle.Kind.TREE, 62], [Obstacle.Kind.BUSH, 26], [Obstacle.Kind.LOG, 6], [Obstacle.Kind.STUMP, 6]]],
	Zone.PINES: [0.3, [[Obstacle.Kind.PINE, 66], [Obstacle.Kind.BUSH, 24], [Obstacle.Kind.ROCK, 10]]],
	Zone.FLOWERS: [0.12, [[Obstacle.Kind.FLOWER_BUSH, 70], [Obstacle.Kind.BUSH, 30]]],
	Zone.ROCKY: [0.24, [[Obstacle.Kind.ROCK, 78], [Obstacle.Kind.BUSH, 22]]],
}
## Where a fast-travel sign puts the player down.
const ARRIVALS: Dictionary[StringName, Vector2i] = {
	&"home": Vector2i(60, 35), &"town": Vector2i(73, 37), &"meadow": Vector2i(16, 39),
}
## Cells along each side of one piece of ground.
const GROUND_PIECE: int = 13
const COLOURS: Dictionary[int, Array] = {
	Terrain.SAND: [Color("f1e3b0"), Color("ecdda8")],
	Terrain.GRASS: [Color("9ad37a"), Color("94cd74")],
	Terrain.MEADOW: [Color("86c96c"), Color("80c366")],
	Terrain.WATER: [Color("5fb0e0"), Color("59aadb")],
	Terrain.ROAD: [Color("e3d3a6"), Color("dccb9d")],
	Terrain.BRIDGE: [Color("b98556"), Color("ae7b4e")],
	Terrain.PAVED: [Color("dbe6c4"), Color("d5e0bd")],
	Terrain.HOME: [Color("a6dc84"), Color("a0d67e")],
	Terrain.SHALLOWS: [Color("9ad6ee"), Color("95d2eb")],
	Terrain.FORD: [Color("6fbbe6"), Color("69b5e1")],
	Terrain.FOREST: [Color("6fb45c"), Color("69ae57")],
}

@export var sanctuary_origin: Vector2i = Vector2i(50, 27)
@export var meadow_sign_cell: Vector2i = Vector2i(15, 38)
## Where the duck pond plan lies until it is found: by the small pond in the
## south woods, at the end of the trail.
@export var duck_pond_plan_cell: Vector2i = Vector2i(41, 51)
## Things to gather that appear in the meadow each morning.
@export var fallen_branches: int = 16
@export var loose_stones: int = 12
@export var dropped_feathers: int = 9
## Wild animals keep at least this far from the sanctuary.
@export var wild_min_distance_cells: int = 14
## Animals that are only out at night, and how many of them hide each night.
@export var night_species_ids: Array[String] = ["hedgehog", "owl", "fox"]
@export var night_animals: int = 3

## The lie of the land from the last time it was worked out, kept between
## mornings: { key, terrain, meadow, ponds }. The geography is fixed, so only
## a change of land owned makes it worth working out again.
static var _land_cache: Dictionary = {}

var sanctuary: Sanctuary
var town: Town

var _terrain: PackedByteArray = PackedByteArray()
var _meadow_cells: Array[Vector2i] = []
## Meadow cells of each kind of place a species can favour.
var _habitats: Dictionary[StringName, Array] = {}
var _deliver_wait: float = 0.0
## Trails and other marks on the ground: over the ground, under everything else.
var _ground_marks: Node2D
var _pond_cells: Array[Vector2i] = []
var _ground_pieces: Array[Node2D] = []
## True once tonight's animals have come out to hide.
var _night_out: bool = false
var _tree_spots: Array[Vector2] = []


func _build(rng: RandomNumberGenerator) -> void:
	_make_terrain()
	_lay_ground()
	# The sanctuary and town draw over the ground and under everything else.
	sanctuary = Sanctuary.new()
	add_child(sanctuary)
	move_child(sanctuary, tap_marker.get_index())
	sanctuary.setup(self, sanctuary_origin)
	town = Town.new()
	add_child(town)
	move_child(town, tap_marker.get_index())
	town.setup(self)
	var home_sign: Signpost = Signpost.new()
	home_sign.destination = &"home"
	grid.set_point_solid(meadow_sign_cell, true)
	home_sign.position = cell_to_world(meadow_sign_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(home_sign)
	_ground_marks = Node2D.new()
	add_child(_ground_marks)
	move_child(_ground_marks, tap_marker.get_index())
	_grow_meadow(rng)
	# Hiding places and berries are different each morning.
	var today: RandomNumberGenerator = RandomNumberGenerator.new()
	today.seed = layout_seed + GameState.day * 7919
	_hide_animals(today)
	_grow_berries(today)
	_scatter_forage(today)
	_lay_found_plans()
	var life: AmbientLife = AmbientLife.new()
	add_child(life)
	life.setup(self, _habitats.get(&"flowers", []), _pond_cells, _tree_spots)
	var night: NightLife = NightLife.new()
	add_child(night)
	night.setup(self)
	if not player.has_node(^"HandLantern"):
		var lantern: HandLantern = HandLantern.new()
		lantern.name = &"HandLantern"
		player.add_child(lantern)
	Events.fast_travel_requested.connect(fast_travel)
	Events.land_bought.connect(_on_land_bought)


## A field was bought: its grass becomes sanctuary ground. Roads through it
## stay roads.
func _on_land_bought() -> void:
	var field: Rect2i = GameState.LAND_AREAS[GameState.land]
	for y: int in range(field.position.y, field.end.y):
		for x: int in range(field.position.x, field.end.x):
			var cell: Vector2i = sanctuary_origin + Vector2i(x, y)
			if terrain_at(cell) == Terrain.GRASS:
				_terrain[cell.y * size_cells.x + cell.x] = Terrain.HOME
	for piece: Node2D in _ground_pieces:
		piece.queue_redraw()
	sanctuary.land_changed()


func terrain_at(cell: Vector2i) -> Terrain:
	if not grid.is_in_boundsv(cell):
		return Terrain.SEA
	return _terrain[cell.y * size_cells.x + cell.x] as Terrain


## Which part of the meadow a cell belongs to.
func zone_at(cell: Vector2i) -> Zone:
	for entry: Array in ZONES:
		var circle: Vector3 = entry[1]
		if Vector2(cell).distance_to(Vector2(circle.x, circle.y)) < circle.z:
			return entry[0]
	return Zone.OPEN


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
	if not _night_out and DayClock.is_night():
		_night_out = true
		_hide_night_animals()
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


## Befriended animals that are not home yet, for the save file:
## { species_id, identity } each.
func friends_not_home() -> Array:
	var friends: Array = []
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal and animal.befriended and is_ancestor_of(animal):
			friends.append({"species_id": String(animal.species.id), "identity": animal.identity})
	return friends


## Things to gather, lying where they belong: branches in the woods, stones
## on rocky ground and by the water, feathers in the flower fields and the
## open meadow. They lie on the ground and do not block the way.
## Plans that are found, not bought, lie in their places until picked up.
func _lay_found_plans() -> void:
	if GameState.owns_plan(&"duck_pond"):
		return
	var scroll: FoundPlan = FoundPlan.new()
	scroll.plan = &"duck_pond"
	scroll.position = cell_to_world(nearest_walkable(duck_pond_plan_cell)) + Vector2(0, 12)
	entities.add_child(scroll)


func _scatter_forage(rng: RandomNumberGenerator) -> void:
	var woods: Array = _habitats.get(&"woods", [])
	var stony: Array = _habitats.get(&"water", []).duplicate()
	var airy: Array = _habitats.get(&"flowers", []).duplicate()
	for cell: Vector2i in _meadow_cells:
		var zone: Zone = zone_at(cell)
		if zone == Zone.ROCKY:
			stony.append(cell)
		elif zone == Zone.OPEN:
			airy.append(cell)
	var taken: Dictionary[Vector2i, bool] = {}
	for batch: Array in [[&"wood", woods, fallen_branches], [&"stone", stony, loose_stones], [&"feather", airy, dropped_feathers]]:
		var cells: Array = batch[1]
		var placed: int = 0
		for attempt: int in int(batch[2]) * 40:
			if placed >= int(batch[2]) or cells.is_empty():
				break
			var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
			if taken.has(cell) or not is_walkable(cell) or _beside_a_way(cell):
				continue
			taken[cell] = true
			var piece: Forage = Forage.new()
			piece.item = batch[0]
			piece.position = cell_to_world(cell) + Vector2(rng.randf_range(-14, 14), rng.randf_range(0, 18))
			entities.add_child(piece)
			placed += 1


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
	var key: String = "%s|%d|%s" % [size_cells, GameState.land, sanctuary_origin]
	if _land_cache.get("key", "") == key:
		_terrain = (_land_cache.terrain as PackedByteArray).duplicate()
		_meadow_cells.assign(_land_cache.meadow)
		_pond_cells.assign(_land_cache.ponds)
		# Water and sea block walking, as they did when this was worked out.
		for index: int in _terrain.size():
			var kind: int = _terrain[index]
			if kind == Terrain.SEA or kind == Terrain.WATER or kind == Terrain.SHALLOWS:
				grid.set_point_solid(Vector2i(index % size_cells.x, index / size_cells.x), true)
		return
	_work_out_terrain()
	_land_cache = {
		"key": key, "terrain": _terrain.duplicate(), "meadow": _meadow_cells.duplicate(), "ponds": _pond_cells.duplicate(),
	}


## Decide what every cell of the island is, from the coast, river, roads and
## zones. Slow enough to notice, so _make_terrain() keeps the answer.
func _work_out_terrain() -> void:
	_terrain.resize(size_cells.x * size_cells.y)
	var coast: PackedVector2Array = PackedVector2Array(COAST)
	var meadow: PackedVector2Array = PackedVector2Array(MEADOW)
	var beach: PackedVector2Array = PackedVector2Array(BEACH)
	var streets: Rect2i = Rect2i(72, 21, 18, 18)
	for y: int in size_cells.y:
		for x: int in size_cells.x:
			var cell: Vector2i = Vector2i(x, y)
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var kind: Terrain = Terrain.SEA
			var narrow_here: bool = false
			if Geometry2D.is_point_in_polygon(at, coast):
				kind = Terrain.GRASS
				if Geometry2D.is_point_in_polygon(at, meadow):
					kind = Terrain.MEADOW
					var zone: Zone = zone_at(cell)
					if zone == Zone.WOODS or zone == Zone.PINES:
						kind = Terrain.FOREST
				if _near(at, COAST, 1.6, true) or Geometry2D.is_point_in_polygon(at, beach):
					kind = Terrain.SAND
				# Narrow water is crossed on stepping stones, the river on bridges.
				var narrow: bool = false
				for brook: Array in BROOKS:
					narrow = narrow or _near(at, brook, 0.6)
				var wide: bool = _near(at, RIVER, 1.0)
				for pond: Vector4 in PONDS:
					wide = wide or ((at - Vector2(pond.x, pond.y)) / Vector2(pond.z, pond.w)).length() < 1.0
				if wide or narrow:
					kind = Terrain.WATER
				narrow_here = narrow and not wide
				if GameState.on_land(cell - sanctuary_origin):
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
					if kind != Terrain.WATER:
						kind = Terrain.ROAD
					else:
						kind = Terrain.BRIDGE if wide else Terrain.FORD
			elif _near(at, COAST, 2.6, true):
				kind = Terrain.SHALLOWS
			_terrain[y * size_cells.x + x] = kind
			if kind == Terrain.SEA or kind == Terrain.WATER or kind == Terrain.SHALLOWS:
				grid.set_point_solid(cell, true)
			elif kind == Terrain.MEADOW or kind == Terrain.FOREST:
				_meadow_cells.append(cell)
			if kind == Terrain.WATER and not _near(at, RIVER, 1.0) and not narrow_here:
				_pond_cells.append(cell)


## Whether a point is within a distance of a line of points (or a closed ring).
func _near(at: Vector2, points: Array, distance: float, closed: bool = false) -> bool:
	var count: int = points.size() if closed else points.size() - 1
	for i: int in count:
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < distance:
			return true
	return false


## Trees, bushes, rocks and logs across the meadow, each part with its own
## mix. The same every day.
func _grow_meadow(rng: RandomNumberGenerator) -> void:
	if obstacle_scene == null:
		return
	for cell: Vector2i in _meadow_cells:
		var growth: Array = GROWTH[zone_at(cell)]
		var chance: float = growth[0]
		var mix: Array = growth[1]
		# Rocks gather along the water's edge.
		if _beside(cell, [Terrain.WATER]) and rng.randf() < 0.16:
			chance = 1.0
			mix = [[Obstacle.Kind.ROCK, 1]]
		if rng.randf() >= chance or _beside_a_way(cell):
			continue
		grid.set_point_solid(cell, true)
		var obstacle: Obstacle = obstacle_scene.instantiate()
		obstacle.kind = _pick(mix, rng)
		obstacle.variation = rng.randf()
		obstacle.cell = cell
		obstacle.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
		entities.add_child(obstacle)
		if obstacle.is_hiding_place():
			bushes.append(obstacle)
		elif obstacle.kind == Obstacle.Kind.TREE or obstacle.kind == Obstacle.Kind.PINE:
			_tree_spots.append(obstacle.position)


## One kind from [kind, weight] pairs.
func _pick(mix: Array, rng: RandomNumberGenerator) -> Obstacle.Kind:
	var total: float = 0.0
	for pair: Array in mix:
		total += pair[1]
	var roll: float = rng.randf() * total
	for pair: Array in mix:
		roll -= pair[1]
		if roll <= 0.0:
			return pair[0]
	return mix[0][0]


## Keep the verges of roads and bridges clear, so driving is never fiddly.
func _beside_a_way(cell: Vector2i) -> bool:
	return _beside(cell, [Terrain.ROAD, Terrain.BRIDGE, Terrain.FORD])


## Whether a cell or any of its eight neighbours is one of some terrains.
func _beside(cell: Vector2i, kinds: Array) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if kinds.has(terrain_at(cell + Vector2i(dx, dy))):
				return true
	return false


func _free_meadow_cell(rng: RandomNumberGenerator) -> Vector2i:
	return _meadow_cells[rng.randi_range(0, _meadow_cells.size() - 1)]


## Sort the meadow into the kinds of place animals favour.
func _map_habitats() -> void:
	_habitats = {&"water": [], &"woods": [], &"flowers": []}
	for cell: Vector2i in _meadow_cells:
		var zone: Zone = zone_at(cell)
		if zone == Zone.WOODS or zone == Zone.PINES:
			_habitats[&"woods"].append(cell)
		elif zone == Zone.FLOWERS:
			_habitats[&"flowers"].append(cell)
		# Within two cells of a bank.
		var near_water: bool = false
		for dy: int in range(-2, 3):
			for dx: int in range(-2, 3):
				near_water = near_water or terrain_at(cell + Vector2i(dx, dy)) == Terrain.WATER
		if near_water:
			_habitats[&"water"].append(cell)


## Each animal hides in the kind of place its species favours, so the player
## can learn where to look. If nowhere suitable is free it hides anywhere.
func _hide_animals(rng: RandomNumberGenerator) -> void:
	if clue_scene == null or species_pool.is_empty():
		return
	_map_habitats()
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: Array[Vector2i] = []
	var out: Array[StringName] = []
	for i: int in animals_per_trip:
		var species: SpeciesData = GameState.next_species(species_pool, out)
		if _hide_one(species, start_cell, placed, rng):
			out.append(species.id)


## When night falls, the daytime animals still hiding slip away and the
## night animals come out and hide, away from wherever the player is. They
## are gone again in the morning, when the island is made afresh.
func _hide_night_animals() -> void:
	if clue_scene == null or night_species_ids.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = layout_seed + GameState.day * 7919 + 13
	var pool: Array[String] = night_species_ids.duplicate()
	var start_cell: Vector2i = world_to_cell(player.position)
	# Daytime animals still hiding slip away for the night.
	for node: Node in get_tree().get_nodes_in_group(&"hiding_place"):
		var bush: RustlingBush = node as RustlingBush
		if bush and is_ancestor_of(bush) and not bush.species.nocturnal:
			bush.slip_away()
	var placed: Array[Vector2i] = []
	for i: int in mini(night_animals, pool.size()):
		var species: SpeciesData = GameState.species_by_id(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		if species:
			_hide_one(species, start_cell, placed, rng)


## Hide one animal in a bush: in its own kind of place if there is room, far
## enough from `start_cell`, apart from the others, and where the player can
## walk to. Returns false if no spot was found.
func _hide_one(species: SpeciesData, start_cell: Vector2i, placed: Array[Vector2i], rng: RandomNumberGenerator) -> bool:
	var favoured: Array = _habitats.get(species.habitat, [])
	for attempt: int in 400:
		# Most tries in its own kind of place, then anywhere.
		var cell: Vector2i = _free_meadow_cell(rng)
		if attempt < 300 and not favoured.is_empty():
			cell = favoured[rng.randi_range(0, favoured.size() - 1)]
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
		var bush: RustlingBush = clue_scene.instantiate()
		entities.add_child(bush)
		bush.setup(self, cell, species)
		_lay_trail(bush, cell, rng)
		placed.append(cell)
		return true
	return false


## Tracks towards a hiding place, starting a good way off.
func _lay_trail(bush: RustlingBush, cell: Vector2i, rng: RandomNumberGenerator) -> void:
	# The bush's own cell is blocked, so the trail ends at a cell beside it.
	var finish: Vector2i = approach_cell(cell_to_world(cell), cell_to_world(cell) + Vector2(0, CELL))
	for attempt: int in 40:
		var offset: Vector2 = Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(9.0, 14.0)
		var start: Vector2i = cell + Vector2i(offset.round())
		if not is_walkable(start):
			continue
		var route: PackedVector2Array = grid.get_point_path(start, finish)
		# No long way round: the tracks should head roughly for the animal.
		if route.size() < 9 or route.size() > 22:
			continue
		route.append(bush.position + Vector2(0, -8))
		var trail: PawTrail = PawTrail.new()
		_ground_marks.add_child(trail)
		trail.setup(bush.species, route)
		bush.trail = trail
		return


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


## The ground is drawn in pieces, so only the pieces on screen cost anything.
func _lay_ground() -> void:
	var index: int = 0
	for top: int in range(0, size_cells.y, GROUND_PIECE):
		for left: int in range(0, size_cells.x, GROUND_PIECE):
			var piece: Node2D = Node2D.new()
			var cells: Rect2i = Rect2i(left, top, GROUND_PIECE, GROUND_PIECE).intersection(
				Rect2i(Vector2i.ZERO, size_cells)
			)
			piece.draw.connect(_draw_ground.bind(piece, cells))
			_ground_pieces.append(piece)
			add_child(piece)
			move_child(piece, index)
			index += 1


func _draw() -> void:
	# The open sea, out past the edge of the map.
	draw_rect(Rect2(Vector2(-2000, -2000), Vector2(size_cells * CELL) + Vector2(4000, 4000)), Color("7cc4e8"))


func _draw_ground(canvas: Node2D, cells: Rect2i) -> void:
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			var kind: int = _terrain[y * size_cells.x + x]
			if kind != Terrain.SEA:
				canvas.draw_rect(Rect2(x * CELL, y * CELL, CELL, CELL), COLOURS[kind][(x + y) % 2])
	# Small things on the ground, on top of every cell's colour. Each cell
	# always gets the same ones, worked out from where it is.
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			_draw_ground_detail(canvas, Vector2i(x, y), _terrain[y * size_cells.x + x] as Terrain)


## A number from 0 to 1 that is always the same for a cell and a purpose.
func _chance(cell: Vector2i, salt: int) -> float:
	var n: int = (cell.x * 73856093) ^ (cell.y * 19349663) ^ (salt * 83492791)
	return float(posmod(n, 9973)) / 9973.0


func _draw_ground_detail(canvas: Node2D, cell: Vector2i, kind: Terrain) -> void:
	var origin: Vector2 = Vector2(cell * CELL)
	var at: Vector2 = origin + Vector2(12.0 + _chance(cell, 1) * 40.0, 14.0 + _chance(cell, 2) * 38.0)
	var roll: float = _chance(cell, 3)
	match kind:
		Terrain.BRIDGE:
			# Planks, with a rail down each side.
			for plank: int in 4:
				canvas.draw_rect(Rect2(origin.x + plank * 16.0, origin.y, 2.0, CELL), Color(0, 0, 0, 0.12))
		Terrain.FORD:
			# Stepping stones.
			for stone: Vector2 in [Vector2(18, 20), Vector2(44, 30), Vector2(24, 46)]:
				canvas.draw_circle(origin + stone + Vector2(0, 2), 11.0, Color(0, 0, 0, 0.12))
				canvas.draw_circle(origin + stone, 11.0, Color("b9bfc2"))
				canvas.draw_circle(origin + stone + Vector2(-3, -3), 4.0, Color("d3d8da"))
		Terrain.WATER:
			var in_pond: bool = false
			for pond: Vector4 in PONDS:
				in_pond = in_pond or ((Vector2(cell) + Vector2(0.5, 0.5) - Vector2(pond.x, pond.y)) / Vector2(pond.z, pond.w)).length() < 0.92
			if in_pond and roll < 0.3:
				# A lily pad, some with a flower.
				canvas.draw_circle(at, 10.0, Color("5fae62"))
				canvas.draw_colored_polygon(PackedVector2Array([at, at + Vector2(11, -4), at + Vector2(11, 4)]), COLOURS[kind][0])
				if roll < 0.12:
					canvas.draw_circle(at + Vector2(-2, -1), 4.0, Color("ffb3cf"))
			elif roll > 0.72:
				# A ripple.
				canvas.draw_line(at + Vector2(-9, 0), at + Vector2(9, 0), Color(1, 1, 1, 0.35), 2.0, true)
				canvas.draw_line(at + Vector2(-3, 7), at + Vector2(7, 7), Color(1, 1, 1, 0.25), 2.0, true)
		Terrain.SAND:
			if roll < 0.1:
				canvas.draw_circle(at, 3.5, Color("d8c79a"))
				canvas.draw_circle(at + Vector2(8, 5), 2.5, Color("fff6dd"))
		Terrain.MEADOW, Terrain.FOREST, Terrain.GRASS:
			var zone: Zone = zone_at(cell) if kind != Terrain.GRASS else Zone.OPEN
			if kind != Terrain.GRASS and _beside(cell, [Terrain.WATER]) and roll < 0.55:
				# Reeds on the bank.
				for i: int in 3:
					var foot: Vector2 = at + Vector2(i * 7.0 - 7.0, 6.0)
					canvas.draw_line(foot, foot + Vector2(i - 1.0, -20.0 - i * 3.0), Color("5c9a4c"), 2.0, true)
					canvas.draw_circle(foot + Vector2(i - 1.0, -22.0 - i * 3.0), 3.0, Color("8a5a34"))
			elif zone == Zone.FLOWERS and roll < 0.7:
				var petals: Color = [Color("ff9fc0"), Color("fff1a8"), Color("c9b6ff"), Color("ffffff")][int(_chance(cell, 4) * 3.99)]
				for i: int in 1 + int(roll * 4.0):
					var flower: Vector2 = origin + Vector2(8.0 + _chance(cell, 10 + i) * 48.0, 8.0 + _chance(cell, 20 + i) * 48.0)
					canvas.draw_circle(flower, 4.5, petals)
					canvas.draw_circle(flower, 1.8, Color("f2b01e"))
			elif kind == Terrain.FOREST and roll < 0.07:
				# A red mushroom.
				canvas.draw_rect(Rect2(at + Vector2(-2, -2), Vector2(4, 8)), Color("f4ead8"))
				canvas.draw_circle(at + Vector2(0, -3), 6.5, Color("d9483f"))
				canvas.draw_circle(at + Vector2(-2, -5), 1.5, Color.WHITE)
				canvas.draw_circle(at + Vector2(3, -2), 1.3, Color.WHITE)
			elif roll > 0.62:
				# A tuft of grass.
				var blade: Color = (COLOURS[kind][0] as Color).darkened(0.16)
				for i: int in 3:
					canvas.draw_line(at + Vector2(i * 5.0 - 5.0, 0), at + Vector2(i * 7.0 - 7.0, -9.0), blade, 2.0, true)
