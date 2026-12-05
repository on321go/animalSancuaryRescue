class_name ShopRoom
extends Node2D
## The inside of the shop in Morgan Town: the hall with the red roof. Like
## the player's home it is one room standing out at sea on the island's map,
## in the black that HomeRoom draws; going in and out moves the player there
## and back. The shopkeeper stands behind the counter and sells furniture
## for mushrooms; the plan board on the wall sells plans for Heart Tokens.

## The floor, in cells. Far enough from the home's floor that neither room
## shows on a screen centred in the other.
const FLOOR: Rect2i = Rect2i(292, 28, 12, 6)
## Where the door is along the back wall, in cells from the floor's left.
const DOOR_COLUMN: int = 1
## The counter: its foot's middle, in cells from the floor's left; the row
## its front stands on; and the cells it and the space behind it fill.
const COUNTER_MIDDLE: float = 8.25
const COUNTER_ROW: int = 2
const COUNTER_CELLS: Rect2i = Rect2i(4, 0, 8, 3)

var _island: Island


func setup(island: Island) -> void:
	_island = island
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for y: int in range(FLOOR.position.y, FLOOR.end.y):
		for x: int in range(FLOOR.position.x, FLOOR.end.x):
			island.grid.set_point_solid(Vector2i(x, y), false)
	# Goods on the shelves behind the counter, and the counter in front of them.
	_stand(&"pantry", Vector2(6.3, 0))
	_stand(&"empty_shelf", Vector2(8.9, 0))
	_stand(&"low_shelf", Vector2(10.9, 0))
	_stand(&"counter", Vector2(COUNTER_MIDDLE, COUNTER_ROW))
	for y: int in range(COUNTER_CELLS.position.y, COUNTER_CELLS.end.y):
		for x: int in range(COUNTER_CELLS.position.x, COUNTER_CELLS.end.x):
			island.grid.set_point_solid(FLOOR.position + Vector2i(x, y), true)
	# The shopkeeper, behind the counter; he is tapped across it.
	var elder: Townsperson = Townsperson.make(Shopkeeper.WHO)
	elder.position = _foot(Vector2(COUNTER_MIDDLE, COUNTER_ROW - 1)) + Vector2(0, 6)
	island.entities.add_child(elder)
	var keeper: Shopkeeper = Shopkeeper.new()
	keeper.position = _foot(Vector2(COUNTER_MIDDLE, COUNTER_ROW)) + Vector2(0, -6)
	island.entities.add_child(keeper)
	# The plan board hangs by the door.
	var plans: PlanShop = PlanShop.new()
	plans.pick_offset = Vector2(0, -40)
	plans.pick_radius = 56.0
	_place(plans, Vector2i(3, 0))
	# Stock standing about the floor.
	for thing: Array in [[&"barrel", Vector2i(0, 4)], [&"keg", Vector2i(0, 5)], [&"barrel", Vector2i(1, 5)], [&"leaf_plant", Vector2i(11, 5)], [&"flower_pot", Vector2i(3, 5)]]:
		_stand(thing[0], Vector2(thing[1]) + Vector2(0.5, 0))
		island.grid.set_point_solid(FLOOR.position + (thing[1] as Vector2i), true)
	var out: HomeSpot = HomeSpot.make(HomeSpot.Kind.SHOP_EXIT, island)
	out.position = island.cell_to_world(FLOOR.position + Vector2i(DOOR_COLUMN, -1)) + Vector2(0, Biome.CELL * 0.5)
	island.entities.add_child(out)
	add_child(Glow.make(Vector2(FLOOR.get_center() * Biome.CELL), 900.0, 1.1))


## The cell just inside the door.
func entry_cell() -> Vector2i:
	return FLOOR.position + Vector2i(DOOR_COLUMN, 0)


## Is this place in the shop (and not in the player's home)?
func contains(world_pos: Vector2) -> bool:
	return Rect2(FLOOR.grow(5).position * Biome.CELL, FLOOR.grow(5).size * Biome.CELL).has_point(world_pos)


## The bottom of a row, `column` cells in from the floor's left.
func _foot(at: Vector2) -> Vector2:
	return Vector2((FLOOR.position.x + at.x) * Biome.CELL, (FLOOR.position.y + at.y + 1.0) * Biome.CELL)


func _stand(piece: StringName, at: Vector2) -> void:
	var picture: Node2D = Node2D.new()
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.position = _foot(at) + Vector2(0, -4.0)
	picture.draw.connect(func() -> void: PixelLook.draw(picture, piece, Vector2.ZERO, 0.0))
	_island.entities.add_child(picture)


func _place(prop: Node2D, cell: Vector2i) -> void:
	_island.grid.set_point_solid(FLOOR.position + cell, true)
	prop.position = _foot(Vector2(cell) + Vector2(0.5, 0)) + Vector2(0, -12.0)
	_island.entities.add_child(prop)


func _draw() -> void:
	var cell: float = Biome.CELL
	var floor_rect: Rect2 = Rect2(FLOOR.position * cell, FLOOR.size * cell)
	var wall: Vector2 = PixelLook.size(&"room_wall")
	draw_rect(Rect2(floor_rect.position - Vector2(14, wall.y + 14), floor_rect.size + Vector2(28, wall.y + 28)), HomeRoom.WALL_COLOUR)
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
	PixelLook.draw(self, &"room_door", Vector2(floor_rect.position.x + (DOOR_COLUMN + 0.5) * cell, floor_rect.position.y), 0.0)
	PixelLook.draw(self, &"room_window", Vector2(floor_rect.position.x + 2.9 * cell, floor_rect.position.y - 52.0), 0.0)
	PixelLook.draw(self, &"runner", Vector2(floor_rect.position.x + (DOOR_COLUMN + 0.5) * cell, floor_rect.position.y + 1.6 * cell), 0.0)
