class_name BuildMode
extends Control
## Build mode at the sanctuary. A hammer button beside the bag starts it.
## While it is on: a tray of things to build along the bottom, the shed's
## stock at the top, a tap on a glowing spot builds or moves, a tap on
## something built picks it up, the bin takes it away, and a drag slides
## the view. The sanctuary decides what is allowed; this is only the hands.

signal closed

## A press that moves further than this is a drag, not a tap.
const DRAG_SLOP: float = 14.0

var active: bool = false

var _hammer: IconButton
var _catcher: Control
var _tray: HBoxContainer
var _done: IconButton
var _bin: IconButton
var _stock: Control
var _items: Array[BuildItemButton] = []
## What is picked: a thing from the tray, or something already built.
var _item: StringName = &""
var _piece: Vector2i = Vector2i(-1, -1)
var _press: Vector2 = Vector2.ZERO
var _pressing: bool = false
var _dragged: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hammer = IconButton.new()
	_hammer.icon = &"hammer"
	_hammer.custom_minimum_size = Vector2(104, 104)
	_hammer.size = Vector2(104, 104)
	_hammer.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hammer.offset_left = 134
	_hammer.offset_top = -122
	_hammer.offset_right = 238
	_hammer.offset_bottom = -18
	_hammer.pressed.connect(open)
	add_child(_hammer)
	# Everything below is only there while building.
	_catcher = Control.new()
	_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catcher.gui_input.connect(_on_world_input)
	add_child(_catcher)
	_stock = Control.new()
	_stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stock.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_stock.offset_left = -170
	_stock.offset_right = 170
	_stock.offset_top = 10
	_stock.offset_bottom = 74
	_stock.draw.connect(_draw_stock)
	add_child(_stock)
	_tray = HBoxContainer.new()
	_tray.add_theme_constant_override(&"separation", 14)
	_tray.anchor_left = 0.5
	_tray.anchor_right = 0.5
	_tray.anchor_top = 1.0
	_tray.anchor_bottom = 1.0
	_tray.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tray.offset_top = -18.0
	_tray.offset_bottom = -18.0
	add_child(_tray)
	for buildable_id: StringName in GameState.BUILDABLE_IDS:
		var button: BuildItemButton = BuildItemButton.new()
		button.data = GameState.buildable_by_id(buildable_id)
		button.pressed.connect(_pick_item.bind(buildable_id))
		_tray.add_child(button)
		_items.append(button)
	_bin = _corner_button(&"bin", -252)
	_bin.pressed.connect(_remove_picked)
	_done = _corner_button(&"tick", -122)
	_done.pressed.connect(close)
	_show_parts()


func _corner_button(icon: StringName, left: float) -> IconButton:
	var button: IconButton = IconButton.new()
	button.icon = icon
	button.custom_minimum_size = Vector2(104, 104)
	button.size = Vector2(104, 104)
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = left
	button.offset_top = -122
	button.offset_right = left + 104
	button.offset_bottom = -18
	add_child(button)
	return button


func open() -> void:
	var sanctuary: Sanctuary = _sanctuary()
	var player: Player = _player()
	if active or sanctuary == null or player == null:
		return
	active = true
	# Whatever was gathered is put away first, so it can be built with.
	GameState.stow_bag()
	player.stop()
	player.input_enabled = false
	sanctuary.set_build_view(true)
	_piece = Vector2i(-1, -1)
	_pick_item(GameState.BUILDABLE_IDS[0])
	_show_parts()


func close() -> void:
	if not active:
		return
	active = false
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary:
		sanctuary.set_build_view(false)
	var player: Player = _player()
	if player:
		player.camera.offset = Vector2.ZERO
		player.input_enabled = true
	_show_parts()
	closed.emit()


func _process(_delta: float) -> void:
	if active:
		# A new morning rebuilds the island under us: bow out.
		if _sanctuary() == null:
			close()
			return
		_stock.queue_redraw()
		return
	var sanctuary: Sanctuary = _sanctuary()
	var player: Player = _player()
	_hammer.visible = (
		sanctuary != null
		and player != null
		and player.input_enabled
		and not player.is_driving()
		and sanctuary.contains(player.position)
	)


func _show_parts() -> void:
	_catcher.visible = active
	_stock.visible = active
	_tray.visible = active
	_done.visible = active
	_bin.visible = active and _piece.x >= 0
	if active:
		_hammer.visible = false


func _pick_item(buildable_id: StringName) -> void:
	_item = buildable_id
	_piece = Vector2i(-1, -1)
	_mark()


func _pick_piece(cell: Vector2i) -> void:
	_item = &""
	_piece = cell
	_mark()


func _mark() -> void:
	for button: BuildItemButton in _items:
		button.picked = button.data.id == _item
	_bin.visible = active and _piece.x >= 0
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary:
		sanctuary.pick(_piece)


func _remove_picked() -> void:
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary and _piece.x >= 0:
		sanctuary.remove_built(_piece)
	_pick_item(GameState.BUILDABLE_IDS[0])


func _on_world_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed:
			_pressing = true
			_dragged = false
			_press = click.position
		elif _pressing:
			_pressing = false
			if not _dragged:
				_tap(click.position)
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and _pressing:
		if not _dragged and motion.position.distance_to(_press) > DRAG_SLOP:
			_dragged = true
		if _dragged:
			_slide(-motion.relative)


## A tap on the world: pick up what is built there, or build or move to it.
func _tap(screen_pos: Vector2) -> void:
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary == null:
		return
	var world_pos: Vector2 = sanctuary.get_canvas_transform().affine_inverse() * screen_pos
	var cell: Vector2i = sanctuary.cell_at(world_pos)
	if sanctuary.has_piece(cell):
		if cell == _piece:
			_pick_item(GameState.BUILDABLE_IDS[0])
		else:
			_pick_piece(cell)
	elif _piece.x >= 0:
		if sanctuary.try_move(_piece, cell) == &"ok":
			_pick_piece(cell)
	elif _item != &"":
		sanctuary.try_build(_item, cell)


## Slide the view, keeping its middle inside the sanctuary.
func _slide(by: Vector2) -> void:
	var sanctuary: Sanctuary = _sanctuary()
	var player: Player = _player()
	if sanctuary == null or player == null:
		return
	var bounds: Rect2 = sanctuary.rect_world()
	var middle: Vector2 = (player.position + player.camera.offset + by).clamp(bounds.position, bounds.end)
	player.camera.offset = middle - player.position


func _draw_stock() -> void:
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color("fffaf0")
	pill.set_corner_radius_all(32)
	_stock.draw_style_box(pill, Rect2(Vector2.ZERO, _stock.size))
	var font: Font = get_theme_default_font()
	var x: float = 26.0
	for item: StringName in ItemIcons.MATERIALS:
		ItemIcons.draw(_stock, item, Vector2(x + 16, 32), 0.75)
		_stock.draw_string(font, Vector2(x + 40, 42), str(GameState.shed.get(item, 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("5a4a42"))
		x += 104.0


func _sanctuary() -> Sanctuary:
	return get_tree().get_first_node_in_group(&"sanctuary") as Sanctuary


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player
