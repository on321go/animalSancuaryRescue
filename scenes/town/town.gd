class_name Town
extends Node2D
## The town: one part of the island. House lots along two streets, with an
## adopter outside the ones that are lived in, and the lighthouse out on the
## point. Adopted animals live in their family's yard. Cells are map cells.

## Top-left cell of each adopter's house, in the order of GameState.ADOPTER_IDS.
@export var house_cells: Array[Vector2i] = [Vector2i(255, 77), Vector2i(261, 77), Vector2i(322, 62)]
## Lots with a house but nobody adopting yet: townsfolk to come.
@export var empty_lots: Array[Vector2i] = [
	Vector2i(267, 77), Vector2i(255, 85), Vector2i(261, 85), Vector2i(267, 85),
]
@export var house_size: Vector2i = Vector2i(4, 3)
## Rows of yard below each house.
@export var yard_rows: int = 3
@export var board_cell: Vector2i = Vector2i(254, 90)
@export var home_sign_cell: Vector2i = Vector2i(252, 90)
@export var shop_cell: Vector2i = Vector2i(255, 93)
## The built-up part, for hiding the wild-animal actions.
@export var streets_rect: Rect2i = Island.TOWN_STREETS

var _biome: Biome
var _adopters: Dictionary[String, AdopterData] = {}


func setup(biome: Biome) -> void:
	_biome = biome
	var ids: Array[String] = GameState.ADOPTER_IDS
	for i: int in mini(ids.size(), house_cells.size()):
		var adopter: AdopterData = GameState.adopter_by_id(ids[i])
		_adopters[ids[i]] = adopter
		_block_house(house_cells[i])
		# The adopter waits at the front of the yard.
		var spot: Vector2i = house_cells[i] + Vector2i(house_size.x / 2, house_size.y + yard_rows)
		biome.grid.set_point_solid(spot, true)
		var person: Adopter = Adopter.new()
		person.setup(adopter, biome.cell_to_world(spot) + Vector2(0, Biome.CELL * 0.3))
		biome.entities.add_child(person)
		# Someone lives here, so there is a light on at night. The lighthouse
		# lamp reaches much further than a window.
		var house: Vector2 = Vector2(house_cells[i] * Biome.CELL)
		if adopter.id == &"keeper":
			add_child(Glow.make(house + Vector2(house_size.x * Biome.CELL / 2.0, -63), 520.0, 1.2))
		else:
			add_child(Glow.make(house + Vector2(54, 113), 210.0))
	for lot: Vector2i in empty_lots:
		_block_house(lot)
	_stand(NoticeBoard.new(), board_cell)
	var home_sign: Signpost = Signpost.new()
	home_sign.destination = &"home"
	_stand(home_sign, home_sign_cell)
	_stand(PlanShop.new(), shop_cell)
	add_child(Glow.make(Vector2(shop_cell * Biome.CELL) + Vector2(32, -10), 170.0))
	for record: Dictionary in GameState.animals_with_status(&"adopted"):
		_add_yard_pet(record)
	Events.adoption_completed.connect(_on_adoption_completed)


func contains(world_pos: Vector2) -> bool:
	if Rect2(streets_rect.position * Biome.CELL, streets_rect.size * Biome.CELL).has_point(world_pos):
		return true
	# The lighthouse and its yard.
	var lot: Rect2i = Rect2i(house_cells[house_cells.size() - 1], house_size + Vector2i(0, yard_rows + 1))
	return Rect2(lot.position * Biome.CELL, lot.size * Biome.CELL).has_point(world_pos)


func _block_house(cell: Vector2i) -> void:
	for y: int in range(cell.y, cell.y + house_size.y):
		for x: int in range(cell.x, cell.x + house_size.x):
			_biome.grid.set_point_solid(Vector2i(x, y), true)


func _stand(prop: Node2D, cell: Vector2i) -> void:
	_biome.grid.set_point_solid(cell, true)
	prop.position = _biome.cell_to_world(cell) + Vector2(0, Biome.CELL * 0.3)
	_biome.entities.add_child(prop)


func _on_adoption_completed(animal_uid: String, _adopter_id: StringName, _grade: int) -> void:
	_add_yard_pet(GameState.animals[animal_uid])


func _add_yard_pet(record: Dictionary) -> void:
	var index: int = GameState.ADOPTER_IDS.find(String(record.adopter_id))
	if index < 0 or index >= house_cells.size():
		return
	# Count who already lives there, to find the next free patch of grass.
	var living_here: int = 0
	for node: Node in _biome.entities.get_children():
		var other: YardPet = node as YardPet
		if other and other.record.adopter_id == record.adopter_id:
			living_here += 1
	var yard: Rect2 = _yard_rect(house_cells[index])
	var columns: int = 4
	var slot: Vector2 = Vector2(
		(living_here % columns + 0.5) / columns + (0.08 if (living_here / columns) % 2 == 1 else 0.0),
		0.38 + 0.3 * ((living_here / columns) % 2) + 0.06 * (living_here % 2)
	)
	var pet: YardPet = YardPet.new()
	pet.setup(record, yard.position + yard.size * slot)
	_biome.entities.add_child(pet)


func _yard_rect(house_cell: Vector2i) -> Rect2:
	var cell: Vector2i = house_cell + Vector2i(0, house_size.y)
	return Rect2(Vector2(cell * Biome.CELL), Vector2(house_size.x, yard_rows - 0.4) * Biome.CELL)


func _draw() -> void:
	var ids: Array[String] = GameState.ADOPTER_IDS
	for i: int in mini(ids.size(), house_cells.size()):
		var adopter: AdopterData = _adopters.get(ids[i]) as AdopterData
		if adopter == null:
			continue
		_draw_yard(house_cells[i], Color("a9db7c"))
		var house: Rect2 = Rect2(Vector2(house_cells[i] * Biome.CELL), Vector2(house_size * Biome.CELL))
		if adopter.id == &"keeper":
			_draw_lighthouse(house, adopter)
		else:
			_draw_house(house, adopter.house_color, adopter.roof_color)
			_draw_emblem(house, adopter)
	# Homes waiting for townsfolk: quieter colours, an empty yard.
	var walls: Array[Color] = [Color("e9e4d8"), Color("e3e8ee"), Color("ece2e2"), Color("e2eadf")]
	var roofs: Array[Color] = [Color("a89a8c"), Color("8f9bb0"), Color("b39a9a"), Color("93a890")]
	for i: int in empty_lots.size():
		_draw_yard(empty_lots[i], Color("b4dc92"))
		_draw_house(
			Rect2(Vector2(empty_lots[i] * Biome.CELL), Vector2(house_size * Biome.CELL)),
			walls[i % walls.size()], roofs[i % roofs.size()]
		)


func _draw_yard(house_cell: Vector2i, grass: Color) -> void:
	var yard: Rect2 = _yard_rect(house_cell)
	draw_rect(yard, grass)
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


func _draw_house(house: Rect2, wall: Color, roof: Color) -> void:
	var mid: float = house.position.x + house.size.x / 2.0
	draw_rect(Rect2(house.position + Vector2(8, 70), house.size - Vector2(16, 76)), wall)
	draw_colored_polygon(
		PackedVector2Array([
			house.position + Vector2(-8, 76), Vector2(mid, house.position.y),
			house.position + Vector2(house.size.x + 8, 76),
		]),
		roof
	)
	draw_rect(Rect2(mid - 18, house.end.y - 60, 36, 54), Color("8a5a34"))
	draw_rect(Rect2(house.position + Vector2(34, 96), Vector2(40, 34)), Color("bfe3f0"))


func _draw_emblem(house: Rect2, adopter: AdopterData) -> void:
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


## A striped lighthouse.
func _draw_lighthouse(house: Rect2, adopter: AdopterData) -> void:
	var mid: float = house.position.x + house.size.x / 2.0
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
