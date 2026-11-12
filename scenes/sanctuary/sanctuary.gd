class_name Sanctuary
extends Node2D
## Home base: one part of the island. Rescued animals rest here in the pen
## while they heal. It draws its own ground features and puts its props and
## residents into the map it belongs to. Cells below are relative to `origin`.

@export var size_cells: Vector2i = Vector2i(20, 15)
## Cells covered by the first pen, and the beds inside it.
@export var pen_rect: Rect2i = Rect2i(2, 2, 7, 4)
@export var bed_cells: Array[Vector2i] = [Vector2i(3, 3), Vector2i(5, 4), Vector2i(7, 3)]
## Where animals wait if every bed is taken, so none is ever lost.
@export var overflow_cells: Array[Vector2i] = [Vector2i(3, 8), Vector2i(5, 8), Vector2i(7, 8)]
@export var cottage_rect: Rect2i = Rect2i(12, 1, 4, 3)
@export var meadow_sign_cell: Vector2i = Vector2i(1, 7)
@export var town_sign_cell: Vector2i = Vector2i(18, 7)
@export var board_cell: Vector2i = Vector2i(10, 4)
@export var mailbox_cell: Vector2i = Vector2i(16, 4)
@export var shed_cell: Vector2i = Vector2i(12, 8)

## Top-left cell of the sanctuary on the map.
var origin: Vector2i

var _biome: Biome
## Uid of the animal in each bed or waiting spot ("" = free).
var _spots: Array[String] = []


## Build the sanctuary into a map, with its top-left corner at a cell.
func setup(biome: Biome, at: Vector2i) -> void:
	_biome = biome
	origin = at
	position = Vector2(at * Biome.CELL)
	for y: int in range(cottage_rect.position.y, cottage_rect.end.y):
		for x: int in range(cottage_rect.position.x, cottage_rect.end.x):
			biome.grid.set_point_solid(origin + Vector2i(x, y), true)
	# The way to bed: the cottage door.
	var door: BedDoor = BedDoor.new()
	door.position = position + Vector2(
		(cottage_rect.position.x + cottage_rect.size.x / 2.0) * Biome.CELL,
		cottage_rect.end.y * Biome.CELL + 6.0
	)
	biome.entities.add_child(door)
	# Fast travel, the board of wishes, and the post.
	var meadow_sign: Signpost = Signpost.new()
	meadow_sign.destination = &"meadow"
	_stand(meadow_sign, meadow_sign_cell)
	var town_sign: Signpost = Signpost.new()
	town_sign.destination = &"town"
	_stand(town_sign, town_sign_cell)
	_stand(NoticeBoard.new(), board_cell)
	_stand(Mailbox.new(), mailbox_cell)
	_stand(SupplyShed.new(), shed_cell)
	# Everyone is home: nobody is left sitting in the wagon.
	GameState.travelling.clear()
	_spots.resize(bed_cells.size() + overflow_cells.size())
	_spots.fill("")
	# In rescue order, so every animal keeps the same bed from day to day.
	for record: Dictionary in GameState.animals.values():
		if record.status == "healing" or record.status == "ready":
			_add_resident(record)
	Events.adoption_completed.connect(_on_adoption_completed)


func rect_world() -> Rect2:
	return Rect2(position, Vector2(size_cells * Biome.CELL))


func contains(world_pos: Vector2) -> bool:
	return rect_world().has_point(world_pos)


## A newly rescued animal gets out where it is and hops to its bed.
func welcome(record: Dictionary, from_world: Vector2) -> void:
	var resident: Resident = _add_resident(record)
	if resident:
		resident.arrive_from(from_world)


func _add_resident(record: Dictionary) -> Resident:
	var index: int = _spots.find("")
	if index < 0:
		return null
	_spots[index] = record.uid
	var cells: Array[Vector2i] = bed_cells + overflow_cells
	var roam: Rect2 = Rect2(position + Vector2(pen_rect.position * Biome.CELL), pen_rect.size * Biome.CELL)
	var resident: Resident = Resident.new()
	resident.setup(record, _biome.cell_to_world(origin + cells[index]) + Vector2(0, 10), roam)
	_biome.entities.add_child(resident)
	return resident


func _on_adoption_completed(animal_uid: String, _adopter_id: StringName, _grade: int) -> void:
	var index: int = _spots.find(animal_uid)
	if index >= 0:
		_spots[index] = ""


## Put a prop on a cell and block that cell for walking.
func _stand(prop: Node2D, cell: Vector2i) -> void:
	_biome.grid.set_point_solid(origin + cell, true)
	prop.position = _biome.cell_to_world(origin + cell) + Vector2(0, Biome.CELL * 0.3)
	_biome.entities.add_child(prop)


func _draw() -> void:
	var cell_size: float = Biome.CELL
	# Pen floor, beds and fence.
	var pen: Rect2 = Rect2(pen_rect.position * cell_size, pen_rect.size * cell_size)
	draw_rect(pen, Color("e7d9a8"))
	for cell: Vector2i in bed_cells:
		var c: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5)) * cell_size + Vector2(0, 8)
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
	# The player's cottage.
	var house: Rect2 = Rect2(cottage_rect.position * cell_size, cottage_rect.size * cell_size)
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
