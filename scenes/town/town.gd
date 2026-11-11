class_name Town
extends Biome
## The town: three houses with yards, and an adopter outside each. Animals
## that came along in the wagon wait in it; adopted ones live in the yards.

## Top-left cell of each house, in the order of GameState.ADOPTER_IDS.
@export var house_cells: Array[Vector2i] = [Vector2i(1, 1), Vector2i(8, 1), Vector2i(15, 1)]
@export var house_size: Vector2i = Vector2i(4, 3)
## Rows of yard below each house.
@export var yard_rows: int = 3
@export var board_cell: Vector2i = Vector2i(17, 10)

var _adopters: Dictionary[String, AdopterData] = {}


func _ready() -> void:
	super._ready()
	var ids: Array[String] = GameState.ADOPTER_IDS
	for i: int in mini(ids.size(), house_cells.size()):
		var adopter: AdopterData = GameState.adopter_by_id(ids[i])
		_adopters[ids[i]] = adopter
		var house: Rect2i = Rect2i(house_cells[i], house_size)
		for y: int in range(house.position.y, house.end.y):
			for x: int in range(house.position.x, house.end.x):
				grid.set_point_solid(Vector2i(x, y), true)
		# The adopter waits at the front of the yard.
		var spot: Vector2i = Vector2i(house.position.x + house.size.x / 2, house.end.y + yard_rows)
		grid.set_point_solid(spot, true)
		var person: Adopter = Adopter.new()
		person.setup(adopter, cell_to_world(spot) + Vector2(0, CELL * 0.3))
		entities.add_child(person)
	grid.set_point_solid(board_cell, true)
	var board: NoticeBoard = NoticeBoard.new()
	board.position = cell_to_world(board_cell) + Vector2(0, CELL * 0.3)
	entities.add_child(board)
	for record: Dictionary in GameState.animals_with_status(&"adopted"):
		_add_yard_pet(record)
	_seat_travellers()
	Events.adoption_completed.connect(_on_adoption_completed)


## Everyone who rode along sits in the wagon until they find a home.
func _seat_travellers() -> void:
	if wagon == null:
		return
	for uid: String in GameState.travelling:
		var record: Dictionary = GameState.animals[uid]
		var species: SpeciesData = GameState.species_by_id(record.species_id)
		var visual: Node2D = species.visual_scene.instantiate()
		visual.name = "Traveller_" + uid
		visual.scale = Vector2.ONE * species.visual_scale
		entities.add_child(visual)
		visual.global_position = wagon.global_position
		visual.call(&"set_species", species)
		GameState.dress(visual, record)
		visual.call(&"set_healing", 1.0)
		visual.call(&"play", &"idle")
		wagon.seat(visual, false)


func _on_adoption_completed(animal_uid: String, _adopter_id: StringName, _grade: int) -> void:
	if wagon:
		var traveller: Node2D = wagon.get_node_or_null("Traveller_" + animal_uid)
		if traveller:
			wagon.unseat(traveller)
			traveller.queue_free()
	_add_yard_pet(GameState.animals[animal_uid])


func _add_yard_pet(record: Dictionary) -> void:
	var index: int = GameState.ADOPTER_IDS.find(String(record.adopter_id))
	if index < 0 or index >= house_cells.size():
		return
	# Count who already lives there, to find the next free patch of grass.
	var living_here: int = 0
	for node: Node in entities.get_children():
		var pet: YardPet = node as YardPet
		if pet and pet.record.adopter_id == record.adopter_id:
			living_here += 1
	var yard: Rect2 = _yard_rect(index)
	var columns: int = 4
	var slot: Vector2 = Vector2(
		(living_here % columns + 0.5) / columns + (0.08 if (living_here / columns) % 2 == 1 else 0.0),
		0.38 + 0.3 * ((living_here / columns) % 2) + 0.06 * (living_here % 2)
	)
	var pet: YardPet = YardPet.new()
	pet.setup(record, yard.position + yard.size * slot)
	entities.add_child(pet)


func _yard_rect(index: int) -> Rect2:
	var cell: Vector2i = house_cells[index] + Vector2i(0, house_size.y)
	return Rect2(Vector2(cell * CELL), Vector2(house_size.x, yard_rows - 0.4) * CELL)


func _draw() -> void:
	super._draw()
	# A lane running past the yards.
	var lane_y: float = (house_cells[0].y + house_size.y + yard_rows + 1) * CELL
	draw_rect(Rect2(0, lane_y, size_cells.x * CELL, CELL * 1.5), Color("e3d3a6"))
	var ids: Array[String] = GameState.ADOPTER_IDS
	for i: int in mini(ids.size(), house_cells.size()):
		var adopter: AdopterData = _adopters.get(ids[i]) as AdopterData
		if adopter == null:
			continue
		var yard: Rect2 = _yard_rect(i)
		draw_rect(yard, Color("a9db7c"))
		var post: Color = Color("f4efe4")
		var gate_x: float = yard.position.x + yard.size.x / 2.0
		for x: float in range(int(yard.position.x), int(yard.end.x) + 1, 32):
			if absf(x - gate_x) > 40.0:
				draw_rect(Rect2(x - 3, yard.end.y - 16, 6, 18), post)
		for y: float in range(int(yard.position.y), int(yard.end.y) + 1, 32):
			draw_rect(Rect2(yard.position.x - 3, y - 16, 6, 18), post)
			draw_rect(Rect2(yard.end.x - 3, y - 16, 6, 18), post)
		draw_rect(Rect2(yard.position.x, yard.end.y - 10, yard.size.x / 2.0 - 40.0, 4), post)
		draw_rect(Rect2(gate_x + 40.0, yard.end.y - 10, yard.size.x / 2.0 - 40.0, 4), post)
		_draw_house(Rect2(Vector2(house_cells[i] * CELL), Vector2(house_size * CELL)), adopter)


func _draw_house(house: Rect2, adopter: AdopterData) -> void:
	var mid: float = house.position.x + house.size.x / 2.0
	if adopter.id == &"keeper":
		# A striped lighthouse.
		var tower: Rect2 = Rect2(mid - 46, house.position.y - 40, 92, house.size.y + 34)
		draw_rect(tower, adopter.house_color)
		for band: int in 3:
			draw_rect(Rect2(tower.position.x, tower.position.y + 30 + band * 64, tower.size.x, 28), adopter.roof_color)
		draw_rect(Rect2(mid - 54, tower.position.y - 8, 108, 12), Color("47606a"))
		draw_rect(Rect2(mid - 30, tower.position.y - 40, 60, 34), Color("ffe27a"))
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(mid - 40, tower.position.y - 40), Vector2(mid, tower.position.y - 72),
				Vector2(mid + 40, tower.position.y - 40),
			]),
			adopter.roof_color
		)
		draw_rect(Rect2(mid - 16, tower.end.y - 50, 32, 50), Color("8a5a34"))
		return
	draw_rect(Rect2(house.position + Vector2(8, 70), house.size - Vector2(16, 76)), adopter.house_color)
	draw_colored_polygon(
		PackedVector2Array([
			house.position + Vector2(-8, 76), Vector2(mid, house.position.y),
			house.position + Vector2(house.size.x + 8, 76),
		]),
		adopter.roof_color
	)
	draw_rect(Rect2(mid - 18, house.end.y - 60, 36, 54), Color("8a5a34"))
	draw_rect(Rect2(house.position + Vector2(34, 96), Vector2(40, 34)), Color("bfe3f0"))
	var sign_at: Vector2 = Vector2(house.end.x - 54, house.position.y + 112)
	draw_circle(sign_at, 22.0, Color("fffaf0"))
	if adopter.id == &"baker":
		# A loaf of bread.
		draw_set_transform(sign_at, 0.0, Vector2(1.0, 0.65))
		draw_circle(Vector2.ZERO, 16.0, Color("d9963f"))
		draw_set_transform(Vector2.ZERO)
		for x: float in [-7.0, 0.0, 7.0]:
			draw_line(sign_at + Vector2(x - 2, -5), sign_at + Vector2(x + 2, 5), Color("f6d79a"), 2.5, true)
	else:
		# A flower.
		for p: int in 6:
			draw_circle(sign_at + Vector2.RIGHT.rotated(TAU * p / 6.0) * 9.0, 6.5, Color("ff8fb0"))
		draw_circle(sign_at, 6.0, Color("ffd23f"))
