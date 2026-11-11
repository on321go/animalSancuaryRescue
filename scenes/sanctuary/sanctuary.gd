class_name Sanctuary
extends Biome
## Home base. Rescued animals rest here in the pen while they heal.
## Reuses the Biome grid, player and tap-to-move; adds the pen and beds.

## Cells covered by the first pen, and the beds inside it.
@export var pen_rect: Rect2i = Rect2i(2, 2, 7, 4)
@export var bed_cells: Array[Vector2i] = [Vector2i(3, 3), Vector2i(5, 4), Vector2i(7, 3)]
## Where animals wait if every bed is taken, so none is ever lost.
@export var overflow_cells: Array[Vector2i] = [Vector2i(3, 8), Vector2i(5, 8), Vector2i(7, 8)]
@export var cottage_rect: Rect2i = Rect2i(12, 1, 4, 3)
@export var town_sign_cell: Vector2i = Vector2i(18, 10)
@export var board_cell: Vector2i = Vector2i(10, 4)
@export var mailbox_cell: Vector2i = Vector2i(16, 4)


func _ready() -> void:
	super._ready()
	for y: int in range(cottage_rect.position.y, cottage_rect.end.y):
		for x: int in range(cottage_rect.position.x, cottage_rect.end.x):
			grid.set_point_solid(Vector2i(x, y), true)
	_place_residents()
	# The way to bed: the cottage door.
	var door: BedDoor = BedDoor.new()
	door.position = Vector2(
		(cottage_rect.position.x + cottage_rect.size.x / 2.0) * CELL, cottage_rect.end.y * CELL + 6.0
	)
	entities.add_child(door)
	# The way to town, and the board of what people there are wishing for.
	grid.set_point_solid(town_sign_cell, true)
	var town_sign: Signpost = Signpost.new()
	town_sign.destination = &"town"
	town_sign.position = cell_to_world(town_sign_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(town_sign)
	grid.set_point_solid(board_cell, true)
	var board: NoticeBoard = NoticeBoard.new()
	board.position = cell_to_world(board_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(board)
	grid.set_point_solid(mailbox_cell, true)
	var mailbox: Mailbox = Mailbox.new()
	mailbox.position = cell_to_world(mailbox_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(mailbox)
	# Everyone is home again: nobody is left sitting in the wagon.
	GameState.travelling.clear()


func pen_capacity() -> int:
	return bed_cells.size()


func _place_residents() -> void:
	var spots: Array[Vector2i] = bed_cells + overflow_cells
	var index: int = 0
	var roam: Rect2 = Rect2(pen_rect.position * CELL, pen_rect.size * CELL)
	# In rescue order, so every animal keeps the same bed from day to day.
	for animal_record: Dictionary in GameState.animals.values():
		if animal_record.status != "healing" and animal_record.status != "ready":
			continue
		if index >= spots.size():
			break
		var resident: Resident = Resident.new()
		resident.setup(animal_record, cell_to_world(spots[index]) + Vector2(0, 10), roam)
		entities.add_child(resident)
		index += 1


func _draw() -> void:
	super._draw()
	# Pen floor, beds and fence.
	var pen: Rect2 = Rect2(pen_rect.position * CELL, pen_rect.size * CELL)
	draw_rect(pen, Color("e7d9a8"))
	for cell: Vector2i in bed_cells:
		var c: Vector2 = cell_to_world(cell) + Vector2(0, 8)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.6))
		draw_circle(Vector2.ZERO, 30.0, Color("c98f6b"))
		draw_circle(Vector2.ZERO, 22.0, Color("f3c9a8"))
		draw_set_transform(Vector2.ZERO)
	var post: Color = Color("9a6b3f")
	var gate_x: float = pen.position.x + pen.size.x / 2.0
	for x: float in range(int(pen.position.x), int(pen.end.x) + 1, 32):
		draw_rect(Rect2(x - 4, pen.position.y - 10, 8, 20), post)
		# Leave a gap in the bottom fence as the way in.
		if absf(x - gate_x) > 48.0:
			draw_rect(Rect2(x - 4, pen.end.y - 10, 8, 20), post)
	for y: float in range(int(pen.position.y), int(pen.end.y) + 1, 32):
		draw_rect(Rect2(pen.position.x - 4, y - 10, 8, 20), post)
		draw_rect(Rect2(pen.end.x - 4, y - 10, 8, 20), post)
	draw_rect(Rect2(pen.position.x, pen.position.y - 3, pen.size.x, 5), post)
	draw_rect(Rect2(pen.position.x, pen.end.y - 3, pen.size.x / 2.0 - 48.0, 5), post)
	draw_rect(Rect2(gate_x + 48.0, pen.end.y - 3, pen.size.x / 2.0 - 48.0, 5), post)
	# The player's cottage (the bed and sleeping arrive in M2.6).
	var house: Rect2 = Rect2(cottage_rect.position * CELL, cottage_rect.size * CELL)
	draw_rect(Rect2(house.position + Vector2(8, 70), house.size - Vector2(16, 78)), Color("f3d9a4"))
	draw_colored_polygon(
		PackedVector2Array(
			[
				house.position + Vector2(-8, 76),
				house.position + Vector2(house.size.x / 2.0, 0),
				house.position + Vector2(house.size.x + 8, 76),
			]
		),
		Color("e8674f")
	)
	draw_rect(Rect2(house.position + Vector2(house.size.x / 2.0 - 18, house.size.y - 62), Vector2(36, 54)), Color("8a5a34"))
	draw_rect(Rect2(house.position + Vector2(34, 96), Vector2(40, 34)), Color("bfe3f0"))
