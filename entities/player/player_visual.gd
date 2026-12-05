class_name PlayerVisual
extends Node2D
## Placeholder look for the player, drawn in code. Swap this scene for
## final art later; keep set_motion(), face() and play_pose() so player.gd
## does not change.
## Poses: "" (standing), "sit", "offer" (holding out a carrot), "offer_berry",
## "reach" (an empty hand held out), "hum".

@export var body_color: Color = Color("e8674f")
@export var skin_color: Color = Color("f6d2b0")

var _facing: float = 1.0
var _moving: bool = false
var _time: float = 0.0
var _pose: StringName = &""
var _pose_time: float = 0.0
## The pixel scene, a trial (4 Dec 2026): with the pixel look chosen the
## player is the blue-haired girl, from four pictures: standing and mid-step
## (both facing right), facing the viewer and facing away.
const PIXEL_ART: String = "res://art/player/pixel/girl_%s.png"
static var _pixel_pictures: Dictionary[StringName, Texture2D] = {}
## Which way she is seen: "side", "front" (walking down) or "back" (up).
var _view: StringName = &"side"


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


func face(direction_x: float) -> void:
	if absf(direction_x) > 0.01:
		_facing = signf(direction_x)
		_view = &"side"


func play_pose(pose: StringName) -> void:
	_pose = pose
	_pose_time = 0.0


## Drop a pose, but only if it is still the one showing.
func end_pose(pose: StringName) -> void:
	if _pose == pose:
		_pose = &""


func _process(delta: float) -> void:
	_time += delta * (10.0 if _moving else 2.5)
	_pose_time += delta
	queue_redraw()


static func _pixel_picture(named: StringName) -> Texture2D:
	if not _pixel_pictures.has(named):
		_pixel_pictures[named] = load(PIXEL_ART % named)
	return _pixel_pictures[named]


## The girl, with her feet at the origin. Poses are acted out with the same
## pictures: sitting is her front view sunk into the grass, and what she
## offers is drawn in front of her hand.
func _draw_pixel() -> void:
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
	var picture: Texture2D = _pixel_picture(named)
	var extent: Vector2 = picture.get_size()
	var flip: float = _facing if named == &"right" or named == &"step" else 1.0
	var bob: float = roundf(sin(_time * 2.0) * 2.0) if _moving and named != &"right" and named != &"step" else 0.0
	var lean: float = 0.07 * _facing if _pose == &"reach" else 0.0
	draw_set_transform(Vector2(0, bob), lean, Vector2(flip, 1.0))
	if sitting:
		var sunk: float = 20.0
		draw_texture_rect_region(picture, Rect2(roundf(-extent.x / 2.0), -extent.y + sunk + 3.0, extent.x, extent.y - sunk), Rect2(0, 0, extent.x, extent.y - sunk))
	else:
		draw_texture(picture, Vector2(roundf(-extent.x / 2.0), -extent.y + 3.0))
	draw_set_transform(Vector2.ZERO)
	var hand: Vector2 = Vector2(26 * _facing, -42)
	if _pose == &"offer":
		draw_colored_polygon(PackedVector2Array([hand + Vector2(2 * _facing, -6), hand + Vector2(2 * _facing, 6), hand + Vector2(20 * _facing, 2)]), Color("f28c38"))
		draw_line(hand + Vector2(0, -3), hand + Vector2(-7 * _facing, -10), Color("4fa35a"), 4.0, true)
	elif _pose == &"offer_berry":
		BerryBush.draw_berry(self, hand + Vector2(6 * _facing, -5), 5.5)
		BerryBush.draw_berry(self, hand + Vector2(12 * _facing, 2), 5.0)
		BerryBush.draw_berry(self, hand + Vector2(3 * _facing, 4), 5.0)
	elif _pose == &"hum":
		var head: Vector2 = Vector2(0, -66)
		for i: int in 3:
			var t: float = fmod(_pose_time * 0.7 + i * 0.33, 1.0)
			var note: Vector2 = head + Vector2((22 + t * 34) * _facing, -8 - t * 40 + sin(t * TAU) * 5.0)
			var color: Color = Color(ink, 1.0 - t)
			draw_circle(note, 4.5, color)
			draw_line(note + Vector2(4, 0), note + Vector2(4, -14), color, 2.5, true)
			draw_line(note + Vector2(4, -14), note + Vector2(10, -10), color, 3.0, true)


func _draw() -> void:
	if PixelLook.on():
		_draw_pixel()
		return
	var ink: Color = Color("3a2e2a")
	var sitting: bool = _pose == &"sit"
	var bob: float = 0.0 if sitting else sin(_time) * (3.0 if _moving else 1.0)
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 24.0 if sitting else 20.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, bob))

	var head: Vector2 = Vector2(0, -46)
	if sitting:
		# Low to the ground with legs out in front.
		head = Vector2(0, -36)
		draw_line(Vector2(0, -4), Vector2(22 * _facing, -2), body_color.darkened(0.15), 11.0, true)
		draw_circle(Vector2(25 * _facing, -3), 6.5, ink)
		draw_circle(Vector2(0, -12), 17.0, body_color)
	else:
		draw_circle(Vector2(0, -18), 18.0, body_color)
		draw_rect(Rect2(-18, -18, 36, 14), body_color)

	if _pose == &"offer" or _pose == &"offer_berry" or _pose == &"reach":
		# Arm stretched out, holding whatever is on offer (or nothing).
		var hand: Vector2 = Vector2(30 * _facing, -24)
		if _pose == &"reach":
			hand += Vector2(2.0 * _facing, -3.0) * sin(_pose_time * 9.0)
		draw_line(Vector2(10 * _facing, -24), hand, body_color.darkened(0.12), 8.0, true)
		draw_circle(hand, 5.0, skin_color)
		if _pose == &"offer":
			var tip: Vector2 = hand + Vector2(20 * _facing, 2)
			draw_colored_polygon(
				PackedVector2Array([hand + Vector2(2 * _facing, -6), hand + Vector2(2 * _facing, 6), tip]),
				Color("f28c38")
			)
			draw_line(hand + Vector2(0, -3), hand + Vector2(-7 * _facing, -10), Color("4fa35a"), 4.0, true)
		elif _pose == &"offer_berry":
			BerryBush.draw_berry(self, hand + Vector2(6 * _facing, -5), 5.5)
			BerryBush.draw_berry(self, hand + Vector2(12 * _facing, 2), 5.0)
			BerryBush.draw_berry(self, hand + Vector2(3 * _facing, 4), 5.0)

	draw_circle(head, 16.0, skin_color)
	var eye_shift: float = 4.0 * _facing
	if sitting:
		# Calm, closed eyes.
		for x: float in [-5.0, 5.0]:
			draw_arc(head + Vector2(x + eye_shift, -2), 3.0, 0.15 * PI, 0.85 * PI, 8, ink, 2.0, true)
	else:
		draw_circle(head + Vector2(-5 + eye_shift, -1), 2.5, ink)
		draw_circle(head + Vector2(5 + eye_shift, -1), 2.5, ink)

	if _pose == &"hum":
		# Open mouth and notes drifting up towards the animal.
		draw_circle(head + Vector2(eye_shift, 7), 3.0, ink)
		for i: int in 3:
			var t: float = fmod(_pose_time * 0.7 + i * 0.33, 1.0)
			var note: Vector2 = head + Vector2((22 + t * 34) * _facing, -8 - t * 40 + sin(t * TAU) * 5.0)
			var color: Color = Color(ink, 1.0 - t)
			draw_circle(note, 4.5, color)
			draw_line(note + Vector2(4, 0), note + Vector2(4, -14), color, 2.5, true)
			draw_line(note + Vector2(4, -14), note + Vector2(10, -10), color, 3.0, true)
	draw_set_transform(Vector2.ZERO)
