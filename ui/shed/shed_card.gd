class_name ShedCard
extends Control
## What the supply shed holds: one box for each building material. Opens when
## the bag is tipped in, and marks what was just added.

const PANEL_SIZE: Vector2 = Vector2(760, 310)
const SLOT: float = 150.0

var _panel: Control
## What went in on this visit: item -> how many.
var _added: Dictionary = {}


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
	Events.shed_opened.connect(open)


func open(added: Dictionary) -> void:
	_added = added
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
	var title: String = "Supply shed"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	var count_of: int = ItemIcons.STORED.size()
	var left: float = (PANEL_SIZE.x - count_of * SLOT - (count_of - 1) * 14.0) / 2.0
	for i: int in count_of:
		var item: StringName = ItemIcons.STORED[i]
		var held: int = GameState.shed.get(item, 0)
		var cell: Rect2 = Rect2(left + i * (SLOT + 14.0), 104.0, SLOT, SLOT)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color("f6eedb") if held > 0 else Color("f4f0e6")
		box.set_corner_radius_all(22)
		if held > 0:
			box.border_color = Color("e2c98f")
			box.set_border_width_all(3)
		_panel.draw_style_box(box, cell)
		ItemIcons.draw(_panel, item, cell.get_center() + Vector2(0, -14), 1.7)
		# A long name is written smaller, to stay clear of the number.
		var name_size: int = 17 if font.get_string_size(ItemIcons.label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x <= SLOT - 68.0 else 14
		_panel.draw_string(font, cell.position + Vector2(14, SLOT - 14), ItemIcons.label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, Color("8a7a6c"))
		# How many are in store, bottom right.
		var text: String = str(held)
		var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var badge: Vector2 = cell.end - Vector2(32, 30)
		var badge_box: StyleBoxFlat = StyleBoxFlat.new()
		badge_box.bg_color = Color("5a4a42")
		badge_box.set_corner_radius_all(21)
		var badge_width: float = maxf(42.0, text_width + 22.0)
		_panel.draw_style_box(badge_box, Rect2(badge + Vector2(21.0 - badge_width, -21), Vector2(badge_width, 42)))
		_panel.draw_string(font, badge + Vector2(21.0 - badge_width / 2.0 - text_width / 2.0, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
		# What this visit added, top right, in green.
		var extra: int = _added.get(item, 0)
		if extra > 0:
			var plus: String = "+%d" % extra
			var plus_width: float = font.get_string_size(plus, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			_panel.draw_string(font, Vector2(cell.end.x - 14 - plus_width, cell.position.y + 34), plus, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("4fa35a"))
