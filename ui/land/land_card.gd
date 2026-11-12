class_name LandCard
extends Control
## Buying the next field for the sanctuary: a picture of more land and its
## price in Heart Tokens. Tapping the price buys it and closes the card.

const PANEL_SIZE: Vector2 = Vector2(520, 380)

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
	Events.land_sign_opened.connect(open)


func _price_rect() -> Rect2:
	return Rect2((PANEL_SIZE.x - 200.0) / 2.0, PANEL_SIZE.y - 104.0, 200.0, 72.0)


func open() -> void:
	if GameState.land_price() < 0:
		return
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


func _on_buy() -> void:
	if GameState.buy_land():
		close()


func _process(_delta: float) -> void:
	if visible:
		_panel.position = ((size - PANEL_SIZE) / 2.0).round()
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
	var title: String = "More land"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	# What the player has to spend, top right.
	var purse: String = str(GameState.tokens)
	var purse_width: float = font.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	TraitIcons.draw_token(_panel, Vector2(PANEL_SIZE.x - 52.0 - purse_width - 26.0, 56), 1.0)
	_panel.draw_string(font, Vector2(PANEL_SIZE.x - 40.0 - purse_width, 67), purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("5a4a42"))
	# The picture: the land owned, and the new field beside it with a hedge.
	var owned: Rect2 = Rect2(PANEL_SIZE.x / 2.0 - 150.0, 150.0, 300.0, 70.0)
	var field: Rect2 = Rect2(owned.position.x, 104.0, 300.0, 46.0)
	_panel.draw_rect(owned, Color("a6dc84"))
	_panel.draw_rect(field, Color("c7ecb0"))
	_panel.draw_rect(field, Color("4f9a4a"), false, 6.0)
	_panel.draw_rect(Rect2(owned.position + Vector2(30, 16), Vector2(90, 40)), Color("e7d9a8"))
	IconButton.draw_house(_panel, owned.position + Vector2(220, 34), 0.5)
	_panel.draw_string(font, field.position + Vector2(126, 36), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("4f9a4a"))
	# The price.
	var price: Rect2 = _price_rect()
	var can_pay: bool = GameState.tokens >= GameState.land_price()
	_buy.disabled = not can_pay
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color("ffe2a8") if _buy.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("fffaf0")
	pill.border_color = Color("e2c98f")
	pill.set_border_width_all(3)
	pill.set_corner_radius_all(32)
	_panel.draw_style_box(pill, price)
	var cost: String = str(GameState.land_price())
	var cost_width: float = font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	var start: float = price.get_center().x - (50.0 + cost_width) / 2.0
	TraitIcons.draw_token(_panel, Vector2(start + 20.0, price.get_center().y), 1.15)
	_panel.draw_string(font, Vector2(start + 50.0, price.get_center().y + 14.0), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("5a4a42"))
	if not can_pay:
		# Too dear for now: washed out.
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1, 0.98, 0.94, 0.6)
		veil.set_corner_radius_all(32)
		_panel.draw_style_box(veil, price)
