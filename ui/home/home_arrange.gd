class_name HomeArrange
extends Control
## Moving the furniture about in the player's home. A hammer, at the bottom
## right, shows while the player is in their home, with a count on it of the
## pieces waiting to be placed. Pressing it starts: the player stands still,
## every piece glows, a tap on a piece picks it and shows where it may go,
## and a tap on one of those places puts it there. With a piece picked, two
## more buttons turn it round or put it away. What is put away, and what has
## just been bought, waits in a tray along the top: a tap on one there picks
## it to be placed. The tick in the hammer's corner stops.

const TILE: float = 72.0
const TILE_GAP: float = 8.0
## The tray lies between the purse on the left and the day dial on the right.
const TRAY_LEFT: float = 250.0
const TRAY_RIGHT: float = 1000.0
const TRAY_TOP: float = 14.0

var active: bool = false

var _hammer: IconButton
var _done: IconButton
var _flip: IconButton
var _away: IconButton
var _tray: Control
var _badge: Control
## The tray's tiles by piece, and the pieces they were made for.
var _tiles: Dictionary[StringName, BaseButton] = {}
var _tiled: Array[StringName] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray = Control.new()
	_tray.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_tray)
	_hammer = _corner(&"hammer", 0)
	_hammer.pressed.connect(open)
	_done = _corner(&"tick", 0)
	_done.pressed.connect(close)
	_away = _corner(&"box", 1)
	_away.pressed.connect(_put_away)
	_flip = _corner(&"flip", 2)
	_flip.pressed.connect(_turn_round)
	# Drawn over the hammer.
	_badge = Control.new()
	_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.draw.connect(_draw_badge)
	add_child(_badge)


## A round button at the bottom right, `along` places in from the corner:
## clear of the room, which the bag's corner is not.
func _corner(icon: StringName, along: int) -> IconButton:
	var button: IconButton = IconButton.new()
	button.icon = icon
	button.custom_minimum_size = Vector2(104, 104)
	button.size = Vector2(104, 104)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -122 - along * 112
	button.offset_top = -122
	button.offset_right = -18 - along * 112
	button.offset_bottom = -18
	button.visible = false
	add_child(button)
	return button


func _island() -> Island:
	return get_tree().get_first_node_in_group(&"island") as Island


func open() -> void:
	var island: Island = _island()
	if active or island == null or not island.in_home():
		return
	active = true
	island.player.stop()
	island.player.input_enabled = false
	island.home_room.set_arranging(true)


func close() -> void:
	if not active:
		return
	active = false
	var island: Island = _island()
	if island:
		island.home_room.set_arranging(false)
		island.player.input_enabled = true


func _put_away() -> void:
	var island: Island = _island()
	if island and GameState.store_furniture(island.home_room.picked):
		island.home_room.pick(&"")


func _turn_round() -> void:
	var island: Island = _island()
	if island and island.home_room.picked != &"":
		GameState.flip_furniture(island.home_room.picked)


func _process(_delta: float) -> void:
	var island: Island = _island()
	var home: bool = island != null and island.in_home()
	if active and not home:
		close()
	_hammer.visible = home and not active and island.player.input_enabled
	_done.visible = active
	var picked: StringName = island.home_room.picked if active else &""
	var out: bool = picked != &"" and not GameState.home_stored.has(picked)
	_flip.visible = out
	_away.visible = out and picked != &"bed"
	_lay_tray()
	_badge.queue_redraw()


## The tray's tiles: one for each piece put away, made afresh when that
## changes. More than fit in a row go in a second row under the first.
func _lay_tray() -> void:
	var stored: Array[StringName] = GameState.home_stored.duplicate() if active else ([] as Array[StringName])
	if stored != _tiled:
		for tile: BaseButton in _tiles.values():
			_tray.remove_child(tile)
			tile.queue_free()
		_tiles.clear()
		_tiled = stored
		var per_row: int = int((TRAY_RIGHT - TRAY_LEFT + TILE_GAP) / (TILE + TILE_GAP))
		for i: int in stored.size():
			var in_row: int = mini(per_row, stored.size() - (i / per_row) * per_row)
			var row_width: float = in_row * TILE + (in_row - 1) * TILE_GAP
			var tile: BaseButton = BaseButton.new()
			tile.focus_mode = Control.FOCUS_NONE
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.size = Vector2(TILE, TILE)
			tile.position = Vector2((TRAY_LEFT + TRAY_RIGHT - row_width) / 2.0 + (i % per_row) * (TILE + TILE_GAP), TRAY_TOP + (i / per_row) * (TILE + TILE_GAP))
			tile.draw.connect(_draw_tile.bind(tile, stored[i]))
			tile.pressed.connect(_pick_stored.bind(stored[i]))
			_tray.add_child(tile)
			_tiles[stored[i]] = tile
	for tile: BaseButton in _tiles.values():
		tile.queue_redraw()


func _pick_stored(id: StringName) -> void:
	var island: Island = _island()
	if island:
		island.home_room.pick(id if island.home_room.picked != id else &"")


func _draw_tile(tile: BaseButton, id: StringName) -> void:
	var island: Island = _island()
	var chosen: bool = island != null and island.home_room.picked == id
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("ffe2a8") if chosen else Color(1, 0.98, 0.94, 0.94)
	box.border_color = Color("e2a13a") if chosen else Color("e2d6bd")
	box.set_border_width_all(3)
	box.set_corner_radius_all(18)
	tile.draw_style_box(box, Rect2(Vector2.ZERO, tile.size))
	# Its picture, as large as fits at a whole fraction of its size.
	var region: Rect2 = PixelThings.REGIONS[Furniture.item(id).piece]
	var shrink: float = 1.0 / 6.0
	for by: float in [1.0, 2.0 / 3.0, 1.0 / 2.0, 1.0 / 3.0, 1.0 / 4.0]:
		if region.size.x * by <= TILE - 14.0 and region.size.y * by <= TILE - 14.0:
			shrink = by
			break
	var extent: Vector2 = region.size * shrink
	tile.draw_texture_rect_region(PixelLook.sheet(), Rect2(((tile.size - extent) / 2.0).round(), extent), region)


func _draw_badge() -> void:
	# On the hammer: how many pieces are waiting to be placed.
	if not _hammer.visible or GameState.home_stored.is_empty():
		return
	var at: Vector2 = _hammer.position + Vector2(_hammer.size.x - 20.0, 20.0)
	_badge.draw_circle(at, 17.0, Color("e8574f"))
	var text: String = str(GameState.home_stored.size())
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_badge.draw_string(font, at + Vector2(-width / 2.0, 7.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		var island: Island = _island()
		if island:
			island.home_room.arrange_tap(island.get_canvas_transform().affine_inverse() * click.position)
			get_viewport().set_input_as_handled()
