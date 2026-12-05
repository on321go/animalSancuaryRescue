class_name HomeArrange
extends Control
## Moving the furniture about in the player's home. A hammer, at the bottom
## right, shows while the player is in their home; pressing it
## starts: the player stands still, every piece glows, a tap on a piece picks
## it and shows where it may go, and a tap on one of those places puts it
## there. The tick in the same corner stops.

var active: bool = false

var _hammer: IconButton
var _done: IconButton


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hammer = _corner(&"hammer")
	_hammer.pressed.connect(open)
	_done = _corner(&"tick")
	_done.pressed.connect(close)


func _corner(icon: StringName) -> IconButton:
	var button: IconButton = IconButton.new()
	button.icon = icon
	button.custom_minimum_size = Vector2(104, 104)
	button.size = Vector2(104, 104)
	# Bottom right: clear of the room, which the bag's corner is not.
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -122
	button.offset_top = -122
	button.offset_right = -18
	button.offset_bottom = -18
	button.visible = false
	add_child(button)
	return button


func _island() -> Island:
	return get_tree().get_first_node_in_group(&"island") as Island


func open() -> void:
	var island: Island = _island()
	if active or island == null or not island.in_home():
		return
	active = true
	island.player.stop()
	island.player.input_enabled = false
	island.home_room.set_arranging(true)


func close() -> void:
	if not active:
		return
	active = false
	var island: Island = _island()
	if island:
		island.home_room.set_arranging(false)
		island.player.input_enabled = true


func _process(_delta: float) -> void:
	var island: Island = _island()
	var home: bool = island != null and island.in_home()
	if active and not home:
		close()
	_hammer.visible = home and not active and island.player.input_enabled
	_done.visible = active


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		var island: Island = _island()
		if island:
			island.home_room.arrange_tap(island.get_canvas_transform().affine_inverse() * click.position)
			get_viewport().set_input_as_handled()
