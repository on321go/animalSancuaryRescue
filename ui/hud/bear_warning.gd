class_name BearWarning
extends Control
## The warning that opens phase 2: a bear has been spotted in the woods above
## the sanctuary, and how to scare it off. It shows when a bear is called
## (Events.bear_spotted) and waits for a tap or its tick. The player stands
## still while it is up. A save already in phase 2 that was never warned gets
## it the next time the player stands outdoors at the sanctuary.

const PANEL_SIZE: Vector2 = Vector2(660, 470)
const TITLE: String = "A bear has been spotted!"
const LINES: Array[String] = [
	"It is in the woods above the sanctuary,",
	"and it is after the garden.",
	"Take the shovel by the barn doors.",
	"Bang it near the bear to scare it off.",
	"A carrot thrown its way buys time.",
]
## How long the player must have stood at the sanctuary, free to move, before
## an older save's first warning.
const SETTLED: float = 1.5

var showing: bool = false

var _done: IconButton
var _time: float = 0.0
var _settled: float = 0.0
var _picture: Texture2D = load(Bear.ANGRY)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_done = IconButton.new()
	_done.icon = &"tick"
	_done.custom_minimum_size = Vector2(88, 88)
	_done.size = Vector2(88, 88)
	_done.pressed.connect(close)
	_done.visible = false
	add_child(_done)
	Events.bear_spotted.connect(open)
	Events.morning_started.connect(func(_day: int) -> void: close())


func open() -> void:
	showing = true
	_time = 0.0
	_done.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_set_player_input(false)
	queue_redraw()


func close() -> void:
	if not showing:
		return
	showing = false
	_done.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_player_input(true)
	queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(((size - PANEL_SIZE) / 2.0).round(), PANEL_SIZE)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if showing and click and click.pressed:
		accept_event()
		close()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _process(delta: float) -> void:
	if showing:
		_time += delta
		_done.position = panel_rect().position + Vector2(PANEL_SIZE.x / 2.0 - 44.0, PANEL_SIZE.y - 66.0)
		queue_redraw()
		return
	# Phase 2 and never warned: once the player has stood a moment outdoors
	# at the sanctuary with nothing else on the screen.
	if GameState.phase < 2 or GameState.bear_warned or GameState.bear_about:
		_settled = 0.0
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	var sanctuary: Sanctuary = get_tree().get_first_node_in_group(&"sanctuary") as Sanctuary
	var party: BuyCelebration = null
	for sibling: Node in get_parent().get_children():
		if sibling is BuyCelebration:
			party = sibling
	if party and party.busy():
		_settled = 0.0
		return
	if player == null or sanctuary == null or not player.input_enabled or player.is_driving() or not sanctuary.contains(player.position):
		_settled = 0.0
		return
	_settled += delta
	if _settled >= SETTLED:
		_settled = 0.0
		GameState.call_bear()


func _draw() -> void:
	if not showing:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.2, 0.1, 0.45))
	var panel: Rect2 = panel_rect()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.border_color = Color("e2c98f")
	style.set_border_width_all(4)
	style.set_corner_radius_all(32)
	draw_style_box(style, panel)
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x
	draw_string(font, panel.position + Vector2((PANEL_SIZE.x - width) / 2.0, 62), TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color("5a4a42"))
	# The bear, bobbing a little, beside the words.
	var picture: Texture2D = _picture
	var at: Vector2 = panel.position + Vector2(40, 118.0 + roundf(sin(_time * 3.0) * 3.0))
	draw_texture(picture, at)
	for i: int in LINES.size():
		var gap: float = 12.0 if i >= 2 else 0.0
		draw_string(font, panel.position + Vector2(206, 138.0 + 36.0 * i + gap), LINES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("5a4a42") if i >= 2 else Color("8a7a6c"))
	var last: String = "The bear is never hurt."
	width = font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	draw_string(font, panel.position + Vector2((PANEL_SIZE.x - width) / 2.0, PANEL_SIZE.y - 96.0), last, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8a7a6c"))
