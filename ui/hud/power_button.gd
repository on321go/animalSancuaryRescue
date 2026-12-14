class_name PowerButton
extends Control
## A power's button at the right thumb (Design Bible: 'The attack test on the
## girl'): the Whistling arrow's, or with `power` set the shock trap's, or
## one of the Mage's (Ice, Wind, Blink), each
## with its own wait. A tap fires the power at once, at the nearest target. Held for a
## moment, the world slows to a tenth and the drag from the button's middle
## aims: letting go outside the button fires that way, letting go on it
## cancels, and after three seconds the aim ends with nothing spent.
## A press that comes during the power's wait is not lost: a finger still
## held as the power comes ready starts the aim, and a tap let go in the
## last moments of the wait fires as it comes ready (PlayerAttack.tap_early).
##
## It follows one pointer of its own, the mouse or a finger, whichever came
## down on it: the first finger on the screen arrives as both, and the one
## that was not taken is left alone. So it can be held and dragged while
## another finger holds the joystick.
## The hold and the aim are timed by the clock on the wall, not the game's,
## which is running slow.

const SIDE: float = 124.0
const HOLD_SECONDS: float = 0.2
const AIM_SECONDS: float = 3.0
## The world's speed while aiming.
const SLOW: float = 0.1
const NONE: int = -1
const MOUSE: int = -2

var attack: PlayerAttack
## Which power this button is: the Whistling arrow, or the shock trap.
var power: StringName = PlayerAttack.ARROW
## True while the world is slowed and the drag aims.
var aiming: bool = false

var _pointer: int = NONE
var _finger: Vector2
var _down_at: int = 0
var _aim_began: int = 0
## The press has had its say (the aim ran out): its release does nothing.
var _spent: bool = false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(SIDE, SIDE)
	size = Vector2(SIDE, SIDE)
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP


func radius() -> float:
	return SIDE / 2.0 - 8.0


func is_held() -> bool:
	return _pointer != NONE


## Only the round face takes a press.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) <= SIDE / 2.0


## The way the drag points, of length 1, or nothing while the finger is still
## on the button (letting go there cancels).
func aim_direction() -> Vector2:
	var pull: Vector2 = _finger - size / 2.0
	return pull.normalized() if aiming and pull.length() > SIDE / 2.0 else Vector2.ZERO


## 1 as the aim begins, 0 as it runs out.
func aim_left() -> float:
	if not aiming:
		return 0.0
	return clampf(1.0 - (Time.get_ticks_msec() - _aim_began) / (AIM_SECONDS * 1000.0), 0.0, 1.0)


func _gui_input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch:
		if touch.pressed and _pointer == NONE:
			_press(touch.index, touch.position)
		elif not touch.pressed and touch.index == _pointer:
			_release()
		accept_event()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag:
		if drag.index == _pointer:
			_finger = drag.position
		accept_event()
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		if click.pressed and _pointer == NONE:
			_press(MOUSE, click.position)
		elif not click.pressed and _pointer == MOUSE:
			_release()
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and _pointer == MOUSE:
		_finger = motion.position
		accept_event()


func _press(pointer: int, at: Vector2) -> void:
	_pointer = pointer
	_finger = at
	_down_at = Time.get_ticks_msec()
	_spent = attack == null or not attack.active()
	queue_redraw()


func _release() -> void:
	if aiming:
		var way: Vector2 = aim_direction()
		_end_aim()
		if way != Vector2.ZERO and attack != null:
			attack.aimed_for(power, way)
	elif not _spent and attack != null:
		if attack.ready_for(power):
			attack.tap_for(power)
		else:
			attack.early_for(power)
	_pointer = NONE
	queue_redraw()


func _end_aim() -> void:
	if aiming:
		aiming = false
		Engine.time_scale = 1.0
	_spent = true


## Let go of everything: the test was switched off, a card opened, the app
## went to the background.
func drop() -> void:
	_end_aim()
	_pointer = NONE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		drop()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		drop()


func _process(_delta: float) -> void:
	if _pointer != NONE:
		var now: int = Time.get_ticks_msec()
		if attack == null or not attack.active():
			drop()
		elif not aiming and not _spent and now - _down_at >= HOLD_SECONDS * 1000.0 and attack.ready_for(power):
			aiming = true
			_aim_began = now
			Engine.time_scale = SLOW
		elif aiming and now - _aim_began >= AIM_SECONDS * 1000.0:
			_end_aim()
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = radius()
	var ready: bool = attack != null and attack.ready_for(power)
	var pressed_now: bool = _pointer != NONE and not _spent
	var sunk: Vector2 = Vector2(0, 3) if pressed_now else Vector2.ZERO
	var fill: Color = Color("ffe2a8") if pressed_now else Color("fff7e8") if ready else Color("e9e4d8")
	var fade: float = 1.0 if ready or pressed_now else 0.6
	if aiming:
		# A ring that runs out with the aim.
		draw_arc(c, r + 7.0, -PI / 2.0, -PI / 2.0 + TAU * aim_left(), 48, Color(1, 0.75, 0.2, 0.95), 6.0, true)
	draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.15))
	draw_circle(c + sunk, r, Color(fill, fade))
	if power == PlayerAttack.TRAP:
		# The shock trap: the pack's device on the ground, crackling.
		draw_set_transform(c + sunk, 0.0, Vector2(2.0, 2.0))
		draw_texture_rect_region(ShockTrap.SHEET, Rect2(-ShockTrap.PIVOT + Vector2(0, 6), ShockTrap.FRAME), Rect2(Vector2(4, 0) * ShockTrap.FRAME, ShockTrap.FRAME), Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
	elif power == PlayerAttack.ICE:
		# Ice: a snowflake.
		var frost: Color = Color(Color("4aa8e0"), fade)
		for i: int in 3:
			var arm: Vector2 = Vector2.UP.rotated(PI / 3.0 * i) * 34.0
			draw_line(c + sunk - arm, c + sunk + arm, frost, 7.0, true)
			for end: float in [-1.0, 1.0]:
				draw_line(c + sunk + arm * end * 0.62, c + sunk + arm * end * 0.62 + arm.rotated(0.9 * end) * 0.3 * end, frost, 5.0, true)
				draw_line(c + sunk + arm * end * 0.62, c + sunk + arm * end * 0.62 + arm.rotated(-0.9 * end) * 0.3 * end, frost, 5.0, true)
		draw_circle(c + sunk, 7.0, Color(Color("d8f2ff"), fade))
	elif power == PlayerAttack.WIND:
		# Wind: three lines blowing to the right, the ends curling.
		var air: Color = Color(Color("6fae9a"), fade)
		for i: int in 3:
			var y: float = -20.0 + i * 20.0
			var reach: float = 26.0 - absf(i - 1) * 10.0 + 8.0
			draw_line(c + sunk + Vector2(-34, y), c + sunk + Vector2(reach, y), air, 6.5, true)
			draw_arc(c + sunk + Vector2(reach, y - 8.0), 8.0, -PI / 2.0, PI / 2.0, 8, air, 6.5, true)
	elif power == PlayerAttack.BLINK:
		# Blink: a spark with four points, and where she was.
		var spark: Color = Color(Color("9a6ae0"), fade)
		draw_set_transform(c + sunk)
		draw_colored_polygon(PackedVector2Array([Vector2(8, -34), Vector2(16, -8), Vector2(42, 0), Vector2(16, 8), Vector2(8, 34), Vector2(0, 8), Vector2(-26, 0), Vector2(0, -8)]), spark)
		for i: int in 3:
			draw_circle(Vector2(-40.0 + i * 3.0, 22.0 - i * 9.0), 4.0 - i, Color(Color("c9a8ff"), fade))
		draw_set_transform(Vector2.ZERO)
	else:
		# The Whistling arrow: an arrow going up and to the right, and its sound.
		var wood: Color = Color(Color("8a5a34"), fade)
		var steel: Color = Color(Color("8f9aa6"), fade)
		draw_set_transform(c + sunk, -PI / 4.0)
		draw_line(Vector2(-34, 0), Vector2(22, 0), wood, 7.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(20, -12), Vector2(40, 0), Vector2(20, 12)]), steel)
		draw_colored_polygon(PackedVector2Array([Vector2(-40, -11), Vector2(-24, 0), Vector2(-40, 11), Vector2(-32, 0)]), Color(Color("c8364b"), fade))
		for i: int in 2:
			draw_arc(Vector2(-6, 0), 20.0 + i * 11.0, PI * 0.62, PI * 0.9, 8, Color(Color("e0902a"), fade), 4.5, true)
			draw_arc(Vector2(-6, 0), 20.0 + i * 11.0, -PI * 0.9, -PI * 0.62, 8, Color(Color("e0902a"), fade), 4.5, true)
		draw_set_transform(Vector2.ZERO)
	var cooldown: float = attack.ratio_for(power) if attack != null else 0.0
	if cooldown > 0.98:
		draw_circle(c, r, Color(0.2, 0.22, 0.25, 0.55))
	elif cooldown > 0.02:
		# A pie that empties clockwise as the power becomes ready again.
		var points: PackedVector2Array = PackedVector2Array([c])
		var steps: int = maxi(3, int(40 * cooldown))
		for i: int in steps + 1:
			var angle: float = -PI / 2.0 + TAU * (1.0 - cooldown) + TAU * cooldown * i / steps
			points.append(c + Vector2.RIGHT.rotated(angle) * r)
		draw_colored_polygon(points, Color(0.2, 0.22, 0.25, 0.55))
