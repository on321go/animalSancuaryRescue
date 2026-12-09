class_name StoreCard
extends Control
## The shop's goods for the home: buttons along the top show everything or
## one kind (the drawer's kinds, with the same pictures), and below them a
## tile for each thing of that kind on sale, ten to a
## page (five across and two down) with arrows to turn the page, each with
## its picture, its name and its price in mushrooms. (Rooms are added at
## their doors in the home, not here.) A tap
## on a tile buys one of the piece, and it waits in the player's home to be
## placed (see HomeArrange). A piece can be bought again and again, up to
## Furniture.LIMIT; a small count on its tile says how many the player has,
## and at the limit a tick stands where the price was. It sells to anyone:
## the room at the sanctuary is there from the start.

const PANEL_SIZE: Vector2 = Vector2(1000, 700)
const TILE: Vector2 = Vector2(176, 206)
const GAP: float = 12.0
const TOP: float = 184.0
## The kind buttons: their size, and how far down the panel they are.
const CHIP: Vector2 = Vector2(70, 46)
const CHIP_TOP: float = 126.0
const ACROSS: int = 5
const PER_PAGE: int = 10
## The tallest and widest a picture may be drawn on its tile.
const PICTURE_ROOM: Vector2 = Vector2(150, 104)
## The 'Sell farm goods' tile, beside what the shopkeeper says.
const SELL_SIZE: Vector2 = Vector2(220, 64)
const SELL_AT: Vector2 = Vector2(634, 30)

var _panel: Control
var _tiles: Dictionary[StringName, BaseButton] = {}
## Rises from 1 to 0 after a purchase, for the bump on that tile.
var _bump: float = 0.0
var _bumped: StringName = &""
var _entries: Array[Dictionary] = []
var _page: int = 0
var _turn: Array[BaseButton] = []
## Which kind is shown: empty for all.
var kind: StringName = &""
## The shopkeeper buys eggs and crops: one tap sells every egg in the bag
## and everything in its farm pocket but the carrots.
var sell: BaseButton
var _chips: Dictionary[StringName, BaseButton] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click and click.pressed:
			close()
	)
	add_child(dim)
	_panel = Control.new()
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	var back: IconButton = IconButton.new()
	back.icon = &"back"
	back.custom_minimum_size = Vector2(88, 88)
	back.size = Vector2(88, 88)
	back.position = Vector2(14, 10)
	back.pressed.connect(close)
	_panel.add_child(back)
	# Along the top: everything, then each kind.
	var kinds: Array[StringName] = [&""]
	kinds.append_array(Furniture.KINDS)
	var chips_left: float = (PANEL_SIZE.x - kinds.size() * CHIP.x - (kinds.size() - 1) * 6.0) / 2.0
	for i: int in kinds.size():
		var chip: BaseButton = BaseButton.new()
		chip.focus_mode = Control.FOCUS_NONE
		chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chip.size = CHIP
		chip.position = Vector2(chips_left + i * (CHIP.x + 6.0), CHIP_TOP)
		chip.draw.connect(_draw_chip.bind(chip, kinds[i]))
		chip.pressed.connect(show_kind.bind(kinds[i]))
		_panel.add_child(chip)
		_chips[kinds[i]] = chip
	for entry: Dictionary in Furniture.on_sale():
		var tile: BaseButton = BaseButton.new()
		tile.focus_mode = Control.FOCUS_NONE
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tile.size = TILE
		tile.visible = false
		tile.draw.connect(_draw_tile.bind(tile, entry))
		tile.pressed.connect(_on_buy.bind(entry.id))
		_panel.add_child(tile)
		_tiles[entry.id] = tile
	show_kind(&"")
	# Arrows under the tiles turn the page.
	for way: int in [-1, 1]:
		var arrow: BaseButton = BaseButton.new()
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.size = Vector2(72, 56)
		arrow.position = Vector2(PANEL_SIZE.x / 2.0 + way * 110.0 - 36.0, PANEL_SIZE.y - 70.0)
		arrow.draw.connect(_draw_arrow.bind(arrow, way))
		arrow.pressed.connect(_turn_page.bind(way))
		_panel.add_child(arrow)
		_turn.append(arrow)
	sell = BaseButton.new()
	sell.focus_mode = Control.FOCUS_NONE
	sell.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sell.size = SELL_SIZE
	sell.position = SELL_AT
	sell.draw.connect(_draw_sell)
	sell.pressed.connect(_on_sell)
	_panel.add_child(sell)
	visible = false
	Events.store_opened.connect(open)


func open() -> void:
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


## Show everything on sale, or one kind of it, from its first page.
func show_kind(which: StringName) -> void:
	kind = which
	_page = 0
	_entries = Furniture.on_sale(kind)
	for tile: BaseButton in _tiles.values():
		tile.visible = false
	var left: float = (PANEL_SIZE.x - ACROSS * TILE.x - (ACROSS - 1) * GAP) / 2.0
	for i: int in _entries.size():
		var place: int = i % PER_PAGE
		_tiles[_entries[i].id].position = Vector2(left + (place % ACROSS) * (TILE.x + GAP), TOP + (place / ACROSS) * (TILE.y + GAP))
	for chip: BaseButton in _chips.values():
		chip.queue_redraw()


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
	chip.draw_texture_rect_region(PixelLook.sheet(), Rect2(((chip.size - extent) / 2.0).round(), extent), region)


func pages() -> int:
	return (_entries.size() + PER_PAGE - 1) / PER_PAGE


func _turn_page(way: int) -> void:
	_page = clampi(_page + way, 0, maxi(pages() - 1, 0))


## Whether the player has as many of a piece as anyone may.
func _full(id: StringName) -> bool:
	return GameState.furniture_count(id) >= Furniture.LIMIT


func _on_sell() -> void:
	GameState.sell_goods()


## 'Sell farm goods': how many eggs and crops there are and the mushrooms
## they fetch. Washed out with none to sell.
func _draw_sell() -> void:
	var goods: int = GameState.goods_count()
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("ffe2a8") if sell.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("f6eedb")
	box.set_corner_radius_all(22)
	sell.draw_style_box(box, Rect2(Vector2.ZERO, SELL_SIZE))
	var font: Font = get_theme_default_font()
	var ink: Color = Color("5a4a42")
	Coop.draw_egg(sell, Vector2(22, SELL_SIZE.y / 2.0 - 8.0), 2.0)
	ItemIcons.draw_pixels(sell, &"tomato", Vector2(32, SELL_SIZE.y / 2.0 + 10.0), 2.0)
	sell.draw_string(font, Vector2(50, 27), "Sell farm goods", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, ink)
	var count: String = "x%d" % goods
	sell.draw_string(font, Vector2(50, 53), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	var x: float = 50.0 + font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 16.0
	sell.draw_polyline(PackedVector2Array([Vector2(x, 45), Vector2(x + 18, 45)]), ink, 3.0)
	sell.draw_colored_polygon(PackedVector2Array([Vector2(x + 24, 45), Vector2(x + 15, 39), Vector2(x + 15, 51)]), ink)
	ItemIcons.draw(sell, &"mushroom", Vector2(x + 44, 44), 0.62)
	sell.draw_string(font, Vector2(x + 60, 53), str(GameState.goods_value()), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, ink)
	if goods == 0:
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1, 0.98, 0.94, 0.55)
		veil.set_corner_radius_all(22)
		sell.draw_style_box(veil, Rect2(Vector2.ZERO, SELL_SIZE))


func _on_buy(id: StringName) -> void:
	if GameState.buy_furniture(id):
		_bumped = id
		_bump = 1.0
		Events.bought_at_card.emit(&"furniture", id)


## Where a piece's tile is on the screen.
func tile_rect(id: StringName) -> Rect2:
	return _tiles[id].get_global_rect()


func _process(delta: float) -> void:
	if not visible:
		return
	_bump = maxf(0.0, _bump - delta * 2.5)
	# The tile is there once there is a coop's or a garden bed's plan, or
	# something to sell.
	sell.visible = GameState.goods_count() > 0 or GameState.owns_plan(GameState.COOP) or GameState.owns_plan(GameState.GARDEN_BED)
	sell.disabled = GameState.goods_count() == 0
	sell.queue_redraw()
	_panel.position = ((size - PANEL_SIZE) / 2.0).round()
	_panel.queue_redraw()
	for i: int in _entries.size():
		var tile: BaseButton = _tiles[_entries[i].id]
		tile.visible = i / PER_PAGE == _page
		tile.disabled = not (not _full(_entries[i].id) and GameState.purse >= Furniture.price(_entries[i].id))
		tile.queue_redraw()
	# The arrows stand clear of the dots, however many pages there are.
	for at: int in 2:
		_turn[at].position.x = PANEL_SIZE.x / 2.0 + [-1.0, 1.0][at] * maxf(110.0, pages() * 13.0 + 52.0) - 36.0
	_turn[0].disabled = _page == 0
	_turn[1].disabled = _page >= pages() - 1
	for arrow: BaseButton in _turn:
		arrow.queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _draw_panel() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, PANEL_SIZE))
	var font: Font = get_theme_default_font()
	# The shopkeeper, and what he says.
	Adopter.draw_picture(_panel, Vector2(160, 118), 1.0, Shopkeeper.WHO, 0.0, true)
	var says: String = "Something for your home?"
	if not GameState.home_stored.is_empty():
		says = "It is waiting: press the hammer indoors!"
	if sell.visible:
		# Shorter words leave room for the tile beside them.
		if not GameState.home_stored.is_empty():
			says = "Press the hammer indoors!"
		elif GameState.goods_count() > GameState.eggs:
			says = "From your farm? I'll buy it!"
		elif GameState.eggs > 0:
			says = "Fresh eggs? I'll buy them!"
	_panel.draw_string(font, Vector2(226, 74), says, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("5a4a42"))
	# What the player has to spend, top right.
	var purse: String = str(GameState.purse)
	var purse_width: float = font.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	ItemIcons.draw(_panel, &"mushroom", Vector2(PANEL_SIZE.x - 70.0 - purse_width, 62), 0.8)
	_panel.draw_string(font, Vector2(PANEL_SIZE.x - 44.0 - purse_width, 74), purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("5a4a42"))
	# Which page this is: a dot for each, the open one dark.
	for i: int in pages():
		_panel.draw_circle(Vector2(PANEL_SIZE.x / 2.0 + (i - (pages() - 1) / 2.0) * 26.0, PANEL_SIZE.y - 42.0), 8.0, Color("8a7a6c") if i == _page else Color("e2d6bd"))


func _draw_arrow(arrow: BaseButton, way: int) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("ffe2a8") if arrow.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("f6eedb")
	box.set_corner_radius_all(20)
	arrow.draw_style_box(box, Rect2(Vector2.ZERO, arrow.size))
	var c: Vector2 = arrow.size / 2.0
	var ink: Color = Color("5a4a42") if not arrow.disabled else Color("d8cdb8")
	arrow.draw_colored_polygon(PackedVector2Array([c + Vector2(way * 14, 0), c + Vector2(-way * 10, -15), c + Vector2(-way * 10, 15)]), ink)


func _draw_tile(tile: BaseButton, entry: Dictionary) -> void:
	var id: StringName = entry.id
	var owned: bool = _full(id)
	var count: int = GameState.furniture_count(id)
	var cost: int = Furniture.price(id)
	var can_pay: bool = not tile.disabled
	var bump: float = _bump if _bumped == id else 0.0
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("f1f7e8") if owned else (Color("ffe2a8") if tile.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("f6eedb"))
	box.set_corner_radius_all(22)
	tile.draw_style_box(box, Rect2(Vector2.ZERO, TILE))
	# Its picture, as large as fits at a whole fraction of its size.
	var region: Rect2 = PixelThings.REGIONS[entry.piece]
	var shrink: float = 1.0
	for by: float in [1.0, 2.0 / 3.0, 1.0 / 3.0]:
		shrink = by
		if region.size.x * by <= PICTURE_ROOM.x and region.size.y * by <= PICTURE_ROOM.y:
			break
	var extent: Vector2 = region.size * shrink * (1.0 + bump * 0.12)
	tile.draw_texture_rect_region(PixelLook.sheet(), Rect2((Vector2(TILE.x / 2.0, 12.0 + PICTURE_ROOM.y / 2.0) - extent / 2.0).round(), extent), region)
	var font: Font = get_theme_default_font()
	tile.draw_string(font, Vector2(0, 144), entry.name, HORIZONTAL_ALIGNMENT_CENTER, TILE.x, 18, Color("5a4a42"))
	if count > 0:
		# How many the player has, in the tile's corner.
		var text_count: String = str(count)
		var at: Vector2 = Vector2(TILE.x - 24.0, 24.0)
		tile.draw_circle(at, 15.0 + bump * 4.0, Color("4fae5a"))
		tile.draw_string(font, at + Vector2(-font.get_string_size(text_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x / 2.0, 6.5), text_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	if owned:
		# A green tick: the home has as many as it may.
		var c: Vector2 = Vector2(TILE.x / 2.0, 178)
		tile.draw_circle(c, 17.0 + bump * 5.0, Color("4fae5a"))
		tile.draw_polyline(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(-2, 6), c + Vector2(9, -6)]), Color.WHITE, 4.0, true)
		return
	var text: String = str(cost)
	var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var start: float = (TILE.x - 40.0 - text_width) / 2.0
	ItemIcons.draw(tile, &"mushroom", Vector2(start + 14.0, 178), 0.62)
	tile.draw_string(font, Vector2(start + 40.0, 188), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("5a4a42"))
	if not can_pay:
		# Too dear for now, or no home to put it in: washed out.
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1, 0.98, 0.94, 0.55)
		veil.set_corner_radius_all(22)
		tile.draw_style_box(veil, Rect2(Vector2.ZERO, TILE))
