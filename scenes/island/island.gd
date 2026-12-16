class_name Island
extends Biome
## The home island, all on one map with no breaks: a wide western end with
## Kind Woods in the north and Duck Pond in the south, a narrow neck with the
## sanctuary and Sherman Mills, and Morgan Town in the east with its
## lighthouse out on the spit. A road runs from one end to the other.
##
## The geography is fixed, so it is a place the player can learn. Only where
## the animals hide and where the berries grow changes each morning.

enum Terrain { SEA, SAND, GRASS, MEADOW, WATER, ROAD, BRIDGE, PAVED, HOME, SHALLOWS, FORD, FOREST, MARSH }
## Kinds of place inside a section, each with its own mix of plants.
enum Zone { OPEN, WOODS, PINES, FLOWERS, ROCKY }
## The four parts of the home island.
enum Section { NONE, KIND_WOODS, DUCK_POND, SHERMAN_MILLS, MORGAN_TOWN }

## The shoreline, in cells, from the agreed layout (tools/map). It is rounded
## off before use. Everything outside it is sea.
const COAST: Array[Vector2] = [
	Vector2(10, 62), Vector2(28, 24), Vector2(66, 8), Vector2(108, 12), Vector2(126, 34), Vector2(131, 58),
	Vector2(150, 70), Vector2(176, 62), Vector2(206, 56), Vector2(236, 64), Vector2(262, 54), Vector2(292, 48),
	Vector2(318, 54), Vector2(336, 68), Vector2(338, 80), Vector2(322, 86), Vector2(302, 82), Vector2(298, 102),
	Vector2(282, 120), Vector2(254, 126), Vector2(232, 110), Vector2(214, 118), Vector2(192, 130),
	Vector2(162, 126), Vector2(142, 112), Vector2(130, 128), Vector2(112, 146), Vector2(72, 152),
	Vector2(38, 142), Vector2(16, 114), Vector2(6, 86),
]
## The ground of each section, rounded off like the coast. Land outside all
## of them is plain grass.
const SECTION_GROUND: Dictionary[int, Array] = {
	Section.KIND_WOODS: [
		Vector2(22, 40), Vector2(40, 22), Vector2(70, 13), Vector2(104, 17), Vector2(118, 36),
		Vector2(122, 62), Vector2(110, 76), Vector2(60, 78), Vector2(18, 74),
	],
	Section.DUCK_POND: [
		Vector2(14, 86), Vector2(60, 84), Vector2(112, 84), Vector2(124, 100), Vector2(120, 124),
		Vector2(104, 142), Vector2(72, 146), Vector2(40, 138), Vector2(18, 112),
	],
	Section.SHERMAN_MILLS: [
		Vector2(150, 76), Vector2(178, 68), Vector2(206, 62), Vector2(222, 70), Vector2(218, 92), Vector2(150, 92),
	],
	Section.MORGAN_TOWN: [
		Vector2(236, 72), Vector2(262, 62), Vector2(292, 56), Vector2(312, 62), Vector2(300, 80),
		Vector2(292, 104), Vector2(276, 116), Vector2(256, 120), Vector2(238, 106),
	],
}
const BEACH: Array[Vector2] = [
	Vector2(176, 119), Vector2(200, 119), Vector2(204, 124), Vector2(190, 131), Vector2(170, 128),
]
## Rivers, each a line of (x, y, half its width) in cells, rounded off before
## use. Roads cross them on bridges. The main river runs down the east side of
## the wide western end. The Kind Woods river rises at the spring pool, splits
## round a small island, joins again and meets the main river.
const RIVERS: Array[Array] = [
	[
		Vector3(121, 8, 1.6), Vector3(121, 16, 1.6), Vector3(127, 40, 1.7), Vector3(123, 62, 1.6),
		Vector3(134, 84, 1.6), Vector3(138, 104, 1.7), Vector3(133, 118, 0.6), Vector3(131, 128, 1.6),
		Vector3(130, 137, 1.6),
	],
	[Vector3(51, 24, 0.7), Vector3(55, 34, 0.9), Vector3(66, 44, 0.9)],
	[Vector3(66, 44, 0.9), Vector3(76, 39, 0.8), Vector3(90, 42, 0.8), Vector3(98, 53, 0.9)],
	[Vector3(66, 44, 0.9), Vector3(72, 54, 0.8), Vector3(80, 58, 0.45), Vector3(88, 59, 0.8), Vector3(98, 53, 0.9)],
	[Vector3(98, 53, 0.9), Vector3(110, 51, 1.0), Vector3(125, 52, 1.2)],
]
## Narrow water, crossed on stepping stones where a trail meets it. The first
## is the branch that leaves the main river and feeds the lagoon.
const BROOKS: Array[Array] = [
	[Vector3(137, 101, 0.7), Vector3(128, 108, 0.65), Vector3(114, 107, 0.6), Vector3(102, 112, 0.65), Vector3(90, 117, 0.7)],
]
## Places where a river runs thin enough to wade: centre (x, y) and reach in cells.
const FORDS: Array[Vector3] = [Vector3(80, 58, 1.5), Vector3(133, 118, 1.8)]
## The lagoon, with sand round it: centre (x, y) and radii (z, w), in cells.
const LAGOON: Vector4 = Vector4(62, 118, 29, 16)
## Ponds: centre (x, y) and radii (z, w), in cells. The first is the lagoon,
## the second the spring pool the Kind Woods river rises from.
const PONDS: Array[Vector4] = [LAGOON, Vector4(50, 22, 4.5, 3.2), Vector4(112, 96, 6, 4), Vector4(34, 98, 6, 4)]
## The harbour: a bite out of the south shore by the town.
const HARBOUR: Vector4 = Vector4(226, 116, 11, 7)
## Roads are two cells wide; trails are one. Every run is straight, east to
## west or north to south, and every corner is square: no cutting across and
## no rounding off. A road's points lie on the lines between cells, a trail's
## in the middle of cells.
const ROADS: Array[Array] = [
	# The main road, end to end. It runs dead straight through the sanctuary.
	[
		Vector2(42, 82), Vector2(124, 82), Vector2(124, 96), Vector2(150, 96), Vector2(150, 104),
		Vector2(222, 104), Vector2(222, 92), Vector2(254, 92),
	],
	# Over the north bridge and round through Sherman Mills.
	[Vector2(100, 82), Vector2(100, 68), Vector2(138, 68), Vector2(138, 80), Vector2(170, 80), Vector2(170, 104)],
	# The north road, past the windmill.
	[Vector2(170, 80), Vector2(196, 80), Vector2(196, 68)],
	# From the sanctuary down to the beach.
	[Vector2(186, 104), Vector2(186, 126)],
	# Morgan Town: out to the lighthouse, east, and down to the harbour.
	[Vector2(266, 76), Vector2(266, 70), Vector2(329, 70)],
	[Vector2(284, 92), Vector2(298, 92)],
	[Vector2(260, 100), Vector2(260, 114)],
]
const TRAILS: Array[Array] = [
	# North through Kind Woods to the shore, past the spring pool.
	[Vector2(76.5, 80.5), Vector2(76.5, 66.5), Vector2(63.5, 66.5), Vector2(63.5, 37.5), Vector2(68.5, 37.5), Vector2(68.5, 15.5)],
	# From the north road up into the north-east of Kind Woods.
	[Vector2(110.5, 67.5), Vector2(110.5, 40.5), Vector2(98.5, 40.5), Vector2(98.5, 30.5)],
	# South through Duck Pond, over the lagoon branch on stepping stones.
	[Vector2(100.5, 82.5), Vector2(100.5, 130.5)],
	# To the small pond in the west of Duck Pond.
	[Vector2(41.5, 82.5), Vector2(41.5, 94.5)],
]
## The streets of Morgan Town as they stand today.
const TOWN_STREETS: Rect2i = Rect2i(254, 76, 30, 25)
## The town square: the middle lot, cobbled over.
## What grows on the town's grass round the streets, as GROWTH: within
## TOWN_BELT cells of the streets, and further out.
const TOWN_BELT: int = 4
const TOWN_GROWTH: Array[Array] = [
	[0.24, [[Obstacle.Kind.TREE, 45], [Obstacle.Kind.BUSH, 38], [Obstacle.Kind.FLOWER_BUSH, 17]]],
	[0.08, [[Obstacle.Kind.BUSH, 50], [Obstacle.Kind.TREE, 30], [Obstacle.Kind.FLOWER_BUSH, 20]]],
]
const TOWN_SQUARE: Rect2i = Rect2i(267, 85, 4, 6)
## Places with their own character: zone, then centre (x, y) and radius in
## cells. The first one a cell falls in wins; outside them all, a cell takes
## its section's own zone (SECTION_ZONE).
const ZONES: Array[Array] = [
	# Kind Woods: thick woods with sunny clearings, pines up in the hills.
	[Zone.ROCKY, Vector3(46, 26, 4)], [Zone.ROCKY, Vector3(114, 44, 3.5)],
	[Zone.PINES, Vector3(40, 36, 9)], [Zone.PINES, Vector3(96, 26, 8)],
	[Zone.FLOWERS, Vector3(82, 50, 5)], [Zone.FLOWERS, Vector3(58, 62, 6)], [Zone.FLOWERS, Vector3(102, 64, 4)],
	[Zone.OPEN, Vector3(82, 28, 6)], [Zone.OPEN, Vector3(34, 58, 6)], [Zone.OPEN, Vector3(104, 40, 4)],
	# Duck Pond: open marsh, with woods at its corners.
	[Zone.WOODS, Vector3(26, 102, 7)], [Zone.WOODS, Vector3(110, 128, 7)], [Zone.WOODS, Vector3(70, 92, 5)],
	[Zone.FLOWERS, Vector3(48, 94, 4)], [Zone.FLOWERS, Vector3(88, 98, 5)], [Zone.FLOWERS, Vector3(60, 141, 4)],
	[Zone.ROCKY, Vector3(117, 113, 3.5)],
	# Sherman Mills: open ground with stands of trees.
	[Zone.WOODS, Vector3(160, 82, 6)], [Zone.WOODS, Vector3(188, 76, 7)], [Zone.WOODS, Vector3(208, 78, 6)],
	[Zone.FLOWERS, Vector3(174, 86, 3.5)], [Zone.ROCKY, Vector3(214, 88, 3)],
]
const SECTION_ZONE: Dictionary[int, int] = {
	Section.KIND_WOODS: Zone.WOODS, Section.DUCK_POND: Zone.OPEN, Section.SHERMAN_MILLS: Zone.OPEN,
}
## For each zone: the chance of something growing on a cell, then what it
## might be as [kind, weight] pairs.
const GROWTH: Dictionary[int, Array] = {
	Zone.OPEN: [0.11, [[Obstacle.Kind.BUSH, 56], [Obstacle.Kind.TREE, 17], [Obstacle.Kind.ROCK, 13], [Obstacle.Kind.FLOWER_BUSH, 12], [Obstacle.Kind.LOG, 4], [Obstacle.Kind.STUMP, 4]]],
	Zone.WOODS: [0.3, [[Obstacle.Kind.TREE, 62], [Obstacle.Kind.BUSH, 26], [Obstacle.Kind.LOG, 6], [Obstacle.Kind.STUMP, 6]]],
	Zone.PINES: [0.3, [[Obstacle.Kind.PINE, 66], [Obstacle.Kind.BUSH, 24], [Obstacle.Kind.ROCK, 10]]],
	Zone.FLOWERS: [0.12, [[Obstacle.Kind.FLOWER_BUSH, 70], [Obstacle.Kind.BUSH, 30]]],
	Zone.ROCKY: [0.24, [[Obstacle.Kind.ROCK, 78], [Obstacle.Kind.BUSH, 22]]],
}
## Kind Woods has plants of its own. For a zone there: what grows, as
## [kind, weight] pairs. The new kinds take the place of some plain trees, so
## every bush, log and stump stays where it always was.
const KIND_WOODS_GROWTH: Dictionary[int, Array] = {
	Zone.WOODS: [
		[Obstacle.Kind.TREE, 48], [Obstacle.Kind.GLOW_TREE, 7], [Obstacle.Kind.TOADSTOOL, 4], [Obstacle.Kind.WILLOW, 3],
		[Obstacle.Kind.BUSH, 26], [Obstacle.Kind.LOG, 6], [Obstacle.Kind.STUMP, 6],
	],
}
## And willows lean over its river banks, in place of the trees there.
const KIND_WOODS_BANK: Array = [
	[Obstacle.Kind.WILLOW, 62], [Obstacle.Kind.BUSH, 26], [Obstacle.Kind.LOG, 6], [Obstacle.Kind.STUMP, 6],
]
## Duck Pond has plants of its own too, the same way: willows, a few bare
## twisted trees and giant marsh mushrooms in place of some plain trees.
const DUCK_POND_GROWTH: Dictionary[int, Array] = {
	Zone.OPEN: [
		[Obstacle.Kind.BUSH, 56], [Obstacle.Kind.WILLOW, 7], [Obstacle.Kind.BARE_TREE, 4], [Obstacle.Kind.MARSH_MUSHROOM, 3],
		[Obstacle.Kind.TREE, 3], [Obstacle.Kind.ROCK, 13], [Obstacle.Kind.FLOWER_BUSH, 12], [Obstacle.Kind.LOG, 4], [Obstacle.Kind.STUMP, 4],
	],
	Zone.WOODS: [
		[Obstacle.Kind.TREE, 30], [Obstacle.Kind.WILLOW, 20], [Obstacle.Kind.BARE_TREE, 7], [Obstacle.Kind.MARSH_MUSHROOM, 5],
		[Obstacle.Kind.BUSH, 26], [Obstacle.Kind.LOG, 6], [Obstacle.Kind.STUMP, 6],
	],
}
## Sherman Mills is where the trees grow back: stumps, saplings, young trees
## and grown trees side by side, again in place of some plain trees.
const SHERMAN_MILLS_GROWTH: Dictionary[int, Array] = {
	Zone.OPEN: [
		[Obstacle.Kind.BUSH, 56], [Obstacle.Kind.TREE, 7], [Obstacle.Kind.YOUNG_TREE, 5], [Obstacle.Kind.SAPLING, 3],
		[Obstacle.Kind.STUMP, 2], [Obstacle.Kind.ROCK, 13], [Obstacle.Kind.FLOWER_BUSH, 12], [Obstacle.Kind.LOG, 4], [Obstacle.Kind.STUMP, 4],
	],
	Zone.WOODS: [
		[Obstacle.Kind.TREE, 24], [Obstacle.Kind.YOUNG_TREE, 16], [Obstacle.Kind.SAPLING, 12], [Obstacle.Kind.STUMP, 10],
		[Obstacle.Kind.BUSH, 26], [Obstacle.Kind.LOG, 6], [Obstacle.Kind.STUMP, 6],
	],
}
## Landmarks: one of a kind, always in the same place. Each is its kind, the
## cell of its base, the cells it blocks (as a rectangle round its base) and
## how far round it nothing else grows, in cells.
const LANDMARKS: Array[Array] = [
	# The old tree, in the sunny clearing in the north of Kind Woods.
	[Obstacle.Kind.OLD_TREE, Vector2i(82, 28), Rect2i(-1, -1, 3, 2), 3.2],
	# The stone circle, on the river island.
	[Obstacle.Kind.STONE_CIRCLE, Vector2i(82, 50), Rect2i(-1, -2, 3, 3), 2.6],
	# The ruined arch, tucked between the lagoon and the sea in the west of Duck Pond.
	[Obstacle.Kind.RUINED_ARCH, Vector2i(28, 120), Rect2i(-1, -1, 3, 2), 2.6],
	# Sherman Mills: the windmill by the north road, with a barn and a hay shed south of it.
	[Obstacle.Kind.WINDMILL, Vector2i(200, 75), Rect2i(-1, -1, 3, 2), 3.0],
	[Obstacle.Kind.BARN, Vector2i(198, 82), Rect2i(-1, -1, 3, 2), 2.6],
	[Obstacle.Kind.HAY_SHED, Vector2i(203, 82), Rect2i(-1, 0, 3, 1), 2.2],
	# The elder's farmhouse, east of them, at the top of her training ground.
	[Obstacle.Kind.FARMHOUSE, Vector2i(213, 76), Rect2i(-2, -1, 4, 2), 3.0],
	# The Bear Cave, in the rocky patch east of the trail in the north-east of Kind Woods.
	[Obstacle.Kind.BEAR_CAVE, Vector2i(114, 42), Rect2i(-1, -1, 3, 2), 3.2],
	# The Wolf Den, three cells north of the ruined arch, by the lagoon.
	[Obstacle.Kind.WOLF_DEN, Vector2i(28, 116), Rect2i(-1, 0, 3, 1), 2.6],
]
## The fenced meadow in Sherman Mills, south of the barn: the fence stands on
## the cells round its edge, with a gap for a gate. Nothing else grows in it.
const PADDOCK: Rect2i = Rect2i(199, 85, 10, 5)
const PADDOCK_GATE: Vector2i = Vector2i(203, 85)
## The elder's homestead (Design Bible: 'The elder's homestead'): her
## training ground, fenced like the meadow and east of it, with a gate in its
## west side, where she stands, and one in its south side, towards the road.
const TRAINING: Rect2i = Rect2i(210, 79, 28, 9)
const TRAINING_GATES: Array[Vector2i] = [Vector2i(210, 83), Vector2i(220, 87)]
## Where the practice dummies are counted from (AttackTest.DUMMIES): two
## cells in from the west gate.
const TRAINING_BASE: Vector2i = Vector2i(212, 83)
## The elder's cell: outside the west gate, a little to one side of it.
const ELDER_CELL: Vector2i = Vector2i(208, 82)
## Where the elder says to look for the Wolf Den, by the lagoon in Duck Pond,
## and the Bear Cave, in Kind Woods: the middle of each ring on the mini-map
## (x, y) and how wide it is, in cells. Each den is inside its ring and off
## its middle.
const DEN_RINGS: Dictionary[StringName, Vector3] = {&"wolf": Vector3(34, 112, 14), &"bear": Vector3(106, 36, 14)}
## The dens themselves (Design Bible: 'The Bear Cave and the Wolf Den as
## places'): the cell each stands on, as in LANDMARKS; how near the player
## comes to find one, in cells; and where a debug build's 'Dens' button puts
## her down, a little too far off to have found it.
const DENS: Dictionary[StringName, Vector2i] = {&"wolf": Vector2i(28, 116), &"bear": Vector2i(114, 42)}
const DEN_FOUND_CELLS: float = 5.0
const DEN_NEAR: Dictionary[StringName, Vector2i] = {&"wolf": Vector2i(24, 112), &"bear": Vector2i(110, 48)}
## Where a fast-travel sign puts the player down.
const ARRIVALS: Dictionary[StringName, Vector2i] = {
	&"home": Vector2i(186, 102), &"town": Vector2i(255, 92), &"meadow": Vector2i(84, 81),
}
## Cells along each side of one piece of ground.
## The small things on the ground (tufts, flowers, reeds, stones) are drawn
## in square pieces this many cells a side, and only the pieces on or near
## the screen exist. The cells' own colours are one picture for the whole
## island, a pixel a cell.
const GROUND_PIECE: int = 4
## Pieces this far beyond the screen's edge are made ready, in pieces.
const GROUND_AHEAD: int = 2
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
	Terrain.MARSH: [Color("a8d9a0"), Color("a2d39a")],
}

@export var sanctuary_origin: Vector2i = Vector2i(176, 94)
@export var meadow_sign_cell: Vector2i = Vector2i(84, 79)
## Where the duck pond plan lies until it is found: by the small pond in the
## west of Duck Pond, at the end of the trail.
@export var duck_pond_plan_cell: Vector2i = Vector2i(41, 95)
## Things to gather that appear in the meadow each morning.
@export var fallen_branches: int = 48
@export var loose_stones: int = 36
@export var dropped_feathers: int = 27
## Mushrooms to pick each morning, in the woods of Kind Woods.
@export var mushrooms: int = 20
## Wild animals keep at least this far from the sanctuary.
@export var wild_min_distance_cells: int = 14
## Animals that are only out at night, and how many of them hide each night.
@export var night_species_ids: Array[String] = ["hedgehog", "owl", "fox"]
@export var night_animals: int = 3

## The lie of the land from the last time it was worked out, kept between
## mornings: { key, terrain, zones, sections, meadow, ponds }. The geography is fixed, so only
## a change of land owned makes it worth working out again.
static var _land_cache: Dictionary = {}
## A white disc, shared by every dot drawn on the ground.
const DISC_SIZE: int = 48
static var _disc: Texture2D

var sanctuary: Sanctuary
var town: Town
var home_room: HomeRoom
var shop_room: ShopRoom
## The dens' boss rooms, and where she stood when she went into one.
var den_room: DenRoom
var _den_came_from: Vector2 = Vector2.ZERO
var _shop_came_from: Vector2 = Vector2.ZERO
## Where the player stood before going into their home, to come back out to.
var _home_came_from: Vector2 = Vector2.ZERO
## The room that was gone into from outside: the home's first room, the
## room at the sanctuary or the barn.
var _home_came_room: int = 0
var _door_busy: bool = false

var _terrain: PackedByteArray = PackedByteArray()
## The zone and the section of every cell, worked out with the terrain.
var _zones: PackedByteArray = PackedByteArray()
var _sections: PackedByteArray = PackedByteArray()
var _meadow_cells: Array[Vector2i] = []
## Meadow cells of each kind of place a species can favour.
var _habitats: Dictionary[StringName, Array] = {}
var _deliver_wait: float = 0.0
## Trails and other marks on the ground: over the ground, under everything else.
var _ground_marks: Node2D
var _pond_cells: Array[Vector2i] = []
var _ground: Node2D
var _ground_base: Node2D
## The two layers of small things, and each piece's node in each: every
## line on the ground is drawn before every dot, so each kind goes to the
## screen in one go.
var _ground_layers: Array[Node2D] = []
var _ground_pieces: Dictionary[Vector2i, Array] = {}
## The trees, bushes and rocks standing on each piece. They are only shown
## while their piece is near the screen, so the far ones cost nothing to draw.
var _ground_things: Dictionary[Vector2i, Array] = {}
var _ground_shown: Rect2i = Rect2i()
## The ground is coloured by a shader in the bought packs' colours, and the
## small things on it come from their pictures. Roads, bridges, fords and
## paving keep their code-drawn colours (COLOURS), which the mini-map uses too.
const PIXEL_GROUND: Shader = preload("res://shaders/pixel_ground.gdshader")
const PIXEL_COLOURS: Dictionary[Terrain, Color] = {
	Terrain.SEA: Color("5472bc"),
	Terrain.SAND: Color("d2b268"),
	Terrain.GRASS: Color("a0b35a"),
	Terrain.MEADOW: Color("93aa56"),
	Terrain.WATER: Color("5b84cc"),
	Terrain.HOME: Color("a9bb64"),
	# Morgan Town stands on grass like the rest of the island.
	Terrain.PAVED: Color("a0b35a"),
	Terrain.SHALLOWS: Color("6ea3df"),
	Terrain.FOREST: Color("839f53"),
	Terrain.MARSH: Color("90a347"),
}
## How much of a road bridge's picture is the far rail, above the road.
const BRIDGE_RAIL: float = 34.0
const PIXEL_STRAIGHT: Array[Terrain] = [Terrain.ROAD, Terrain.BRIDGE]
const PIXEL_WET: Array[Terrain] = [Terrain.SEA, Terrain.WATER, Terrain.SHALLOWS, Terrain.FORD]
var _pixel_ground: ShaderMaterial
## How wet the ground was last drawn: Weather.amount, told to its shader.
var _ground_rain: float = -1.0
## True once tonight's animals have come out to hide.
var _night_out: bool = false
var _tree_spots: Array[Vector2] = []


func _build(rng: RandomNumberGenerator) -> void:
	add_to_group(&"island")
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
	home_room = HomeRoom.new()
	add_child(home_room)
	move_child(home_room, tap_marker.get_index())
	home_room.setup(self)
	shop_room = ShopRoom.new()
	add_child(shop_room)
	move_child(shop_room, home_room.get_index() + 1)
	shop_room.setup(self)
	den_room = DenRoom.new()
	add_child(den_room)
	move_child(den_room, shop_room.get_index() + 1)
	den_room.setup(self)
	var home_sign: Signpost = Signpost.new()
	home_sign.destination = &"home"
	grid.set_point_solid(meadow_sign_cell, true)
	home_sign.position = cell_to_world(meadow_sign_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(home_sign)
	_ground_marks = Node2D.new()
	add_child(_ground_marks)
	move_child(_ground_marks, tap_marker.get_index())
	_grow_meadow(rng)
	_grow_town_green(rng)
	# Hiding places and berries are different each morning.
	var today: RandomNumberGenerator = RandomNumberGenerator.new()
	today.seed = layout_seed + GameState.day * 7919
	_hide_animals(today)
	_grow_berries(today)
	_scatter_forage(today)
	_lay_found_plans()
	var life: AmbientLife = AmbientLife.new()
	add_child(life)
	# The town's trees have birds and its flowers butterflies, as anywhere.
	_tree_spots.append_array(town.tree_spots)
	life.setup(self, (_habitats.get(&"flowers", []) as Array) + town.flower_cells, _pond_cells, _tree_spots)
	var night: NightLife = NightLife.new()
	add_child(night)
	night.setup(self)
	# Rain's splashes lie on the ground, just over its trails and marks.
	var splashes: RainSplashes = RainSplashes.new()
	splashes.island = self
	add_child(splashes)
	move_child(splashes, _ground_marks.get_index() + 1)
	if not player.has_node(^"HandLantern"):
		var lantern: HandLantern = HandLantern.new()
		lantern.name = &"HandLantern"
		player.add_child(lantern)
	Events.fast_travel_requested.connect(fast_travel)
	Events.land_bought.connect(_on_land_bought)
	# Went to bed at home in town: wake up there, with the wagon at the gate.
	if GameState.wake_in_home and GameState.home_owned:
		_wake_in_home.call_deferred()
	elif GameState.wake_at_sanctuary:
		_wake_at_sanctuary.call_deferred()
	GameState.wake_in_home = false
	GameState.wake_at_sanctuary = false


## A field was bought: its grass becomes sanctuary ground. Roads through it
## stay roads.
func _on_land_bought() -> void:
	var field: Rect2i = GameState.LAND_AREAS[GameState.land]
	for y: int in range(field.position.y, field.end.y):
		for x: int in range(field.position.x, field.end.x):
			var cell: Vector2i = sanctuary_origin + Vector2i(x, y)
			if terrain_at(cell) == Terrain.GRASS:
				_terrain[cell.y * size_cells.x + cell.x] = Terrain.HOME
	_land_cache.erase("ground")
	_land_cache.erase("kinds")
	_ground_base.queue_redraw()
	_dress_ground()
	for pair: Array in _ground_pieces.values():
		for piece: Node2D in pair:
			piece.queue_redraw()
	_land_cache.erase("picture")
	sanctuary.land_changed()


func terrain_at(cell: Vector2i) -> Terrain:
	if not grid.is_in_boundsv(cell):
		return Terrain.SEA
	return _terrain[cell.y * size_cells.x + cell.x] as Terrain


## A picture of the whole island, one pixel a cell, for the mini-map. Kept
## with the lie of the land until the land changes.
func map_image() -> Image:
	if not _land_cache.has("picture"):
		var picture: Image = Image.create(size_cells.x, size_cells.y, false, Image.FORMAT_RGBA8)
		for index: int in _terrain.size():
			var kind: int = _terrain[index]
			if kind != Terrain.SEA:
				picture.set_pixel(index % size_cells.x, index / size_cells.x, COLOURS[kind][0])
		_land_cache["picture"] = picture
	return _land_cache.picture


## Which kind of place a cell is.
func zone_at(cell: Vector2i) -> Zone:
	if not grid.is_in_boundsv(cell):
		return Zone.OPEN
	return _zones[cell.y * size_cells.x + cell.x] as Zone


## Which part of the island a cell is in.
func section_at(cell: Vector2i) -> Section:
	if not grid.is_in_boundsv(cell):
		return Section.NONE
	return _sections[cell.y * size_cells.x + cell.x] as Section


## Wild animals can be befriended anywhere out of doors but at the
## sanctuary: in town too, where one or two hide each morning.
func actions_allowed_at(world_pos: Vector2) -> bool:
	return not sanctuary.contains(world_pos) and not home_room.contains(world_pos)


func _wake_in_home() -> void:
	enter_home(true)
	_home_came_from = Vector2.ZERO
	if wagon:
		wagon.position = cell_to_world(nearest_walkable(town.home_door_cell + Vector2i(1, 3)))


## Went to bed in the room at the sanctuary: wake up there.
func _wake_at_sanctuary() -> void:
	enter_sanctuary(true)
	_home_came_from = Vector2.ZERO


## Is the player inside a building: their home, their room at the sanctuary
## or the shop?
func indoors() -> bool:
	return home_room != null and home_room.contains(player.position)


## Is the player in a den, in any of its rooms and hallways: any den, or
## the one named? A den is not indoors: she fights there as she does outside.
func in_den(which: StringName = &"") -> bool:
	if den_room == null or player == null:
		return false
	var room: StringName = den_room.room_at(player.position)
	return room != &"" and (which == &"" or room == which)


## Indoors or in a den's boss room: no sky, no weather, no visit's buttons.
func under_roof() -> bool:
	return indoors() or in_den()


## Through a den's mouth into its boss room, with pals that are along. The
## wagon and whoever follows her wait outside.
func enter_den(which: StringName) -> void:
	if not DenRoom.FLOORS.has(which) or _door_busy:
		return
	if not under_roof():
		_den_came_from = player.position
	_through_door(den_room.entry(which), false)


## Back out to the den's mouth, where she stood.
func leave_den() -> void:
	var which: StringName = den_room.room_at(player.position)
	if which == &"" or _door_busy:
		return
	var mouth: Vector2 = cell_to_world(nearest_walkable(DENS[which] + Vector2i(0, 2)))
	_through_door(_den_came_from if _den_came_from != Vector2.ZERO and _den_came_from.distance_to(mouth) < 6.0 * CELL else mouth, false)


## A debug build's 'Inside' button: into the nearer den's entry room, on to
## its boss room, and out.
func go_in_den() -> void:
	if in_den() and den_room.spot_at(den_room.room_at(player.position), player.position) != DenRoom.BOSS:
		_through_door(den_room.boss_entry(den_room.room_at(player.position)), false)
	elif in_den():
		leave_den()
	elif not indoors():
		var nearer: StringName = &"bear"
		for which: StringName in DENS:
			if player.position.distance_to(cell_to_world(DENS[which])) < player.position.distance_to(cell_to_world(DENS[nearer])):
				nearer = which
		_den_came_from = cell_to_world(nearest_walkable(DENS[nearer] + Vector2i(0, 2)))
		_through_door(den_room.entry(nearer), false)


## Is the player inside their home?
func in_home() -> bool:
	return indoors() and not in_shop()


## Is the player in the barn at the sanctuary?
func in_barn() -> bool:
	return in_home() and home_room.current_room() == HomeRoom.BARN


## Is the player inside the shop?
func in_shop() -> bool:
	return shop_room != null and shop_room.contains(player.position)


## Through the hall's door into the shop, with pals that are along.
func enter_shop() -> void:
	if not in_shop():
		_shop_came_from = player.position
	_through_door(cell_to_world(shop_room.entry_cell()), false)


## Back out to the hall's door.
func leave_shop() -> void:
	_through_door(_shop_came_from if _shop_came_from != Vector2.ZERO else cell_to_world(nearest_walkable(town.shop_cell + Vector2i(0, 1))), false)


## Through the cottage's front door into the room, with pals that are along.
## The wagon waits outside.
func enter_home(at_once: bool = false) -> void:
	if not in_home():
		_home_came_from = player.position
		_home_came_room = 0
	_through_door(cell_to_world(home_room.entry_cell()), at_once)


## Through the house door of the sanctuary's building into the player's room
## there, with pals that are along.
func enter_sanctuary(at_once: bool = false) -> void:
	if not in_home():
		_home_came_from = player.position
		_home_came_room = HomeRoom.SANCTUARY
	_through_door(cell_to_world(home_room.entry_cell(HomeRoom.SANCTUARY)), at_once)


## Through the barn's doors into the barn, with pals that are along.
func enter_barn() -> void:
	if not in_home():
		_home_came_from = player.position
		_home_came_room = HomeRoom.BARN
	_through_door(cell_to_world(home_room.entry_cell(HomeRoom.BARN)), false)


## Through a door between the home's rooms, into `room` by its west or east
## door (HomeRoom.Side).
func go_home_room(room: int, side: int = HomeRoom.Side.WEST) -> void:
	_through_door(cell_to_world(home_room.side_cell(room, side)), false)


## Back out to the front door: the cottage's, or at the sanctuary the door
## of the room the player is in, the house's or the barn's. Out by the door
## that was come in by, the player is back where they stood.
func leave_home() -> void:
	var room: int = home_room.current_room()
	var door: Vector2i = town.home_door_cell + Vector2i(0, 1)
	if room == HomeRoom.SANCTUARY:
		door = sanctuary.door_cell
	elif room == HomeRoom.BARN:
		door = sanctuary.barn_cell
	var same_door: bool = room < HomeRoom.SANCTUARY or room == _home_came_room
	_through_door(_home_came_from if _home_came_from != Vector2.ZERO and same_door else cell_to_world(nearest_walkable(door)), false)


## The screen goes dark, the player is somewhere else, and it clears.
func _through_door(to: Vector2, at_once: bool) -> void:
	if _door_busy:
		return
	player.stop()
	if at_once:
		_arrive_at(to)
		return
	_door_busy = true
	player.input_enabled = false
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 5
	var dark: ColorRect = ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dark)
	add_child(layer)
	var fade: Tween = create_tween()
	fade.tween_property(dark, ^"color:a", 1.0, 0.22)
	fade.tween_callback(_arrive_at.bind(to))
	fade.tween_interval(0.12)
	fade.tween_property(dark, ^"color:a", 0.0, 0.22)
	fade.tween_callback(func() -> void:
		layer.queue_free()
		player.input_enabled = true
		_door_busy = false
	)


func _arrive_at(to: Vector2) -> void:
	player.stop()
	player.position = to
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal:
			pal.travel_with_player()
	player.camera.reset_smoothing()


## A debug build's 'Dens' button: the player is put down near a den, on foot.
func go_near_den(which: StringName) -> void:
	if DEN_NEAR.has(which) and not under_roof():
		_arrive_at(cell_to_world(nearest_walkable(DEN_NEAR[which])))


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
	# Pals that are along go through the sign with the player.
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal:
			pal.travel_with_player()
	player.camera.reset_smoothing()


func _process(delta: float) -> void:
	_show_ground_near()
	if _pixel_ground and _ground_rain != Weather.amount:
		_ground_rain = Weather.amount
		_pixel_ground.set_shader_parameter(&"rain", _ground_rain)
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
	# Mushrooms come last, so the other three land where they always did.
	var mushroom_woods: Array = []
	for cell: Vector2i in woods:
		if section_at(cell) == Section.KIND_WOODS:
			mushroom_woods.append(cell)
	for batch: Array in [[&"wood", woods, fallen_branches], [&"stone", stony, loose_stones], [&"feather", airy, dropped_feathers], [&"mushroom", mushroom_woods, mushrooms]]:
		var cells: Array = batch[1]
		var placed: int = 0
		for attempt: int in int(batch[2]) * 40:
			if placed >= int(batch[2]) or cells.is_empty():
				break
			var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
			if taken.has(cell) or not is_walkable(cell) or _beside_a_way(cell):
				continue
			# A mushroom is small: not where a tree just south would hide it.
			if batch[0] == &"mushroom" and not (is_walkable(cell + Vector2i(0, 1)) and is_walkable(cell + Vector2i(0, 2))):
				continue
			taken[cell] = true
			var piece: Forage = Forage.new()
			piece.item = batch[0]
			if piece.item == &"mushroom":
				piece.picture = Forage.MUSHROOMS[rng.randi_range(0, Forage.MUSHROOMS.size() - 1)]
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
		_zones = _land_cache.zones
		_sections = _land_cache.sections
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
		"key": key, "terrain": _terrain.duplicate(), "zones": _zones, "sections": _sections,
		"meadow": _meadow_cells.duplicate(), "ponds": _pond_cells.duplicate(),
	}


## Decide what every cell of the island is, from the coast, rivers, roads,
## sections and zones. Slow enough to notice, so _make_terrain() keeps the answer.
func _work_out_terrain() -> void:
	var count: int = size_cells.x * size_cells.y
	_terrain.resize(count)
	_zones = _blank()
	_sections = _blank()
	# First mark the cells near each kind of line, then decide cell by cell.
	var coast: Array = _rounded(COAST, 3, true)
	var coast_shape: PackedVector2Array = PackedVector2Array(coast)
	# 1: shallow sea just off the shore. 2: sand just inside it.
	var shore: PackedByteArray = _blank()
	_mark(shore, coast, 2.6, 1, true)
	_mark(shore, coast, 1.6, 2, true)
	# 1: narrow water. 2: river. 3: pond or lagoon.
	var water: PackedByteArray = _blank()
	for brook: Array in BROOKS:
		_mark(water, _rounded(brook, 3), 0.0, 1)
	for river: Array in RIVERS:
		_mark(water, _rounded(river, 3), 0.0, 2)
	for pond: Vector4 in PONDS:
		_mark_oval(water, pond, 3)
	# 1: sand round the lagoon. 2: the harbour.
	var bays: PackedByteArray = _blank()
	_mark_oval(bays, LAGOON + Vector4(0, 0, 1.7, 1.7), 1)
	_mark_oval(bays, HARBOUR, 2)
	var ways: PackedByteArray = _blank()
	for road: Array in ROADS:
		_mark(ways, road, 1.05, 1)
	for trail: Array in TRAILS:
		_mark(ways, trail, 0.75, 1)
	var fords: PackedByteArray = _blank()
	for ford: Vector3 in FORDS:
		_mark_oval(fords, Vector4(ford.x, ford.y, ford.z, ford.z), 1)
	var grounds: Dictionary[int, PackedVector2Array] = {}
	for section: int in SECTION_GROUND:
		grounds[section] = PackedVector2Array(_rounded(SECTION_GROUND[section], 3, true))
	var beach: PackedVector2Array = PackedVector2Array(BEACH)
	# The sanctuary's fields, bought or not, stay plain grass until they are home ground.
	var fields: Rect2i = GameState.LAND_AREAS[0]
	for area: Rect2i in GameState.LAND_AREAS:
		fields = fields.merge(area)
	fields = Rect2i(fields.position + sanctuary_origin, fields.size).grow(1)
	for y: int in size_cells.y:
		for x: int in size_cells.x:
			var index: int = y * size_cells.x + x
			var cell: Vector2i = Vector2i(x, y)
			var at: Vector2 = Vector2(x + 0.5, y + 0.5)
			var kind: Terrain = Terrain.SEA
			var wet: int = water[index]
			if Geometry2D.is_point_in_polygon(at, coast_shape):
				kind = Terrain.GRASS
				var section: Section = Section.NONE
				if not fields.has_point(cell):
					for candidate: int in grounds:
						if Geometry2D.is_point_in_polygon(at, grounds[candidate]):
							section = candidate as Section
							break
				_sections[index] = section
				if section == Section.MORGAN_TOWN:
					kind = Terrain.PAVED
				elif section != Section.NONE:
					var zone: Zone = _zone_for(at, section)
					_zones[index] = zone
					if zone == Zone.WOODS or zone == Zone.PINES:
						kind = Terrain.FOREST
					else:
						kind = Terrain.MARSH if section == Section.DUCK_POND else Terrain.MEADOW
				if shore[index] == 2 or bays[index] == 1 or Geometry2D.is_point_in_polygon(at, beach):
					kind = Terrain.SAND
				if wet > 0:
					kind = Terrain.WATER
				if bays[index] == 2:
					kind = Terrain.SHALLOWS
				if fields.has_point(cell) and GameState.on_land(cell - sanctuary_origin):
					kind = Terrain.HOME
				elif TOWN_STREETS.has_point(cell):
					kind = Terrain.PAVED
					var street: Vector2i = cell - TOWN_STREETS.position
					if street.x % 6 == 5 or street.x % 6 == 0 or street.y == 7 or street.y == 8 or street.y == 15 or street.y == 16 or street.y == 23 or street.y == 24 or TOWN_SQUARE.has_point(cell):
						kind = Terrain.ROAD
				# Roads cross rivers and ponds on bridges, trails cross narrow
				# water on stepping stones, and a thin stretch of river can be waded.
				if ways[index] > 0:
					if kind == Terrain.WATER:
						kind = Terrain.BRIDGE if wet >= 2 else Terrain.FORD
					elif kind != Terrain.SHALLOWS:
						kind = Terrain.ROAD
				elif kind == Terrain.WATER and wet == 2 and fords[index] > 0:
					kind = Terrain.FORD
			elif shore[index] > 0:
				kind = Terrain.SHALLOWS
			_terrain[index] = kind
			if kind == Terrain.SEA or kind == Terrain.WATER or kind == Terrain.SHALLOWS:
				grid.set_point_solid(cell, true)
			elif kind == Terrain.MEADOW or kind == Terrain.FOREST or kind == Terrain.MARSH:
				_meadow_cells.append(cell)
			if kind == Terrain.WATER and wet == 3:
				_pond_cells.append(cell)


## The zone of a point in a section: a named place if it is in one, or else
## the section's own.
func _zone_for(at: Vector2, section: Section) -> Zone:
	for entry: Array in ZONES:
		var circle: Vector3 = entry[1]
		if at.distance_to(Vector2(circle.x, circle.y)) < circle.z:
			return entry[0]
	return SECTION_ZONE.get(section, Zone.OPEN) as Zone


## One mark for every cell of the map, all clear.
func _blank() -> PackedByteArray:
	var marks: PackedByteArray = PackedByteArray()
	marks.resize(size_cells.x * size_cells.y)
	marks.fill(0)
	return marks


## A line of points with its corners cut off a few times, so it curves. The
## points are Vector2, or Vector3 where each carries a width. A closed line
## is a ring; an open one keeps its two ends.
func _rounded(points: Array, times: int, closed: bool = false) -> Array:
	var line: Array = points
	for turn: int in times:
		var cut: Array = []
		if not closed:
			cut.append(line[0])
		for i: int in (line.size() if closed else line.size() - 1):
			var a: Variant = line[i]
			var b: Variant = line[(i + 1) % line.size()]
			cut.append(a * 0.75 + b * 0.25)
			cut.append(a * 0.25 + b * 0.75)
		if not closed:
			cut.append(line[line.size() - 1])
		line = cut
	return line


## Give `value` to every cell whose middle is within reach of a line of
## points (or a closed ring), unless it already has a higher mark. Where the
## points are Vector3, each one's z is the reach there.
func _mark(marks: PackedByteArray, line: Array, reach: float, value: int, closed: bool = false) -> void:
	for i: int in (line.size() if closed else line.size() - 1):
		var a: Variant = line[i]
		var b: Variant = line[(i + 1) % line.size()]
		var from: Vector2 = Vector2(a.x, a.y)
		var to: Vector2 = Vector2(b.x, b.y)
		var from_reach: float = a.z if a is Vector3 else reach
		var to_reach: float = b.z if b is Vector3 else reach
		var steps: int = maxi(1, ceili(from.distance_to(to) / 0.3))
		for step: int in steps + 1:
			var along: float = float(step) / steps
			var r: float = lerpf(from_reach, to_reach, along)
			_mark_oval(marks, Vector4(lerpf(from.x, to.x, along), lerpf(from.y, to.y, along), r, r), value)


## Give `value` to every cell whose middle is inside an oval: centre (x, y)
## and radii (z, w). Higher marks already there are kept.
func _mark_oval(marks: PackedByteArray, oval: Vector4, value: int) -> void:
	for y: int in range(maxi(0, floori(oval.y - oval.w - 0.5)), mini(size_cells.y, floori(oval.y + oval.w + 0.5))):
		for x: int in range(maxi(0, floori(oval.x - oval.z - 0.5)), mini(size_cells.x, floori(oval.x + oval.z + 0.5))):
			var index: int = y * size_cells.x + x
			if marks[index] >= value:
				continue
			var dx: float = (x + 0.5 - oval.x) / oval.z
			var dy: float = (y + 0.5 - oval.y) / oval.w
			if dx * dx + dy * dy < 1.0:
				marks[index] = value


## Trees, bushes, rocks and logs across the meadow, each part with its own
## mix. The same every day.
func _grow_meadow(rng: RandomNumberGenerator) -> void:
	if obstacle_scene == null:
		return
	# Ground kept clear round each landmark.
	var kept_clear: Dictionary[Vector2i, bool] = {}
	for landmark: Array in LANDMARKS:
		var reach: int = ceili(landmark[3])
		for dy: int in range(-reach, reach + 1):
			for dx: int in range(-reach, reach + 1):
				if Vector2(dx, dy).length() <= landmark[3]:
					kept_clear[(landmark[1] as Vector2i) + Vector2i(dx, dy)] = true
	for fenced: Rect2i in [PADDOCK, TRAINING]:
		for y: int in range(fenced.position.y - 1, fenced.end.y + 1):
			for x: int in range(fenced.position.x - 1, fenced.end.x + 1):
				kept_clear[Vector2i(x, y)] = true
	# And the yard between the farm and the training ground's west gate.
	for y: int in range(ELDER_CELL.y - 1, ELDER_CELL.y + 3):
		for x: int in range(ELDER_CELL.x - 2, TRAINING.position.x):
			kept_clear[Vector2i(x, y)] = true
	for cell: Vector2i in _meadow_cells:
		# Each cell throws its own dice, so a change to one part of the map
		# (a road moved, a pond dug) leaves the plants everywhere else alone.
		rng.seed = layout_seed * 1000003 + cell.y * 4099 + cell.x
		var zone: Zone = zone_at(cell)
		var growth: Array = GROWTH[zone]
		var chance: float = growth[0]
		var mix: Array = growth[1]
		var in_kind_woods: bool = section_at(cell) == Section.KIND_WOODS
		var in_duck_pond: bool = section_at(cell) == Section.DUCK_POND
		if in_kind_woods:
			mix = KIND_WOODS_GROWTH.get(zone, mix)
		elif in_duck_pond:
			mix = DUCK_POND_GROWTH.get(zone, mix)
		elif section_at(cell) == Section.SHERMAN_MILLS:
			mix = SHERMAN_MILLS_GROWTH.get(zone, mix)
		# Rocks gather along the water's edge.
		var by_water: bool = _beside(cell, [Terrain.WATER])
		if by_water and rng.randf() < 0.16:
			chance = 1.0
			mix = [[Obstacle.Kind.ROCK, 1]]
		elif by_water and in_kind_woods and zone == Zone.WOODS:
			mix = KIND_WOODS_BANK
		if rng.randf() >= chance or _beside_a_way(cell):
			continue
		var kind: Obstacle.Kind = _pick(mix, rng)
		var variation: float = rng.randf()
		# Nothing grows right by a landmark.
		if kept_clear.has(cell):
			continue
		# Rocks in Kind Woods and Duck Pond are mossy.
		if (in_kind_woods or in_duck_pond) and kind == Obstacle.Kind.ROCK:
			kind = Obstacle.Kind.MOSS_ROCK
		grow(kind, variation, cell)
	_stand_landmarks()


## Stand a tree, bush, rock or the like on a cell, which can then not be
## walked on. A bush is somewhere to hide; birds sit in a tree.
func grow(kind: Obstacle.Kind, variation: float, cell: Vector2i) -> Obstacle:
	grid.set_point_solid(cell, true)
	var obstacle: Obstacle = obstacle_scene.instantiate()
	obstacle.kind = kind
	obstacle.variation = variation
	obstacle.cell = cell
	obstacle.position = cell_to_world(cell) + Vector2(0, CELL * 0.3)
	# Hidden until its piece of ground comes near the screen.
	obstacle.visible = false
	var piece: Vector2i = cell / GROUND_PIECE
	if not _ground_things.has(piece):
		_ground_things[piece] = []
	_ground_things[piece].append(obstacle)
	entities.add_child(obstacle)
	if obstacle.is_hiding_place():
		bushes.append(obstacle)
	elif obstacle.is_tree():
		_tree_spots.append(obstacle.position)
	return obstacle


## Trees and bushes on Morgan Town's grass, round the streets: a belt close
## in and a scattering out towards the shore. Roads and the ways in stay
## clear. The same every day.
func _grow_town_green(rng: RandomNumberGenerator) -> void:
	if obstacle_scene == null:
		return
	var belt: Rect2i = TOWN_STREETS.grow(TOWN_BELT)
	for y: int in size_cells.y:
		for x: int in size_cells.x:
			var cell: Vector2i = Vector2i(x, y)
			if section_at(cell) != Section.MORGAN_TOWN or TOWN_STREETS.has_point(cell) or terrain_at(cell) != Terrain.PAVED:
				continue
			if grid.is_point_solid(cell) or _beside_a_way(cell) or _beside(cell, [Terrain.SAND, Terrain.SEA]) or cell == meadow_sign_cell:
				continue
			rng.seed = layout_seed * 1000003 + cell.y * 4099 + cell.x + 577
			var growth: Array = TOWN_GROWTH[0 if belt.has_point(cell) else 1]
			if rng.randf() < growth[0]:
				grow(_pick(growth[1], rng), rng.randf(), cell)


## Is somewhere in Morgan Town: its streets or the grass round them?
func in_morgan_town(world_pos: Vector2) -> bool:
	var cell: Vector2i = world_to_cell(world_pos)
	return section_at(cell) == Section.MORGAN_TOWN or TOWN_STREETS.has_point(cell)


## An animal that bolts in Morgan Town hides in a bush in Morgan Town.
func _may_hide(from_world: Vector2, bush: Obstacle) -> bool:
	return not in_morgan_town(from_world) or in_morgan_town(bush.position)


## Put each landmark in its place. The cells it stands on cannot be walked.
func _stand_landmarks() -> void:
	for landmark: Array in LANDMARKS:
		var base: Vector2i = landmark[1]
		var blocked: Rect2i = landmark[2]
		for dy: int in range(blocked.position.y, blocked.end.y):
			for dx: int in range(blocked.position.x, blocked.end.x):
				grid.set_point_solid(base + Vector2i(dx, dy), true)
		var obstacle: Obstacle = obstacle_scene.instantiate()
		obstacle.kind = landmark[0]
		obstacle.cell = base
		obstacle.position = cell_to_world(base) + Vector2(0, CELL * 0.3)
		obstacle.visible = false
		var piece: Vector2i = base / GROUND_PIECE
		if not _ground_things.has(piece):
			_ground_things[piece] = []
		_ground_things[piece].append(obstacle)
		entities.add_child(obstacle)
		if obstacle.kind == Obstacle.Kind.OLD_TREE:
			# Its lanterns come on at night.
			obstacle.add_child(Glow.make(Vector2(0, -170), 330.0, 0.9))
			_tree_spots.append(obstacle.position)
	# A bear and a wolf at home, outside their dens.
	for which: StringName in DENS:
		var at_home: DenAnimal = DenAnimal.new()
		entities.add_child(at_home)
		at_home.setup(self, which, DENS[which])
		# The way into its boss room, at the mouth.
		var mouth: DenMouth = DenMouth.make(DenMouth.Kind.IN, self, which)
		mouth.keeper = at_home
		mouth.position = cell_to_world(DENS[which]) + DenAnimal.MOUTHS[which] * CELL
		entities.add_child(mouth)
	# The fence round the meadow: a rail along the top and bottom rows, and a
	# rail down each side that reaches up to the row above.
	_fence_round(PADDOCK, [PADDOCK_GATE])
	# The same fence round the elder's training ground.
	_fence_round(TRAINING, TRAINING_GATES)


func _fence_round(fenced: Rect2i, gates: Array[Vector2i]) -> void:
	for y: int in range(fenced.position.y, fenced.end.y):
		for x: int in range(fenced.position.x, fenced.end.x):
			var cell: Vector2i = Vector2i(x, y)
			var left: bool = x == fenced.position.x
			var right: bool = x == fenced.end.x - 1
			var top: bool = y == fenced.position.y
			var bottom: bool = y == fenced.end.y - 1
			if gates.has(cell) or not (left or right or top or bottom):
				continue
			grid.set_point_solid(cell, true)
			if top or bottom:
				_stand_fence(cell, Obstacle.Kind.FENCE_H, 0.0)
			if (left or right) and not top:
				_stand_fence(cell, Obstacle.Kind.FENCE_V, -26.0 if left else 26.0)


func _stand_fence(cell: Vector2i, kind: Obstacle.Kind, shift: float) -> void:
	var obstacle: Obstacle = obstacle_scene.instantiate()
	obstacle.kind = kind
	obstacle.cell = cell
	obstacle.position = cell_to_world(cell) + Vector2(shift, CELL * 0.3)
	obstacle.visible = false
	var piece: Vector2i = cell / GROUND_PIECE
	if not _ground_things.has(piece):
		_ground_things[piece] = []
	_ground_things[piece].append(obstacle)
	entities.add_child(obstacle)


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
	# The same every morning, so kept with the lie of the land.
	if _land_cache.has("habitats"):
		for habitat: StringName in _land_cache.habitats:
			_habitats[habitat] = (_land_cache.habitats[habitat] as Array).duplicate()
		return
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
	_land_cache["habitats"] = _habitats.duplicate(true)


## Each animal hides in the kind of place its species favours, so the player
## can learn where to look. If nowhere suitable is free it hides anywhere.
func _hide_animals(rng: RandomNumberGenerator) -> void:
	if clue_scene == null or species_pool.is_empty():
		return
	_map_habitats()
	var start_cell: Vector2i = world_to_cell(player.position)
	var placed: Array[Vector2i] = []
	var out: Array[StringName] = []
	# One of them hides in Morgan Town, and now and then a second.
	var in_town: int = 2 if rng.randf() < 0.35 else 1
	for i: int in animals_per_trip:
		var species: SpeciesData = GameState.next_species(species_pool, out)
		if (i < in_town and _hide_in_town(species, start_cell, placed)) or _hide_one(species, start_cell, placed, rng):
			out.append(species.id)


## Hide one animal in a bush in a corner of a yard in Morgan Town, or of the
## square: wherever is free, can be walked to and is apart from the others.
## Which corner depends on the day. Returns false if none was found.
func _hide_in_town(species: SpeciesData, start_cell: Vector2i, placed: Array[Vector2i]) -> bool:
	var corners: Array[Vector2i] = town.hiding_cells
	for attempt: int in corners.size():
		var cell: Vector2i = corners[(GameState.day * 5 + placed.size() * 7 + attempt) % corners.size()]
		if grid.is_point_solid(cell) or placed.has(cell) or grid.get_id_path(start_cell, cell).is_empty():
			continue
		grid.set_point_solid(cell, true)
		var bush: RustlingBush = clue_scene.instantiate()
		entities.add_child(bush)
		bush.setup(self, cell, species)
		bush.add_to_group(&"town_hiding")
		placed.append(cell)
		return true
	return false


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


## Tracks towards a hiding place, starting a good way off. A night animal's
## start much further off and are broken up along the way.
func _lay_trail(bush: RustlingBush, cell: Vector2i, rng: RandomNumberGenerator) -> void:
	# The bush's own cell is blocked, so the trail ends at a cell beside it.
	var finish: Vector2i = approach_cell(cell_to_world(cell), cell_to_world(cell) + Vector2(0, CELL))
	# Each try: how far off it starts (cells, shortest and longest), and how
	# many steps the way there may take. No long way round: the tracks
	# should head roughly for the animal.
	var tries: Array = [[Vector2(9.0, 14.0), Vector2i(9, 22), false]]
	if bush.species.nocturnal:
		tries.push_front([Vector2(22.0, 28.0), Vector2i(20, 42), true])
	for how: Array in tries:
		var far: Vector2 = how[0]
		var steps: Vector2i = how[1]
		for attempt: int in 40:
			var offset: Vector2 = Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf_range(far.x, far.y)
			var start: Vector2i = cell + Vector2i(offset.round())
			if not is_walkable(start):
				continue
			var route: PackedVector2Array = grid.get_point_path(start, finish)
			if route.size() < steps.x or route.size() > steps.y:
				continue
			route.append(bush.position + Vector2(0, -8))
			var trail: PawTrail = PawTrail.new()
			_ground_marks.add_child(trail)
			trail.setup(bush.species, route, how[2])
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


## The ground is one picture of every cell's colour, with the small things
## on it drawn in pieces that are only made near the screen.
func _lay_ground() -> void:
	_ground = Node2D.new()
	add_child(_ground)
	move_child(_ground, 0)
	_ground_base = Node2D.new()
	_ground_base.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ground_base.draw.connect(_draw_ground_base)
	_ground.add_child(_ground_base)
	for layer: int in 2:
		_ground_layers.append(Node2D.new())
		_ground.add_child(_ground_layers[layer])
	_dress_ground()


## Each cell's kind of land, a pixel a cell, for the ground shader.
func _kinds_picture() -> Texture2D:
	if not _land_cache.has("kinds"):
		var picture: Image = Image.create(size_cells.x, size_cells.y, false, Image.FORMAT_R8)
		for index: int in _terrain.size():
			picture.set_pixel(index % size_cells.x, index / size_cells.x, Color(_terrain[index] / 255.0, 0, 0))
		_land_cache["kinds"] = ImageTexture.create_from_image(picture)
	return _land_cache.kinds


## Put the ground shader on, and hand it the lie of the land as it is now.
func _dress_ground() -> void:
	if _pixel_ground == null:
		_pixel_ground = ShaderMaterial.new()
		_pixel_ground.shader = PIXEL_GROUND
		var colours: PackedVector3Array = PackedVector3Array()
		var straight: PackedFloat32Array = PackedFloat32Array()
		var wet: PackedFloat32Array = PackedFloat32Array()
		for kind: int in Terrain.size():
			var colour: Color = PIXEL_COLOURS.get(kind, COLOURS[kind][0] if COLOURS.has(kind) else Color.BLACK)
			colours.append(Vector3(colour.r, colour.g, colour.b))
			straight.append(1.0 if PIXEL_STRAIGHT.has(kind) else 0.0)
			wet.append(1.0 if PIXEL_WET.has(kind) else 0.0)
		_pixel_ground.set_shader_parameter(&"colours", colours)
		_pixel_ground.set_shader_parameter(&"straight", straight)
		_pixel_ground.set_shader_parameter(&"wet", wet)
		_pixel_ground.set_shader_parameter(&"cells", Vector2(size_cells))
		_pixel_ground.set_shader_parameter(&"cell", float(CELL))
		_ground_base.material = _pixel_ground
		for layer: Node2D in _ground_layers:
			layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_pixel_ground.set_shader_parameter(&"kinds", _kinds_picture())


## Every cell's colour, a pixel a cell, in its chequered shades. Kept with
## the lie of the land until the land changes.
func _ground_picture() -> Texture2D:
	if not _land_cache.has("ground"):
		var picture: Image = Image.create(size_cells.x, size_cells.y, false, Image.FORMAT_RGBA8)
		for index: int in _terrain.size():
			var kind: int = _terrain[index]
			if kind != Terrain.SEA:
				var x: int = index % size_cells.x
				var y: int = index / size_cells.x
				picture.set_pixel(x, y, COLOURS[kind][(x + y) % 2])
		_land_cache["ground"] = ImageTexture.create_from_image(picture)
	return _land_cache.ground


func _draw_ground_base() -> void:
	_ground_base.draw_texture_rect(_ground_picture(), Rect2(Vector2.ZERO, Vector2(size_cells * CELL)), false)


## Make the pieces on and just beyond the screen, and drop those left well
## behind. Does nothing while the view stays over the same pieces.
func _show_ground_near() -> void:
	var view: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	var side: float = GROUND_PIECE * CELL
	var first: Vector2i = Vector2i((view.position / side).floor()) - Vector2i(GROUND_AHEAD, GROUND_AHEAD)
	var last: Vector2i = Vector2i((view.end / side).floor()) + Vector2i(GROUND_AHEAD, GROUND_AHEAD)
	var all: Rect2i = Rect2i(Vector2i.ZERO, Vector2i((size_cells + Vector2i(GROUND_PIECE - 1, GROUND_PIECE - 1)) / GROUND_PIECE))
	var near: Rect2i = Rect2i(first, last - first + Vector2i.ONE).intersection(all)
	if near == _ground_shown:
		return
	_ground_shown = near
	for y: int in range(near.position.y, near.end.y):
		for x: int in range(near.position.x, near.end.x):
			var at: Vector2i = Vector2i(x, y)
			if _ground_pieces.has(at):
				continue
			var cells: Rect2i = Rect2i(at * GROUND_PIECE, Vector2i(GROUND_PIECE, GROUND_PIECE)).intersection(
				Rect2i(Vector2i.ZERO, size_cells)
			)
			var pair: Array[Node2D] = []
			for layer: int in 2:
				var piece: Node2D = Node2D.new()
				piece.draw.connect(_draw_ground.bind(piece, cells, layer == 0))
				_ground_layers[layer].add_child(piece)
				pair.append(piece)
			_ground_pieces[at] = pair
			_show_things(at, true)
	var keep: Rect2i = near.grow(GROUND_AHEAD + 1)
	for at: Vector2i in _ground_pieces.keys():
		if not keep.has_point(at):
			for piece: Node2D in _ground_pieces[at]:
				piece.queue_free()
			_ground_pieces.erase(at)
			_show_things(at, false)


func _show_things(piece: Vector2i, showing: bool) -> void:
	for thing: Variant in _ground_things.get(piece, []):
		if is_instance_valid(thing):
			(thing as CanvasItem).visible = showing


func _draw() -> void:
	# The open sea, out past the edge of the map.
	draw_rect(Rect2(Vector2(-2000, -2000), Vector2(size_cells * CELL) + Vector2(4000, 4000)), PIXEL_COLOURS[Terrain.SEA])


func _draw_ground(canvas: Node2D, cells: Rect2i, lines: bool) -> void:
	# Small things on the ground, on top of every cell's colour. Each cell
	# always gets the same ones, worked out from where it is. `lines` picks
	# which of the two layers this is: the lines, or everything else.
	for y: int in range(cells.position.y, cells.end.y):
		for x: int in range(cells.position.x, cells.end.x):
			_draw_ground_detail(canvas, Vector2i(x, y), _terrain[y * size_cells.x + x] as Terrain, lines)


## Is this cell part of a road, trail or crossing?
func _is_way(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= size_cells.x or cell.y >= size_cells.y:
		return false
	var kind: Terrain = _terrain[cell.y * size_cells.x + cell.x] as Terrain
	return kind == Terrain.ROAD or kind == Terrain.BRIDGE or kind == Terrain.FORD


## A road cell, laid from four half-cell tiles. Each tile is a corner, an edge
## or a middle, by which of its sides the road carries on past. A cell that is
## part of a two-by-two block of road is a road; one that is not is a trail.
## Every road in Morgan Town is a street.
func _draw_road(canvas: Node2D, cell: Vector2i) -> void:
	var wide: bool = false
	for corner: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		var block: bool = true
		for part: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			block = block and _is_way(cell + corner + part)
		wide = wide or block
	var style: String = "road" if wide else "trail"
	if section_at(cell) == Section.MORGAN_TOWN or TOWN_STREETS.has_point(cell):
		style = "street"
	var north: bool = _is_way(cell + Vector2i(0, -1))
	var south: bool = _is_way(cell + Vector2i(0, 1))
	var west: bool = _is_way(cell + Vector2i(-1, 0))
	var east: bool = _is_way(cell + Vector2i(1, 0))
	var half: float = CELL / 2.0
	for sy: int in 2:
		for sx: int in 2:
			var row: int = 1 if (sy == 1 or north) and (sy == 0 or south) else (0 if sy == 0 else 2)
			var column: int = 1 if (sx == 1 or west) and (sx == 0 or east) else (0 if sx == 0 else 2)
			var tile: int = row * 3 + column
			if tile == 4 and _chance(cell, 20 + sy * 2 + sx) < 0.5:
				tile = 9
			PixelLook.draw(canvas, StringName("%s_%d" % [style, tile]), Vector2(cell * CELL) + Vector2(sx * half + half / 2.0, sy * half + half), 0.0)


## A bridge cell. A road's bridge runs east to west and is two cells deep:
## each cell of its far row draws a whole slice, rails and all. A trail's
## bridge runs north to south, one cell at a time.
func _draw_bridge(canvas: Node2D, cell: Vector2i) -> void:
	var origin: Vector2 = Vector2(cell * CELL)
	var west: bool = _is_way(cell + Vector2i(-1, 0))
	var east: bool = _is_way(cell + Vector2i(1, 0))
	if west or east:
		if terrain_at(cell + Vector2i(0, -1)) == Terrain.BRIDGE:
			return
		var slice: int = 1
		if terrain_at(cell + Vector2i(-1, 0)) != Terrain.BRIDGE:
			slice = 0
		elif terrain_at(cell + Vector2i(1, 0)) != Terrain.BRIDGE:
			slice = 2
		var piece: StringName = StringName("bridge_h_%d" % slice)
		# The far rail stands above the road's two cells, the near rail below.
		PixelLook.draw(canvas, piece, origin + Vector2(CELL / 2.0, PixelLook.size(piece).y - BRIDGE_RAIL), 0.0)
	else:
		var slice: int = 1
		if terrain_at(cell + Vector2i(0, -1)) != Terrain.BRIDGE:
			slice = 0
		elif terrain_at(cell + Vector2i(0, 1)) != Terrain.BRIDGE:
			slice = 2
		PixelLook.draw(canvas, StringName("bridge_v_%d" % slice), origin + Vector2(CELL / 2.0, CELL), 0.0)


## A filled circle on the ground, drawn from one shared picture of a disc so
## that hundreds of them go to the screen together instead of one at a time.
func _dot(canvas: Node2D, at: Vector2, radius: float, colour: Color) -> void:
	if _disc == null:
		var picture: Image = Image.create(DISC_SIZE, DISC_SIZE, false, Image.FORMAT_RGBA8)
		var middle: float = (DISC_SIZE - 1) / 2.0
		for y: int in DISC_SIZE:
			for x: int in DISC_SIZE:
				var from_edge: float = DISC_SIZE / 2.0 - Vector2(x - middle, y - middle).length()
				picture.set_pixel(x, y, Color(1, 1, 1, clampf(from_edge, 0.0, 1.0)))
		_disc = ImageTexture.create_from_image(picture)
	canvas.draw_texture_rect(_disc, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, colour)


## A number from 0 to 1 that is always the same for a cell and a purpose.
func _chance(cell: Vector2i, salt: int) -> float:
	var n: int = (cell.x * 73856093) ^ (cell.y * 19349663) ^ (salt * 83492791)
	return float(posmod(n, 9973)) / 9973.0


func _draw_ground_detail(canvas: Node2D, cell: Vector2i, kind: Terrain, lines: bool) -> void:
	var origin: Vector2 = Vector2(cell * CELL)
	var at: Vector2 = origin + Vector2(12.0 + _chance(cell, 1) * 40.0, 14.0 + _chance(cell, 2) * 38.0)
	var roll: float = _chance(cell, 3)
	match kind:
		Terrain.ROAD:
			if not lines:
				_draw_road(canvas, cell)
		Terrain.BRIDGE:
			if not lines:
				_draw_bridge(canvas, cell)
		Terrain.FORD:
			# A stepping stone.
			if not lines:
				PixelLook.draw(canvas, PixelLook.pick("stone", 3, _chance(cell, 4)), origin + Vector2(CELL * 0.5, CELL * 0.5 + 20.0), 0.0)
		Terrain.WATER:
			var in_pond: bool = false
			for pond: Vector4 in PONDS:
				in_pond = in_pond or ((Vector2(cell) + Vector2(0.5, 0.5) - Vector2(pond.x, pond.y)) / Vector2(pond.z, pond.w)).length() < 0.92
			if in_pond and roll < 0.3:
				# A lily pad or two, some with a flower.
				if not lines:
					PixelLook.draw(canvas, PixelLook.pick("lily", 5, _chance(cell, 6)), at + Vector2(0, 10), 0.0)
			elif roll > 0.72:
				# A ripple.
				if lines:
					canvas.draw_line(at + Vector2(-9, 0), at + Vector2(9, 0), Color(1, 1, 1, 0.35), 2.0)
					canvas.draw_line(at + Vector2(-3, 7), at + Vector2(7, 7), Color(1, 1, 1, 0.25), 2.0)
		Terrain.SAND:
			if roll < 0.1 and not lines:
				_dot(canvas, at, 3.5, Color("d8c79a"))
				_dot(canvas, at + Vector2(8, 5), 2.5, Color("fff6dd"))
		Terrain.PAVED:
			# Morgan Town's grass: tufts as in the meadows, and a flower here
			# and there in the yards.
			if not lines:
				if roll > 0.5:
					PixelLook.draw(canvas, PixelLook.pick("tuft", 3, _chance(cell, 5)), at, 0.0)
				elif roll < 0.14:
					PixelLook.draw(canvas, PixelLook.pick("flower", 8, _chance(cell, 30)), at, 0.0)
		Terrain.MEADOW, Terrain.FOREST, Terrain.MARSH, Terrain.GRASS:
			var zone: Zone = zone_at(cell) if kind != Terrain.GRASS else Zone.OPEN
			if kind != Terrain.GRASS and _beside(cell, [Terrain.WATER]) and roll < 0.55:
				# Reeds on the bank, and in Duck Pond mostly cattails, thicker.
				if not lines:
					var marshy: bool = section_at(cell) == Section.DUCK_POND
					for i: int in (2 if marshy and roll < 0.3 else 1):
						var base: String = "cattail" if marshy and _chance(cell, 7 + i) < 0.65 else "reed"
						PixelLook.draw(canvas, PixelLook.pick(base, 2 if base == "cattail" else 3, _chance(cell, 5 + i * 4)), at + Vector2(i * 22.0 - 4.0, 12.0 - i * 9.0), 0.0)
			elif lines:
				pass
			elif zone == Zone.FLOWERS and roll < 0.7:
				# Flowers and tufts from the bought pictures. (Mushrooms are
				# things to pick now, so none are painted on the ground.)
				for i: int in 1 + int(roll * 4.0):
					var flower: Vector2 = origin + Vector2(8.0 + _chance(cell, 10 + i) * 48.0, 8.0 + _chance(cell, 20 + i) * 48.0)
					PixelLook.draw(canvas, PixelLook.pick("flower", 8, _chance(cell, 30 + i)), flower, 0.0)
			elif roll > 0.62:
				PixelLook.draw(canvas, PixelLook.pick("tuft", 3, _chance(cell, 5)), at, 0.0)
