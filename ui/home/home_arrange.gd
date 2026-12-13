class_name HomeArrange
extends Control
## Moving the furniture about in the player's home, their room at the
## sanctuary and its barn. A hammer, at the bottom
## right, shows while the player is in one of them, with a count on it of the
## pieces waiting to be placed. Pressing it starts: the player stands still,
## every piece glows, a tap on a piece picks it and shows where it may go,
## and a tap on one of those places puts it there. With a piece picked, two
## more buttons turn it round or put it away. What is put away, and what has
## just been bought, waits in a drawer down the right of the screen, inside
## the screen's safe area (a phone's cut-out), with the room held to the left
## of it: buttons along its top show everything or one
## kind (seats, tables, storage, plants, beds, rugs, bathroom, kitchen, lamps, wall
## pieces, the barn's), in four rows of three, and the pieces below
## scroll. A tap on one there picks it to be placed. A tab on the drawer's
## inner edge folds it away to the screen's edge and brings it back; folded,
## the tab wears the count of pieces waiting, and the mini-map, which the
## drawer stands over, shows again. The drawer folds by itself when
## a piece is picked from it, and comes back when that piece is placed, put
## away or let go. The tick in the hammer's corner stops.

const TILE: float = 80.0
const TILE_GAP: float = 6.0
## The drawer: its size, and how far it stands from the screen's right edge
## (or from the safe area's, on a phone with a cut-out). While arranging, the
## room is held to the left of it.
const DRAWER: Vector2 = Vector2(196, 500)
const DRAWER_EDGE: float = 8.0
## The drawer's middle is this far above the screen's, clear of the round
## buttons in the corner below it.
const DRAWER_RISE: float = 14.0
## The tab on its inner edge, and how long a fold takes.
const TAB: Vector2 = Vector2(44, 104)
const FOLD_SECONDS: float = 0.18
## The room keeps this far from the drawer's tab, and from the screen's left edge.
const ROOM_GAP: float = 6.0
## How fast the room is slid aside, in the world's pixels a second.
const HOLD_SPEED: float = 900.0
const CHIP: Vector2 = Vector2(58, 42)
const CHIPS_ACROSS: int = 3
## Where the pieces start under the kind buttons.
const CHIPS_DEEP: float = 196.0

var active: bool = false
## The drawer is folded away to the screen's edge, with only its tab showing.
var folded: bool = false
## For a driver: the safe area's insets (left, right) in the HUD's units, in
## place of the screen's own. Below zero: the screen's.
static var test_insets: Vector2 = Vector2(-1, -1)

var _hammer: IconButton
var _done: IconButton
var _flip: IconButton
var _away: IconButton
var _tray: Control
var _tab: BaseButton
var _map: MiniMap
## How far folded the drawer is now, from 0 (out) to 1 (away).
var _fold: float = 0.0
## The piece the drawer folded itself for: it comes back when that piece is
## no longer the one picked.
var _folded_for: StringName = &""
var _scroll: ScrollContainer
var _grid: GridContainer
## Which kind the drawer shows: empty for all.
var kind: StringName = &""
var _shown_kind: StringName = &"?"
var _chips: Dictionary[StringName, BaseButton] = {}
var _badge: Control
## The drawer's tiles by piece, and the pieces they were made for.
var _tiles: Dictionary[StringName, BaseButton] = {}
var _tiled: Array[StringName] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tray = Control.new()
	_tray.size = DRAWER
	_tray.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tray.draw.connect(_draw_drawer)
	_tray.visible = false
	add_child(_tray)
	# Along the top: everything, then each kind.
	var kinds: Array[StringName] = [&""]
	kinds.append_array(Furniture.KINDS)
	for i: int in kinds.size():
		var chip: BaseButton = BaseButton.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chip.size = CHIP
		chip.position = Vector2(7.0 + (i % CHIPS_ACROSS) * (CHIP.x + 4.0), 8.0 + (i / CHIPS_ACROSS) * (CHIP.y + 4.0))
		chip.draw.connect(_draw_chip.bind(chip, kinds[i]))
		chip.pressed.connect(func() -> void: kind = kinds[i])
		_tray.add_child(chip)
		_chips[kinds[i]] = chip
	# Below: the pieces, two across, scrolling.
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(6, CHIPS_DEEP + 6.0)
	_scroll.size = Vector2(DRAWER.x - 10.0, DRAWER.y - CHIPS_DEEP - 14.0)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tray.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", int(TILE_GAP))
	_grid.add_theme_constant_override(&"v_separation", int(TILE_GAP))
	_scroll.add_child(_grid)
	_tab = BaseButton.new()
	_tab.focus_mode = Control.FOCUS_NONE
	_tab.size = TAB
	_tab.visible = false
	_tab.draw.connect(_draw_tab)
	_tab.pressed.connect(_on_tab_pressed)
	add_child(_tab)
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
	folded = false
	_folded_for = &""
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


## The safe area's insets at the screen's left and right, in the HUD's
## units: what a phone's cut-out and rounded corners take. None on a desktop.
func insets() -> Vector2:
	if test_insets.x >= 0.0:
		return test_insets
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var screen: Vector2i = DisplayServer.screen_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or screen.x <= 0:
		return Vector2.ZERO
	var stretch: float = maxf(0.01, get_viewport().get_stretch_transform().get_scale().x)
	return Vector2(maxf(0.0, safe.position.x), maxf(0.0, screen.x - safe.end.x)) / stretch


## Where the drawer's left edge is when it is out.
func drawer_left() -> float:
	return size.x - insets().y - DRAWER_EDGE - DRAWER.x


func _on_tab_pressed() -> void:
	folded = not folded
	_folded_for = &""


## The drawer and its tab where the fold has them, and the room held to the
## left of the drawer while the furniture is moved about.
func _place_drawer(delta: float, island: Island) -> void:
	var picked: StringName = island.home_room.picked if active and island else &""
	if _folded_for != &"" and picked != _folded_for:
		# The piece it folded for is placed, put away or let go.
		_folded_for = &""
		folded = false
	_fold = move_toward(_fold, 1.0 if folded else 0.0, delta / FOLD_SECONDS) if active else 0.0
	var away: float = size.x + 4.0
	var left: float = lerpf(drawer_left(), away, _fold)
	var top: float = size.y / 2.0 - DRAWER.y / 2.0 - DRAWER_RISE
	_tray.position = Vector2(left, top).round()
	_tray.visible = active and _fold < 1.0
	_tab.position = Vector2(minf(left, size.x - insets().y) - TAB.x + 2.0, top + (DRAWER.y - TAB.y) / 2.0).round()
	_tab.visible = active
	_tab.queue_redraw()
	# The mini-map is where the drawer stands: it steps aside while the
	# drawer is out and is back when it is folded.
	if _map == null:
		for other: Node in get_parent().get_children():
			if other is MiniMap:
				_map = other
	if _map:
		_map.modulate.a = _fold if active else 1.0
	if island == null:
		return
	var room: HomeRoom = island.home_room
	var want: float = 0.0
	if active:
		var to_screen: Transform2D = island.get_canvas_transform()
		var by: float = maxf(0.01, to_screen.get_scale().x)
		var seen: Rect2 = to_screen * HomeRoom.framed(HomeRoom.FLOORS[room.current_room()])
		# Where the room's sides would be with nothing held.
		var right: float = seen.end.x + roundf(room.hold_left) * by
		var room_left: float = seen.position.x + roundf(room.hold_left) * by
		want = clampf(right - (drawer_left() - TAB.x + 2.0 - ROOM_GAP), 0.0, maxf(0.0, room_left - insets().x - ROOM_GAP)) / by
	room.hold_left = move_toward(room.hold_left, want, delta * HOLD_SPEED)


func _process(delta: float) -> void:
	var island: Island = _island()
	var home: bool = island != null and island.in_home()
	if active and not home:
		close()
	_place_drawer(delta, island)
	_hammer.visible = home and not active and island.player.input_enabled
	_done.visible = active
	var picked: StringName = island.home_room.picked if active else &""
	var out: bool = picked != &"" and not GameState.home_stored.has(picked)
	_flip.visible = out
	_away.visible = out and GameState.can_store(picked)
	_lay_tray()
	_badge.queue_redraw()


## The pieces put away that are of the kind being shown: one of each, the
## copy that has waited longest. More of the same share its tile.
func shown() -> Array[StringName]:
	var ids: Array[StringName] = []
	var seen: Array[StringName] = []
	for id: StringName in GameState.home_stored:
		if (kind == &"" or Furniture.kind_of(id) == kind) and not seen.has(Furniture.sold_as(id)):
			seen.append(Furniture.sold_as(id))
			ids.append(id)
	return ids


## How many of a piece are put away.
func waiting(id: StringName) -> int:
	var count: int = 0
	for other: StringName in GameState.home_stored:
		if Furniture.sold_as(other) == Furniture.sold_as(id):
			count += 1
	return count


## The drawer's tiles: one for each piece put away of the kind shown, made
## afresh when either changes.
func _lay_tray() -> void:
	var stored: Array[StringName] = shown() if active else ([] as Array[StringName])
	if stored != _tiled or kind != _shown_kind:
		if kind != _shown_kind:
			_scroll.scroll_vertical = 0
		for tile: BaseButton in _tiles.values():
			_grid.remove_child(tile)
			tile.queue_free()
		_tiles.clear()
		_tiled = stored
		_shown_kind = kind
		for id: StringName in stored:
			var tile: BaseButton = BaseButton.new()
			tile.focus_mode = Control.FOCUS_NONE
			# A finger dragged over a tile scrolls the drawer.
			tile.mouse_filter = Control.MOUSE_FILTER_PASS
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.custom_minimum_size = Vector2(TILE, TILE)
			tile.draw.connect(_draw_tile.bind(tile, id))
			tile.pressed.connect(_pick_stored.bind(id))
			_grid.add_child(tile)
			_tiles[id] = tile
	for tile: BaseButton in _tiles.values():
		tile.queue_redraw()
	for chip: BaseButton in _chips.values():
		chip.queue_redraw()
	_tray.queue_redraw()


func _draw_drawer() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(1, 0.98, 0.94, 0.96)
	box.set_corner_radius_all(22)
	_tray.draw_style_box(box, Rect2(Vector2.ZERO, _tray.size))
	_tray.draw_line(Vector2(10, CHIPS_DEEP), Vector2(_tray.size.x - 10, CHIPS_DEEP), Color("eadfc8"), 2.0)
	if _tiled.is_empty():
		var font: Font = get_theme_default_font()
		var says: String = "Nothing put away" if GameState.home_stored.is_empty() else "None of these"
		_tray.draw_string(font, Vector2(0, CHIPS_DEEP + 54.0), says, HORIZONTAL_ALIGNMENT_CENTER, _tray.size.x, 16, Color("8a7a6c"))


## A button for everything (four squares) or for one kind (a piece of it).
func _draw_chip(chip: BaseButton, which: StringName) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("ffe2a8") if kind == which else Color("f1e9d8")
	box.border_color = Color("e2a13a") if kind == which else Color(0, 0, 0, 0)
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	chip.draw_style_box(box, Rect2(Vector2.ZERO, chip.size))
	if which == &"":
		for at: Vector2 in [Vector2(-7, -7), Vector2(7, -7), Vector2(-7, 7), Vector2(7, 7)]:
			chip.draw_rect(Rect2(chip.size / 2.0 + at - Vector2(5, 5), Vector2(10, 10)), Color("8a7a6c"))
		return
	var region: Rect2 = PixelThings.REGIONS[Furniture.KIND_PICTURE[which]]
	var by: float = minf((chip.size.x - 10.0) / region.size.x, (chip.size.y - 8.0) / region.size.y)
	for step: float in [1.0, 2.0 / 3.0, 1.0 / 2.0, 1.0 / 3.0, 1.0 / 4.0, 1.0 / 6.0]:
		if step <= by:
			by = step
			break
	var extent: Vector2 = region.size * by
	# Faint if nothing of this kind is put away.
	var waiting: bool = false
	for id: StringName in GameState.home_stored:
		waiting = waiting or Furniture.kind_of(id) == which
	chip.draw_texture_rect_region(PixelLook.sheet(), Rect2(((chip.size - extent) / 2.0).round(), extent), region, Color(1, 1, 1, 1.0 if waiting else 0.35))


func _pick_stored(id: StringName) -> void:
	var island: Island = _island()
	if island:
		island.home_room.pick(id if island.home_room.picked != id else &"")
		if island.home_room.picked == id:
			# Out of the way, so the floor is clear to place it.
			folded = true
			_folded_for = id


## The tab: an arrow pointing the way the drawer will go, and, folded, the
## count of pieces waiting.
func _draw_tab() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("ffe2a8") if _tab.get_draw_mode() == BaseButton.DRAW_PRESSED else Color(1, 0.98, 0.94, 0.96)
	box.border_color = Color("e2d6bd")
	box.set_border_width_all(3)
	box.border_width_right = 0
	box.corner_radius_top_left = 18
	box.corner_radius_bottom_left = 18
	_tab.draw_style_box(box, Rect2(Vector2.ZERO, TAB))
	var mid: Vector2 = TAB / 2.0 + Vector2(1, 0)
	var way: float = -1.0 if folded else 1.0
	_tab.draw_colored_polygon(PackedVector2Array([mid + Vector2(9.0 * way, 0), mid + Vector2(-7.0 * way, -13), mid + Vector2(-7.0 * way, 13)]), Color("8a7a6c"))
	if folded and not GameState.home_stored.is_empty():
		_draw_count(_tab, Vector2(TAB.x / 2.0 + 1.0, 20.0), GameState.home_stored.size(), Color("e8574f"))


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
		if region.size.x * by <= TILE - 12.0 and region.size.y * by <= TILE - 12.0:
			shrink = by
			break
	var extent: Vector2 = region.size * shrink
	tile.draw_texture_rect_region(PixelLook.sheet(), Rect2(((tile.size - extent) / 2.0).round(), extent), region)
	# How many of it are waiting, if more than one.
	var count: int = waiting(id)
	if count > 1:
		_draw_count(tile, Vector2(tile.size.x - 15.0, 15.0), count, Color("8a7a6c"))


## A small round count.
static func _draw_count(on: CanvasItem, at: Vector2, count: int, colour: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var text: String = str(count)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	on.draw_circle(at, 13.0, colour)
	on.draw_string(font, at + Vector2(-width / 2.0, 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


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
