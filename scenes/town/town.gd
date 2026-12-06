class_name Town
extends Node2D
## The town: one part of the island. Fifteen lots, five across and three
## down: homes, with an adopter outside the ones that are lived in, a cottage
## for sale, the shop's hall and the square with its well; and the lighthouse
## out on the point. Adopted animals live in their family's yard. Cells are map cells.

## Top-left cell of each adopter's house, in the order of GameState.ADOPTER_IDS.
@export var house_cells: Array[Vector2i] = [
	Vector2i(255, 77), Vector2i(261, 77), Vector2i(322, 62), Vector2i(267, 77), Vector2i(261, 93),
	Vector2i(273, 85), Vector2i(273, 77), Vector2i(255, 85),
]
## Lots with a house but nobody adopting yet: townsfolk to come.
@export var empty_lots: Array[Vector2i] = [
	Vector2i(279, 77), Vector2i(279, 85), Vector2i(267, 93), Vector2i(273, 93), Vector2i(279, 93),
]
## The cottage for sale, one day the player's.
@export var for_sale_lot: Vector2i = Vector2i(255, 93)
## The yard cell in front of its door.
@export var home_door_cell: Vector2i = Vector2i(258, 97)
## The shop's hall. The shop is used at its door, below the hall.
@export var shop_lot: Vector2i = Vector2i(261, 85)
## A house and the fence in front fill a lot's top four rows; the yard is the
## two below.
@export var house_size: Vector2i = Vector2i(4, 4)
## Rows of yard below each house.
@export var yard_rows: int = 2
@export var board_cell: Vector2i = Vector2i(267, 89)
@export var well_cell: Vector2i = Vector2i(269, 87)
@export var home_sign_cell: Vector2i = Vector2i(252, 90)
@export var shop_cell: Vector2i = Vector2i(263, 89)
## Townsfolk with no home and no request, and the cell each stands on.
@export var strollers: Dictionary[StringName, Vector2i] = {&"cook": Vector2i(270, 87)}
## The built-up part, for hiding the wild-animal actions.
@export var streets_rect: Rect2i = Island.TOWN_STREETS
## The homes with a light in the window at night.
const LIT_HOMES: Array[String] = ["baker", "gardener"]
## Which picture each lot's home is, by its top-left cell.
const HOME_LOOK: Dictionary[Vector2i, StringName] = {
	Vector2i(255, 77): &"cottage_4", Vector2i(261, 77): &"farmhouse_2", Vector2i(267, 77): &"cottage_2",
	Vector2i(273, 77): &"cabin", Vector2i(279, 77): &"farmhouse_1",
	Vector2i(255, 85): &"farmhouse_0", Vector2i(273, 85): &"cottage_3", Vector2i(279, 85): &"cabin",
	Vector2i(255, 93): &"cottage_0", Vector2i(261, 93): &"farmhouse_3", Vector2i(267, 93): &"cottage_1",
	Vector2i(273, 93): &"farmhouse_0", Vector2i(279, 93): &"cottage_4",
}

## Homes with a light in the window at night, drawn on the picture itself
## (not a lamp: the island can only show so many lamps at once): everyone's
## but the lighthouse, the shop, and the player's home once it is theirs.
const LIT_PICTURE: Dictionary[String, StringName] = {
	"cottage": &"cottage_0_lit", "farmhouse": &"farmhouse_0_lit", "cabin": &"cabin_lit", "hall": &"hall_lit",
}
## Street lamps: on the north-west corner of each crossing.
const LAMP_CELLS: Array[Vector2i] = [
	Vector2i(259, 83), Vector2i(265, 83), Vector2i(271, 83), Vector2i(277, 83),
	Vector2i(259, 91), Vector2i(265, 91), Vector2i(271, 91), Vector2i(277, 91),
]

var _biome: Biome
## Things that show a light after dark, redrawn as the light changes.
var _glowing: Array[Node2D] = []
var _dark_drawn: float = -1.0
## Where the town's trees stand (birds sit in them) and its flowers grow
## (butterflies come to them); and the yard corners an animal may hide in.
var tree_spots: Array[Vector2] = []
var flower_cells: Array[Vector2i] = []
var hiding_cells: Array[Vector2i] = []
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
			_stand_home(house_cells[i], adopter, true)
			# Only the first homes have a lamp as well, to keep the number of lamps
			# on the island down: too many at once and some stop showing.
			if LIT_HOMES.has(ids[i]):
				add_child(Glow.make(house + Vector2(70, 190), 210.0))
	for lot: Vector2i in empty_lots:
		_block_house(lot)
		_stand_home(lot, null)
	_block_house(for_sale_lot)
	_stand_home(for_sale_lot, null, true)
	# Its sign in the yard, and its front door: both are tapped to buy it,
	# and once it is the player's the door leads inside.
	var island: Island = _biome as Island
	_stand(HomeSpot.make(HomeSpot.Kind.SIGN, island), for_sale_lot + Vector2i(0, house_size.y))
	var door: HomeSpot = HomeSpot.make(HomeSpot.Kind.DOOR, island)
	door.position = Vector2((home_door_cell.x + 0.5) * Biome.CELL + 14.0, home_door_cell.y * Biome.CELL + 2.0)
	_biome.entities.add_child(door)
	_block_house(shop_lot)
	var hall: Node2D = _stand_picture(&"hall", Vector2((shop_lot.x + house_size.x / 2.0) * Biome.CELL, (shop_lot.y + house_size.y) * Biome.CELL))
	hall.draw.connect(_draw_lit_windows.bind(hall, &"hall", shop_lot))
	_glowing.append(hall)
	_stand_picture(&"well", _biome.cell_to_world(well_cell) + Vector2(0, Biome.CELL * 0.4))
	_biome.grid.set_point_solid(well_cell, true)
	_stand(NoticeBoard.new(), board_cell)
	var home_sign: Signpost = Signpost.new()
	home_sign.destination = &"home"
	_stand(home_sign, home_sign_cell)
	# The hall is the shop: its door leads inside, where the plans are sold too.
	var shop_door: HomeSpot = HomeSpot.make(HomeSpot.Kind.SHOP_DOOR, island)
	shop_door.position = Vector2((shop_cell.x + 0.5) * Biome.CELL, shop_cell.y * Biome.CELL + 2.0)
	_biome.entities.add_child(shop_door)
	# The cook has no home yet: she stands at the well. (The elder keeps the shop.)
	for who: StringName in strollers:
		_stand(Townsperson.make(who), strollers[who])
	add_child(Glow.make(Vector2(shop_cell * Biome.CELL) + Vector2(32, -60), 200.0))
	_green()
	for record: Dictionary in GameState.animals_with_status(&"adopted"):
		_add_yard_pet(record)
	Events.adoption_completed.connect(_on_adoption_completed)


func contains(world_pos: Vector2) -> bool:
	if Rect2(streets_rect.position * Biome.CELL, streets_rect.size * Biome.CELL).has_point(world_pos):
		return true
	# The lighthouse and its yard.
	var lot: Rect2i = Rect2i(house_cells[GameState.ADOPTER_IDS.find("keeper")], house_size + Vector2i(0, yard_rows + 1))
	return Rect2(lot.position * Biome.CELL, lot.size * Biome.CELL).has_point(world_pos)


func _block_house(cell: Vector2i) -> void:
	for y: int in range(cell.y, cell.y + house_size.y):
		for x: int in range(cell.x, cell.x + house_size.x):
			_biome.grid.set_point_solid(Vector2i(x, y), true)


## A picture standing among the people and animals, in front of whatever is
## north of its foot and behind whatever is south of it.
func _stand_picture(piece: StringName, foot: Vector2) -> Node2D:
	var picture: Node2D = Node2D.new()
	picture.position = foot
	picture.draw.connect(func() -> void: PixelLook.draw(picture, piece, Vector2.ZERO, 0.0))
	_biome.entities.add_child(picture)
	return picture


## A lot's home, with its family's emblem by the door if someone lives
## there, and a light in its windows at night if `lit`.
func _stand_home(cell: Vector2i, adopter: AdopterData, lit: bool = false) -> void:
	var foot: Vector2 = Vector2((cell.x + house_size.x / 2.0) * Biome.CELL, (cell.y + house_size.y) * Biome.CELL)
	var look: StringName = HOME_LOOK.get(cell, &"cottage_0")
	var home: Node2D = _stand_picture(look, foot)
	if lit:
		home.draw.connect(_draw_lit_windows.bind(home, look, cell))
		_glowing.append(home)
	if adopter:
		# On a post in the yard, left of the gate.
		home.draw.connect(_draw_emblem.bind(home, Vector2(-92, 56), adopter))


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
		if adopter.id == &"keeper":
			_draw_lighthouse(Rect2(Vector2(house_cells[i] * Biome.CELL), Vector2(house_size.x, 3) * Biome.CELL), adopter)
		else:
			_draw_fence(house_cells[i])
	for lot: Vector2i in empty_lots:
		_draw_fence(lot)
	_draw_fence(for_sale_lot)


## A picket fence along the front of a yard, with a gap for the gate.
func _draw_fence(house_cell: Vector2i) -> void:
	var yard: Rect2 = _yard_rect(house_cell)
	var region: Rect2 = PixelThings.REGIONS[&"picket"]
	var run: float = 96.0
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for left: float in [yard.position.x, yard.end.x - run]:
		draw_texture_rect_region(
			PixelLook.sheet(), Rect2(left, yard.end.y - region.size.y + 4.0, run, region.size.y),
			Rect2(region.position, Vector2(run, region.size.y))
		)


func _draw_emblem(canvas: Node2D, sign_at: Vector2, adopter: AdopterData) -> void:
	canvas.draw_rect(Rect2(sign_at.x - 3, sign_at.y, 6, 44), Color("8a5a34"))
	canvas.draw_circle(sign_at, 22.0, Color("fffaf0"))
	var ink: Color = Color("3a2e2a")
	match adopter.id:
		&"baker":
			# A loaf of bread.
			canvas.draw_set_transform(sign_at, 0.0, Vector2(1.0, 0.65))
			canvas.draw_circle(Vector2.ZERO, 16.0, Color("d9963f"))
			canvas.draw_set_transform(Vector2.ZERO)
			for x: float in [-7.0, 0.0, 7.0]:
				canvas.draw_line(sign_at + Vector2(x - 2, -5), sign_at + Vector2(x + 2, 5), Color("f6d79a"), 2.5, true)
		&"librarian":
			# An open book.
			canvas.draw_rect(Rect2(sign_at + Vector2(-14, -9), Vector2(13, 18)), Color("5a8fd0"))
			canvas.draw_rect(Rect2(sign_at + Vector2(1, -9), Vector2(13, 18)), Color("5a8fd0"))
			canvas.draw_rect(Rect2(sign_at + Vector2(-11, -6), Vector2(9, 12)), Color.WHITE)
			canvas.draw_rect(Rect2(sign_at + Vector2(2, -6), Vector2(9, 12)), Color.WHITE)
		&"fisher":
			# A fish.
			canvas.draw_set_transform(sign_at + Vector2(-3, 0), 0.0, Vector2(1.0, 0.6))
			canvas.draw_circle(Vector2.ZERO, 12.0, Color("5aa9d6"))
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_colored_polygon(PackedVector2Array([sign_at + Vector2(7, 0), sign_at + Vector2(16, -8), sign_at + Vector2(16, 8)]), Color("5aa9d6"))
			canvas.draw_circle(sign_at + Vector2(-9, -2), 2.0, ink)
		&"teacher":
			# An apple.
			canvas.draw_circle(sign_at + Vector2(-4, 2), 9.0, Color("e8574f"))
			canvas.draw_circle(sign_at + Vector2(4, 2), 9.0, Color("e8574f"))
			canvas.draw_line(sign_at + Vector2(0, -6), sign_at + Vector2(2, -13), Color("8a5a34"), 3.0, true)
			canvas.draw_circle(sign_at + Vector2(7, -11), 4.0, Color("6fae4f"))
		&"carpenter":
			# A hammer.
			canvas.draw_line(sign_at + Vector2(-8, 12), sign_at + Vector2(6, -6), Color("b9895a"), 5.0, true)
			canvas.draw_set_transform(sign_at + Vector2(6, -7), -PI / 4.0)
			canvas.draw_rect(Rect2(-11, -6, 22, 11), Color("7d8790"))
			canvas.draw_set_transform(Vector2.ZERO)
		&"mailcarrier":
			# A letter.
			canvas.draw_rect(Rect2(sign_at + Vector2(-14, -9), Vector2(28, 18)), Color("f4e3c1"))
			canvas.draw_rect(Rect2(sign_at + Vector2(-14, -9), Vector2(28, 18)), Color("b9895a"), false, 2.0)
			canvas.draw_polyline(PackedVector2Array([sign_at + Vector2(-14, -9), sign_at + Vector2(0, 2), sign_at + Vector2(14, -9)]), Color("b9895a"), 2.0, true)
		_:
			# A flower.
			for p: int in 6:
				canvas.draw_circle(sign_at + Vector2.RIGHT.rotated(TAU * p / 6.0) * 9.0, 6.5, Color("ff8fb0"))
			canvas.draw_circle(sign_at, 6.0, Color("ffd23f"))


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


# --- Life in the town ---------------------------------------------------------


## Trees and bushes in the yards and the square, odds and ends about the
## shop, a bench, and lamps at the crossings. The same every day.
func _green() -> void:
	var lots: Array[Vector2i] = []
	lots.append_array(house_cells)
	lots.append_array(empty_lots)
	lots.append(for_sale_lot)
	var keeper: Vector2i = house_cells[GameState.ADOPTER_IDS.find("keeper")]
	for i: int in lots.size():
		var lot: Vector2i = lots[i]
		if lot == keeper:
			continue
		var back: int = lot.y + house_size.y
		# One front corner of each yard is where an animal may hide.
		hiding_cells.append(Vector2i(lot.x + 1, back + 1))
		if lot == for_sale_lot:
			# The sign and the door take the back corners here.
			_plant_bush(&"flower_bush_%d" % (i % 4), Vector2i(lot.x + 3, back + 1))
			continue
		# A tree in one back corner, an apple tree at every other home.
		var tree: StringName = &"apple_tree_%d" % (i % 2) if i % 2 == 0 else StringName("tree_%d" % (i % 3))
		_plant(tree, Vector2i(lot.x, back))
		tree_spots.append(_biome.cell_to_world(Vector2i(lot.x, back)) + Vector2(0, Biome.CELL * 0.3))
		# Something in the other: flowers, a bush, an apple bush.
		var other: StringName = [StringName("flower_bush_%d" % (i % 4)), StringName("bush_%d" % (i % 3)), &"apple_bush"][i % 3]
		if other == &"apple_bush":
			_plant(other, Vector2i(lot.x + 3, back))
		else:
			_plant_bush(other, Vector2i(lot.x + 3, back))
	# The gardener keeps a scarecrow.
	var garden: Vector2i = house_cells[GameState.ADOPTER_IDS.find("gardener")]
	_plant(&"scarecrow", Vector2i(garden.x + 3, garden.y + house_size.y + 1))
	_plant(&"carrot_crate", Vector2i(garden.x + 2, garden.y + house_size.y))
	# The square: trees in two corners, flowers, and a bench to sit on.
	var square: Rect2i = Island.TOWN_SQUARE
	for corner: Vector2i in [square.position, Vector2i(square.end.x - 1, square.position.y)]:
		_plant(&"apple_tree_0" if corner == square.position else &"tree_1", corner)
		tree_spots.append(_biome.cell_to_world(corner) + Vector2(0, Biome.CELL * 0.3))
	_plant_bush(&"flower_bush_1", square.end - Vector2i.ONE)
	_plant_bush(&"flower_bush_2", Vector2i(square.position.x, square.end.y - 1))
	_plant(&"park_bench", Vector2i(square.position.x + 1, square.end.y - 1), false, Vector2(Biome.CELL / 2.0, 0), 2)
	hiding_cells.append(Vector2i(square.position.x + 1, square.position.y + 3))
	# Outside the shop: what has just been delivered, and a table to rest at.
	var front: int = shop_lot.y + house_size.y
	_plant(&"crates", Vector2i(shop_lot.x, front))
	_plant(&"sacks", Vector2i(shop_lot.x + 3, front))
	_plant(&"street_barrel", Vector2i(shop_lot.x + 3, front + 1))
	_plant(&"cafe_table", Vector2i(shop_lot.x, front + 1))
	for cell: Vector2i in LAMP_CELLS:
		var lamp: Node2D = Node2D.new()
		lamp.draw.connect(_draw_lamp.bind(lamp))
		_stand(lamp, cell)
		_glowing.append(lamp)


## Grow a bush or a flowering bush on a cell: one an animal can hide in,
## as in the wild. `piece` is bush_0 to 2 or flower_bush_0 to 3.
func _plant_bush(piece: StringName, cell: Vector2i) -> void:
	var flowers: bool = String(piece).begins_with("flower_bush")
	var kinds: int = 4 if flowers else 3
	var bush: Obstacle = (_biome as Island).grow(Obstacle.Kind.FLOWER_BUSH if flowers else Obstacle.Kind.BUSH, (String(piece).to_int() + 0.5) / kinds, cell)
	bush.add_to_group(&"town_green")
	bush.set_meta(&"piece", piece)
	if flowers:
		flower_cells.append(cell)


## Stand a picture on a cell (or `wide` cells from it), which can then not be
## walked on. `flowers` marks it as somewhere butterflies come.
func _plant(piece: StringName, cell: Vector2i, flowers: bool = false, shift: Vector2 = Vector2.ZERO, wide: int = 1) -> void:
	var picture: Node2D = _stand_picture(piece, _biome.cell_to_world(cell) + Vector2(0, Biome.CELL * 0.3) + shift)
	picture.add_to_group(&"town_green")
	picture.set_meta(&"piece", piece)
	for dx: int in wide:
		_biome.grid.set_point_solid(cell + Vector2i(dx, 0), true)
	if flowers:
		flower_cells.append(cell)


## How much brighter than daylight a thing must be drawn to show as lit
## under tonight's darkness: the night dims everything by DayClock.light().
func _lit_colour(warm: Color, strength: float) -> Color:
	var night: Color = DayClock.light()
	var dark: float = clampf(DayClock.darkness() * 1.6, 0.0, 1.0)
	return Color(warm.r / maxf(night.r, 0.2), warm.g / maxf(night.g, 0.2), warm.b / maxf(night.b, 0.2), dark * strength)


## Is anyone home here tonight? Everyone's home but an empty one; the
## cottage for sale only once it is the player's.
func _someone_home(cell: Vector2i) -> bool:
	return cell != for_sale_lot or GameState.home_owned


func _draw_lit_windows(home: Node2D, look: StringName, cell: Vector2i) -> void:
	if DayClock.darkness() <= 0.0 or not _someone_home(cell):
		return
	var lit: StringName = LIT_PICTURE.get(String(look).split("_")[0], &"")
	if lit == &"":
		return
	var region: Rect2 = PixelThings.REGIONS[lit]
	home.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	home.draw_texture_rect_region(PixelLook.sheet(), Rect2(Vector2(-region.size.x / 2.0, -region.size.y).round(), region.size), region, _lit_colour(Color(1.0, 0.92, 0.7), 1.0))


## A street lamp: a post with a lantern. After dark the lantern shines and
## there is a pool of light on the ground under it.
func _draw_lamp(lamp: Node2D) -> void:
	var iron: Color = Color("3a3230")
	if DayClock.darkness() > 0.0:
		lamp.draw_set_transform(Vector2(0, -6), 0.0, Vector2(1.0, 0.5))
		for ring: int in 8:
			lamp.draw_circle(Vector2.ZERO, 126.0 - ring * 14.0, _lit_colour(Color(1.0, 0.86, 0.55), 0.045))
		lamp.draw_set_transform(Vector2.ZERO)
	lamp.draw_rect(Rect2(-8, -8, 16, 8), iron)
	lamp.draw_rect(Rect2(-3, -92, 6, 86), iron)
	lamp.draw_rect(Rect2(-12, -118, 24, 6), iron)
	lamp.draw_rect(Rect2(-9, -112, 18, 20), Color("f4e3c1"))
	lamp.draw_rect(Rect2(-9, -112, 18, 20), iron, false, 3.0)
	lamp.draw_rect(Rect2(-6, -124, 12, 6), iron)
	if DayClock.darkness() > 0.0:
		lamp.draw_rect(Rect2(-7, -110, 14, 16), _lit_colour(Color(1.0, 0.9, 0.55), 1.0))
		lamp.draw_circle(Vector2(0, -102), 26.0, _lit_colour(Color(1.0, 0.86, 0.5), 0.22))


func _process(_delta: float) -> void:
	var dark: float = DayClock.darkness()
	if absf(dark - _dark_drawn) < 0.01:
		return
	_dark_drawn = dark
	for thing: Node2D in _glowing:
		thing.queue_redraw()
