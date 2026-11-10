class_name SleepCard
extends Control
## Bedtime. First asks "go to sleep?" (moon = yes, arrow = not yet) and shows
## who still needs something. After sleeping it becomes the Daily Care
## Journal: one row per healing animal with its care days as dots, then a
## sun button to start the morning.

enum Mode { ASK, JOURNAL }

var _mode: Mode = Mode.ASK
var _picture: Control
var _rows: VBoxContainer
var _back: IconButton
var _go: IconButton


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false
	Events.sleep_requested.connect(_open)


func _build() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.08, 0.1, 0.25, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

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
	column.add_theme_constant_override(&"separation", 16)
	panel.add_child(column)

	_picture = Control.new()
	_picture.custom_minimum_size = Vector2(380, 110)
	_picture.draw.connect(_draw_picture)
	column.add_child(_picture)

	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override(&"separation", 8)
	column.add_child(_rows)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override(&"separation", 48)
	column.add_child(buttons)

	_back = IconButton.new()
	_back.icon = &"back"
	_back.pressed.connect(_close)
	buttons.add_child(_back)

	_go = IconButton.new()
	_go.pressed.connect(_on_go)
	buttons.add_child(_go)


func _open() -> void:
	_mode = Mode.ASK
	_back.visible = true
	_go.icon = &"moon"
	_go.queue_redraw()
	_fill_rows()
	_picture.queue_redraw()
	_set_player_input(false)
	visible = true


func _close() -> void:
	visible = false
	_set_player_input(true)


func _on_go() -> void:
	if _mode == Mode.ASK:
		DayClock.sleep()
		_mode = Mode.JOURNAL
		_back.visible = false
		_go.icon = &"sun"
		_go.queue_redraw()
		_fill_rows()
		_picture.queue_redraw()
	else:
		visible = false
		Events.morning_started.emit(GameState.day)


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


## One row per animal in care: its picture, then what it still needs (when
## asking) or its care-day dots (in the journal).
func _fill_rows() -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var advanced: Dictionary = {}
	for result: Dictionary in DayClock.last_night:
		advanced[result.uid] = result.advanced
	for record: Dictionary in GameState.animals.values():
		if record.status != "healing" and record.status != "ready":
			continue
		var row: CareRow = CareRow.new()
		row.record = record
		row.show_needs = _mode == Mode.ASK
		row.just_advanced = _mode == Mode.JOURNAL and advanced.get(record.uid, false)
		_rows.add_child(row)


func _draw_picture() -> void:
	var c: Vector2 = _picture.size / 2.0
	if _mode == Mode.ASK:
		IconButton.draw_moon(_picture, c, 1.3)
		for offset: Vector2 in [Vector2(-110, -20), Vector2(96, -30), Vector2(130, 24), Vector2(-80, 30)]:
			_picture.draw_circle(c + offset, 3.5, Color("f2c14a"))
	else:
		IconButton.draw_sun(_picture, c, 1.3)
