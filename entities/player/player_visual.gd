class_name PlayerVisual
extends Node2D
## The player: the blue-haired girl, from four pixel pictures: standing and
## mid-step (both facing right), facing the viewer and facing away. Keep
## set_motion(), face() and play_pose() so player.gd does not change.
## Poses: "" (standing), "sit", "offer" (holding out a carrot), "offer_berry",
## "reach" (an empty hand held out), "hum", "bang" (the shovel thumped on the
## ground, with a yell). shoot() shows the bow for a moment, whatever she is
## doing: standing still she takes her bow-arm picture (the attack test).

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
	queue_redraw()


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
	var picture: Texture2D = _pixel_picture(named)
	var extent: Vector2 = picture.get_size()
	var flip: float = _facing if named == &"right" or named == &"step" or named == &"shoot" or named == &"cast" else 1.0
	var bob: float = roundf(sin(_time * 2.0) * 2.0) if _moving and named != &"right" and named != &"step" else 0.0
	var lean: float = 0.07 * _facing if _pose == &"reach" else 0.0
	draw_set_transform(Vector2(0, bob), lean, Vector2(flip, 1.0))
	if sitting:
		var sunk: float = 20.0
		draw_texture_rect_region(picture, Rect2(roundf(-extent.x / 2.0), -extent.y + sunk + 3.0, extent.x, extent.y - sunk), Rect2(0, 0, extent.x, extent.y - sunk))
	else:
		draw_texture(picture, Vector2(roundf(-extent.x / 2.0), -extent.y + 3.0))
	draw_set_transform(Vector2.ZERO)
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
