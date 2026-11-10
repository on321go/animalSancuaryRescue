class_name TripSummary
extends Control
## The card shown at the signpost: who is in the wagon, and two choices.
## House = go home. Tree = keep exploring.

var _picture: Control
var _rescued: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false
	Events.trip_end_requested.connect(_open)


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.4)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)  # Also blocks taps on the world behind the card.

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override(&"panel", style)
	center.add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 20)
	panel.add_child(column)

	_picture = Control.new()
	_picture.custom_minimum_size = Vector2(360, 170)
	_picture.draw.connect(_draw_picture)
	column.add_child(_picture)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 48)
	column.add_child(row)

	var stay: IconButton = IconButton.new()
	stay.icon = &"tree"
	stay.pressed.connect(_close)
	row.add_child(stay)

	var home: IconButton = IconButton.new()
	home.icon = &"home"
	home.pressed.connect(_go_home)
	row.add_child(home)


func _open() -> void:
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	_rescued = wagon.riders.size() if wagon else 0
	_set_player_input(false)
	_picture.queue_redraw()
	visible = true


func _close() -> void:
	visible = false
	_set_player_input(true)


func _go_home() -> void:
	visible = false
	Events.trip_finished.emit(_rescued)


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


## A wagon, with a heart for each animal on board (or an empty wagon).
func _draw_picture() -> void:
	var c: Vector2 = _picture.size / 2.0 + Vector2(0, 30)
	_picture.draw_rect(Rect2(c + Vector2(-70, -40), Vector2(140, 50)), Color("d08a4a"))
	_picture.draw_rect(Rect2(c + Vector2(-70, -40), Vector2(140, 10)), Color("e2a565"))
	for x: float in [-44.0, 44.0]:
		_picture.draw_circle(c + Vector2(x, 14), 20.0, Color("4a3a30"))
		_picture.draw_circle(c + Vector2(x, 14), 9.0, Color("c9b79c"))
	for i: int in _rescued:
		var x: float = (i - (_rescued - 1) / 2.0) * 56.0
		Emote.draw_heart(_picture, c + Vector2(x, -84), 40.0, Color("ff6f8f"))
