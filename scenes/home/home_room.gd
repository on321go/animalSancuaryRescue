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


func setup(island: Island) -> void:
	_island = island
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for y: int in range(FLOOR.position.y, FLOOR.end.y):
		for x: int in range(FLOOR.position.x, FLOOR.end.x):
			island.grid.set_point_solid(Vector2i(x, y), false)
	# Furniture: [picture, cell of its foot from the floor's corner, cells it
	# fills from there (leftwards and upwards do not count; see below)].
	_stand(&"bookshelf", Vector2i(1, 0), Vector2i(1, 1), 26.0)
	_stand(&"cupboard", Vector2i(3, 0), Vector2i(1, 1), 26.0)
	_stand(&"drawers", Vector2i(9, 0), Vector2i(1, 1), 26.0)
	_stand(&"bed", Vector2i(10, 1), Vector2i(1, 2), 30.0)
	_stand(&"table_set", Vector2i(3, 4), Vector2i(3, 2), 30.0)
	_stand(&"armchair", Vector2i(9, 4), Vector2i(1, 1), 30.0)
	_stand(&"house_plant", Vector2i(0, 5), Vector2i(1, 1), 26.0)
	_stand(&"house_plant", Vector2i(11, 5), Vector2i(1, 1), 26.0)
	# The bed is slept in; the door in the back wall is the way out.
	var bed: HomeSpot = HomeSpot.make(HomeSpot.Kind.BED, island)
	bed.position = _foot(Vector2i(10, 1)) + Vector2(0, 31.0)
	island.entities.add_child(bed)
	var out: HomeSpot = HomeSpot.make(HomeSpot.Kind.EXIT, island)
	out.position = island.cell_to_world(FLOOR.position + Vector2i(DOOR_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(out)
	# What has been bought at the shop, each in its place.
	for id: StringName in GameState.furniture:
		_furnish(id)
	Events.furniture_bought.connect(_furnish)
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


func _process(_delta: float) -> void:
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


## Stand a piece of furniture with the middle of its foot at the bottom of
## `cell` (plus half a cell for each extra cell it is wide), and make the
## cells it fills solid: `fills` cells wide from `cell` rightwards, and that
## many tall from `cell` upwards.
func _stand(piece: StringName, cell: Vector2i, fills: Vector2i, _sink: float) -> void:
	var picture: Node2D = Node2D.new()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.position = _foot(cell) + Vector2((fills.x - 1) * Biome.CELL / 2.0, -4.0)
	picture.draw.connect(func() -> void: PixelLook.draw(picture, piece, Vector2.ZERO, 0.0))
	_island.entities.add_child(picture)
	for dy: int in fills.y:
		for dx: int in fills.x:
			_island.grid.set_point_solid(FLOOR.position + cell + Vector2i(dx, -dy), true)


## Stand a piece bought at the shop in its place (see Furniture).
func _furnish(id: StringName) -> void:
	var entry: Dictionary = Furniture.item(id)
	if entry.is_empty():
		return
	if entry.lies != Furniture.Lies.STANDING:
		queue_redraw()   # rugs and wall hangings are drawn with the room
		return
	var before: int = _island.entities.get_child_count()
	_stand(entry.piece, entry.cell, entry.fills, 0.0)
	(_island.entities.get_child(before) as Node2D).position += entry.get("nudge", Vector2.ZERO)
	# Nobody is left standing inside it.
	for node: Node in [_island.player] + get_tree().get_nodes_in_group(&"pal"):
		var body: Node2D = node as Node2D
		if body and contains(body.position) and not _island.is_walkable(_island.world_to_cell(body.position)):
			body.position = _island.cell_to_world(_island.nearest_walkable(_island.world_to_cell(body.position)))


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
	for id: StringName in GameState.furniture:
		var entry: Dictionary = Furniture.item(id)
		if not entry.is_empty() and entry.lies != Furniture.Lies.STANDING:
			PixelLook.draw(self, entry.piece, _foot(entry.cell) + entry.get("nudge", Vector2.ZERO), 0.0)
	PixelLook.draw(self, &"rug", Vector2(floor_rect.position.x + 7.5 * cell, floor_rect.position.y + 5.2 * cell), 0.0)
