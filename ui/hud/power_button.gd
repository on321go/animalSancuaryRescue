class_name PowerButton
extends Control
## A power's button at the right thumb (Design Bible: 'The attack test on the
## girl'): the Whistling arrow's, or with `power` set the shock trap's, or
## one of the Mage's (Ice, Wind, Blink) or the Warrior's (Charge, Stomp,
## Sweep), each with its own wait. A tap fires the power at once, at the nearest target. Held for a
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
## Above 0 the power is locked until that level (Design Bible: 'Powers by
## level and the level points (step C)'): the button is greyed under a
## padlock with the level on a badge, and a tap only says so in a note.
var locked_level: int = 0

var _pointer: int = NONE
var _finger: Vector2
var _down_at: int = 0
var _aim_began: int = 0
## The press has had its say (the aim ran out): its release does nothing.
var _spent: bool = false
## When a locked button last said its level, so a drumming finger says it once.
var _said_at: int = -10000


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
	if locked_level > 0:
		_spent = true
		if _down_at - _said_at > 2500:
			_said_at = _down_at
			Events.journey_noted.emit("!%s · Level %d" % [GameState.POWER_NAMES[power], locked_level])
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
		elif locked_level > 0:
			pass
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
	var ready: bool = attack != null and attack.ready_for(power) and locked_level == 0
	var pressed_now: bool = _pointer != NONE and not _spent
	var sunk: Vector2 = Vector2(0, 3) if pressed_now else Vector2.ZERO
	var fill: Color = Color("ffe2a8") if pressed_now else Color("fff7e8") if ready else Color("e9e4d8")
	var fade: float = 1.0 if ready or pressed_now else 0.6
	if aiming:
		# A ring that runs out with the aim.
		draw_arc(c, r + 7.0, -PI / 2.0, -PI / 2.0 + TAU * aim_left(), 48, Color(1, 0.75, 0.2, 0.95), 6.0, true)
	draw_circle(c + Vector2(0, 4), r, Color(0, 0, 0, 0.15))
	draw_circle(c + sunk, r, Color(fill, fade))
	draw_icon(self, c + sunk, power, fade)
	if locked_level > 0:
		# Locked until its level: a padlock over its picture, and the level.
		draw_circle(c, r, Color(0.92, 0.9, 0.86, 0.6))
		var metal: Color = Color("5a4a42")
		draw_arc(c + Vector2(0, -8), 13.0, PI, TAU, 12, metal, 6.0)
		draw_rect(Rect2(c + Vector2(-20, -8), Vector2(40, 30)), metal)
		draw_rect(Rect2(c + Vector2(-3, 2), Vector2(6, 10)), Color("f6c945"))
		var at: Vector2 = c + Vector2(r - 12.0, -r + 12.0)
		var font: Font = get_theme_default_font()
		var number: String = str(locked_level)
		var wide: float = font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_circle(at, 19.0, Color("5a4a42"))
		draw_string(font, at + Vector2(-wide / 2.0, 9), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
		return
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


## A power's picture, as its button has it, with its middle at `c`: on the
## button, and beside the badge on a level's banner (BuyCelebration).
static func draw_icon(on: CanvasItem, c: Vector2, power: StringName, fade: float = 1.0) -> void:
	if power == PlayerAttack.TRAP:
		# The shock trap: the pack's device on the ground, crackling.
		on.draw_set_transform(c, 0.0, Vector2(2.0, 2.0))
		on.draw_texture_rect_region(ShockTrap.SHEET, Rect2(-ShockTrap.PIVOT + Vector2(0, 6), ShockTrap.FRAME), Rect2(Vector2(4, 0) * ShockTrap.FRAME, ShockTrap.FRAME), Color(1, 1, 1, fade))
		on.draw_set_transform(Vector2.ZERO)
	elif power == PlayerAttack.DOG:
		# Her dog: its head, from its own picture, at twice its size.
		var head: Rect2 = Rect2(20, 0, 38, 38)
		on.draw_set_transform(c, 0.0, Vector2(2.0, 2.0))
		on.draw_texture_rect_region(Dog.CALM, Rect2(-head.size / 2.0 + Vector2(-1, 1), head.size), head, Color(1, 1, 1, fade))
		on.draw_set_transform(Vector2.ZERO)
	elif power == PlayerAttack.ICE:
		# Ice: a snowflake.
		var frost: Color = Color(Color("4aa8e0"), fade)
		for i: int in 3:
			var arm: Vector2 = Vector2.UP.rotated(PI / 3.0 * i) * 34.0
			on.draw_line(c - arm, c + arm, frost, 7.0, true)
			for end: float in [-1.0, 1.0]:
				on.draw_line(c + arm * end * 0.62, c + arm * end * 0.62 + arm.rotated(0.9 * end) * 0.3 * end, frost, 5.0, true)
				on.draw_line(c + arm * end * 0.62, c + arm * end * 0.62 + arm.rotated(-0.9 * end) * 0.3 * end, frost, 5.0, true)
		on.draw_circle(c, 7.0, Color(Color("d8f2ff"), fade))
	elif power == PlayerAttack.WIND:
		# Wind: three lines blowing to the right, the ends curling.
		var air: Color = Color(Color("6fae9a"), fade)
		for i: int in 3:
			var y: float = -20.0 + i * 20.0
			var reach: float = 26.0 - absf(i - 1) * 10.0 + 8.0
			on.draw_line(c + Vector2(-34, y), c + Vector2(reach, y), air, 6.5, true)
			on.draw_arc(c + Vector2(reach, y - 8.0), 8.0, -PI / 2.0, PI / 2.0, 8, air, 6.5, true)
	elif power == PlayerAttack.BLINK:
		# Blink: a spark with four points, and where she was.
		var spark: Color = Color(Color("9a6ae0"), fade)
		on.draw_set_transform(c)
		on.draw_colored_polygon(PackedVector2Array([Vector2(8, -34), Vector2(16, -8), Vector2(42, 0), Vector2(16, 8), Vector2(8, 34), Vector2(0, 8), Vector2(-26, 0), Vector2(0, -8)]), spark)
		for i: int in 3:
			on.draw_circle(Vector2(-40.0 + i * 3.0, 22.0 - i * 9.0), 4.0 - i, Color(Color("c9a8ff"), fade))
		on.draw_set_transform(Vector2.ZERO)
	elif power == PlayerAttack.CHARGE:
		# Charge: a sword pointing right, and the lines of her rush behind it.
		var steel: Color = Color(Color("8f9aa6"), fade)
		var rush: Color = Color(Color("e0902a"), fade)
		on.draw_set_transform(c)
		on.draw_colored_polygon(PackedVector2Array([Vector2(-8, -7), Vector2(28, -7), Vector2(42, 0), Vector2(28, 7), Vector2(-8, 7)]), steel)
		on.draw_line(Vector2(-8, 0), Vector2(30, 0), Color(Color("d8e2ea"), fade), 3.0, true)
		on.draw_rect(Rect2(-14, -16, 7, 32), Color(Color("c9962e"), fade))
		on.draw_rect(Rect2(-28, -5, 14, 10), Color(Color("8a5a34"), fade))
		for i: int in 3:
			var y: float = -22.0 + i * 22.0
			on.draw_line(Vector2(-44.0 + absf(i - 1) * 8.0, y), Vector2(-22.0 + absf(i - 1) * 16.0, y), rush, 5.0, true)
		on.draw_set_transform(Vector2.ZERO)
	elif power == PlayerAttack.STOMP:
		# Stomp: a boot coming down, and the ground cracking round it.
		var leather: Color = Color(Color("8a5a34"), fade)
		var ground: Color = Color(Color("b08a5a"), fade)
		on.draw_set_transform(c)
		on.draw_arc(Vector2(0, 26), 38.0, PI * 1.08, PI * 1.92, 14, ground, 5.0, true)
		on.draw_arc(Vector2(0, 30), 24.0, PI * 1.12, PI * 1.88, 10, ground, 4.5, true)
		on.draw_rect(Rect2(-12, -36, 20, 38), leather)
		on.draw_colored_polygon(PackedVector2Array([Vector2(-12, 0), Vector2(22, 0), Vector2(30, 8), Vector2(30, 16), Vector2(-12, 16)]), leather)
		on.draw_rect(Rect2(-14, -38, 24, 8), Color(Color("f4e3c8"), fade))
		on.draw_rect(Rect2(-12, 16, 42, 5), Color(Color("5a4a42"), fade))
		for i: int in 3:
			var out: Vector2 = Vector2.UP.rotated((i - 1) * 0.9) * 1.0
			on.draw_line(Vector2(8, 24) + Vector2(out.x * 34.0, 6.0 + absf(i - 1) * 2.0), Vector2(8, 24) + Vector2(out.x * 46.0, 14.0), ground, 4.0, true)
		on.draw_set_transform(Vector2.ZERO)
	elif power == PlayerAttack.SWEEP:
		# Sweep: a small sword, and the sweep of it going right round.
		var blade: Color = Color(Color("8f9aa6"), fade)
		var sweep: Color = Color(Color("5f9fd0"), fade)
		on.draw_arc(c, 36.0, -PI * 0.42, PI * 1.25, 28, sweep, 7.0, true)
		var tip: Vector2 = c + Vector2.RIGHT.rotated(-PI * 0.42) * 36.0
		on.draw_colored_polygon(PackedVector2Array([tip + Vector2(-13, -11), tip + Vector2(11, -3), tip + Vector2(-7, 13)]), sweep)
		on.draw_set_transform(c, -PI / 4.0)
		on.draw_colored_polygon(PackedVector2Array([Vector2(-5, 6), Vector2(-5, -18), Vector2(0, -26), Vector2(5, -18), Vector2(5, 6)]), blade)
		on.draw_rect(Rect2(-11, 6, 22, 5), Color(Color("c9962e"), fade))
		on.draw_rect(Rect2(-3, 11, 6, 11), Color(Color("8a5a34"), fade))
		on.draw_set_transform(Vector2.ZERO)
	else:
		# The Whistling arrow: an arrow going up and to the right, and its sound.
		var wood: Color = Color(Color("8a5a34"), fade)
		var steel: Color = Color(Color("8f9aa6"), fade)
		on.draw_set_transform(c, -PI / 4.0)
		on.draw_line(Vector2(-34, 0), Vector2(22, 0), wood, 7.0, true)
		on.draw_colored_polygon(PackedVector2Array([Vector2(20, -12), Vector2(40, 0), Vector2(20, 12)]), steel)
		on.draw_colored_polygon(PackedVector2Array([Vector2(-40, -11), Vector2(-24, 0), Vector2(-40, 11), Vector2(-32, 0)]), Color(Color("c8364b"), fade))
		for i: int in 2:
			on.draw_arc(Vector2(-6, 0), 20.0 + i * 11.0, PI * 0.62, PI * 0.9, 8, Color(Color("e0902a"), fade), 4.5, true)
			on.draw_arc(Vector2(-6, 0), 20.0 + i * 11.0, -PI * 0.9, -PI * 0.62, 8, Color(Color("e0902a"), fade), 4.5, true)
		on.draw_set_transform(Vector2.ZERO)
