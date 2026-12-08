class_name TitleCard
extends Control
## Shown at launch when there is a saved game. A big sun carries on where
## the player left off. A smaller button starts a new game, and asks once
## more first, because that wipes the saved one.

signal new_game_chosen
## The card has been put away, whichever way: the game is on.
signal closed

const PANEL_SIZE: Vector2 = Vector2(760, 520)

var _panel: Control
var _continue: IconButton
var _new_game: BaseButton
var _confirm: BaseButton
var _cancel: IconButton
## True once New Game has been tapped and the card is asking "are you sure?".
var _asking: bool = false
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = Control.new()
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_continue = IconButton.new()
	_continue.icon = &"sun"
	_continue.custom_minimum_size = Vector2(200, 200)
	_continue.size = Vector2(200, 200)
	_continue.position = Vector2(PANEL_SIZE.x / 2.0 - 100.0, 210)
	_continue.pressed.connect(_close)
	_panel.add_child(_continue)
	_new_game = _plain_button(Vector2(PANEL_SIZE.x - 150, PANEL_SIZE.y - 130), Vector2(110, 96), _draw_new_game)
	_new_game.pressed.connect(_ask)
	_confirm = _plain_button(Vector2(PANEL_SIZE.x / 2.0 + 30, 330), Vector2(150, 130), _draw_confirm)
	_confirm.pressed.connect(_wipe)
	_cancel = IconButton.new()
	_cancel.icon = &"back"
	_cancel.size = Vector2(132, 132)
	_cancel.position = Vector2(PANEL_SIZE.x / 2.0 - 180, 330)
	_cancel.pressed.connect(_ask.bind(false))
	_panel.add_child(_cancel)
	_ask(false)
	_set_player_input.call_deferred(false)


func _plain_button(at: Vector2, extent: Vector2, drawer: Callable) -> BaseButton:
	var button: BaseButton = BaseButton.new()
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.size = extent
	button.draw.connect(drawer.bind(button))
	_panel.add_child(button)
	return button


func _ask(asking: bool = true) -> void:
	_asking = asking
	_continue.visible = not asking
	_new_game.visible = not asking
	_confirm.visible = asking
	_cancel.visible = asking


func _wipe() -> void:
	new_game_chosen.emit()
	_close()


func _close() -> void:
	_set_player_input(true)
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	_time += delta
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
	var ink: Color = Color("5a4a42")
	var title: String = "Animal Rescue Sanctuary"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 92), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, ink)
	if _asking:
		# Starting again wipes the saved game: show what would go.
		var warn: String = "Start again? This saved game will be lost."
		var warn_width: float = font.get_string_size(warn, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		_panel.draw_string(font, Vector2((PANEL_SIZE.x - warn_width) / 2.0, 170), warn, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("b5483f"))
		_summary(Vector2(PANEL_SIZE.x / 2.0, 250), font, ink)
		return
	_summary(Vector2(PANEL_SIZE.x / 2.0, 160), font, ink)
	var label: String = "Day %d" % GameState.day
	var label_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - label_width) / 2.0, 446), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("8a7a6c"))


## What the saved game holds: animals in care, adopted pets, tokens.
func _summary(at: Vector2, font: Font, ink: Color) -> void:
	var parts: Array[Array] = [
		["care", GameState.animals_in_care()],
		["home", GameState.animals_with_status(&"adopted").size()],
		["token", GameState.tokens],
	]
	for i: int in parts.size():
		var c: Vector2 = at + Vector2((i - 1) * 150.0 - 24.0, 0)
		match parts[i][0]:
			"care":
				_panel.draw_set_transform(c, 0.0, Vector2(1.0, 0.62))
				_panel.draw_circle(Vector2.ZERO, 22.0, Color("c98f6b"))
				_panel.draw_circle(Vector2.ZERO, 15.0, Color("f3c9a8"))
				_panel.draw_set_transform(Vector2.ZERO)
			"home":
				IconButton.draw_house(_panel, c + Vector2(0, 6), 0.55)
			_:
				TraitIcons.draw_token(_panel, c, 1.1)
		_panel.draw_string(font, c + Vector2(34, 11), str(parts[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, ink)


func _draw_new_game(button: BaseButton) -> void:
	var pressed_now: bool = button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color("f1ebdd")
	style.set_corner_radius_all(18)
	button.draw_style_box(style, Rect2(Vector2.ZERO, button.size))
	# A seedling: a fresh start.
	var c: Vector2 = Vector2(button.size.x / 2.0, 44)
	button.draw_line(c + Vector2(0, 14), c + Vector2(0, -6), Color("5c9a4c"), 4.0, true)
	button.draw_circle(c + Vector2(-9, -10), 8.0, Color("6fbf5f"))
	button.draw_circle(c + Vector2(9, -14), 8.0, Color("6fbf5f"))
	button.draw_rect(Rect2(c + Vector2(-16, 14), Vector2(32, 5)), Color("a8743f"))
	var font: Font = get_theme_default_font()
	var text: String = "New game"
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	button.draw_string(font, Vector2((button.size.x - width) / 2.0, 86), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("8a7a6c"))


func _draw_confirm(button: BaseButton) -> void:
	var pressed_now: bool = button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("c94f3b") if pressed_now else Color("e8674f")
	style.set_corner_radius_all(22)
	button.draw_style_box(style, Rect2(Vector2.ZERO, button.size))
	var c: Vector2 = Vector2(button.size.x / 2.0, 54)
	button.draw_line(c + Vector2(0, 18), c + Vector2(0, -8), Color.WHITE, 5.0, true)
	button.draw_circle(c + Vector2(-11, -12), 10.0, Color.WHITE)
	button.draw_circle(c + Vector2(11, -17), 10.0, Color.WHITE)
	var font: Font = get_theme_default_font()
	var text: String = "Start again"
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	button.draw_string(font, Vector2((button.size.x - width) / 2.0, 108), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
