class_name MiniMap
extends Control
## A small map of the whole island in the top right corner, under the day
## dial, with a marker for the player and one for the wagon, so a wagon left
## behind can be found again. It shows the lie of the land only: never where
## animals are hiding. While a bear (or a wolf, with its own head) is about it is marked too, where it walks
## or, before it is out, where it will come from; and so is the shovel while
## it waits by the barn doors.

## Width on screen, in pixels. The height follows the island's shape.
const WIDTH: float = 244.0
const TOP: float = 120.0
const MARGIN: float = 16.0
## A troubled den's skull, from the middle of its head.
const SKULL_FROM: Vector2 = Vector2(7.0, -6.0)
## How many dashes a den's ring is drawn in.
const DEN_DASHES: int = 10

var _island: Island
var _picture: ImageTexture
var _time: float = 0.0


func _ready() -> void:
	# Created in code under a CanvasLayer, so the offsets must be set too.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Deferred, so the island has changed its ground before the picture is retaken.
	Events.land_bought.connect(_retake.call_deferred)


func _process(delta: float) -> void:
	_time += delta
	# The island is made afresh each morning.
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	if island != _island or (_picture == null and island != null):
		_island = island
		_retake()
	queue_redraw()


func _retake() -> void:
	_picture = null
	if is_instance_valid(_island) and _island.is_inside_tree():
		_picture = ImageTexture.create_from_image(_island.map_image())


## Where the map sits on screen.
func map_rect() -> Rect2:
	if not is_instance_valid(_island):
		return Rect2()
	var cells: Vector2 = Vector2(_island.size_cells)
	return Rect2(size.x - WIDTH - MARGIN, TOP, WIDTH, WIDTH * cells.y / cells.x)


## Where a place in the world falls on the map, in screen pixels.
func marker_at(world_pos: Vector2) -> Vector2:
	var area: Rect2 = map_rect()
	var share: Vector2 = world_pos / Vector2(_island.size_cells * Biome.CELL)
	return area.position + share.clamp(Vector2.ZERO, Vector2.ONE) * area.size


## Where the bear is in the world while one is about, else Vector2.INF: the
## bear itself once it is out, before that the place in the woods it comes from.
func bear_world() -> Vector2:
	if not GameState.bear_about or not is_instance_valid(_island) or _island.sanctuary == null:
		return Vector2.INF
	for node: Node in get_tree().get_nodes_in_group(&"bear"):
		var bear: Bear = node as Bear
		if bear and not bear.is_queued_for_deletion():
			return bear.position
	return _island.cell_to_world(_island.sanctuary.den_cell())


## Where the shovel waits to be taken, else Vector2.INF.
func shovel_world() -> Vector2:
	if not is_instance_valid(_island) or _island.sanctuary == null:
		return Vector2.INF
	var shovel: Shovel = _island.sanctuary.shovel
	return shovel.position if shovel and shovel.is_there() else Vector2.INF


## Where the bell by the barn's doors is while a storm is warned of, else
## Vector2.INF.
func bell_world() -> Vector2:
	if Weather.warn_left <= 0.0 or not is_instance_valid(_island) or _island.sanctuary == null or _island.sanctuary.bell == null:
		return Vector2.INF
	return _island.sanctuary.bell.position


## Where the elder stands while there is a class to learn from her, or her
## training to take, else Vector2.INF: her farm is a walk from the sanctuary.
func elder_world() -> Vector2:
	if GameState.phase < 2 or (GameState.learned_class != &"" and GameState.trained) or not is_instance_valid(_island):
		return Vector2.INF
	return _island.cell_to_world(Island.ELDER_CELL)


## A wolf's head at `head`: grey, with pointed ears and a pale muzzle. `s`
## is its size, 1 for the one that marks a wolf about.
func _wolf_head(head: Vector2, out: float, s: float = 1.0) -> void:
	for layer: Array in [[1.0, Color("23232e", out)], [0.66, Color("8c8fa3", out)]]:
		var by: float = layer[0]
		for ear: float in [-1.0, 1.0]:
			draw_primitive(PackedVector2Array([
				head + Vector2(ear * 7.5 * by, -2.0) * s,
				head + Vector2(ear * 6.5 * by, -3.0 - 9.0 * by) * s,
				head + Vector2(ear * 0.5, -5.0 * by - 1.0) * s,
			]), PackedColorArray([layer[1], layer[1], layer[1]]), PackedVector2Array())
		draw_circle(head, (7.5 * by + (0.5 if by < 1.0 else 0.0)) * s, layer[1])
	draw_circle(head + Vector2(0, 2.5) * s, 2.6 * s, Color("eeeaf2", out))


## A brown bear's head at `head`.
func _bear_head(head: Vector2, out: float, s: float = 1.0) -> void:
	for ear: float in [-5.0, 5.0]:
		draw_circle(head + Vector2(ear, -5.0) * s, 4.0 * s, Color("3a1f1a", out))
	draw_circle(head, 7.5 * s, Color("3a1f1a", out))
	for ear: float in [-5.0, 5.0]:
		draw_circle(head + Vector2(ear, -5.0) * s, 2.2 * s, Color("8a4630", out))
	draw_circle(head, 5.5 * s, Color("8a4630", out))
	draw_circle(head + Vector2(0, 2.0) * s, 2.4 * s, Color("e0b089", out))


## A small skull at `at`: undead are at the den it stands beside.
func _skull(at: Vector2) -> void:
	draw_circle(at, 4.6, Color("3a2a22"))
	draw_rect(Rect2(at + Vector2(-3.0, 1.5), Vector2(6.0, 4.5)), Color("3a2a22"))
	draw_circle(at, 3.4, Color("f4ecd8"))
	draw_rect(Rect2(at + Vector2(-2.0, 2.0), Vector2(4.0, 3.0)), Color("f4ecd8"))
	draw_rect(Rect2(at + Vector2(-2.0, -1.0), Vector2(1.5, 1.5)), Color("3a2a22"))
	draw_rect(Rect2(at + Vector2(0.5, -1.0), Vector2(1.5, 1.5)), Color("3a2a22"))


## Whether a skull is drawn beside a den's head: it is found and troubled.
func den_skull(which: StringName) -> bool:
	return den_mark(which) != Vector2.INF and GameState.den_troubled(which)


## Where a den's ring sits on the map and how wide it is there: its middle
## (x, y) and its radius (z), in screen pixels. Nothing (Vector3.INF) until
## the elder has marked the dens, or once that den is found.
func den_ring(which: StringName) -> Vector3:
	if not GameState.dens_marked or GameState.dens_found.has(which) or not is_instance_valid(_island) or not Island.DEN_RINGS.has(which):
		return Vector3.INF
	var ring: Vector3 = Island.DEN_RINGS[which]
	var middle: Vector2 = marker_at(_island.cell_to_world(Vector2i(int(ring.x), int(ring.y))))
	return Vector3(middle.x, middle.y, ring.z * map_rect().size.x / _island.size_cells.x)


## Where a den that has been found is on the map, in screen pixels: its own
## cell. Vector2.INF until it is found.
func den_mark(which: StringName) -> Vector2:
	if not GameState.dens_found.has(which) or not is_instance_valid(_island) or not Island.DENS.has(which):
		return Vector2.INF
	return marker_at(_island.cell_to_world(Island.DENS[which]))


## The part of the map a den's floor is drawn in: as big as fits, in its
## own shape.
func den_area() -> Rect2:
	var area: Rect2 = map_rect()
	var whole: Vector2 = Vector2(DenRoom.FLOORS[_island.den_room.here].size)
	var by: float = minf(area.size.x / whole.x, area.size.y / whole.y)
	return Rect2(area.get_center() - whole * by / 2.0, whole * by)


## Where her dot is on the map while she is in a den, in screen pixels: her
## place on the den's own floor.
func den_dot() -> Vector2:
	var area: Rect2 = den_area()
	var floor_cells: Rect2i = DenRoom.FLOORS[_island.den_room.here]
	var share: Vector2 = (_island.player.position / Biome.CELL - Vector2(floor_cells.position)) / Vector2(floor_cells.size)
	return area.position + share.clamp(Vector2.ZERO, Vector2.ONE) * area.size


## The elder's mark for the dens (Design Bible: 'The training and her words
## (step B)'): a wide dashed ring for each, somewhere in which it is to be
## found, with a wolf's or a bear's head and a question mark. A den that has
## been found has the head alone, where it stands.
func _draw_den_rings() -> void:
	for which: StringName in Island.DEN_RINGS:
		var found: Vector2 = den_mark(which)
		if found != Vector2.INF:
			if which == &"wolf":
				_wolf_head(found, 1.0, 0.62)
			else:
				_bear_head(found, 1.0, 0.62)
			if GameState.den_troubled(which):
				_skull(found + SKULL_FROM)
			continue
		var ring: Vector3 = den_ring(which)
		if ring == Vector3.INF:
			continue
		var middle: Vector2 = Vector2(ring.x, ring.y)
		for dash: int in DEN_DASHES:
			var from: float = TAU * dash / DEN_DASHES + _time * 0.15
			draw_arc(middle, ring.z, from, from + TAU / DEN_DASHES * 0.55, 6, Color("3a2a22", 0.9), 3.5, true)
			draw_arc(middle, ring.z, from, from + TAU / DEN_DASHES * 0.55, 6, Color("fff3c4"), 2.0, true)
		if which == &"wolf":
			_wolf_head(middle + Vector2(-1, 2), 1.0, 0.62)
		else:
			_bear_head(middle + Vector2(-1, 2), 1.0, 0.62)
		var font: Font = get_theme_default_font()
		var mark: Vector2 = middle + Vector2(3.0, -1.0)
		for off: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_string(font, mark + off, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("3a2a22"))
		draw_string(font, mark, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("fff3c4"))


func _draw_bear_and_shovel() -> void:
	var beat: float = fmod(_time, 1.6) / 1.6
	var elder: Vector2 = elder_world()
	if elder != Vector2.INF:
		# The mark over her head, small: a yellow dot that pulses.
		var elder_at: Vector2 = marker_at(elder)
		draw_arc(elder_at, 5.0 + beat * 8.0, 0.0, TAU, 20, Color(0.96, 0.79, 0.27, 1.0 - beat), 2.0, true)
		draw_circle(elder_at, 5.5, Color("5a4a42"))
		draw_circle(elder_at, 3.5, Color("f6c945"))
	var bear: Vector2 = bear_world()
	if bear != Vector2.INF:
		# A brown bear's head; fainter while it is still in the woods.
		var head: Vector2 = marker_at(bear)
		var out: float = 1.0 if GameState.bear_out else 0.6
		draw_arc(head, 8.0 + beat * 10.0, 0.0, TAU, 24, Color(0.9, 0.3, 0.2, 0.9 * (1.0 - beat)), 2.0, true)
		if GameState.wolf_about:
			# A wolf: a grey head with pointed ears and a pale muzzle.
			_wolf_head(head, out)
		else:
			_bear_head(head, out)
	var bell: Vector2 = bell_world()
	if bell != Vector2.INF:
		# The bell to ring before the storm breaks: the shovel's gold dot.
		var ring_at: Vector2 = marker_at(bell)
		draw_arc(ring_at, 5.0 + beat * 8.0, 0.0, TAU, 20, Color(1.0, 0.8, 0.25, 1.0 - beat), 2.0, true)
		draw_circle(ring_at, 5.5, Color("5a4a42"))
		draw_circle(ring_at, 3.5, Color("ffd24a"))
	var shovel: Vector2 = shovel_world()
	if shovel != Vector2.INF:
		# A gold dot that pulses, over the bear's head where the two meet.
		var at: Vector2 = marker_at(shovel)
		draw_arc(at, 5.0 + beat * 8.0, 0.0, TAU, 20, Color(1.0, 0.8, 0.25, 1.0 - beat), 2.0, true)
		draw_circle(at, 5.5, Color("5a4a42"))
		draw_circle(at, 3.5, Color("ffd24a"))


func _draw() -> void:
	if _picture == null or not is_instance_valid(_island):
		return
	var area: Rect2 = map_rect()
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Color("7cc4e8", 0.94)
	frame.border_color = Color(1, 1, 1, 0.9)
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(10)
	if _island.in_den():
		# In a den the map is the den's: the rooms she has stepped into and
		# the hallways off them, and her dot.
		frame.bg_color = Color("14100e", 0.94)
		draw_style_box(frame, area.grow(6.0))
		var plan: Rect2 = den_area()
		var whole: Vector2 = Vector2(DenRoom.FLOORS[_island.den_room.here].size)
		for strip: Array in _island.den_room.map_strips():
			if strip[1]:
				var cells: Rect2 = Rect2(strip[0] as Rect2i)
				draw_rect(Rect2(plan.position + cells.position / whole * plan.size, cells.size / whole * plan.size).grow(0.5), Color("b9a58c"))
		var dot: Vector2 = den_dot()
		var pulse: float = fmod(_time, 1.6) / 1.6
		draw_arc(dot, 5.0 + pulse * 7.0, 0.0, TAU, 20, Color(1, 1, 1, 0.8 * (1.0 - pulse)), 2.0, true)
		draw_circle(dot, 5.5, Color.WHITE)
		draw_circle(dot, 3.8, Color("e8523f"))
		return
	draw_style_box(frame, area.grow(6.0))
	draw_texture_rect(_picture, area, false)
	# The wagon: a little blue buggy with a dark edge.
	if _island.wagon:
		var parked: Vector2 = marker_at(_island.wagon.position)
		draw_rect(Rect2(parked - Vector2(7, 5), Vector2(14, 10)), Color("243b6b"))
		draw_rect(Rect2(parked - Vector2(5, 3), Vector2(10, 6)), Color("5fd0e6"))
	_draw_den_rings()
	_draw_bear_and_shovel()
	# The player: a red dot with a white edge and a slow ring, on top.
	# Indoors, the dot stays at the home's front door.
	var indoors_at: Vector2i = _island.town.shop_cell if _island.in_shop() else (_island.sanctuary.door_cell if _island.home_room.current_room() == HomeRoom.SANCTUARY else (_island.sanctuary.barn_cell if _island.in_barn() else _island.town.home_door_cell))
	var here: Vector2 = marker_at(_island.cell_to_world(indoors_at) if _island.under_roof() else _island.player.position)
	var beat: float = fmod(_time, 1.6) / 1.6
	draw_arc(here, 6.0 + beat * 9.0, 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - beat)), 2.0, true)
	draw_circle(here, 6.5, Color.WHITE)
	draw_circle(here, 4.5, Color("e8523f"))
