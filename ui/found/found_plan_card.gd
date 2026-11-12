class_name FoundPlanCard
extends Control
## Shown when a plan is picked up out in the world: what it is a plan for,
## and what one costs to build. A tap anywhere puts it away.

const PANEL_SIZE: Vector2 = Vector2(460, 360)

var _panel: Control
var _plan: BuildableData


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
	visible = false
	Events.plan_found.connect(open)


func open(buildable_id: StringName) -> void:
	_plan = GameState.buildable_by_id(buildable_id)
	if _plan == null:
		return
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
	var title: String = "You found a plan!"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 62), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("5a4a42"))
	# The thing itself on a sheet of plan paper.
	var sheet: Rect2 = Rect2((PANEL_SIZE.x - 220.0) / 2.0, 92.0, 220.0, 150.0)
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color("dbe9f8")
	paper.border_color = Color("3f6fa8")
	paper.set_border_width_all(4)
	paper.set_corner_radius_all(14)
	_panel.draw_style_box(paper, sheet)
	BuildIcons.draw(_panel, _plan.id, sheet.get_center() + Vector2(0, BuildIcons.lift(_plan.id) * 1.6), 1.6)
	var name_width: float = font.get_string_size(_plan.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - name_width) / 2.0, 282), _plan.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("5a4a42"))
	# What one costs to build.
	var x: float = (PANEL_SIZE.x - _plan.cost_materials.size() * 70.0) / 2.0
	for item: Variant in _plan.cost_materials:
		ItemIcons.draw(_panel, StringName(item), Vector2(x + 18, 318), 0.65)
		_panel.draw_string(font, Vector2(x + 38, 327), str(int(_plan.cost_materials[item])), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("8a7a6c"))
		x += 70.0
