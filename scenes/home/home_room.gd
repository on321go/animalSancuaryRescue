class_name HomeRoom
extends Node2D
## The inside of the player's home: a room on a screen of its own, and up to
## three more in a row with it, each bought at its closed door in the home. They stand far out
## at sea in a corner of the island's map, with black all round, so the
## player, pals, taps and paths work in them as they do anywhere; going in,
## out and between them moves the player there and back.

## The first room's floor, in cells.
const FLOOR: Rect2i = Rect2i(316, 12, 12, 6)
## Every room's floor. In the home they stand in a row: room 2, the first
## room (0), room 1, room 3. On the map they are apart, inside DARK.
## The last two are not the home's: they are the player's room at the
## sanctuary and the barn joined to it, which are always there and have a
## front door each.
const FLOORS: Array[Rect2i] = [Rect2i(316, 12, 12, 6), Rect2i(316, 26, 12, 6), Rect2i(300, 12, 12, 6), Rect2i(330, 26, 12, 6), Rect2i(332, 12, 12, 6), Rect2i(316, 2, 12, 6)]
## The room through each room's west and east walls; -1 for none.
const NEIGHBOURS: Array[Array] = [[2, 1], [0, 3], [-1, 0], [1, -1], [-1, 5], [4, -1]]
const SANCTUARY: int = 4
const BARN: int = 5
## What stands in the barn from the start: each piece, the cell its left
## end stands on and how many cells wide it is. They are not furniture yet:
## the barn cannot be arranged. To let it be, these become pieces in
## Furniture with "room": BARN, and in_barn() stops switching the hammer off.
const BARN_PROPS: Array[Dictionary] = [
	{"piece": &"barn_shelf", "cell": Vector2i(1, 0), "wide": 2},
	{"piece": &"barn_carrots", "cell": Vector2i(3, 0), "wide": 1},
	{"piece": &"barn_crate_big", "cell": Vector2i(4, 0), "wide": 1},
	{"piece": &"barn_crate", "cell": Vector2i(5, 0), "wide": 1},
	{"piece": &"barn_sack", "cell": Vector2i(11, 0), "wide": 1},
	{"piece": &"barn_sack_small", "cell": Vector2i(11, 1), "wide": 1},
	{"piece": &"barn_apples", "cell": Vector2i(0, 5), "wide": 1},
	{"piece": &"barn_crate_small", "cell": Vector2i(1, 5), "wide": 1},
	{"piece": &"barn_pumpkin", "cell": Vector2i(0, 4), "wide": 1},
	{"piece": &"barn_bench", "cell": Vector2i(10, 5), "wide": 2},
	# Joey's barn pieces (8 Dec 2026): the back wall, the west side by its door,
	# the front, and the feed corner and hay on the east side.
	{"piece": &"barn_churn", "cell": Vector2i(0, 0), "wide": 1},
	{"piece": &"barn_seed_sack", "cell": Vector2i(6, 0), "wide": 1},
	{"piece": &"barn_feed_tub", "cell": Vector2i(8, 0), "wide": 1},
	{"piece": &"barn_hay_rack", "cell": Vector2i(9, 0), "wide": 1},
	{"piece": &"barn_water_tub", "cell": Vector2i(10, 0), "wide": 1},
	{"piece": &"barn_broom", "cell": Vector2i(0, 1), "wide": 1},
	{"piece": &"barn_watering_can", "cell": Vector2i(1, 1), "wide": 1},
	{"piece": &"barn_bucket", "cell": Vector2i(0, 3), "wide": 1},
	{"piece": &"barn_sunflower", "cell": Vector2i(1, 3), "wide": 1},
	{"piece": &"barn_stool", "cell": Vector2i(1, 4), "wide": 1},
	{"piece": &"barn_workbench", "cell": Vector2i(2, 5), "wide": 2},
	{"piece": &"barn_toolbox", "cell": Vector2i(4, 5), "wide": 1},
	{"piece": &"barn_ladder", "cell": Vector2i(5, 5), "wide": 1},
	{"piece": &"barn_wheelbarrow", "cell": Vector2i(6, 5), "wide": 2},
	{"piece": &"barn_logs", "cell": Vector2i(8, 5), "wide": 1},
	{"piece": &"barn_chest", "cell": Vector2i(9, 5), "wide": 1},
	{"piece": &"barn_trough", "cell": Vector2i(10, 1), "wide": 1},
	{"piece": &"barn_fence", "cell": Vector2i(10, 2), "wide": 1},
	{"piece": &"barn_saddle", "cell": Vector2i(11, 2), "wide": 1},
	{"piece": &"barn_boots", "cell": Vector2i(10, 3), "wide": 1},
	{"piece": &"barn_hay", "cell": Vector2i(11, 3), "wide": 1},
	{"piece": &"barn_hay_bales", "cell": Vector2i(10, 4), "wide": 2},
]
## What hangs on the barn's back wall: each piece, the column it hangs over (in
## cells from the floor's left, a half for between two) and how far above the
## floor its foot is, in pixels. Nothing stands on these: they are pictures.
const BARN_WALL: Array[Dictionary] = [
	{"piece": &"barn_wheel", "column": 0.0, "lift": 14.0},
	{"piece": &"barn_horseshoe", "column": 1.5, "lift": 76.0},
	{"piece": &"barn_rope", "column": 3.0, "lift": 16.0},
	{"piece": &"barn_shovel", "column": 4.0, "lift": 14.0},
	{"piece": &"barn_rake", "column": 5.0, "lift": 14.0},
	{"piece": &"barn_pitchfork", "column": 6.0, "lift": 14.0},
	{"piece": &"barn_lantern", "column": 8.15, "lift": 24.0},
	{"piece": &"barn_hay_net", "column": 10.0, "lift": 20.0},
	{"piece": &"barn_bridle", "column": 11.0, "lift": 22.0},
]
## Where the bell hangs on the barn's back wall, in cells from the floor's left.
const BELL_COLUMN: int = 9
enum Side { WEST, EAST }
## Black for this far round the floors, so no sea shows on any screen.
const DARK: Rect2i = Rect2i(286, -8, 68, 48)
## Where the front door is along the first room's back wall, in cells from
## the floor's left; and the row of the door between the rooms.
const DOOR_COLUMN: int = 7
const SIDE_ROW: int = 2
const WALL_COLOUR: Color = Color("3a3230")

## Indoors the room sits this far left of the screen's middle, clear of the
## mini-map.
const VIEW_SHIFT: Vector2 = Vector2(30, 0)

## How far the curtain reaches round a room: further than any screen.
const CURTAIN: float = 4000.0

var _island: Island
var _curtain: Node2D
## A place to sleep at each bed that is out, by the bed's id.
var _beds: Dictionary[StringName, HomeSpot] = {}
var _marks: Node2D
## Each standing piece's picture, by id.
var _pieces: Dictionary[StringName, Node2D] = {}
## The doors in the side walls: open ones between rooms, closed ones for sale.
var _doors: Array[HomeSpot] = []
## The bell in the barn.
var bell: BarnBell
var _lamp: Node2D
var _time: float = 0.0
## Whether the view is being held on a room, and how it moved before.
var _held: bool = false
var _smooth: bool = true
var _limits: Array[int] = [0, 0, 0, 0]
## Whether the furniture is being moved about, and the piece picked up.
var arranging: bool = false
var picked: StringName = &""


func setup(island: Island) -> void:
	_island = island
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The door in the back wall is the way out. (Beds: see _refurnish.)
	var out: HomeSpot = HomeSpot.make(HomeSpot.Kind.EXIT, island)
	out.position = island.cell_to_world(FLOOR.position + Vector2i(DOOR_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(out)
	var out_too: HomeSpot = HomeSpot.make(HomeSpot.Kind.EXIT, island)
	out_too.position = island.cell_to_world(FLOORS[SANCTUARY].position + Vector2i(DOOR_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(out_too)
	# The barn: its way out, what stands in it, and the bell that sends the
	# animals back to their beds.
	var out_barn: HomeSpot = HomeSpot.make(HomeSpot.Kind.EXIT, island)
	out_barn.position = island.cell_to_world(FLOORS[BARN].position + Vector2i(DOOR_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(out_barn)
	for prop: Dictionary in BARN_PROPS:
		var picture: Node2D = Node2D.new()
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = _foot(prop.cell, BARN) + Vector2((prop.wide - 1) * Biome.CELL / 2.0, -4.0)
		picture.draw.connect(func() -> void: PixelLook.draw(picture, prop.piece, Vector2.ZERO, 0.0))
		island.entities.add_child(picture)
	for hung: Dictionary in BARN_WALL:
		var picture: Node2D = Node2D.new()
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = Vector2((FLOORS[BARN].position.x + hung.column + 0.5) * Biome.CELL, FLOORS[BARN].position.y * Biome.CELL - hung.lift)
		picture.draw.connect(func() -> void: PixelLook.draw(picture, hung.piece, Vector2.ZERO, 0.0))
		island.entities.add_child(picture)
	bell = BarnBell.make(true, island)
	bell.position = island.cell_to_world(FLOORS[BARN].position + Vector2i(BELL_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(bell)
	_clear_doorways()
	_hang_doors()
	Events.room_bought.connect(_on_room_bought)
	# The furniture, each piece where the player last put it.
	_refurnish()
	Events.furniture_moved.connect(func(_id: StringName) -> void: _refurnish())
	# What shows while the furniture is being moved about: above the
	# furniture, below the curtain.
	_marks = Node2D.new()
	_marks.z_index = 60
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	# While the player is indoors, black hides everything but the room they
	# are in: the sea, the other rooms, whatever the screen's shape.
	_curtain = Node2D.new()
	_curtain.z_index = 100
	_curtain.draw.connect(_draw_curtain)
	add_child(_curtain)
	# One lamp, in whichever room the player is in, so that room is light at
	# night and the island has no more lights than it had.
	_lamp = Glow.make(Vector2(FLOOR.get_center() * Biome.CELL), 900.0, 1.1)
	add_child(_lamp)


## How many rooms the home has.
func rooms() -> int:
	return GameState.home_rooms


## The rooms there are, by number: the home's, the first first, then the
## room at the sanctuary.
func owned() -> Array[int]:
	var list: Array[int] = [0]
	for room: int in FLOORS.size():
		if room > 0 and GameState.owns_room(room):
			list.append(room)
	return list


## Whether a room has a front door in its back wall, as well as any doors
## in its side walls.
static func fronted(room: int) -> bool:
	return room == 0 or room == SANCTUARY or room == BARN


## Where the animals in the barn walk about: the open middle of its floor,
## clear of what stands along its walls, in pixels. Two columns in from each
## side wall, where pieces stand two deep.
static func barn_roam() -> Rect2:
	return Rect2(Vector2(FLOORS[BARN].position + Vector2i(2, 1)) * Biome.CELL, Vector2(FLOORS[BARN].size - Vector2i(4, 2)) * Biome.CELL)


## Whether a room, if added, would open off a room the home already has.
static func joins_owned(room: int) -> bool:
	if room <= 0 or room >= FLOORS.size():
		return false
	for other: int in NEIGHBOURS[room]:
		if other >= 0 and GameState.owns_room(other):
			return true
	return false


## The room a piece is out in: its own, or the first if that room is gone.
func _room_of(id: StringName) -> int:
	var room: int = GameState.furniture_room(id)
	return room if room < FLOORS.size() and GameState.owns_room(room) else 0


## The doors in the side walls of every room the home has: an open one where
## the room beyond is there, a closed one with its price where it is not yet.
func _hang_doors() -> void:
	for door: HomeSpot in _doors:
		door.get_parent().remove_child(door)
		door.queue_free()
	_doors.clear()
	for room: int in owned():
		for side: int in [Side.WEST, Side.EAST]:
			var beyond: int = NEIGHBOURS[room][side]
			if beyond < 0:
				continue
			var door: HomeSpot = HomeSpot.make(HomeSpot.Kind.ROOM_EAST if side == Side.EAST else HomeSpot.Kind.ROOM_WEST, _island)
			door.room_from = room
			door.room_to = beyond
			if side == Side.EAST:
				door.position = _foot(Vector2i(FLOORS[room].size.x, SIDE_ROW), room) - Vector2(Biome.CELL / 2.0, 0)
			else:
				door.position = _foot(Vector2i(-1, SIDE_ROW), room) + Vector2(Biome.CELL / 2.0 - 1.0, 0)
			_island.entities.add_child(door)
			_doors.append(door)


## A room was added: its door opens, and the new room has doors of its own.
func _on_room_bought() -> void:
	_hang_doors()
	_refurnish()


## Put away anything standing in a doorway: a save from before a wall had a
## door may have a piece there.
func _clear_doorways() -> void:
	for id: StringName in GameState.home_pieces():
		var ways: Array[Vector2i] = doorways(_room_of(id))
		for filled: Vector2i in Furniture.cells_of(id, GameState.furniture_cell(id)):
			if ways.has(filled) and GameState.can_store(id):
				GameState.home_stored.append(id)
				break


## The cell just inside the front door: the home's, or another fronted room's.
func entry_cell(room: int = 0) -> Vector2i:
	return FLOORS[room].position + Vector2i(DOOR_COLUMN, 0)


## The cell just inside a room's west or east door.
func side_cell(room: int, side: int) -> Vector2i:
	return FLOORS[room].position + Vector2i(FLOORS[room].size.x - 1 if side == Side.EAST else 0, SIDE_ROW)


## The squares of a room that must stay clear: its doorways, open or still
## closed. The first is where its floor is walked out from: the front door
## in the first room, the door towards the first room in the others.
func doorways(room: int) -> Array[Vector2i]:
	var ways: Array[Vector2i] = []
	if fronted(room):
		ways.append(Vector2i(DOOR_COLUMN, 0))
	var sides: Array[int] = [Side.WEST, Side.EAST]
	if room == 2:
		sides = [Side.EAST, Side.WEST]
	for side: int in sides:
		if NEIGHBOURS[room][side] >= 0:
			ways.append(Vector2i(FLOORS[room].size.x - 1 if side == Side.EAST else 0, SIDE_ROW))
	return ways


## Which room a place is in.
func room_at(world_pos: Vector2) -> int:
	for room: int in owned():
		if room > 0 and Rect2(FLOORS[room].position * Biome.CELL, FLOORS[room].size * Biome.CELL).grow(Biome.CELL).has_point(world_pos):
			return room
	return 0


## The room the player is in.
func current_room() -> int:
	return room_at(_island.player.position)


## A room with its back wall and its frame, in pixels, from its floor in cells.
static func framed(floor_cells: Rect2i) -> Rect2:
	var wall: float = PixelLook.size(&"room_wall").y
	return Rect2(Vector2(floor_cells.position * Biome.CELL) - Vector2(14, wall + 14), Vector2(floor_cells.size * Biome.CELL) + Vector2(28, wall + 28))


func _process(delta: float) -> void:
	_time += delta
	if arranging:
		_marks.queue_redraw()
	var inside: bool = _island != null and _island.indoors()
	if inside or _curtain.visible:
		_curtain.visible = inside
		_curtain.queue_redraw()
	# Indoors the view stays still with the room in its middle, wherever the
	# player walks; out of doors it follows the player again.
	var camera: Camera2D = _island.player.camera
	if inside:
		if not _held:
			_held = true
			_smooth = camera.position_smoothing_enabled
			camera.position_smoothing_enabled = false
			# The rooms are near the map's edge: the view must not stop there.
			_limits = [camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom]
			camera.limit_left = -10000000
			camera.limit_top = -10000000
			camera.limit_right = 10000000
			camera.limit_bottom = 10000000
		if not _island.in_shop():
			_lamp.position = Vector2(FLOORS[current_room()].get_center() * Biome.CELL)
		camera.offset = framed(ShopRoom.FLOOR if _island.in_shop() else FLOORS[current_room()]).get_center() + VIEW_SHIFT - camera.global_position
	elif _held:
		_held = false
		camera.offset = Vector2.ZERO
		camera.limit_left = _limits[0]
		camera.limit_top = _limits[1]
		camera.limit_right = _limits[2]
		camera.limit_bottom = _limits[3]
		camera.position_smoothing_enabled = _smooth
		camera.reset_smoothing()


func _draw_curtain() -> void:
	var room: Rect2 = framed(ShopRoom.FLOOR if _island.in_shop() else FLOORS[current_room()])
	var far: Rect2 = room.grow(CURTAIN)
	_curtain.draw_rect(Rect2(far.position, Vector2(far.size.x, CURTAIN)), Color.BLACK)
	_curtain.draw_rect(Rect2(Vector2(far.position.x, room.end.y), Vector2(far.size.x, CURTAIN)), Color.BLACK)
	_curtain.draw_rect(Rect2(Vector2(far.position.x, room.position.y), Vector2(CURTAIN, room.size.y)), Color.BLACK)
	_curtain.draw_rect(Rect2(Vector2(room.end.x, room.position.y), Vector2(CURTAIN, room.size.y)), Color.BLACK)


func contains(world_pos: Vector2) -> bool:
	return Rect2(DARK.position * Biome.CELL, DARK.size * Biome.CELL).has_point(world_pos)


## The middle of the bottom of a cell of a room.
func _foot(cell: Vector2i, room: int = 0) -> Vector2:
	return Vector2((FLOORS[room].position.x + cell.x + 0.5) * Biome.CELL, (FLOORS[room].position.y + cell.y + 1) * Biome.CELL)


## Where a piece's picture has the middle of its foot, with the piece on
## `cell` of `room` (its own room if none is given).
func _piece_foot(id: StringName, cell: Vector2i, room: int = -1) -> Vector2:
	var entry: Dictionary = Furniture.item(id)
	var at: Vector2 = _foot(cell, _room_of(id) if room < 0 else room) + entry.get("nudge", Vector2.ZERO)
	if entry.lies == Furniture.Lies.STANDING:
		at += Vector2((entry.fills.x - 1) * Biome.CELL / 2.0, -4.0)
	return at


## Where a piece's picture is, with the piece on `cell`.
func piece_rect(id: StringName, cell: Vector2i, room: int = -1) -> Rect2:
	var extent: Vector2 = PixelLook.size(Furniture.item(id).piece)
	return Rect2(_piece_foot(id, cell, room) - Vector2(extent.x / 2.0, extent.y), extent)


## Take every piece out and stand each where GameState says it is: pictures,
## the squares they fill, the bed's spot. Done at the start and after any
## piece is bought, moved, turned or put away.
func _refurnish() -> void:
	for node: Node2D in _pieces.values():
		node.get_parent().remove_child(node)
		node.queue_free()
	_pieces.clear()
	for room: int in owned():
		for y: int in range(FLOORS[room].position.y, FLOORS[room].end.y):
			for x: int in range(FLOORS[room].position.x, FLOORS[room].end.x):
				_island.grid.set_point_solid(Vector2i(x, y), false)
	for id: StringName in GameState.home_pieces():
		var entry: Dictionary = Furniture.item(id)
		if entry.is_empty() or entry.lies != Furniture.Lies.STANDING:
			continue   # rugs and wall pieces are drawn with the room
		var cell: Vector2i = GameState.furniture_cell(id)
		var room: int = _room_of(id)
		var picture: Node2D = Node2D.new()
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = _piece_foot(id, cell, room)
		picture.draw.connect(func() -> void: PixelLook.draw(picture, entry.piece, Vector2.ZERO, 0.0))
		picture.scale.x = -1.0 if GameState.home_flipped.has(id) else 1.0
		_island.entities.add_child(picture)
		_pieces[id] = picture
		for filled: Vector2i in Furniture.cells_of(id, cell):
			_island.grid.set_point_solid(FLOORS[room].position + filled, true)
	for prop: Dictionary in BARN_PROPS:
		for along: int in prop.wide:
			_island.grid.set_point_solid(FLOORS[BARN].position + prop.cell + Vector2i(along, 0), true)
	# Every bed that is out can be slept in.
	for id: StringName in _beds.keys():
		if not _pieces.has(id):
			_beds[id].get_parent().remove_child(_beds[id])
			_beds[id].queue_free()
			_beds.erase(id)
	for id: StringName in _pieces:
		if Furniture.is_bed(id):
			if not _beds.has(id):
				_beds[id] = HomeSpot.make(HomeSpot.Kind.BED, _island)
				_island.entities.add_child(_beds[id])
			_beds[id].position = _foot(GameState.furniture_cell(id), _room_of(id)) + Vector2((Furniture.item(id).fills.x - 1) * Biome.CELL / 2.0, 31.0)
	queue_redraw()
	if _marks:
		_marks.queue_redraw()
	# Nobody is left standing inside a piece.
	for node: Node in [_island.player] + get_tree().get_nodes_in_group(&"pal"):
		var body: Node2D = node as Node2D
		if body and contains(body.position) and not _island.in_shop() and not _island.is_walkable(_island.world_to_cell(body.position)):
			body.position = _island.cell_to_world(_island.nearest_walkable(_island.world_to_cell(body.position)))


# --- Moving the furniture -----------------------------------------------------


## Every cell (from the room's corner) of a room a piece may be put on; the
## room the player is in if none is given. A standing piece needs its
## squares free and inside the room, must leave the doorways clear, every
## free square reachable from the door and a free square beside every bed
## in the room. A rug must lie wholly on the floor. A wall piece hangs
## anywhere along the back wall but over the front door.
func spots_for(id: StringName, room: int = -1) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	var entry: Dictionary = Furniture.item(id)
	if entry.is_empty():
		return spots
	if room < 0:
		room = current_room()
	var extent: Vector2i = FLOORS[room].size
	if entry.lies == Furniture.Lies.WALL:
		for x: int in extent.x:
			if not fronted(room) or x != DOOR_COLUMN:
				spots.append(Vector2i(x, 0))
		return spots
	var inside: Rect2i = Rect2i(Vector2i.ZERO, extent)
	if entry.lies == Furniture.Lies.FLOOR:
		var floor_rect: Rect2 = Rect2(FLOORS[room].position * Biome.CELL, extent * Biome.CELL).grow(2.0)
		for y: int in extent.y:
			for x: int in extent.x:
				if floor_rect.encloses(piece_rect(id, Vector2i(x, y), room)):
					spots.append(Vector2i(x, y))
		return spots
	# Squares the other standing pieces in the room fill.
	var taken: Dictionary[Vector2i, bool] = {}
	var beds: Array[Array] = []
	for other: StringName in GameState.home_pieces():
		if other != id and _room_of(other) == room:
			if Furniture.is_bed(other):
				beds.append(Furniture.cells_of(other, GameState.furniture_cell(other)))
			for filled: Vector2i in Furniture.cells_of(other, GameState.furniture_cell(other)):
				taken[filled] = true
	var ways: Array[Vector2i] = doorways(room)
	for y: int in extent.y:
		for x: int in extent.x:
			var wanted: Array[Vector2i] = Furniture.cells_of(id, Vector2i(x, y))
			var fits: bool = true
			for filled: Vector2i in wanted:
				if not inside.has_point(filled) or taken.has(filled) or ways.has(filled):
					fits = false
					break
			if not fits:
				continue
			var beds_then: Array[Array] = beds.duplicate()
			if Furniture.is_bed(id):
				beds_then.append(wanted)
			if _stays_open(taken, wanted, beds_then, room):
				spots.append(Vector2i(x, y))
	return spots


## With `taken` and `more` filled in a room: can every free square be walked
## to from its door, and is there a free square beside each of `beds` (the
## cells each bed there fills)?
func _stays_open(taken: Dictionary[Vector2i, bool], more: Array[Vector2i], beds: Array[Array], room: int) -> bool:
	var inside: Rect2i = Rect2i(Vector2i.ZERO, FLOORS[room].size)
	var filled: Dictionary[Vector2i, bool] = taken.duplicate()
	for cell: Vector2i in more:
		filled[cell] = true
	var start: Vector2i = doorways(room)[0]
	var seen: Dictionary[Vector2i, bool] = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if inside.has_point(next) and not filled.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	if seen.size() != inside.size.x * inside.size.y - filled.size():
		return false
	for bed: Array in beds:
		var beside: bool = false
		for cell: Vector2i in bed:
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				beside = beside or seen.has(cell + step)
		if not beside:
			return false
	return true


## The pieces out in a room.
func _pieces_in(room: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	for id: StringName in GameState.home_pieces():
		if not Furniture.item(id).is_empty() and _room_of(id) == room:
			ids.append(id)
	return ids


## The piece whose picture is under a point, in the room the player is in:
## what stands in front first, then what hangs on the wall, then rugs (the
## top one first).
func piece_at(world_pos: Vector2) -> StringName:
	var found: StringName = &""
	var front: float = -INF
	var ids: Array[StringName] = _pieces_in(current_room())
	for id: StringName in ids:
		if Furniture.item(id).lies == Furniture.Lies.FLOOR:
			continue
		var rect: Rect2 = piece_rect(id, GameState.furniture_cell(id))
		if rect.grow(6.0).has_point(world_pos) and rect.end.y > front:
			front = rect.end.y
			found = id
	if found != &"":
		return found
	for i: int in range(ids.size() - 1, -1, -1):
		if Furniture.item(ids[i]).lies == Furniture.Lies.FLOOR and piece_rect(ids[i], GameState.furniture_cell(ids[i])).has_point(world_pos):
			return ids[i]
	return &""


## Pick a piece that is put away, to place it; or any piece, by id.
func pick(id: StringName) -> void:
	picked = id
	_marks.queue_redraw()


## Start, or stop, moving the furniture about. While it goes on every piece
## glows; a tap on one picks it and shows where it may go, and a tap on one
## of those places puts it there.
func set_arranging(on: bool) -> void:
	arranging = on
	picked = &""
	_marks.queue_redraw()


## Whether a piece is out in the room the player is in.
func _out_here(id: StringName) -> bool:
	return not GameState.home_stored.has(id) and _room_of(id) == current_room()


## A tap while the furniture is being moved about. Returns true if a piece
## was moved.
func arrange_tap(world_pos: Vector2) -> bool:
	if not arranging:
		return false
	var room: int = current_room()
	if picked != &"":
		var best: Vector2i = Vector2i(-1, -1)
		var nearest: float = Biome.CELL * 0.75
		for cell: Vector2i in spots_for(picked, room):
			var away: float = _spot_middle(picked, cell, room).distance_to(world_pos)
			if Furniture.item(picked).lies == Furniture.Lies.WALL:
				away = absf(_spot_middle(picked, cell, room).x - world_pos.x) if world_pos.y < FLOORS[room].position.y * Biome.CELL + Biome.CELL else INF
			if away < nearest:
				nearest = away
				best = cell
		if best.x >= 0 and (best != GameState.furniture_cell(picked) or not _out_here(picked)):
			var moved: StringName = picked
			picked = &""
			GameState.move_furniture(moved, best, room)
			return true
	var under: StringName = piece_at(world_pos)
	picked = under if under != picked else &""
	_marks.queue_redraw()
	return false


## The middle of where a piece would be, on `cell`: of its squares for one
## that stands, of its picture for a rug or a wall piece.
func _spot_middle(id: StringName, cell: Vector2i, room: int = -1) -> Vector2:
	if room < 0:
		room = current_room()
	var entry: Dictionary = Furniture.item(id)
	if entry.lies != Furniture.Lies.STANDING:
		return piece_rect(id, cell, room).get_center()
	return Vector2((FLOORS[room].position.x + cell.x + entry.fills.x / 2.0) * Biome.CELL, (FLOORS[room].position.y + cell.y + 1.0 - entry.fills.y / 2.0) * Biome.CELL)


func _draw_marks() -> void:
	if not arranging:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	var room: int = current_room()
	if picked == &"":
		# Everything can be picked: a soft glow round each piece.
		for id: StringName in _pieces_in(room):
			_marks.draw_rect(piece_rect(id, GameState.furniture_cell(id)).grow(3.0), Color(1.0, 0.9, 0.5, 0.35 + 0.3 * pulse), false, 3.0)
		return
	# A green button at the middle of each place the piece may go.
	var size_px: Vector2 = Vector2(42, 42)
	var out: bool = _out_here(picked)
	for cell: Vector2i in spots_for(picked, room):
		if out and cell == GameState.furniture_cell(picked):
			continue
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.4, 0.8, 0.45, 0.6 + 0.2 * pulse)
		box.border_color = Color(1, 1, 1, 0.75)
		box.set_border_width_all(2)
		box.set_corner_radius_all(21)
		_marks.draw_style_box(box, Rect2(_spot_middle(picked, cell, room) - size_px / 2.0, size_px))
	if not out:
		return
	# The picked piece: a bright frame.
	var frame: Rect2 = piece_rect(picked, GameState.furniture_cell(picked)).grow(4.0 + 2.0 * pulse)
	_marks.draw_rect(frame, Color(1.0, 0.86, 0.35, 0.95), false, 5.0)
	_marks.draw_rect(frame, Color(1, 1, 1, 0.9), false, 2.0)


func _draw() -> void:
	var cell: float = Biome.CELL
	draw_rect(Rect2(DARK.position * cell, DARK.size * cell), Color.BLACK)
	for room: int in owned():
		# The barn has plank walls and a plank floor of its own, and no windows.
		var barn: bool = room == BARN
		var wall_piece: StringName = &"barn_wall" if barn else &"room_wall"
		var floor_piece: StringName = &"barn_floor" if barn else &"room_floor"
		var wall: Vector2 = PixelLook.size(wall_piece)
		var tile: Vector2 = PixelLook.size(floor_piece)
		var floor_rect: Rect2 = Rect2(FLOORS[room].position * cell, FLOORS[room].size * cell)
		# The walls: a dark frame, and the stone back wall above the floor.
		draw_rect(framed(FLOORS[room]), WALL_COLOUR)
		var y: float = floor_rect.position.y
		while y < floor_rect.end.y:
			var x: float = floor_rect.position.x
			while x < floor_rect.end.x:
				PixelLook.draw(self, floor_piece, Vector2(x + tile.x / 2.0, y + tile.y), 0.0)
				x += tile.x
			y += tile.y
		var across: float = floor_rect.position.x
		while across < floor_rect.end.x:
			PixelLook.draw(self, wall_piece, Vector2(across + wall.x / 2.0, floor_rect.position.y), 0.0)
			across += wall.x
		if fronted(room):
			PixelLook.draw(self, &"barn_door" if barn else &"room_door", Vector2(floor_rect.position.x + (DOOR_COLUMN + 0.5) * cell, floor_rect.position.y), 0.0)
		for column: float in ([] if barn else ([2.5, 5.0] if fronted(room) else [2.5, 6.0, 9.5])):
			PixelLook.draw(self, &"room_window", Vector2(floor_rect.position.x + column * cell, floor_rect.position.y - 52.0), 0.0)
		# The doors in the side walls, seen edge on: open where the room
		# beyond is there, shut where it is still to be added.
		for side: int in [Side.WEST, Side.EAST]:
			var beyond: int = NEIGHBOURS[room][side]
			if beyond < 0:
				continue
			var edge: float = floor_rect.end.x if side == Side.EAST else floor_rect.position.x - 14.0
			var opening: Rect2 = Rect2(edge, floor_rect.position.y + SIDE_ROW * cell - 22.0, 14.0, cell + 22.0)
			draw_rect(opening, Color("8a5a34"))
			draw_rect(opening.grow_individual(-3.0, -5.0, -3.0, 0.0), Color("c9955c") if GameState.owns_room(beyond) else Color("6e4526"))
			draw_rect(Rect2(opening.position.x - 2.0, opening.position.y - 4.0, 18.0, 5.0), Color("5c3b22"))
	# Rugs lie on the floor, under everyone's feet; herbs hang on the wall.
	for id: StringName in GameState.home_pieces():
		var entry: Dictionary = Furniture.item(id)
		if not entry.is_empty() and entry.lies != Furniture.Lies.STANDING:
			draw_set_transform(_piece_foot(id, GameState.furniture_cell(id), _room_of(id)), 0.0, Vector2(-1.0 if GameState.home_flipped.has(id) else 1.0, 1.0))
			PixelLook.draw(self, entry.piece, Vector2.ZERO, 0.0)
			draw_set_transform(Vector2.ZERO)
