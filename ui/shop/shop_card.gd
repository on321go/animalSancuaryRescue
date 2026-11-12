class_name ShopCard
extends Control
## The plan shop: one row for each plan on sale. A row shows the thing, what
## one costs to build, and a button with the plan's price in Heart Tokens.
## A plan already owned shows a tick instead.

const ROW: float = 82.0
## Height of the title strip above the rows.
const TOP: float = 96.0
const WIDTH: float = 660.0

var _panel: Control
var _buttons: Dictionary[StringName, BaseButton] = {}
## Rises from 1 to 0 after a purchase, for the bump on that row.
var _bump: float = 0.0
var _bumped: StringName = &""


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
	_panel.size = Vector2(WIDTH, TOP + _stock().size() * ROW + 16.0)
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
	var stock: Array[StringName] = _stock()
	for i: int in stock.size():
		# An unseen button over the price; the panel draws what it looks like.
		var button: BaseButton = BaseButton.new()
		button.focus_mode = Control.FOCUS_NONE
		button.position = _price_rect(i).position
		button.size = _price_rect(i).size
		button.pressed.connect(_buy.bind(stock[i]))
		_panel.add_child(button)
		_buttons[stock[i]] = button
	visible = false
	Events.shop_opened.connect(open)


## What the shop sells, in order.
func _stock() -> Array[StringName]:
	var stock: Array[StringName] = []
	for buildable_id: StringName in GameState.BUILDABLE_IDS:
		var data: BuildableData = GameState.buildable_by_id(buildable_id)
		if data and data.cost_tokens > 0:
			stock.append(buildable_id)
	return stock


func _price_rect(row: int) -> Rect2:
	return Rect2(WIDTH - 176.0, TOP + row * ROW + 8.0, 148.0, ROW - 24.0)


func open() -> void:
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


func _buy(buildable_id: StringName) -> void:
	if GameState.buy_plan(buildable_id):
		_bump = 1.0
		_bumped = buildable_id


func _process(delta: float) -> void:
	if visible:
		_bump = maxf(0.0, _bump - delta * 2.5)
		_panel.position = ((size - _panel.size) / 2.0).round()
		_panel.queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _draw_panel() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, _panel.size))
	var font: Font = get_theme_default_font()
	var title: String = "Plan shop"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((WIDTH - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	# What the player has to spend, top right.
	var purse: String = str(GameState.tokens)
	var purse_width: float = font.get_string_size(purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	TraitIcons.draw_token(_panel, Vector2(WIDTH - 52.0 - purse_width - 26.0, 56), 1.0)
	_panel.draw_string(font, Vector2(WIDTH - 40.0 - purse_width, 67), purse, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("5a4a42"))
	var stock: Array[StringName] = _stock()
	for i: int in stock.size():
		var data: BuildableData = GameState.buildable_by_id(stock[i])
		var owned: bool = GameState.owns_plan(stock[i])
		var can_pay: bool = GameState.tokens >= data.cost_tokens
		var lift: float = -8.0 * sin(_bump * PI) if _bumped == stock[i] else 0.0
		var row: Rect2 = Rect2(20.0, TOP + i * ROW + lift, WIDTH - 40.0, ROW - 8.0)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color("f6eedb")
		box.set_corner_radius_all(22)
		_panel.draw_style_box(box, row)
		BuildIcons.draw(_panel, stock[i], row.position + Vector2(56, 37 + BuildIcons.lift(stock[i]) * 0.6), 0.6)
		_panel.draw_string(font, row.position + Vector2(118, 32), data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("5a4a42"))
		# What one costs to build.
		var x: float = row.position.x + 118.0
		for item: Variant in data.cost_materials:
			ItemIcons.draw(_panel, StringName(item), Vector2(x + 14, row.position.y + 54), 0.5)
			_panel.draw_string(font, Vector2(x + 30, row.position.y + 62), str(int(data.cost_materials[item])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8a7a6c"))
			x += 58.0
		var price: Rect2 = _price_rect(i)
		price.position.y += lift
		var button: BaseButton = _buttons[stock[i]]
		button.disabled = owned or not can_pay
		if owned:
			TraitIcons.draw_tick(_panel, price.get_center(), 1.9)
			continue
		var pill: StyleBoxFlat = StyleBoxFlat.new()
		pill.bg_color = Color("ffe2a8") if button.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("fffaf0")
		pill.border_color = Color("e2c98f")
		pill.set_border_width_all(3)
		pill.set_corner_radius_all(26)
		_panel.draw_style_box(pill, price)
		var cost: String = str(data.cost_tokens)
		var cost_width: float = font.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		var start: float = price.get_center().x - (44.0 + cost_width) / 2.0
		var fade: float = 1.0 if can_pay else 0.35
		_panel.draw_set_transform(Vector2.ZERO)
		TraitIcons.draw_token(_panel, Vector2(start + 18.0, price.get_center().y), 1.0)
		_panel.draw_string(font, Vector2(start + 44.0, price.get_center().y + 12.0), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(0.35, 0.29, 0.26, fade))
		if not can_pay:
			# Too dear for now: washed out.
			var veil: StyleBoxFlat = StyleBoxFlat.new()
			veil.bg_color = Color(1, 0.98, 0.94, 0.6)
			veil.set_corner_radius_all(26)
			_panel.draw_style_box(veil, price)
