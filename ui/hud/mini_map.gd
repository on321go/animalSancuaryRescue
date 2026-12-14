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


## Where the elder stands while there is a class to learn from her, else
## Vector2.INF: her farm is a walk from the sanctuary.
func elder_world() -> Vector2:
	if GameState.phase < 2 or GameState.learned_class != &"" or not is_instance_valid(_island):
		return Vector2.INF
	return _island.cell_to_world(Island.ELDER_CELL)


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
			for layer: Array in [[1.0, Color("23232e", out)], [0.66, Color("8c8fa3", out)]]:
				var by: float = layer[0]
				for ear: float in [-1.0, 1.0]:
					draw_primitive(PackedVector2Array([
						head + Vector2(ear * 7.5 * by, -2.0),
						head + Vector2(ear * 6.5 * by, -3.0 - 9.0 * by),
						head + Vector2(ear * 0.5, -5.0 * by - 1.0),
					]), PackedColorArray([layer[1], layer[1], layer[1]]), PackedVector2Array())
				draw_circle(head, 7.5 * by + (0.5 if by < 1.0 else 0.0), layer[1])
			draw_circle(head + Vector2(0, 2.5), 2.6, Color("eeeaf2", out))
		else:
			for ear: float in [-5.0, 5.0]:
				draw_circle(head + Vector2(ear, -5.0), 4.0, Color("3a1f1a", out))
			draw_circle(head, 7.5, Color("3a1f1a", out))
			for ear: float in [-5.0, 5.0]:
				draw_circle(head + Vector2(ear, -5.0), 2.2, Color("8a4630", out))
			draw_circle(head, 5.5, Color("8a4630", out))
			draw_circle(head + Vector2(0, 2.0), 2.4, Color("e0b089", out))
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
	draw_style_box(frame, area.grow(6.0))
	draw_texture_rect(_picture, area, false)
	# The wagon: a little blue buggy with a dark edge.
	if _island.wagon:
		var parked: Vector2 = marker_at(_island.wagon.position)
		draw_rect(Rect2(parked - Vector2(7, 5), Vector2(14, 10)), Color("243b6b"))
		draw_rect(Rect2(parked - Vector2(5, 3), Vector2(10, 6)), Color("5fd0e6"))
	_draw_bear_and_shovel()
	# The player: a red dot with a white edge and a slow ring, on top.
	# Indoors, the dot stays at the home's front door.
	var indoors_at: Vector2i = _island.town.shop_cell if _island.in_shop() else (_island.sanctuary.door_cell if _island.home_room.current_room() == HomeRoom.SANCTUARY else (_island.sanctuary.barn_cell if _island.in_barn() else _island.town.home_door_cell))
	var here: Vector2 = marker_at(_island.cell_to_world(indoors_at) if _island.indoors() else _island.player.position)
	var beat: float = fmod(_time, 1.6) / 1.6
	draw_arc(here, 6.0 + beat * 9.0, 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - beat)), 2.0, true)
	draw_circle(here, 6.5, Color.WHITE)
	draw_circle(here, 4.5, Color("e8523f"))
