class_name MiniMap
extends Control
## A small map of the whole island in the top right corner, under the day
## dial, with a marker for the player and one for the wagon, so a wagon left
## behind can be found again. It shows the lie of the land only: never where
## animals are hiding.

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
	# The player: a red dot with a white edge and a slow ring, on top.
	# Indoors, the dot stays at the home's front door.
	var indoors_at: Vector2i = _island.town.shop_cell if _island.in_shop() else (_island.sanctuary.door_cell if _island.home_room.current_room() == HomeRoom.SANCTUARY else (_island.sanctuary.barn_cell if _island.in_barn() else _island.town.home_door_cell))
	var here: Vector2 = marker_at(_island.cell_to_world(indoors_at) if _island.indoors() else _island.player.position)
	var beat: float = fmod(_time, 1.6) / 1.6
	draw_arc(here, 6.0 + beat * 9.0, 0.0, TAU, 24, Color(1, 1, 1, 0.8 * (1.0 - beat)), 2.0, true)
	draw_circle(here, 6.5, Color.WHITE)
	draw_circle(here, 4.5, Color("e8523f"))
