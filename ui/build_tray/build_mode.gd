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
## Shown in place of the tray when no plan is owned yet.
var _hint: Control
var _items: Array[BuildItemButton] = []
## What is picked: a thing from the tray, or something already built.
var _item: StringName = &""
var _piece: Vector2i = Vector2i(-1, -1)
## Uid of the animal a bed is being chosen for; "" when building.
var _assigning: String = ""
## The picked-up pen's place in GameState.pens, or -1.
var _pen: int = -1
## The window the tray is seen through; the tray slides sideways inside it
## under a finger.
var _strip: Control
var _edges: Control
var _tray_offset: float = 0.0
var _tray_press: float = 0.0
var _tray_pressing: bool = false
## True once a press on the tray has become a swipe, so it picks nothing.
var _tray_swiped: bool = false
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
	# The tray sits between the bag and the corner buttons, and slides
	# sideways under a finger when there are more plans than fit.
	_strip = Control.new()
	_strip.clip_contents = true
	_strip.anchor_left = 0.0
	_strip.anchor_right = 1.0
	_strip.anchor_top = 1.0
	_strip.anchor_bottom = 1.0
	_strip.offset_left = 136.0
	_strip.offset_right = -262.0
	_strip.offset_top = -156.0
	_strip.offset_bottom = -12.0
	_strip.gui_input.connect(_on_tray_input)
	add_child(_strip)
	_tray = HBoxContainer.new()
	_tray.add_theme_constant_override(&"separation", 12)
	_tray.position.y = 6.0
	_tray.mouse_filter = Control.MOUSE_FILTER_PASS
	_strip.add_child(_tray)
	_edges = Control.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edges.draw.connect(_draw_tray_edges)
	_strip.add_child(_edges)
	_hint = Control.new()
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.offset_left = -250
	_hint.offset_right = 250
	_hint.offset_top = -108
	_hint.offset_bottom = -32
	_hint.draw.connect(_draw_hint)
	add_child(_hint)
	_bin = _corner_button(&"bin", -252)
	_bin.pressed.connect(_remove_picked)
	_done = _corner_button(&"tick", -122)
	_done.pressed.connect(close)
	_show_parts()
	Events.bed_pick_requested.connect(open_for_bed)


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
	_fill_tray()
	_piece = Vector2i(-1, -1)
	_pick_item(_first_item())
	_show_parts()


## Build mode's other job: choose a bed for one animal. Free beds glow; a
## tap on one moves the animal in, and the tick backs out.
func open_for_bed(animal_uid: String) -> void:
	var sanctuary: Sanctuary = _sanctuary()
	var player: Player = _player()
	if active or sanctuary == null or player == null:
		return
	active = true
	_assigning = animal_uid
	player.stop()
	player.input_enabled = false
	sanctuary.set_build_view(true, true)
	_item = &""
	_piece = Vector2i(-1, -1)
	_pen = -1
	_show_parts()


func close() -> void:
	if not active:
		return
	active = false
	_assigning = ""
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
		_place_tray()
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
	_stock.visible = active and _assigning == ""
	_strip.visible = active and _assigning == ""
	_hint.visible = active and (_assigning != "" or _items.is_empty())
	_hint.queue_redraw()
	_done.visible = active
	_bin.visible = active and (_piece.x >= 0 or _pen >= 0)
	if active:
		_hammer.visible = false


## One button for each plan the player owns.
func _fill_tray() -> void:
	for button: BuildItemButton in _items:
		_tray.remove_child(button)
		button.queue_free()
	_items.clear()
	for buildable_id: StringName in GameState.owned_buildables():
		var button: BuildItemButton = BuildItemButton.new()
		button.data = GameState.buildable_by_id(buildable_id)
		button.pressed.connect(_on_item_pressed.bind(buildable_id))
		_tray.add_child(button)
		_items.append(button)
	_tray_offset = 0.0
	# Shrink back to fit, or a tray that once held more stays that wide.
	_tray.reset_size()


## A tap on a tray button picks it; the end of a swipe does not. A cart is
## not placed anywhere: a tap on it builds it straight onto the wagon.
func _on_item_pressed(buildable_id: StringName) -> void:
	if _tray_swiped:
		return
	if _is_cart(buildable_id):
		if GameState.build_cart(buildable_id):
			_show_wagon()
			_fill_tray()
			_pick_item(_first_item())
			_show_parts()
		return
	_pick_item(buildable_id)


func _is_cart(buildable_id: StringName) -> bool:
	return GameState.CART_IDS.has(buildable_id)


## Slide the view to the wagon, if it is at the sanctuary, to see its new cart.
func _show_wagon() -> void:
	var sanctuary: Sanctuary = _sanctuary()
	var player: Player = _player()
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	if sanctuary and player and wagon and sanctuary.contains(wagon.position):
		_slide(wagon.position - (player.position + player.camera.offset))


## Presses on the tray reach here from its buttons too. One that travels
## sideways becomes a swipe and slides the tray.
func _on_tray_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_tray_pressing = click.pressed
		if click.pressed:
			_tray_press = click.global_position.x
			_tray_swiped = false
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and _tray_pressing:
		if absf(motion.global_position.x - _tray_press) > DRAG_SLOP:
			_tray_swiped = true
		if _tray_swiped:
			_tray_offset -= motion.relative.x
			_place_tray()


## How far the tray can slide: 0 when it all fits.
func _tray_slack() -> float:
	return maxf(0.0, _tray.size.x - _strip.size.x)


## Put the tray where its offset says: centred when it fits, else slid.
func _place_tray() -> void:
	_tray_offset = clampf(_tray_offset, 0.0, _tray_slack())
	_tray.position.x = (_strip.size.x - _tray.size.x) / 2.0 if _tray_slack() == 0.0 else -_tray_offset
	_edges.queue_redraw()


## An arrow at each end where more of the tray is out of sight.
func _draw_tray_edges() -> void:
	var mid: float = _strip.size.y / 2.0
	for side: int in [-1, 1]:
		if (side < 0 and _tray_offset <= 1.0) or (side > 0 and _tray_offset >= _tray_slack() - 1.0):
			continue
		var x: float = 22.0 if side < 0 else _strip.size.x - 22.0
		_edges.draw_circle(Vector2(x, mid), 20.0, Color(0.35, 0.29, 0.26, 0.85))
		_edges.draw_polyline(
			PackedVector2Array([Vector2(x - 4 * side, mid - 9), Vector2(x + 5 * side, mid), Vector2(x - 4 * side, mid + 9)]),
			Color.WHITE, 4.0, true
		)


## The thing picked when nothing else is: the first plan owned, or none.
func _first_item() -> StringName:
	for button: BuildItemButton in _items:
		if not _is_cart(button.data.id):
			return button.data.id
	return &""


func _pick_item(buildable_id: StringName) -> void:
	_item = buildable_id
	_piece = Vector2i(-1, -1)
	_pen = -1
	_mark()


func _pick_piece(cell: Vector2i) -> void:
	_item = &""
	_piece = cell
	_pen = -1
	_mark()


func _pick_pen(index: int) -> void:
	_item = &""
	_piece = Vector2i(-1, -1)
	_pen = index
	_mark()


func _mark() -> void:
	for button: BuildItemButton in _items:
		button.picked = button.data.id == _item
	_bin.visible = active and (_piece.x >= 0 or _pen >= 0)
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary:
		sanctuary.pick(_piece)
		sanctuary.pick_pen(_pen)
		# Glow where the picked thing could go.
		if _pen >= 0:
			sanctuary.show_spots_for(StringName(GameState.pens[_pen].id))
		else:
			sanctuary.show_spots_for(_item if _item != &"" else sanctuary.piece_id(_piece))


func _remove_picked() -> void:
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary and _pen >= 0:
		sanctuary.remove_pen(_pen)
	elif sanctuary and _piece.x >= 0:
		sanctuary.remove_built(_piece)
	_pick_item(_first_item())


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
			# A drag is in screen steps; the view moves in the world's.
			var dragger: Player = _player()
			_slide(-motion.relative / (dragger.camera.zoom if dragger else Vector2.ONE))


## A tap on the world: pick up what is built there, or build or move to it.
func _tap(screen_pos: Vector2) -> void:
	var sanctuary: Sanctuary = _sanctuary()
	if sanctuary == null:
		return
	var world_pos: Vector2 = sanctuary.get_canvas_transform().affine_inverse() * screen_pos
	var cell: Vector2i = sanctuary.cell_at(world_pos)
	if _assigning != "":
		if sanctuary.assign_bed(_assigning, cell):
			close()
		return
	# Placing a pen takes two taps: one shows a see-through pen, a second
	# on it puts the pen there.
	var placing_pen: bool = _pen >= 0 or _is_pen(_item)
	if sanctuary.ghost_at(cell) and sanctuary.ghost_fits():
		var centre: Vector2i = sanctuary.ghost_centre()
		if _pen >= 0:
			if sanctuary.try_move_pen(_pen, centre):
				_pick_pen(_pen)
		else:
			sanctuary.try_build(_item, centre)
		return
	if _item == &"comfy_bed" and sanctuary.piece_id(cell) == &"bed":
		sanctuary.try_upgrade(cell)
	elif sanctuary.has_piece(cell) and not (placing_pen and GameState.is_bed(sanctuary.piece_id(cell))):
		if cell == _piece:
			_pick_item(_first_item())
		else:
			_pick_piece(cell)
	elif _piece.x >= 0:
		if sanctuary.try_move(_piece, cell) == &"ok":
			_pick_piece(cell)
	elif _pen >= 0:
		# Even a tap inside the pen itself shows it there, so it can be nudged.
		sanctuary.preview_pen(StringName(GameState.pens[_pen].id), cell, _pen)
	elif _is_pen(_item) and GameState.pen_at(cell) < 0:
		sanctuary.preview_pen(_item, cell)
	elif GameState.pen_at(cell) >= 0 and not GameState.is_bed(_item):
		# A pen's floor: pick the pen up, unless a bed is about to go in it.
		_pick_pen(GameState.pen_at(cell))
	elif _item != &"":
		sanctuary.try_build(_item, cell)


func _is_pen(buildable_id: StringName) -> bool:
	var data: BuildableData = GameState.buildable_by_id(buildable_id) if buildable_id != &"" else null
	return data != null and data.category == &"pen"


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


func _draw_hint() -> void:
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color("fffaf0")
	pill.set_corner_radius_all(32)
	_hint.draw_style_box(pill, Rect2(Vector2.ZERO, _hint.size))
	var font: Font = get_theme_default_font()
	var text: String = "Tap a free bed" if _assigning != "" else "Buy plans at the shop in town"
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	_hint.draw_string(font, Vector2((_hint.size.x - width) / 2.0, 48), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("5a4a42"))


func _sanctuary() -> Sanctuary:
	return get_tree().get_first_node_in_group(&"sanctuary") as Sanctuary


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player
