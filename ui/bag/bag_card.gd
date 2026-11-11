class_name BagCard
extends Control
## What is in the bag: a grid of slots. Things of one kind stack in a slot,
## and a full stack spills into the next free slot.

const PANEL_SIZE: Vector2 = Vector2(600, 470)
const SLOT: float = 150.0
const COLUMNS: int = 3

var _panel: Control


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
	visible = false


func open() -> void:
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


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
	var title: String = "Bag"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	var stacks: Array[Array] = GameState.bag_stacks()
	var left: float = (PANEL_SIZE.x - COLUMNS * SLOT - (COLUMNS - 1) * 14.0) / 2.0
	for i: int in GameState.BAG_SLOTS:
		var cell: Rect2 = Rect2(
			left + (i % COLUMNS) * (SLOT + 14.0), 104.0 + (i / COLUMNS) * (SLOT + 14.0), SLOT, SLOT
		)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color("f6eedb") if i < stacks.size() else Color("f4f0e6")
		box.set_corner_radius_all(22)
		if i < stacks.size():
			box.border_color = Color("e2c98f")
			box.set_border_width_all(3)
		_panel.draw_style_box(box, cell)
		if i >= stacks.size():
			continue
		var item: StringName = stacks[i][0]
		var count: int = stacks[i][1]
		ItemIcons.draw(_panel, item, cell.get_center() + Vector2(0, -14), 1.7)
		_panel.draw_string(font, cell.position + Vector2(14, SLOT - 14), ItemIcons.label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("8a7a6c"))
		# The count, bottom right; a full stack is marked.
		var text: String = str(count)
		var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var full: bool = count >= GameState.BAG_STACK
		var badge: Vector2 = cell.end - Vector2(30, 30)
		_panel.draw_circle(badge, 21.0, Color("e8674f") if full else Color("5a4a42"))
		_panel.draw_string(font, badge + Vector2(-text_width / 2.0, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
