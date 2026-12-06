class_name RoomCard
extends Control
## Adding a room to the home: opened by a tap on a shut door in a side wall.
## It shows a door and the room's price in mushrooms; tapping the price adds
## the room, and the door is open from then on.

const PANEL_SIZE: Vector2 = Vector2(460, 400)

var room: int = 1

var _panel: Control
var _buy: BaseButton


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
	# An unseen button over the price; the panel draws what it looks like.
	_buy = BaseButton.new()
	_buy.focus_mode = Control.FOCUS_NONE
	_buy.position = _price_rect().position
	_buy.size = _price_rect().size
	_buy.pressed.connect(_on_buy)
	_panel.add_child(_buy)
	visible = false
	Events.room_door_opened.connect(open)


func _price_rect() -> Rect2:
	return Rect2((PANEL_SIZE.x - 200.0) / 2.0, PANEL_SIZE.y - 104.0, 200.0, 72.0)


func open(which: int) -> void:
	if GameState.owns_room(which):
		return
	room = which
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


func _on_buy() -> void:
	if GameState.buy_room(room):
		close()
		Events.bought_at_card.emit(&"room", &"")


func _process(_delta: float) -> void:
	if visible:
		_panel.position = ((size - PANEL_SIZE) / 2.0).round()
		_buy.disabled = GameState.purse < GameState.room_price(room)
		_panel.queue_redraw()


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
	var title: String = "Add a room?"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0 + 20.0, 62), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("5a4a42"))
	# A door, twice its size.
	var region: Rect2 = PixelThings.REGIONS[&"room_door"]
	var extent: Vector2 = region.size * 2.0
	_panel.draw_texture_rect_region(PixelLook.sheet(), Rect2(Vector2(PANEL_SIZE.x / 2.0 - extent.x / 2.0, 96.0), extent), region)
	# What the player has to spend, under the title on the right.
	var purse: String = str(GameState.purse)
	var purse_width: float = font.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	ItemIcons.draw(_panel, &"mushroom", Vector2(PANEL_SIZE.x - 60.0 - purse_width, 104), 0.6)
	_panel.draw_string(font, Vector2(PANEL_SIZE.x - 40.0 - purse_width, 114), purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("5a4a42"))
	# The price.
	var price: Rect2 = _price_rect()
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color("ffe2a8") if _buy.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("fffaf0")
	pill.border_color = Color("e2c98f")
	pill.set_border_width_all(3)
	pill.set_corner_radius_all(32)
	_panel.draw_style_box(pill, price)
	var cost: String = str(GameState.room_price(room))
	var cost_width: float = font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	var start: float = price.get_center().x - (56.0 + cost_width) / 2.0
	ItemIcons.draw(_panel, &"mushroom", Vector2(start + 22.0, price.get_center().y), 0.9)
	_panel.draw_string(font, Vector2(start + 56.0, price.get_center().y + 14.0), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("5a4a42"))
	if _buy.disabled:
		# Too dear for now: washed out.
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1, 0.98, 0.94, 0.6)
		veil.set_corner_radius_all(32)
		_panel.draw_style_box(veil, price)
