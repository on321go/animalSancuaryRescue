class_name Sanctuary
extends Node2D
## Home base: one part of the island. Rescued animals rest here in the pen
## while they heal. It draws its own ground features and puts its props and
## residents into the map it belongs to. Cells below are relative to `origin`.

@export var size_cells: Vector2i = Vector2i(20, 15)
## Cells covered by the first pen, and the beds inside it.
@export var pen_rect: Rect2i = Rect2i(2, 2, 7, 4)
## Two rows with a clear row between, so the need bubbles of the back row
## do not cover the front. The first three are the original beds, in order.
@export var bed_cells: Array[Vector2i] = [
	Vector2i(3, 2), Vector2i(5, 4), Vector2i(7, 2), Vector2i(5, 2), Vector2i(3, 4), Vector2i(7, 4),
]
## Where animals wait if every bed is taken, so none is ever lost.
@export var overflow_cells: Array[Vector2i] = [
	Vector2i(3, 8), Vector2i(5, 8), Vector2i(7, 8), Vector2i(9, 8),
]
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
## Cells nothing may be built on: the spots people stand on to use things.
var _reserved: Dictionary[Vector2i, bool] = {}
## Reserved cells that must stay reachable on foot.
var _keys: Array[Vector2i] = []
var _pieces: Dictionary[Vector2i, BuiltPiece] = {}
## Build mode's markings: where things can go, what is picked, a refusal.
var _overlay: Node2D
var _build_view: bool = false
var _open_cells: Array[Vector2i] = []
var _picked: Vector2i = Vector2i(-1, -1)
var _refused: Vector2i = Vector2i(-1, -1)
var _refused_time: float = 0.0


## Build the sanctuary into a map, with its top-left corner at a cell.
func setup(biome: Biome, at: Vector2i) -> void:
	_biome = biome
	origin = at
	add_to_group(&"sanctuary")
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
	var door_cell: Vector2i = Vector2i(cottage_rect.position.x + cottage_rect.size.x / 2, cottage_rect.end.y)
	for dx: int in [-1, 0]:
		_reserved[door_cell + Vector2i(dx, 0)] = true
	_keys.append(door_cell)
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
	for cell: Vector2i in bed_cells + overflow_cells:
		_reserved[cell] = true
	_overlay = Node2D.new()
	_overlay.z_index = 20
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	for piece: Dictionary in GameState.placed.duplicate():
		var cell: Vector2i = Vector2i(int(piece.x), int(piece.y))
		if _reserved.has(cell):
			# The sanctuary has since claimed this spot: hand the materials back.
			GameState.unbuild(cell)
			continue
		_add_piece(StringName(piece.id), cell)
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


# --- Building ---------------------------------------------------------------


func cell_at(world_pos: Vector2) -> Vector2i:
	return _biome.world_to_cell(world_pos) - origin


## Switch build mode's markings on or off.
func set_build_view(on: bool) -> void:
	_build_view = on
	_picked = Vector2i(-1, -1)
	_refresh_open_cells()


## Mark the built thing that is picked up, or none with (-1, -1).
func pick(cell: Vector2i) -> void:
	_picked = cell
	_overlay.queue_redraw()


func has_piece(cell: Vector2i) -> bool:
	return _pieces.has(cell)


## Whether something could be built on a cell: sanctuary grass with nothing
## on it, away from the pen and from the spots people stand on.
func can_build_at(cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, size_cells).has_point(cell):
		return false
	if _reserved.has(cell) or _pieces.has(cell) or pen_rect.grow(1).has_point(cell):
		return false
	var at: Vector2i = origin + cell
	if not _biome.is_walkable(at):
		return false
	var island: Island = _biome as Island
	if island and island.terrain_at(at) != Island.Terrain.HOME:
		return false
	if _biome.world_to_cell(_biome.player.position) == at:
		return false
	return _biome.wagon == null or _biome.world_to_cell(_biome.wagon.position) != at


## Build something on a cell. Returns "ok", "no" (not a free spot), "poor"
## (the shed cannot pay) or "walled" (it would cut off somewhere needed).
func try_build(buildable_id: StringName, cell: Vector2i) -> StringName:
	var data: BuildableData = GameState.buildable_by_id(buildable_id)
	var result: StringName = &"ok"
	if data == null or not can_build_at(cell):
		result = &"no"
	elif not BuildRules.can_afford(data.cost_materials, GameState.shed):
		result = &"poor"
	elif data.blocks and not _stays_open(cell):
		result = &"walled"
	if result != &"ok":
		_refuse(cell)
		return result
	GameState.build(buildable_id, cell)
	_add_piece(buildable_id, cell)
	_refresh_open_cells()
	return result


## Move something already built to a free cell, at no cost.
func try_move(from: Vector2i, to: Vector2i) -> StringName:
	var piece: BuiltPiece = _pieces.get(from)
	if piece == null or not can_build_at(to):
		_refuse(to)
		return &"no"
	var id: StringName = piece.data.id
	_remove_piece(from)
	if piece.data.blocks and not _stays_open(to):
		_add_piece(id, from)
		_refuse(to)
		return &"walled"
	GameState.move_built(from, to)
	_add_piece(id, to)
	_refresh_open_cells()
	return &"ok"


## Take something away; its materials go back into the shed.
func remove_built(cell: Vector2i) -> void:
	if not _pieces.has(cell):
		return
	GameState.unbuild(cell)
	_remove_piece(cell)
	_refresh_open_cells()


func _add_piece(buildable_id: StringName, cell: Vector2i) -> void:
	var data: BuildableData = GameState.buildable_by_id(buildable_id)
	if data == null:
		return
	var piece: BuiltPiece = BuiltPiece.new()
	piece.data = data
	_pieces[cell] = piece
	if data.blocks:
		# Stands up, so it sorts with everyone walking round it.
		_biome.grid.set_point_solid(origin + cell, true)
		piece.position = _biome.cell_to_world(origin + cell) + Vector2(0, Biome.CELL * 0.3)
		_biome.entities.add_child(piece)
	else:
		# Lies flat on the ground, under everything.
		piece.position = (Vector2(cell) + Vector2(0.5, 0.5)) * Biome.CELL
		add_child(piece)
		move_child(piece, 0)


func _remove_piece(cell: Vector2i) -> void:
	var piece: BuiltPiece = _pieces[cell]
	_pieces.erase(cell)
	if piece.data.blocks:
		_biome.grid.set_point_solid(origin + cell, false)
	piece.queue_free()


## Whether every spot that matters can still be walked to with a cell blocked.
func _stays_open(cell: Vector2i) -> bool:
	var grid: AStarGrid2D = _biome.grid
	var from: Vector2i = _biome.world_to_cell(_biome.player.position)
	grid.set_point_solid(origin + cell, true)
	var open: bool = true
	for key: Vector2i in _keys:
		if origin + key != from and grid.get_id_path(from, origin + key).is_empty():
			open = false
			break
	grid.set_point_solid(origin + cell, false)
	return open


func _refuse(cell: Vector2i) -> void:
	_refused = cell
	_refused_time = 0.45


func _refresh_open_cells() -> void:
	_open_cells.clear()
	if _build_view:
		for y: int in size_cells.y:
			for x: int in size_cells.x:
				if can_build_at(Vector2i(x, y)):
					_open_cells.append(Vector2i(x, y))
	_overlay.queue_redraw()


func _process(delta: float) -> void:
	if _refused_time > 0.0:
		_refused_time -= delta
		_overlay.queue_redraw()


func _draw_overlay() -> void:
	if not _build_view:
		return
	var cell_size: float = Biome.CELL
	var spot: StyleBoxFlat = StyleBoxFlat.new()
	spot.bg_color = Color(1, 1, 1, 0.22)
	spot.border_color = Color(1, 1, 1, 0.6)
	spot.set_border_width_all(2)
	spot.set_corner_radius_all(12)
	for cell: Vector2i in _open_cells:
		_overlay.draw_style_box(spot, Rect2(Vector2(cell) * cell_size + Vector2(4, 4), Vector2(cell_size - 8, cell_size - 8)))
	if _pieces.has(_picked):
		var ring: StyleBoxFlat = StyleBoxFlat.new()
		ring.bg_color = Color(1, 0.82, 0.25, 0.25)
		ring.border_color = Color("ffd23f")
		ring.set_border_width_all(5)
		ring.set_corner_radius_all(12)
		_overlay.draw_style_box(ring, Rect2(Vector2(_picked) * cell_size, Vector2(cell_size, cell_size)))
	if _refused_time > 0.0:
		_overlay.draw_rect(
			Rect2(Vector2(_refused) * cell_size + Vector2(4, 4), Vector2(cell_size - 8, cell_size - 8)),
			Color(0.91, 0.34, 0.31, 0.6 * _refused_time / 0.45)
		)


## Put a prop on a cell and block that cell for walking. The cell below it,
## where people stand to use it, is kept clear and reachable.
func _stand(prop: Node2D, cell: Vector2i) -> void:
	for beside: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		_reserved[cell + beside] = true
	_keys.append(cell + Vector2i.DOWN)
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
