class_name SettingsCard
extends Control
## Settings, opened from the gear button. For now: how much help the player
## gets finding animals. The bush always shakes; paw prints and rings are
## two extra helpers that can be switched on for an easier game. The last
## row is a trial: a choice of three looks for the game (GameState.look).

const PANEL_SIZE: Vector2 = Vector2(760, 610)
const ROW_SIZE: Vector2 = Vector2(660, 92)
const ROWS: Array[Array] = [
	[&"", "The bush shakes", "Always on"],
	[&"tracks", "Paw prints", "Faint tracks that hint at the way"],
	[&"rings", "Rings", "White rings round a shaking bush"],
]
## The three looks, in the order of GameState.LOOKS: its id and its name.
const LOOK_NAMES: Array[Array] = [[&"current", "As it is"], [&"storybook", "Storybook"], [&"pixel", "Pixel"]]
const LOOK_ROW: Rect2 = Rect2(50, 428, 660, 150)
const LOOK_BUTTON: Vector2 = Vector2(200, 78)
const PIXEL_ICON: String = "res://art/animals/pixel/duckling.png"

var _panel: Control
var _look_buttons: Array[BaseButton] = []
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	for i: int in ROWS.size():
		var row: BaseButton = BaseButton.new()
		row.focus_mode = Control.FOCUS_NONE
		row.position = Vector2((PANEL_SIZE.x - ROW_SIZE.x) / 2.0, 110.0 + i * (ROW_SIZE.y + 14.0))
		row.size = ROW_SIZE
		row.disabled = ROWS[i][0] == &""
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE if row.disabled else Control.MOUSE_FILTER_STOP
		row.draw.connect(_draw_row.bind(row, i))
		row.pressed.connect(_toggle.bind(ROWS[i][0]))
		_panel.add_child(row)
	# The look: one row holding three buttons, one of them chosen.
	var looks: Control = Control.new()
	looks.position = LOOK_ROW.position
	looks.size = LOOK_ROW.size
	looks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	looks.draw.connect(_draw_look_row.bind(looks))
	_panel.add_child(looks)
	for i: int in LOOK_NAMES.size():
		var choice: BaseButton = BaseButton.new()
		choice.focus_mode = Control.FOCUS_NONE
		choice.size = LOOK_BUTTON
		choice.position = Vector2(15.0 + i * (LOOK_BUTTON.x + 15.0), 58.0)
		choice.draw.connect(_draw_look.bind(choice, i))
		choice.pressed.connect(GameState.set_look.bind(LOOK_NAMES[i][0]))
		if LOOK_NAMES[i][0] == &"pixel" and ResourceLoader.exists(PIXEL_ICON):
			var picture: TextureRect = TextureRect.new()
			picture.texture = load(PIXEL_ICON)
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			picture.position = Vector2(14, 16)
			choice.add_child(picture)
		looks.add_child(choice)
		_look_buttons.append(choice)
	visible = false


func open() -> void:
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


func _toggle(helper: StringName) -> void:
	GameState.set_helper(helper, not GameState.helper_on(helper))


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_panel.position = ((size - PANEL_SIZE) / 2.0).round()
	_panel.queue_redraw()
	for child: Node in _panel.get_children():
		(child as Control).queue_redraw()
	for choice: BaseButton in _look_buttons:
		choice.queue_redraw()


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
	var title: String = "Help finding animals"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))


func _draw_row(row: BaseButton, index: int) -> void:
	var helper: StringName = ROWS[index][0]
	var always: bool = helper == &""
	var on: bool = always or GameState.helper_on(helper)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("f1f7e8") if on else Color("f4efe4")
	style.set_corner_radius_all(22)
	row.draw_style_box(style, Rect2(Vector2.ZERO, ROW_SIZE))
	# A picture of the helper: a bush, with whatever this row adds.
	var at: Vector2 = Vector2(58, 70)
	var shake: float = sin(_time * 30.0) * 2.5 if fmod(_time, 2.0) < 0.6 else 0.0
	if index == 1:
		for i: int in 3:
			PawTrail.draw_print(row, SpeciesData.Footprint.PAW, Vector2(28.0 + i * 22.0, 58.0 - i * 11.0 + (i % 2) * 12.0), -0.45, 1.0, Color(0.36, 0.3, 0.2, 0.75), 1.25)
		row.draw_set_transform(Vector2.ZERO)
	else:
		var green: Color = Color("479a52")
		row.draw_set_transform(Vector2(shake, 0))
		row.draw_circle(at + Vector2(-11, -14), 15.0, green.darkened(0.08))
		row.draw_circle(at + Vector2(11, -14), 15.0, green.darkened(0.08))
		row.draw_circle(at + Vector2(0, -25), 18.0, green)
		row.draw_set_transform(Vector2.ZERO)
		if index == 2:
			var ring: float = fmod(_time, 1.4) / 1.4
			row.draw_arc(at + Vector2(0, -20), 24.0 + ring * 18.0, 0.0, TAU, 32, Color(0.45, 0.6, 0.75, 1.0 - ring), 3.0, true)
	var font: Font = get_theme_default_font()
	row.draw_string(font, Vector2(124, 42), ROWS[index][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("5a4a42"))
	row.draw_string(font, Vector2(124, 70), ROWS[index][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("8a7a6c"))
	if always:
		return
	# A switch: knob to the right and green when on.
	var track: Rect2 = Rect2(ROW_SIZE.x - 124, 26, 92, 42)
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color("4fae5a") if on else Color("cfc6b6")
	pill.set_corner_radius_all(21)
	row.draw_style_box(pill, track)
	row.draw_circle(Vector2(track.end.x - 21 if on else track.position.x + 21, track.position.y + 21), 17.0, Color.WHITE)


func _draw_look_row(row: Control) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("f4efe4")
	style.set_corner_radius_all(22)
	row.draw_style_box(style, Rect2(Vector2.ZERO, LOOK_ROW.size))
	var font: Font = get_theme_default_font()
	row.draw_string(font, Vector2(24, 36), "The look", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("5a4a42"))
	row.draw_string(font, Vector2(160, 35), "A trial: pick one and see", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("8a7a6c"))


func _draw_look(choice: BaseButton, index: int) -> void:
	var id: StringName = LOOK_NAMES[index][0]
	var on: bool = GameState.look == id
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("dff0d0") if on else Color("fffaf0")
	style.border_color = Color("4fae5a") if on else Color("cfc6b6")
	style.set_border_width_all(4 if on else 2)
	style.set_corner_radius_all(20)
	choice.draw_style_box(style, Rect2(Vector2.ZERO, LOOK_BUTTON))
	# A little bush: plain for the look as it is, inked for the storybook.
	# The pixel look shows the duckling picture instead.
	if id != &"pixel":
		var at: Vector2 = Vector2(36, 56)
		var green: Color = Color("479a52")
		var blobs: Array[Vector3] = [Vector3(-10, -12, 13), Vector3(10, -12, 13), Vector3(0, -22, 16)]
		if id == &"storybook":
			for blob: Vector3 in blobs:
				choice.draw_circle(at + Vector2(blob.x, blob.y), blob.z + 2.5, Color("4a3b36"))
		for i: int in blobs.size():
			choice.draw_circle(at + Vector2(blobs[i].x, blobs[i].y), blobs[i].z, green if i == 2 else green.darkened(0.08))
	var font: Font = get_theme_default_font()
	choice.draw_string(font, Vector2(70, 48), LOOK_NAMES[index][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("5a4a42"))
