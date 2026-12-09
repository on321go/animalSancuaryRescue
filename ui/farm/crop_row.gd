class_name CropRow
extends Control
## The row of crops over a garden bed: opened by a tap on an empty bed or a
## growing one. A tap on a crop plants it; a tap anywhere else puts the row
## away. Under each crop, a sun for every morning it takes. The crop a
## growing bed already holds is ringed, and choosing it changes nothing.

const TILE: Vector2 = Vector2(92, 104)
const GAP: float = 8.0
const PAD: float = 12.0
## How far above the bed's foot the row's lower edge floats.
const LIFT: float = 76.0
## One drawn pixel of a crop's picture and of a sun.
const DOT: float = 4.0

var bed: GardenBed
var tiles: Dictionary[StringName, BaseButton] = {}

var _panel: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Unseen, over the whole screen: a tap off the row closes it.
	var away: Control = Control.new()
	away.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	away.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click and click.pressed:
			close()
	)
	add_child(away)
	_panel = Control.new()
	_panel.size = extent()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	for i: int in GameState.CROPS.size():
		var crop: StringName = GameState.CROPS[i]
		var tile: BaseButton = BaseButton.new()
		tile.focus_mode = Control.FOCUS_NONE
		tile.size = TILE
		tile.position = Vector2(PAD + i * (TILE.x + GAP), PAD)
		tile.draw.connect(_draw_tile.bind(tile, crop))
		tile.pressed.connect(choose.bind(crop))
		_panel.add_child(tile)
		tiles[crop] = tile
	visible = false
	Events.crop_row_opened.connect(open)


static func extent() -> Vector2:
	var count: int = GameState.CROPS.size()
	return Vector2(PAD * 2.0 + count * TILE.x + (count - 1) * GAP, PAD * 2.0 + TILE.y)


func open(over: GardenBed) -> void:
	bed = over
	visible = true
	_place()
	_set_player_input(false)


func close() -> void:
	if not visible:
		return
	visible = false
	bed = null
	_set_player_input(true)


func choose(crop: StringName) -> void:
	if bed != null and is_instance_valid(bed):
		GameState.plant_bed(bed.cell, crop)
		bed.queue_redraw()
	close()


func _process(_delta: float) -> void:
	if not visible:
		return
	if bed == null or not is_instance_valid(bed) or not bed.is_inside_tree():
		close()
		return
	_place()
	_panel.queue_redraw()
	for tile: BaseButton in tiles.values():
		tile.queue_redraw()


## Over the bed, and never off the screen.
func _place() -> void:
	var foot: Vector2 = bed.get_viewport().get_canvas_transform() * bed.global_position
	var at: Vector2 = foot - Vector2(_panel.size.x / 2.0, LIFT + _panel.size.y)
	_panel.position = at.clamp(Vector2(8, 8), size - _panel.size - Vector2(8, 8)).round()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _draw_panel() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(26)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, _panel.size))


func _draw_tile(tile: BaseButton, crop: StringName) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("ffe2a8") if tile.get_draw_mode() == BaseButton.DRAW_PRESSED else Color("f6eedb")
	box.set_corner_radius_all(18)
	if bed != null and is_instance_valid(bed) and GameState.bed_crop(bed.cell) == crop:
		# What the bed already grows.
		box.border_color = Color("e2a53f")
		box.set_border_width_all(4)
	tile.draw_style_box(box, Rect2(Vector2.ZERO, TILE))
	ItemIcons.draw_pixels(tile, crop, Vector2(TILE.x / 2.0, 42.0), DOT)
	# A sun for each morning it takes.
	var mornings: int = GameState.CROP_MORNINGS[crop]
	var step: float = DOT * 4.0
	var left: float = TILE.x / 2.0 - (mornings - 1) * step / 2.0
	for i: int in mornings:
		var c: Vector2 = Vector2(left + i * step, TILE.y - 16.0)
		tile.draw_rect(Rect2(c - Vector2(DOT * 1.5, DOT * 1.5), Vector2(DOT * 3.0, DOT * 3.0)), Color("c98a1c"))
		tile.draw_rect(Rect2(c - Vector2(DOT, DOT), Vector2(DOT * 2.0, DOT * 2.0)), Color("ffd24a"))
