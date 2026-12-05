class_name HomeRoom
extends Node2D
## The inside of the player's home: one room on a screen of its own. It
## stands far out at sea in a corner of the island's map, with black all
## round it, so the player, pals, taps and paths work in it as they do
## anywhere; going in and out moves the player there and back.

## The floor, in cells.
const FLOOR: Rect2i = Rect2i(316, 12, 12, 6)
## Black for this far round the floor, so no sea shows on any screen.
const DARK: Rect2i = Rect2i(286, -8, 68, 48)
## Where the door is along the back wall, in cells from the floor's left.
const DOOR_COLUMN: int = 7
const WALL_COLOUR: Color = Color("3a3230")

## How far the curtain reaches round a room: further than any screen.
const CURTAIN: float = 4000.0

var _island: Island
var _curtain: Node2D
var _bed: HomeSpot
var _marks: Node2D
## Each standing piece's picture, by id.
var _pieces: Dictionary[StringName, Node2D] = {}
var _time: float = 0.0
## Whether the furniture is being moved about, and the piece picked up.
var arranging: bool = false
var picked: StringName = &""


func setup(island: Island) -> void:
	_island = island
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for y: int in range(FLOOR.position.y, FLOOR.end.y):
		for x: int in range(FLOOR.position.x, FLOOR.end.x):
			island.grid.set_point_solid(Vector2i(x, y), false)
	# The bed is slept in; the door in the back wall is the way out.
	_bed = HomeSpot.make(HomeSpot.Kind.BED, island)
	island.entities.add_child(_bed)
	var out: HomeSpot = HomeSpot.make(HomeSpot.Kind.EXIT, island)
	out.position = island.cell_to_world(FLOOR.position + Vector2i(DOOR_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(out)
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
	# are in: the sea, the other room, whatever the screen's shape.
	_curtain = Node2D.new()
	_curtain.z_index = 100
	_curtain.draw.connect(_draw_curtain)
	add_child(_curtain)
	# A lamp, so the room is light at night.
	add_child(Glow.make(Vector2(FLOOR.get_center() * Biome.CELL), 900.0, 1.1))


## The cell just inside the door.
func entry_cell() -> Vector2i:
	return FLOOR.position + Vector2i(DOOR_COLUMN, 0)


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


func _draw_curtain() -> void:
	var room: Rect2 = framed(ShopRoom.FLOOR if _island.in_shop() else FLOOR)
	var far: Rect2 = room.grow(CURTAIN)
	_curtain.draw_rect(Rect2(far.position, Vector2(far.size.x, CURTAIN)), Color.BLACK)
	_curtain.draw_rect(Rect2(Vector2(far.position.x, room.end.y), Vector2(far.size.x, CURTAIN)), Color.BLACK)
	_curtain.draw_rect(Rect2(Vector2(far.position.x, room.position.y), Vector2(CURTAIN, room.size.y)), Color.BLACK)
	_curtain.draw_rect(Rect2(Vector2(room.end.x, room.position.y), Vector2(CURTAIN, room.size.y)), Color.BLACK)


func contains(world_pos: Vector2) -> bool:
	return Rect2(DARK.position * Biome.CELL, DARK.size * Biome.CELL).has_point(world_pos)


func _foot(cell: Vector2i) -> Vector2:
	return Vector2((FLOOR.position.x + cell.x + 0.5) * Biome.CELL, (FLOOR.position.y + cell.y + 1) * Biome.CELL)


## Where a piece's picture has the middle of its foot, with the piece on `cell`.
func _piece_foot(id: StringName, cell: Vector2i) -> Vector2:
	var entry: Dictionary = Furniture.item(id)
	var at: Vector2 = _foot(cell) + entry.get("nudge", Vector2.ZERO)
	if entry.lies == Furniture.Lies.STANDING:
		at += Vector2((entry.fills.x - 1) * Biome.CELL / 2.0, -4.0)
	return at


## Where a piece's picture is, with the piece on `cell`.
func piece_rect(id: StringName, cell: Vector2i) -> Rect2:
	var extent: Vector2 = PixelLook.size(Furniture.item(id).piece)
	return Rect2(_piece_foot(id, cell) - Vector2(extent.x / 2.0, extent.y), extent)


## Take every piece out and stand each where GameState says it is: pictures,
## the squares they fill, the bed's spot. Done at the start and after any
## piece is bought or moved.
func _refurnish() -> void:
	for node: Node2D in _pieces.values():
		node.get_parent().remove_child(node)
		node.queue_free()
	_pieces.clear()
	for y: int in range(FLOOR.position.y, FLOOR.end.y):
		for x: int in range(FLOOR.position.x, FLOOR.end.x):
			_island.grid.set_point_solid(Vector2i(x, y), false)
	for id: StringName in GameState.home_pieces():
		var entry: Dictionary = Furniture.item(id)
		if entry.is_empty() or entry.lies != Furniture.Lies.STANDING:
			continue   # rugs and wall pieces are drawn with the room
		var cell: Vector2i = GameState.furniture_cell(id)
		var picture: Node2D = Node2D.new()
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.position = _piece_foot(id, cell)
		picture.draw.connect(func() -> void: PixelLook.draw(picture, entry.piece, Vector2.ZERO, 0.0))
		picture.scale.x = -1.0 if GameState.home_flipped.has(id) else 1.0
		_island.entities.add_child(picture)
		_pieces[id] = picture
		for filled: Vector2i in Furniture.cells_of(id, cell):
			_island.grid.set_point_solid(FLOOR.position + filled, true)
	_bed.position = _foot(GameState.furniture_cell(&"bed")) + Vector2(0, 31.0)
	queue_redraw()
	if _marks:
		_marks.queue_redraw()
	# Nobody is left standing inside a piece.
	for node: Node in [_island.player] + get_tree().get_nodes_in_group(&"pal"):
		var body: Node2D = node as Node2D
		if body and FLOOR.has_point(_island.world_to_cell(body.position)) and not _island.is_walkable(_island.world_to_cell(body.position)):
			body.position = _island.cell_to_world(_island.nearest_walkable(_island.world_to_cell(body.position)))


# --- Moving the furniture -----------------------------------------------------


## Every cell (from the room's corner) a piece may be put on. A standing
## piece needs its squares free and inside the room, must leave the doorway
## clear, every free square reachable from the door and a free square beside
## the bed. A rug must lie wholly on the floor. A wall piece hangs anywhere
## along the back wall but over the door.
func spots_for(id: StringName) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	var entry: Dictionary = Furniture.item(id)
	if entry.is_empty():
		return spots
	if entry.lies == Furniture.Lies.WALL:
		for x: int in FLOOR.size.x:
			if x != DOOR_COLUMN:
				spots.append(Vector2i(x, 0))
		return spots
	var room: Rect2i = Rect2i(Vector2i.ZERO, FLOOR.size)
	if entry.lies == Furniture.Lies.FLOOR:
		var floor_rect: Rect2 = Rect2(FLOOR.position * Biome.CELL, FLOOR.size * Biome.CELL).grow(2.0)
		for y: int in FLOOR.size.y:
			for x: int in FLOOR.size.x:
				if floor_rect.encloses(piece_rect(id, Vector2i(x, y))):
					spots.append(Vector2i(x, y))
		return spots
	# Squares the other standing pieces fill.
	var taken: Dictionary[Vector2i, bool] = {}
	for other: StringName in GameState.home_pieces():
		if other != id:
			for filled: Vector2i in Furniture.cells_of(other, GameState.furniture_cell(other)):
				taken[filled] = true
	var doorway: Vector2i = Vector2i(DOOR_COLUMN, 0)
	for y: int in FLOOR.size.y:
		for x: int in FLOOR.size.x:
			var wanted: Array[Vector2i] = Furniture.cells_of(id, Vector2i(x, y))
			var fits: bool = true
			for filled: Vector2i in wanted:
				if not room.has_point(filled) or taken.has(filled) or filled == doorway:
					fits = false
					break
			if fits and _stays_open(taken, wanted, Furniture.cells_of(&"bed", Vector2i(x, y)) if id == &"bed" else Furniture.cells_of(&"bed", GameState.furniture_cell(&"bed"))):
				spots.append(Vector2i(x, y))
	return spots


## With `taken` and `more` filled: can every free square be walked to from
## the doorway, and is there a free square beside the bed?
func _stays_open(taken: Dictionary[Vector2i, bool], more: Array[Vector2i], bed: Array[Vector2i]) -> bool:
	var room: Rect2i = Rect2i(Vector2i.ZERO, FLOOR.size)
	var filled: Dictionary[Vector2i, bool] = taken.duplicate()
	for cell: Vector2i in more:
		filled[cell] = true
	var seen: Dictionary[Vector2i, bool] = {Vector2i(DOOR_COLUMN, 0): true}
	var queue: Array[Vector2i] = [Vector2i(DOOR_COLUMN, 0)]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if room.has_point(next) and not filled.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	if seen.size() != room.size.x * room.size.y - filled.size():
		return false
	for cell: Vector2i in bed:
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if seen.has(cell + step):
				return true
	return false


## The piece whose picture is under a point: what stands in front first,
## then what hangs on the wall, then rugs (the top one first).
func piece_at(world_pos: Vector2) -> StringName:
	var found: StringName = &""
	var front: float = -INF
	var ids: Array[StringName] = GameState.home_pieces()
	for id: StringName in ids:
		var entry: Dictionary = Furniture.item(id)
		if entry.is_empty() or entry.lies == Furniture.Lies.FLOOR:
			continue
		var rect: Rect2 = piece_rect(id, GameState.furniture_cell(id))
		if rect.grow(6.0).has_point(world_pos) and rect.end.y > front:
			front = rect.end.y
			found = id
	if found != &"":
		return found
	for i: int in range(ids.size() - 1, -1, -1):
		var entry: Dictionary = Furniture.item(ids[i])
		if not entry.is_empty() and entry.lies == Furniture.Lies.FLOOR and piece_rect(ids[i], GameState.furniture_cell(ids[i])).has_point(world_pos):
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


## A tap while the furniture is being moved about. Returns true if a piece
## was moved.
func arrange_tap(world_pos: Vector2) -> bool:
	if not arranging:
		return false
	if picked != &"":
		var spots: Array[Vector2i] = spots_for(picked)
		var best: Vector2i = Vector2i(-1, -1)
		var nearest: float = Biome.CELL * 0.75
		for cell: Vector2i in spots:
			var away: float = _spot_middle(picked, cell).distance_to(world_pos)
			if Furniture.item(picked).lies == Furniture.Lies.WALL:
				away = absf(_spot_middle(picked, cell).x - world_pos.x) if world_pos.y < FLOOR.position.y * Biome.CELL + Biome.CELL else INF
			if away < nearest:
				nearest = away
				best = cell
		if best.x >= 0 and (best != GameState.furniture_cell(picked) or GameState.home_stored.has(picked)):
			var moved: StringName = picked
			picked = &""
			GameState.move_furniture(moved, best)
			return true
	var under: StringName = piece_at(world_pos)
	picked = under if under != picked else &""
	_marks.queue_redraw()
	return false


## The middle of where a piece would be, on `cell`: of its squares for one
## that stands, of its picture for a rug or a wall piece.
func _spot_middle(id: StringName, cell: Vector2i) -> Vector2:
	var entry: Dictionary = Furniture.item(id)
	if entry.lies != Furniture.Lies.STANDING:
		return piece_rect(id, cell).get_center()
	return Vector2((FLOOR.position.x + cell.x + entry.fills.x / 2.0) * Biome.CELL, (FLOOR.position.y + cell.y + 1.0 - entry.fills.y / 2.0) * Biome.CELL)


func _draw_marks() -> void:
	if not arranging:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	if picked == &"":
		# Everything can be picked: a soft glow round each piece.
		for id: StringName in GameState.home_pieces():
			if not Furniture.item(id).is_empty():
				_marks.draw_rect(piece_rect(id, GameState.furniture_cell(id)).grow(3.0), Color(1.0, 0.9, 0.5, 0.35 + 0.3 * pulse), false, 3.0)
		return
	# A green button at the middle of each place the piece may go.
	var size_px: Vector2 = Vector2(42, 42)
	var out: bool = not GameState.home_stored.has(picked)
	for cell: Vector2i in spots_for(picked):
		if out and cell == GameState.furniture_cell(picked):
			continue
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color(0.4, 0.8, 0.45, 0.6 + 0.2 * pulse)
		box.border_color = Color(1, 1, 1, 0.75)
		box.set_border_width_all(2)
		box.set_corner_radius_all(21)
		_marks.draw_style_box(box, Rect2(_spot_middle(picked, cell) - size_px / 2.0, size_px))
	if not out:
		return
	# The picked piece: a bright frame.
	var frame: Rect2 = piece_rect(picked, GameState.furniture_cell(picked)).grow(4.0 + 2.0 * pulse)
	_marks.draw_rect(frame, Color(1.0, 0.86, 0.35, 0.95), false, 5.0)
	_marks.draw_rect(frame, Color(1, 1, 1, 0.9), false, 2.0)


func _draw() -> void:
	var cell: float = Biome.CELL
	draw_rect(Rect2(DARK.position * cell, DARK.size * cell), Color.BLACK)
	var floor_rect: Rect2 = Rect2(FLOOR.position * cell, FLOOR.size * cell)
	var wall: Vector2 = PixelLook.size(&"room_wall")
	# The walls: a dark frame, and the stone back wall above the floor.
	draw_rect(Rect2(floor_rect.position - Vector2(14, wall.y + 14), floor_rect.size + Vector2(28, wall.y + 28)), WALL_COLOUR)
	var tile: Vector2 = PixelLook.size(&"room_floor")
	var y: float = floor_rect.position.y
	while y < floor_rect.end.y:
		var x: float = floor_rect.position.x
		while x < floor_rect.end.x:
			PixelLook.draw(self, &"room_floor", Vector2(x + tile.x / 2.0, y + tile.y), 0.0)
			x += tile.x
		y += tile.y
	var across: float = floor_rect.position.x
	while across < floor_rect.end.x:
		PixelLook.draw(self, &"room_wall", Vector2(across + wall.x / 2.0, floor_rect.position.y), 0.0)
		across += wall.x
	var door_x: float = floor_rect.position.x + (DOOR_COLUMN + 0.5) * cell
	PixelLook.draw(self, &"room_door", Vector2(door_x, floor_rect.position.y), 0.0)
	for column: float in [2.5, 5.0]:
		PixelLook.draw(self, &"room_window", Vector2(floor_rect.position.x + column * cell, floor_rect.position.y - 52.0), 0.0)
	# Rugs lie on the floor, under everyone's feet; herbs hang on the wall.
	for id: StringName in GameState.home_pieces():
		var entry: Dictionary = Furniture.item(id)
		if not entry.is_empty() and entry.lies != Furniture.Lies.STANDING:
			draw_set_transform(_piece_foot(id, GameState.furniture_cell(id)), 0.0, Vector2(-1.0 if GameState.home_flipped.has(id) else 1.0, 1.0))
			PixelLook.draw(self, entry.piece, Vector2.ZERO, 0.0)
			draw_set_transform(Vector2.ZERO)
