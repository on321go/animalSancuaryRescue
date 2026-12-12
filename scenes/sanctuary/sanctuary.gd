class_name Sanctuary
extends Node2D
## Home base: one part of the island. Rescued animals rest here in the pen
## while they heal. It draws its own ground features and puts its props and
## residents into the map it belongs to. Cells below are relative to `origin`.

@export var size_cells: Vector2i = Vector2i(20, 15)
## Where animals wait if every bed is taken, so none is ever lost.
@export var overflow_cells: Array[Vector2i] = [
	Vector2i(3, 8), Vector2i(5, 8), Vector2i(7, 8), Vector2i(9, 8),
]
## The sanctuary's building, a house with a barn joined on: seven cells
## wide, and the back row is under its roof.
@export var cottage_rect: Rect2i = Rect2i(12, 0, 7, 4)
## How far from the building's middle its two doors are, in its picture: the
## house's to the left and the barn's to the right.
const DOOR_SHIFT: float = -89.0
const BARN_SHIFT: float = 103.0
## How far from the building's middle the bell hangs: on the wall between
## the house's door and the barn's.
const BELL_SHIFT: float = 12.0
## The cell in front of the house door, on the map; and in front of the barn's.
var door_cell: Vector2i
var barn_cell: Vector2i
## The bell by the barn's doors.
var bell: BarnBell
var shovel: Shovel
## How far to the right of the barn's doors the shovel leans.
const SHOVEL_SHIFT: float = 76.0
## How many cells above the land owned the bear walks out of the woods.
const DEN_CELLS: int = 8
@export var meadow_sign_cell: Vector2i = Vector2i(1, 7)
@export var town_sign_cell: Vector2i = Vector2i(18, 7)
@export var board_cell: Vector2i = Vector2i(10, 4)
@export var mailbox_cell: Vector2i = Vector2i(12, 4)
@export var shed_cell: Vector2i = Vector2i(12, 8)
## The keepsake's post: beside the gate, where the road leaves for town.
@export var keepsake_cell: Vector2i = Vector2i(19, 8)
## The Farm sign: on the near edge of the first field, north of the hedge.
@export var farm_sign_cell: Vector2i = Vector2i(9, -1)
## The pal space: where the animals the player keeps as pals live. Across
## the road from the cottage. Nothing can be built on it.
@export var pal_rect: Rect2i = Rect2i(15, 13, 5, 2)

## Top-left cell of the sanctuary on the map.
var origin: Vector2i

var _biome: Biome
## Uid of the animal on each waiting spot ("" = free).
var _spots: Array[String] = []
## The thing the glowing spots are for, and whether only free beds glow
## (choosing a bed for an animal).
var _spots_for: BuildableData
var _beds_only: bool = false
## Cells nothing may be built on: the spots people stand on to use things.
var _reserved: Dictionary[Vector2i, bool] = {}
## Reserved cells that must stay reachable on foot.
var _keys: Array[Vector2i] = []
var _pieces: Dictionary[Vector2i, BuiltPiece] = {}
## The node of each built pen, in the order of GameState.pens.
var _pen_nodes: Array[BuiltPiece] = []
## The picked-up pen's place in GameState.pens, or -1.
var _picked_pen: int = -1
## The see-through pen shown before one is built or moved: what kind, the
## cell it is centred on, and whether it fits there.
var _ghost: BuildableData
var _ghost_centre: Vector2i
var _ghost_fits: bool = false
var _land_sign: LandSign
var _keepsake: Keepsake
var _farm_sign: FarmSign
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
	# A morning: a bear that was out last night has gone.
	GameState.end_bear_visit()
	origin = at
	add_to_group(&"sanctuary")
	position = Vector2(at * Biome.CELL)
	for y: int in range(cottage_rect.position.y, cottage_rect.end.y):
		for x: int in range(cottage_rect.position.x, cottage_rect.end.x):
			biome.grid.set_point_solid(origin + Vector2i(x, y), true)
	# The building's picture stands among everyone, so its roof is in front
	# of whoever walks behind it. The house's door leads into the player's
	# room (HomeRoom.SANCTUARY), where the bed is; the barn's doors lead into
	# the barn (HomeRoom.BARN), and the bell between them calls the animals in.
	var foot: Vector2 = position + Vector2((cottage_rect.position.x + cottage_rect.size.x / 2.0) * Biome.CELL, cottage_rect.end.y * Biome.CELL)
	var home: Node2D = Node2D.new()
	home.position = foot
	home.draw.connect(func() -> void: PixelLook.draw(home, &"sanctuary", Vector2.ZERO, 0.0))
	biome.entities.add_child(home)
	var door: HomeSpot = HomeSpot.make(HomeSpot.Kind.SANCTUARY_DOOR, biome as Island)
	door.position = foot + Vector2(DOOR_SHIFT, 6.0)
	biome.entities.add_child(door)
	var door_cell: Vector2i = Vector2i(floori((foot.x - position.x + DOOR_SHIFT) / Biome.CELL), cottage_rect.end.y)
	var barn_cell: Vector2i = Vector2i(floori((foot.x - position.x + BARN_SHIFT) / Biome.CELL), cottage_rect.end.y)
	var barn_door: HomeSpot = HomeSpot.make(HomeSpot.Kind.BARN_DOOR, biome as Island)
	barn_door.position = foot + Vector2(BARN_SHIFT, 6.0)
	biome.entities.add_child(barn_door)
	bell = BarnBell.make(false, biome as Island)
	bell.position = foot + Vector2(BELL_SHIFT, 6.0)
	biome.entities.add_child(bell)
	# The shovel leans on the wall beside the barn doors once a bear is
	# warned of, until it is taken.
	shovel = Shovel.new()
	shovel.position = foot + Vector2(BARN_SHIFT + SHOVEL_SHIFT, 2.0)
	biome.entities.add_child(shovel)
	var bell_cell: Vector2i = Vector2i(floori((foot.x - position.x + BELL_SHIFT) / Biome.CELL), cottage_rect.end.y)
	for cell: Vector2i in [door_cell + Vector2i.LEFT, door_cell, bell_cell, barn_cell + Vector2i.LEFT, barn_cell]:
		_reserved[cell] = true
	_keys.append(door_cell)
	_keys.append(barn_cell)
	self.door_cell = origin + door_cell
	self.barn_cell = origin + barn_cell
	# Whatever was built where the building now stands goes back to the shed.
	for y: int in range(cottage_rect.position.y, cottage_rect.end.y):
		for x: int in range(cottage_rect.position.x, cottage_rect.end.x):
			_reserved[Vector2i(x, y)] = true
	for i: int in range(GameState.pens.size() - 1, -1, -1):
		var data: BuildableData = GameState.buildable_by_id(StringName(GameState.pens[i].id))
		if data and Rect2i(Vector2i(int(GameState.pens[i].x), int(GameState.pens[i].y)), data.footprint).intersects(cottage_rect):
			GameState.unbuild_pen(i)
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
	# Kept clear from the start, for the keepsake and the Farm sign to come.
	_reserved[keepsake_cell] = true
	_reserved[farm_sign_cell] = true
	for cell: Vector2i in overflow_cells:
		_reserved[cell] = true
	for y: int in range(pal_rect.position.y, pal_rect.end.y):
		for x: int in range(pal_rect.position.x, pal_rect.end.x):
			_reserved[Vector2i(x, y)] = true
	_keys.append(pal_rect.position + pal_rect.size / 2)
	_overlay = Node2D.new()
	_overlay.z_index = 20
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	# The cottage window is lit at night.
	add_child(Glow.make(foot - position + Vector2(-147, -50), 210.0))
	_place_land_sign()
	_place_journey_things()
	for pen: Dictionary in GameState.pens:
		_add_pen_node(pen)
	for piece: Dictionary in GameState.placed.duplicate():
		var cell: Vector2i = Vector2i(int(piece.x), int(piece.y))
		if _reserved.has(cell):
			# The sanctuary has since claimed this spot: hand the materials back.
			# Whoever slept in a bed there finds another in the morning.
			var sleeper: String = GameState.sleeper_at(cell)
			if sleeper != "":
				GameState.animals[sleeper].erase("bed")
			GameState.unbuild(cell)
			continue
		_add_piece(StringName(piece.id), cell)
	_spots.resize(overflow_cells.size())
	_spots.fill("")
	# In rescue order. An animal keeps its bed while the bed is there; one
	# without a bed takes a free one each morning, or waits beside the pen.
	for record: Dictionary in GameState.animals.values():
		if record.status == "healing" or record.status == "ready":
			_add_resident(record)
	for record: Dictionary in GameState.pals():
		_add_pal(record)
	# Everyone is home: nobody is left sitting in the wagon.
	GameState.travelling.clear()
	Events.adoption_completed.connect(_on_adoption_completed)
	# Phase 1 can be completed by something other than an adoption.
	Events.journey_reached.connect(func(_what: StringName, _level: int) -> void: _place_journey_things())
	Events.pal_kept.connect(_on_pal_kept)


## One rectangle round all the land the sanctuary owns.
func rect_world() -> Rect2:
	var bounds: Rect2i = GameState.land_bounds()
	return Rect2(position + Vector2(bounds.position * Biome.CELL), Vector2(bounds.size * Biome.CELL))


func contains(world_pos: Vector2) -> bool:
	return GameState.on_land(cell_at(world_pos))


# --- Land -------------------------------------------------------------------


## A field was bought: move the hedge and the sign, and let it be built on.
func land_changed() -> void:
	_place_land_sign()
	queue_redraw()
	_refresh_open_cells()


## Stand the "for sale" sign in the field that can be bought next, just past
## the hedge, or take it away when every field is owned.
func _place_land_sign() -> void:
	if _land_sign:
		_biome.grid.set_point_solid(_biome.world_to_cell(_land_sign.position), false)
		_land_sign.queue_free()
		_land_sign = null
	var field: Rect2i = GameState.land_for_sale()
	if not field.has_area():
		return
	# On the edge nearest the land already owned, clear of the roads.
	var cell: Vector2i = Vector2i(field.position.x + 6, field.end.y - 1 if field.position.y < 0 else field.position.y)
	_land_sign = LandSign.new()
	_land_sign.position = _biome.cell_to_world(origin + cell) + Vector2(0, Biome.CELL * 0.3)
	_biome.grid.set_point_solid(origin + cell, true)
	_biome.entities.add_child(_land_sign)


## A newly rescued animal gets out where it is and hops to its bed.
func welcome(record: Dictionary, from_world: Vector2) -> void:
	var resident: Resident = _add_resident(record)
	if resident:
		resident.arrive_from(from_world)


func _add_resident(record: Dictionary) -> Resident:
	var bed: Vector2i = GameState.bed_of(record)
	if bed.x >= 0 and not _is_bed(bed):
		bed = Vector2i(-1, -1)
	if bed.x < 0:
		bed = _best_free_bed()
	var spot: int = -1
	if bed.x >= 0:
		record.bed = [bed.x, bed.y]
	else:
		record.erase("bed")
		spot = _spots.find("")
		if spot < 0:
			return null
		_spots[spot] = record.uid
	_set_rest(record)
	var resident: Resident = Resident.new()
	resident.setup(record, _home_of(bed, spot), _roam_of(bed, spot))
	resident.barn_out = _biome.cell_to_world(barn_cell) + Vector2(-Biome.CELL / 2.0, -10.0)
	resident.barn_in = _biome.cell_to_world(HomeRoom.FLOORS[HomeRoom.BARN].position + Vector2i(HomeRoom.DOOR_COLUMN, 0))
	resident.barn_roam = HomeRoom.barn_roam()
	if record.get("barn", false):
		resident.start_inside()
	_biome.entities.add_child(resident)
	return resident


## The bell by the barn's doors calls every animal in care into the barn;
## the bell in the barn (`indoors`) sends them all back out to their beds.
## One in the wagon stays in the wagon. Each keeps its bed, and where it is
## goes in its record, so it is kept through the night and in the save.
## Returns how many were sent on their way.
func ring_bell(indoors: bool) -> int:
	var called: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		var resident: Resident = node as Resident
		if resident == null or resident.is_riding() or not _biome.is_ancestor_of(resident):
			continue
		if bool(resident.record.get("barn", false)) == indoors:
			called += 1
		if indoors:
			resident.record.erase("barn")
		else:
			resident.record.barn = true
	if not indoors and (GameState.bear_about or Weather.storm_near()):
		# While a bear is about, or a storm is warned of or here, the bell
		# also sends the hens, and their chicks with them, into the coop.
		for node: Node in get_tree().get_nodes_in_group(&"hen"):
			var hen: Hen = node as Hen
			if hen and _biome.is_ancestor_of(hen):
				hen.shelter()
	return called


## How many are under a roof for a storm: animals in care called into the
## barn or riding in the wagon, and hens in the coop or sent there by the
## bell. -1 with any one of them left outside.
func under_a_roof() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		var resident: Resident = node as Resident
		if resident == null or resident.is_queued_for_deletion():
			continue
		if not (resident.is_riding() or bool(resident.record.get("barn", false))):
			return -1
		count += 1
	for node: Node in get_tree().get_nodes_in_group(&"hen"):
		var hen: Hen = node as Hen
		if hen == null or hen.is_queued_for_deletion():
			continue
		if not (hen.inside or hen.sheltered):
			return -1
		count += 1
	return count


# --- Beds -------------------------------------------------------------------


func in_pen(cell: Vector2i) -> bool:
	return GameState.pen_at(cell) >= 0


func _is_bed(cell: Vector2i) -> bool:
	return _pieces.has(cell) and GameState.is_bed(_pieces[cell].data.id)


func is_free_bed(cell: Vector2i) -> bool:
	return _is_bed(cell) and GameState.sleeper_at(cell) == ""


## Needs for a care round in a bed on a cell (see CareSystem.target_for).
func _bed_target(cell: Vector2i) -> int:
	return CareSystem.target_for(true, in_pen(cell), _pieces[cell].data.id == &"comfy_bed")


## The free bed an animal heals best in, or (-1, -1). Ties go to the bed
## built first, so the first pen fills in its old order.
func _best_free_bed() -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_target: int = 99
	for piece: Dictionary in GameState.placed:
		var cell: Vector2i = Vector2i(int(piece.x), int(piece.y))
		if is_free_bed(cell) and _bed_target(cell) < best_target:
			best_target = _bed_target(cell)
			best = cell
	return best


## Write into a record how many needs make its care round, from where it sleeps.
func _set_rest(record: Dictionary) -> void:
	var bed: Vector2i = GameState.bed_of(record)
	record.care_target = _bed_target(bed) if _is_bed(bed) else CareSystem.target_for(false, false, false)


func _home_of(bed: Vector2i, spot: int) -> Vector2:
	var cell: Vector2i = bed if bed.x >= 0 else overflow_cells[spot]
	return _biome.cell_to_world(origin + cell) + Vector2(0, 10)


## Where it potters about: its pen if its bed is in one, else close to home.
func _roam_of(bed: Vector2i, spot: int) -> Rect2:
	if bed.x >= 0 and in_pen(bed):
		var pen: Rect2i = GameState.pen_rect(GameState.pens[GameState.pen_at(bed)])
		return Rect2(position + Vector2(pen.position * Biome.CELL), pen.size * Biome.CELL)
	var cell: Vector2i = bed if bed.x >= 0 else overflow_cells[spot]
	return Rect2(position + Vector2(cell * Biome.CELL) - Vector2(40, 30), Vector2(Biome.CELL + 80, Biome.CELL + 40))


func _resident_of(animal_uid: String) -> Resident:
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		var resident: Resident = node as Resident
		if resident and resident.record.uid == animal_uid and _biome.is_ancestor_of(resident):
			return resident
	return null


## Give an animal a particular free bed. Returns false if the bed is taken
## or is not a bed.
func assign_bed(animal_uid: String, cell: Vector2i) -> bool:
	if not GameState.animals.has(animal_uid) or not is_free_bed(cell):
		_refuse(cell)
		return false
	var record: Dictionary = GameState.animals[animal_uid]
	var spot: int = _spots.find(animal_uid)
	if spot >= 0:
		_spots[spot] = ""
	record.bed = [cell.x, cell.y]
	_rehome(animal_uid)
	return true


## After a bed changed or moved: put its sleeper's healing and home right.
func _rehome(animal_uid: String) -> void:
	if animal_uid == "" or not GameState.animals.has(animal_uid):
		return
	var record: Dictionary = GameState.animals[animal_uid]
	_set_rest(record)
	var resident: Resident = _resident_of(animal_uid)
	var bed: Vector2i = GameState.bed_of(record)
	if resident and bed.x >= 0:
		resident.move_home(_home_of(bed, -1), _roam_of(bed, -1))
		resident.refresh()


func _on_adoption_completed(animal_uid: String, _adopter_id: StringName, _grade: int) -> void:
	var index: int = _spots.find(animal_uid)
	if index >= 0:
		_spots[index] = ""
	_place_journey_things()


## The Farm sign once the farm is open, and the keepsake at the gate once
## phase 1 is complete. Each is stood once; the keepsake's number follows
## the level.
func _place_journey_things() -> void:
	if GameState.farm_open() and _farm_sign == null:
		_farm_sign = FarmSign.new()
		_farm_sign.position = _biome.cell_to_world(origin + farm_sign_cell) + Vector2(0, Biome.CELL * 0.3)
		_biome.grid.set_point_solid(origin + farm_sign_cell, true)
		_biome.entities.add_child(_farm_sign)
	if GameState.has_keepsake() and _keepsake == null:
		_keepsake = Keepsake.new()
		_stand(_keepsake, keepsake_cell)
	if _keepsake:
		_keepsake.queue_redraw()


# --- Pals -------------------------------------------------------------------


## Where a pal spot's bed is, in the sanctuary's own pixels.
func _pal_spot(spot: int) -> Vector2:
	var along: float = (spot % GameState.PAL_SPOTS + 0.5) / GameState.PAL_SPOTS
	return (Vector2(pal_rect.position) + Vector2(pal_rect.size.x * along, pal_rect.size.y * 0.5)) * Biome.CELL


func _add_pal(record: Dictionary) -> Pal:
	var pal: Pal = Pal.new()
	var roam: Rect2 = Rect2(position + Vector2(pal_rect.position * Biome.CELL), pal_rect.size * Biome.CELL)
	pal.setup(record, _biome, position + _pal_spot(int(record.get("pal_spot", 0))) + Vector2(0, 10), roam)
	_biome.entities.add_child(pal)
	return pal


## A ready animal was kept: it gives up its place in care and hops over to
## the pal space.
func _on_pal_kept(animal_uid: String) -> void:
	var index: int = _spots.find(animal_uid)
	if index >= 0:
		_spots[index] = ""
	var pal: Pal = _add_pal(GameState.animals[animal_uid])
	GameState.animals[animal_uid].erase("barn")
	var resident: Resident = _resident_of(animal_uid)
	if resident:
		# One kept while in the barn comes out of the barn's doors.
		pal.arrive_from(resident.barn_out if resident.is_inside() else resident.position)
		resident.queue_free()


# --- Building ---------------------------------------------------------------


func cell_at(world_pos: Vector2) -> Vector2i:
	return _biome.world_to_cell(world_pos) - origin


## Ground a hen may walk on: the sanctuary's own land, with nothing in the way.
func hen_ground(world_pos: Vector2) -> bool:
	var cell: Vector2i = cell_at(world_pos)
	return GameState.on_land(cell) and _biome.is_walkable(origin + cell)


## Switch build mode's markings on or off. With `beds_only`, the glowing
## spots are the free beds, for choosing where an animal sleeps.
func set_build_view(on: bool, beds_only: bool = false) -> void:
	_build_view = on
	_beds_only = beds_only
	_spots_for = null
	_picked = Vector2i(-1, -1)
	_picked_pen = -1
	_refresh_open_cells()


## Glow the spots where one kind of thing could go (&"" for none).
func show_spots_for(buildable_id: StringName) -> void:
	_spots_for = GameState.buildable_by_id(buildable_id) if buildable_id != &"" else null
	_refresh_open_cells()


## Mark the built thing that is picked up, or none with (-1, -1).
func pick(cell: Vector2i) -> void:
	_picked = cell
	_overlay.queue_redraw()


func has_piece(cell: Vector2i) -> bool:
	return _pieces.has(cell)


## Whether a thing could be built on a cell: sanctuary grass with nothing
## on it, away from the spots people stand on. Only beds go inside a pen.
func can_build_at(cell: Vector2i, data: BuildableData = null) -> bool:
	if not GameState.on_land(cell):
		return false
	if _reserved.has(cell) or _pieces.has(cell):
		return false
	if in_pen(cell) and not (data and GameState.is_bed(data.id)):
		return false
	var at: Vector2i = origin + cell
	if not _biome.is_walkable(at):
		return false
	var island: Island = _biome as Island
	if island and island.terrain_at(at) != Island.Terrain.HOME:
		return false
	if data and not data.blocks:
		return true
	if _biome.world_to_cell(_biome.player.position) == at:
		return false
	return _biome.wagon == null or _biome.world_to_cell(_biome.wagon.position) != at


# --- Pens -------------------------------------------------------------------


## The top-left cell of a pen put down centred on a cell.
func pen_corner(data: BuildableData, centre: Vector2i) -> Vector2i:
	return centre - data.footprint / 2


## Whether a pen fits with its top-left corner on a cell: all sanctuary
## grass, clear of the standing spots, with nothing inside but beds, and not
## over another pen (`moving` is the pen being moved, which does not count).
func can_place_pen(data: BuildableData, corner: Vector2i, moving: int = -1) -> bool:
	var island: Island = _biome as Island
	for y: int in range(corner.y, corner.y + data.footprint.y):
		for x: int in range(corner.x, corner.x + data.footprint.x):
			var cell: Vector2i = Vector2i(x, y)
			if not GameState.on_land(cell) or _reserved.has(cell):
				return false
			if _pieces.has(cell) and not _is_bed(cell):
				return false
			var other: int = GameState.pen_at(cell)
			if other >= 0 and other != moving:
				return false
			if not _is_bed(cell) and not _biome.is_walkable(origin + cell):
				return false
			if island and island.terrain_at(origin + cell) != Island.Terrain.HOME:
				return false
	return true


## Show a see-through pen centred on a cell, where one would be built or
## where the pen being moved (`moving`) would go.
func preview_pen(buildable_id: StringName, centre: Vector2i, moving: int = -1) -> void:
	_ghost = GameState.buildable_by_id(buildable_id)
	_ghost_centre = centre
	_ghost_fits = _ghost != null and can_place_pen(_ghost, pen_corner(_ghost, centre), moving)
	_overlay.queue_redraw()


func clear_ghost() -> void:
	_ghost = null
	_overlay.queue_redraw()


## Whether a cell is under the see-through pen.
func ghost_at(cell: Vector2i) -> bool:
	return _ghost != null and Rect2i(pen_corner(_ghost, _ghost_centre), _ghost.footprint).has_point(cell)


func ghost_fits() -> bool:
	return _ghost != null and _ghost_fits


func ghost_centre() -> Vector2i:
	return _ghost_centre


func _try_build_pen(data: BuildableData, centre: Vector2i) -> StringName:
	var corner: Vector2i = pen_corner(data, centre)
	if not can_place_pen(data, corner):
		_refuse(centre)
		return &"no"
	if not GameState.build_pen(data.id, corner):
		_refuse(centre)
		return &"poor"
	_add_pen_node(GameState.pens[GameState.pens.size() - 1])
	_pens_changed()
	return &"ok"


## Move a pen so it is centred on a cell. Its beds stay behind.
func try_move_pen(index: int, centre: Vector2i) -> bool:
	var data: BuildableData = _pen_nodes[index].data
	var corner: Vector2i = pen_corner(data, centre)
	if not can_place_pen(data, corner, index):
		_refuse(centre)
		return false
	GameState.move_pen(index, corner)
	_pen_nodes[index].position = Vector2(corner * Biome.CELL)
	_pens_changed()
	return true


## Take a pen away; its materials go back to the shed and its beds stay.
func remove_pen(index: int) -> void:
	GameState.unbuild_pen(index)
	_pen_nodes[index].queue_free()
	_pen_nodes.remove_at(index)
	_picked_pen = -1
	_pens_changed()


## Mark the pen that is picked up, or none with -1.
func pick_pen(index: int) -> void:
	_picked_pen = index
	_overlay.queue_redraw()


func _add_pen_node(pen: Dictionary) -> void:
	var node: BuiltPiece = BuiltPiece.new()
	node.data = GameState.buildable_by_id(StringName(pen.id))
	node.position = Vector2(Vector2i(int(pen.x), int(pen.y)) * Biome.CELL)
	_pen_nodes.append(node)
	# Under everything else that lies on the ground.
	add_child(node)
	move_child(node, 0)


## A pen came, went or moved: beds may have changed kind, so put every
## sleeper's healing and wandering right.
func _pens_changed() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		var resident: Resident = node as Resident
		if resident == null or not _biome.is_ancestor_of(resident):
			continue
		_set_rest(resident.record)
		var bed: Vector2i = GameState.bed_of(resident.record)
		if bed.x >= 0:
			resident.roam_rect = _roam_of(bed, -1)
		resident.refresh()
	_refresh_open_cells()


## Build something on a cell. Returns "ok", "no" (not a free spot), "poor"
## (the shed cannot pay) or "walled" (it would cut off somewhere needed).
func try_build(buildable_id: StringName, cell: Vector2i) -> StringName:
	var data: BuildableData = GameState.buildable_by_id(buildable_id)
	if data and data.category == &"pen":
		return _try_build_pen(data, cell)
	var result: StringName = &"ok"
	if data == null or not can_build_at(cell, data):
		result = &"no"
	elif _no_more(data):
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


## True when no more of a thing may be built: garden beds stop at six, coops
## at two.
func _no_more(data: BuildableData) -> bool:
	return GameState.no_more(data.id)


## Move something already built to a free cell, at no cost.
func try_move(from: Vector2i, to: Vector2i) -> StringName:
	var piece: BuiltPiece = _pieces.get(from)
	if piece == null or not can_build_at(to, piece.data):
		_refuse(to)
		return &"no"
	var id: StringName = piece.data.id
	_remove_piece(from)
	if piece.data.blocks and not _stays_open(to):
		_add_piece(id, from)
		_refuse(to)
		return &"walled"
	var sleeper: String = GameState.sleeper_at(from)
	GameState.move_built(from, to)
	_add_piece(id, to)
	_rehome(sleeper)
	_refresh_open_cells()
	return &"ok"


## Turn a plain bed into a comfy one where it stands.
func try_upgrade(cell: Vector2i) -> bool:
	if not _is_bed(cell) or not GameState.upgrade_bed(cell):
		_refuse(cell)
		return false
	_remove_piece(cell)
	_add_piece(&"comfy_bed", cell)
	_rehome(GameState.sleeper_at(cell))
	_refresh_open_cells()
	return true


func piece_id(cell: Vector2i) -> StringName:
	return _pieces[cell].data.id if _pieces.has(cell) else &""


## Take something away; its materials go back into the shed.
func remove_built(cell: Vector2i) -> void:
	if not _pieces.has(cell):
		return
	if not GameState.unbuild(cell):
		# A bed with someone in it stays.
		_refuse(cell)
		return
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
		_biome.grid.set_point_solid(origin + cell, true)
	if data.id == &"duck_pond":
		piece.add_to_group(&"duck_pond")
	if data.id == &"lantern":
		piece.add_child(Glow.make(Vector2(0, -58), 190.0))
	if data.id == GameState.GARDEN_BED:
		piece.add_child(GardenBed.make(cell))
	if data.id == GameState.COOP:
		piece.add_child(Coop.make(cell, self, _biome))
	if data.blocks and not data.flat:
		# Stands up, so it sorts with everyone walking round it.
		piece.position = _biome.cell_to_world(origin + cell) + Vector2(0, Biome.CELL * 0.3)
		_biome.entities.add_child(piece)
	else:
		# Lies flat on the ground, under everything.
		piece.position = (Vector2(cell) + Vector2(0.5, 0.5)) * Biome.CELL
		add_child(piece)
		move_child(piece, _pen_nodes.size())
	_join_fences(cell)


func _remove_piece(cell: Vector2i) -> void:
	var piece: BuiltPiece = _pieces[cell]
	_pieces.erase(cell)
	if piece.data.blocks:
		_biome.grid.set_point_solid(origin + cell, false)
	piece.queue_free()
	_join_fences(cell)


## Tell the upright fences on a cell and round it what stands beside them, so
## each is drawn to meet its neighbours.
func _join_fences(around: Vector2i) -> void:
	for cell: Vector2i in [around, around + Vector2i.UP, around + Vector2i.DOWN, around + Vector2i.LEFT, around + Vector2i.RIGHT]:
		if piece_id(cell) != BuildIcons.FENCE_V:
			continue
		var joins: int = 0
		var above: StringName = piece_id(cell + Vector2i.UP)
		var below: StringName = piece_id(cell + Vector2i.DOWN)
		if above == BuildIcons.FENCE:
			joins |= BuildIcons.ABOVE_H
		elif above == BuildIcons.FENCE_V:
			joins |= BuildIcons.ABOVE_V
		if below == BuildIcons.FENCE:
			joins |= BuildIcons.BELOW_H
		elif below == BuildIcons.FENCE_V:
			joins |= BuildIcons.BELOW_V
		if piece_id(cell + Vector2i.LEFT) == BuildIcons.FENCE:
			joins |= BuildIcons.LEFT_H
		if piece_id(cell + Vector2i.RIGHT) == BuildIcons.FENCE:
			joins |= BuildIcons.RIGHT_H
		_pieces[cell].joins = joins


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
	_ghost = null
	if _build_view:
		var bounds: Rect2i = GameState.land_bounds()
		for y: int in range(bounds.position.y, bounds.end.y):
			for x: int in range(bounds.position.x, bounds.end.x):
				var cell: Vector2i = Vector2i(x, y)
				if _beds_only:
					if is_free_bed(cell):
						_open_cells.append(cell)
				elif _spots_for and _spots_for.category == &"pen":
					# Every cell of every place the pen fits: the ground it
					# could stand on.
					if not can_place_pen(_spots_for, cell, _picked_pen):
						continue
					for dy: int in _spots_for.footprint.y:
						for dx: int in _spots_for.footprint.x:
							if not _open_cells.has(cell + Vector2i(dx, dy)):
								_open_cells.append(cell + Vector2i(dx, dy))
				elif _spots_for and _no_more(_spots_for) and not _pieces.has(_picked):
					# No spots glow for a thing there may be no more of.
					continue
				elif _spots_for and can_build_at(cell, _spots_for):
					_open_cells.append(cell)
				elif _spots_for and _spots_for.id == &"comfy_bed" and piece_id(cell) == &"bed":
					# A plain bed can be made comfy where it stands.
					_open_cells.append(cell)
	_overlay.queue_redraw()


## Where a bear walks out of the woods: above the middle of the land owned.
## A wolf walks out of the same woods, in line with the coop it is after.
func den_cell() -> Vector2i:
	var bounds: Rect2i = GameState.land_bounds()
	var column: int = bounds.position.x + bounds.size.x / 2
	if GameState.wolf_about and GameState.wolf_coop().x >= 0:
		column = GameState.wolf_coop().x
	return _biome.nearest_walkable(origin + Vector2i(column, bounds.position.y - DEN_CELLS))


## A bear warned of walks out once the player is outdoors on the sanctuary's
## land, on foot, with no card up.
func _send_bear() -> void:
	var player: Player = _biome.player
	if player == null or not player.input_enabled or player.is_driving() or not contains(player.position):
		return
	# A wolf gives a little time after its howl: time to lay food.
	if GameState.wolf_about and GameState.play_seconds < GameState.wolf_howled + GameState.WOLF_LEAD:
		return
	GameState.bear_out = true
	var bear: Bear = Wolf.new() if GameState.wolf_about else Bear.new()
	_biome.entities.add_child(bear)
	bear.setup(_biome, self, _biome.cell_to_world(den_cell()))


func _process(delta: float) -> void:
	if GameState.bear_about and not GameState.bear_out:
		_send_bear()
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
	if _picked_pen >= 0 and _picked_pen < GameState.pens.size():
		var around: Rect2i = GameState.pen_rect(GameState.pens[_picked_pen])
		var frame: StyleBoxFlat = StyleBoxFlat.new()
		frame.bg_color = Color(1, 0.82, 0.25, 0.18)
		frame.border_color = Color("ffd23f")
		frame.set_border_width_all(5)
		frame.set_corner_radius_all(12)
		_overlay.draw_style_box(frame, Rect2(Vector2(around.position) * cell_size, Vector2(around.size) * cell_size))
	if _ghost:
		var corner: Vector2i = pen_corner(_ghost, _ghost_centre)
		var shape: Rect2 = Rect2(Vector2(corner) * cell_size, Vector2(_ghost.footprint) * cell_size)
		BuildIcons.draw_pen(_overlay, shape, 1.0, Color(1, 1, 1, 0.7) if _ghost_fits else Color(1.0, 0.5, 0.45, 0.6))
		if _ghost_fits:
			# Tap it again to put it here.
			_overlay.draw_circle(shape.get_center(), 30.0, Color("fffaf0"))
			TraitIcons.draw_tick(_overlay, shape.get_center(), 2.0)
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


## A low hedge along the edge of the land owned, with a gap wherever a road
## goes through.
func _draw_hedge() -> void:
	var island: Island = _biome as Island
	var bounds: Rect2i = GameState.land_bounds()
	for y: int in range(bounds.position.y, bounds.end.y):
		for x: int in range(bounds.position.x, bounds.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if not GameState.on_land(cell) or (island and island.terrain_at(origin + cell) == Island.Terrain.ROAD):
				continue
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if GameState.on_land(cell + side):
					continue
				# The middle of this edge of the cell, and which way it runs.
				var mid: Vector2 = (Vector2(cell) + Vector2(0.5, 0.5) + Vector2(side) * 0.5) * Biome.CELL
				var along: Vector2 = Vector2(absi(side.y), absi(side.x))
				# Two round bushes to a cell, side by side.
				for step: float in [-16.0, 16.0]:
					PixelLook.draw(self, &"hedge", mid + along * step + Vector2(0, 14), 0.0)


## The pal space: a rug with a comfy bed for each pal, and a little flag.
func _draw_pal_space() -> void:
	var rug: Rect2 = Rect2(Vector2(pal_rect.position * Biome.CELL), Vector2(pal_rect.size * Biome.CELL)).grow(-6.0)
	var cloth: StyleBoxFlat = StyleBoxFlat.new()
	cloth.bg_color = Color("f6e3b8")
	cloth.border_color = Color("e9a9b6")
	cloth.set_border_width_all(6)
	cloth.set_corner_radius_all(26)
	draw_style_box(cloth, rug)
	for spot: int in GameState.PAL_SPOTS:
		BuildIcons.draw(self, &"comfy_bed", _pal_spot(spot))
	var post: Vector2 = rug.position + Vector2(18, 20)
	draw_line(post, post + Vector2(0, -52), Color("8a5a34"), 5.0)
	draw_colored_polygon(
		PackedVector2Array([post + Vector2(2, -52), post + Vector2(40, -40), post + Vector2(2, -28)]), Color("fffaf0")
	)
	Emote.draw_heart(self, post + Vector2(14, -43), 13.0, Color("ff6f8f"))


func _draw() -> void:
	_draw_hedge()
	_draw_pal_space()
