class_name MoveStick
extends Control
## The joystick, for players who chose it in the settings (GameState's
## "joystick" helper). It is not fixed in place: it appears where a thumb
## lands in the lower left of the screen and goes when the thumb lifts. The
## player reads `push` each frame, the same way as a controller's stick.
##
## The game hears touches as a mouse, and the engine makes a mouse of one
## finger only: the first to come down. Buttons answer any finger by
## themselves, but the world hears only the mouse. So the stick takes either
## the mouse or a finger that is not the mouse, whichever comes down in its
## part of the screen with no button under it, and any other such finger that
## touches the world is a tap on what is under it.

## How far the knob goes from where the thumb landed, in HUD pixels.
const REACH: float = 80.0
## A pull shorter than this does nothing, and a short touch that never left
## it is a tap on what is under it.
const DEAD: float = 16.0
const TAP_SECONDS: float = 0.3
## The stick's part of the screen: this much of its width from the left, and
## everything below this much of its height.
const ZONE: Vector2 = Vector2(0.4, 0.4)
## Where the faint stick waits until the stick is first used, from the
## bottom left: above the bag and the hammer.
const REST: Vector2 = Vector2(190, -250)
## The stick is drawn in squares this big.
const PIXEL: float = 6.0
const KNOB: float = 36.0
const NONE: int = -1
const MOUSE: int = -2

## Which way the stick is pushed: a direction of length 1, or nothing.
static var push: Vector2 = Vector2.ZERO

var _pointer: int = NONE
var _origin: Vector2
var _knob: Vector2
var _held: float = 0.0
var _moved: bool = false
## The finger the engine is turning into the mouse, or NONE.
var _mouse_finger: int = NONE
var _used: bool = false
var _was_on: bool = false
var _live: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_was_on = on()
	Events.helpers_changed.connect(_on_helpers_changed)


func _exit_tree() -> void:
	push = Vector2.ZERO


static func on() -> bool:
	return GameState.helper_on(&"joystick")


func is_held() -> bool:
	return _pointer != NONE


## True where a thumb coming down brings up the stick.
func in_zone(at: Vector2) -> bool:
	return at.x < size.x * ZONE.x and at.y > size.y * ZONE.y


func _on_helpers_changed() -> void:
	if on() and not _was_on:
		_used = false
	_was_on = on()
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_drop()


func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch:
		_on_touch(touch)
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag:
		if drag.index == _pointer:
			_pull_to(drag.position)
			get_viewport().set_input_as_handled()
		return
	if _pointer != MOUSE:
		return
	# The mouse holds the stick: its moves and its release are the stick's.
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion:
		_pull_to(motion.position)
		get_viewport().set_input_as_handled()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
		_let_go()
		get_viewport().set_input_as_handled()


func _on_touch(touch: InputEventScreenTouch) -> void:
	# The same rule as the engine's: the first finger down is the mouse until
	# it lifts. Its touches are left alone; its clicks arrive by themselves.
	if touch.pressed and _mouse_finger == NONE:
		_mouse_finger = touch.index
	elif touch.index == _mouse_finger:
		if not touch.pressed:
			_mouse_finger = NONE
	elif touch.index == _pointer and not touch.pressed:
		_let_go()
		get_viewport().set_input_as_handled()


## Presses that no button or card took.
func _unhandled_input(event: InputEvent) -> void:
	if not _live:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		if _pointer == NONE and in_zone(click.position):
			_hold(MOUSE, click.position)
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed or touch.index == _mouse_finger:
		return
	if _pointer == NONE and in_zone(touch.position):
		_hold(touch.index, touch.position)
		return
	# A finger that is neither the mouse nor the stick's: a tap on the world.
	get_viewport().set_input_as_handled()
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.use_at(touch.position)


func _hold(pointer: int, at: Vector2) -> void:
	_pointer = pointer
	_origin = at
	_knob = at
	_held = 0.0
	_moved = false
	get_viewport().set_input_as_handled()
	queue_redraw()


func _pull_to(at: Vector2) -> void:
	_knob = _origin + (at - _origin).limit_length(REACH)
	if _origin.distance_to(at) > DEAD:
		_moved = true
	queue_redraw()


## The thumb lifts. A short touch that never pulled the stick was a tap.
func _let_go() -> void:
	var tapped: bool = not _moved and _held <= TAP_SECONDS
	var at: Vector2 = _origin
	_drop()
	if tapped and _live:
		var player: Player = get_tree().get_first_node_in_group(&"player") as Player
		if player:
			player.use_at(at)


func _drop() -> void:
	if _pointer == NONE:
		return
	_pointer = NONE
	push = Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	var live: bool = on() and player != null and player.input_enabled
	if live != _live:
		_live = live
		queue_redraw()
	if not live:
		# A card opened, or the mode was switched off: the stick goes.
		_drop()
		return
	if _pointer == NONE:
		return
	_held += delta
	var pull: Vector2 = _knob - _origin
	# One speed: past the dead middle the push is whole.
	push = pull.normalized() if pull.length() > DEAD else Vector2.ZERO
	if push != Vector2.ZERO:
		_used = true


func _draw() -> void:
	if not _live:
		return
	if _pointer != NONE:
		draw_stick(self, _origin, _knob, 1.0)
	elif not _used:
		var rest: Vector2 = Vector2(REST.x, size.y + REST.y)
		draw_stick(self, rest, rest, 0.4)


## A cream ring with a knob, in big pixels, a little see-through.
static func draw_stick(canvas: CanvasItem, base: Vector2, knob: Vector2, strength: float) -> void:
	var cream: Color = Color("fff7e8")
	var edge: Color = Color("5a4a42")
	_band(canvas, base, REACH, REACH + PIXEL, Color(edge, 0.4 * strength))
	_band(canvas, base, REACH - PIXEL * 2.0, REACH, Color(cream, 0.75 * strength))
	_band(canvas, base, 0.0, REACH - PIXEL * 2.0, Color(cream, 0.18 * strength))
	_band(canvas, knob, KNOB, KNOB + PIXEL, Color(edge, 0.5 * strength))
	_band(canvas, knob, 0.0, KNOB, Color(cream, 0.9 * strength))


## Every square of the grid whose middle is from `inner` to `outer` away.
static func _band(canvas: CanvasItem, center: Vector2, inner: float, outer: float, color: Color) -> void:
	var middle: Vector2 = center.snappedf(PIXEL)
	var cells: int = ceili(outer / PIXEL)
	for y: int in range(-cells, cells):
		for x: int in range(-cells, cells):
			var away: float = (Vector2(x, y) + Vector2(0.5, 0.5)).length() * PIXEL
			if away >= inner and away < outer:
				canvas.draw_rect(Rect2(middle + Vector2(x, y) * PIXEL, Vector2(PIXEL, PIXEL)), color)
