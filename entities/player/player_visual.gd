class_name PlayerVisual
extends Node2D
## The player: the blue-haired girl, from four pixel pictures: standing and
## mid-step (both facing right), facing the viewer and facing away. Keep
## set_motion(), face() and play_pose() so player.gd does not change.
## Poses: "" (standing), "sit", "offer" (holding out a carrot), "offer_berry",
## "reach" (an empty hand held out), "hum", "bang" (the shovel thumped on the
## ground, with a yell). shoot() shows the bow for a moment, whatever she is
## doing: standing still she takes her bow-arm picture (the attack test).
## A Warrior (`sword`) wears her sword at her hip, has it in her hand while
## there is straw near (`sword_out`), and act() shows one of her moves: the
## slash, the lunge of her Charge, her Stomp and the spin of her Sweep.

var _facing: float = 1.0
var _moving: bool = false
var _time: float = 0.0
var _pose: StringName = &""
var _pose_time: float = 0.0
const PIXEL_ART: String = "res://art/player/pixel/girl_%s.png"
static var _pixel_pictures: Dictionary[StringName, Texture2D] = {}
## Which way she is seen: "side", "front" (walking down) or "back" (up).
var _view: StringName = &"side"
## The bow: seconds it still shows, and the way it points.
const BOW: Texture2D = preload("res://art/combat/pixel/bow.png")
var _bow_left: float = 0.0
## A Mage: she carries her staff all the time, and shoot() raises it in her
## casting stance; no bow.
const STAFF: Texture2D = preload("res://art/combat/pixel/staff.png")
var staff: bool = false
const STAFF_BIG: float = 2.0
var _bow_toward: Vector2 = Vector2.RIGHT
## A Warrior: the sword at her hip, or in her hand.
const SWORD: Texture2D = preload("res://art/combat/pixel/sword.png")
const SWORD_BIG: float = 1.5
## Where her fist closes on it, in the picture.
const SWORD_GRIP: Vector2 = Vector2(6.5, 30)
## A Stomp: seconds her fists are up before her feet come down.
const STOMP_RAISE: float = 0.18
var sword: bool = false
var sword_out: bool = false
## A bear or a wolf is out: the sword stays at her hip, in her moves too.
var sword_away: bool = false
## One of the Warrior's moves showing (&"slash", &"lunge", &"stomp",
## &"spin", or &"" for none), how long it has, and the way it goes.
var _act: StringName = &""
var _act_time: float = 0.0
var _act_len: float = 0.0
var _act_toward: Vector2 = Vector2.RIGHT


func set_motion(motion: Vector2) -> void:
	_moving = motion.length_squared() > 0.0001
	if _moving:
		_pose = &""
		if absf(motion.y) > absf(motion.x) * 1.5:
			_view = &"front" if motion.y > 0.0 else &"back"
		else:
			_view = &"side"
	if absf(motion.x) > 0.01:
		_facing = signf(motion.x)


## 1 facing right, -1 facing left.
func facing() -> float:
	return _facing


func face(direction_x: float) -> void:
	if absf(direction_x) > 0.01:
		_facing = signf(direction_x)
		_view = &"side"


func play_pose(pose: StringName) -> void:
	_pose = pose
	_pose_time = 0.0


## The bow comes up and points along `toward` for a moment. Standing still
## she turns to that side.
func shoot(toward: Vector2, seconds: float) -> void:
	_bow_left = seconds
	_bow_toward = toward.normalized() if toward != Vector2.ZERO else Vector2(_facing, 0)
	if not _moving and _pose == &"" and absf(toward.x) > 0.01:
		_facing = signf(toward.x)
		_view = &"side"


## One of the Warrior's moves, for `seconds`, along `toward`.
func act(what: StringName, seconds: float, toward: Vector2) -> void:
	_act = what
	_act_time = 0.0
	_act_len = maxf(0.01, seconds)
	_act_toward = toward.normalized() if toward != Vector2.ZERO else Vector2(_facing, 0)
	if absf(toward.x) > 0.01 and (what != &"slash" or not _moving):
		_facing = signf(toward.x)
		_view = &"side"


func acting() -> StringName:
	return _act


func is_shooting() -> bool:
	return _bow_left > 0.0


## Drop a pose, but only if it is still the one showing.
func end_pose(pose: StringName) -> void:
	if _pose == pose:
		_pose = &""


func _process(delta: float) -> void:
	_time += delta * (10.0 if _moving else 2.5)
	_pose_time += delta
	_bow_left = maxf(0.0, _bow_left - delta)
	if _act != &"":
		_act_time += delta
		if _act_time >= _act_len:
			_act = &""
	queue_redraw()


## The sword, its grip at `grip`, turned by `turn` (0 is point up).
func _draw_sword(grip: Vector2, turn: float) -> void:
	draw_set_transform(grip.round(), turn, Vector2(SWORD_BIG, SWORD_BIG))
	draw_texture(SWORD, -SWORD_GRIP)
	draw_set_transform(Vector2.ZERO)


static func _pixel_picture(named: StringName) -> Texture2D:
	if not _pixel_pictures.has(named):
		_pixel_pictures[named] = load(PIXEL_ART % named)
	return _pixel_pictures[named]


## The girl, with her feet at the origin. Poses are acted out with the same
## pictures: sitting is her front view sunk into the grass, and what she
## offers is drawn in front of her hand.
func _draw() -> void:
	var ink: Color = Color("3a2e2a")
	var sitting: bool = _pose == &"sit"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.18))
	var named: StringName = &"right"
	var posed: bool = _pose != &""
	if sitting or (not posed and _view == &"front"):
		named = &"front"
	elif not posed and _view == &"back":
		named = &"back"
	elif _moving and fmod(_time, TAU) < PI:
		named = &"step"
	elif _bow_left > 0.0 and not _moving and not posed:
		named = &"cast" if staff else &"shoot"
	# One of the Warrior's moves takes her picture while it lasts.
	var part: float = clampf(_act_time / _act_len, 0.0, 1.0) if _act != &"" else 0.0
	var turned: float = _facing
	var lift: float = 0.0
	if sitting:
		pass
	elif _act == &"lunge" or (_act == &"stomp" and _act_time >= STOMP_RAISE):
		named = &"lunge"
	elif _act == &"stomp":
		named = &"raise"
		lift = -roundf(sin(_act_time / STOMP_RAISE * PI) * 10.0)
	elif _act == &"spin":
		# Right round: to the side, away, the other side, towards us.
		var quarter: int = mini(int(part * 4.0), 3)
		var round_about: Array[StringName] = [&"right", &"back", &"right", &"front"]
		named = round_about[quarter]
		turned = -_facing if quarter == 2 else _facing
	elif _act == &"slash" and not _moving and not posed:
		named = &"shoot"
	var picture: Texture2D = _pixel_picture(named)
	var extent: Vector2 = picture.get_size()
	var flip: float = turned if named == &"right" or named == &"step" or named == &"shoot" or named == &"cast" or named == &"lunge" or named == &"raise" else 1.0
	var bob: float = roundf(sin(_time * 2.0) * 2.0) if _moving and named != &"right" and named != &"step" else 0.0
	bob += lift
	var worn: bool = sword and not sitting and (sword_away or (not sword_out and _act == &""))
	var lean: float = 0.07 * _facing if _pose == &"reach" else 0.0
	draw_set_transform(Vector2(0, bob), lean, Vector2(flip, 1.0))
	if sitting:
		var sunk: float = 20.0
		draw_texture_rect_region(picture, Rect2(roundf(-extent.x / 2.0), -extent.y + sunk + 3.0, extent.x, extent.y - sunk), Rect2(0, 0, extent.x, extent.y - sunk))
	else:
		draw_texture(picture, Vector2(roundf(-extent.x / 2.0), -extent.y + 3.0))
	draw_set_transform(Vector2.ZERO)
	if worn:
		# Put away: at her hip, point down and behind her.
		var behind: float = 1.0 if named == &"front" else -1.0 if named == &"back" else -_facing
		_draw_sword(Vector2(-8.0 * behind, -38.0 + bob), PI - 0.55 * behind)
	elif sword and not sitting:
		# In her hand: held ready, or swung, thrust, raised, brought down or
		# carried round, as the move has it.
		var way: Vector2 = Vector2(_act_toward.x, _act_toward.y * 0.6).normalized()
		if _act == &"slash":
			var side_of: float = 1.0 if _act_toward.x >= 0.0 else -1.0
			_draw_sword(Vector2(0, -46) + way * 24.0, _act_toward.angle() + PI / 2.0 + lerpf(-1.2, 1.2, part) * side_of)
		elif named == &"lunge" and _act == &"stomp":
			_draw_sword(Vector2(31.0 * _facing, -41.0), PI - 0.7 * _facing)
		elif named == &"lunge":
			_draw_sword(Vector2(31.0 * _facing, -41.0), _act_toward.angle() + PI / 2.0)
		elif named == &"raise":
			_draw_sword(Vector2(18.0 * _facing, -72.0 + lift), 0.0)
		elif _act == &"spin":
			var round_to: Vector2 = Vector2.RIGHT.rotated(TAU * part * _facing + (0.0 if _facing > 0.0 else PI))
			_draw_sword(Vector2(0, -44) + Vector2(round_to.x, round_to.y * 0.6) * 22.0, Vector2(round_to.x, round_to.y * 0.6).angle() + PI / 2.0)
		else:
			_draw_sword(Vector2(20.0 * _facing, -40.0 + bob), 0.35 * _facing)
	if staff and not sitting:
		# The staff: carried upright at her side, and raised in her leading
		# fist, leaning the way she casts, while she casts.
		var side: float = signf(_bow_toward.x) if _bow_left > 0.0 and absf(_bow_toward.x) > 0.01 else _facing
		var extent_staff: Vector2 = STAFF.get_size()
		# Drawn at twice its picture's size: as tall as she is.
		if _bow_left > 0.0:
			draw_set_transform(Vector2(30.0 * side, -52.0), 0.25 * side, Vector2(STAFF_BIG, STAFF_BIG))
		else:
			draw_set_transform(Vector2(22.0 * side, -43.0 + bob), 0.08 * side, Vector2(STAFF_BIG, STAFF_BIG))
		draw_texture(STAFF, (-extent_staff / 2.0).round())
		draw_set_transform(Vector2.ZERO)
	elif _bow_left > 0.0 and not sitting:
		# The bow in her leading hand, turned the way the arrow goes; drawn
		# the other way up when it points left, so its grip stays in her hand.
		var out: Vector2 = Vector2(_bow_toward.x, _bow_toward.y * 0.6).normalized() * 30.0
		var extent_bow: Vector2 = BOW.get_size()
		draw_set_transform(Vector2(0, -46) + out, _bow_toward.angle(), Vector2(1.0, -1.0 if _bow_toward.x < 0.0 else 1.0))
		draw_texture(BOW, (-extent_bow / 2.0).round())
		draw_set_transform(Vector2.ZERO)
	var hand: Vector2 = Vector2(26 * _facing, -42)
	if _pose == &"offer":
		draw_colored_polygon(PackedVector2Array([hand + Vector2(2 * _facing, -6), hand + Vector2(2 * _facing, 6), hand + Vector2(20 * _facing, 2)]), Color("f28c38"))
		draw_line(hand + Vector2(0, -3), hand + Vector2(-7 * _facing, -10), Color("4fa35a"), 4.0, true)
	elif _pose == &"offer_berry":
		BerryBush.draw_berry(self, hand + Vector2(6 * _facing, -5), 5.5)
		BerryBush.draw_berry(self, hand + Vector2(12 * _facing, 2), 5.0)
		BerryBush.draw_berry(self, hand + Vector2(3 * _facing, 4), 5.0)
	elif _pose == &"bang":
		# The shovel comes down on the ground twice, and the noise rings out.
		var thump: float = absf(sin(_pose_time * TAU * 2.0))
		draw_set_transform(Vector2(30 * _facing, 4.0 - thump * 22.0), -0.12 * _facing, Vector2(0.75, 0.75))
		PixelLook.draw(self, &"barn_shovel", Vector2.ZERO, 0.0)
		draw_set_transform(Vector2.ZERO)
		var loud: float = clampf(_pose_time / 0.5, 0.0, 1.0)
		for i: int in 3:
			var from: float = -PI / 2.0 + (i - 1) * 0.7 + (0.0 if _facing > 0.0 else 0.0)
			var out: Vector2 = Vector2(30 * _facing, -2) + Vector2.RIGHT.rotated(from) * (34.0 + loud * 40.0)
			draw_line(out, out + Vector2.RIGHT.rotated(from) * 16.0, Color(ink, 1.0 - loud), 4.0, true)
		draw_arc(Vector2(30 * _facing, 0), 20.0 + loud * 60.0, PI, TAU, 20, Color(1.0, 0.8, 0.25, 0.9 * (1.0 - loud)), 5.0, true)
	elif _pose == &"hum":
		var head: Vector2 = Vector2(0, -66)
		for i: int in 3:
			var t: float = fmod(_pose_time * 0.7 + i * 0.33, 1.0)
			var note: Vector2 = head + Vector2((22 + t * 34) * _facing, -8 - t * 40 + sin(t * TAU) * 5.0)
			var color: Color = Color(ink, 1.0 - t)
			draw_circle(note, 4.5, color)
			draw_line(note + Vector2(4, 0), note + Vector2(4, -14), color, 2.5, true)
			draw_line(note + Vector2(4, -14), note + Vector2(10, -10), color, 3.0, true)
