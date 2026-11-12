class_name AnimalVisualPlaceholder
extends Node2D
## Code-drawn animal. Final art replaces this scene and keeps the same
## three calls: set_species(), set_healing(), play().

var _species: SpeciesData
## This individual's coat. Null until set, which means the species' own colour.
var _coat: Variant = null
var _healing: float = 1.0
var _animation: StringName = &"idle"
var _time: float = 0.0
var _facing: float = 1.0


func set_species(species: SpeciesData) -> void:
	_species = species
	queue_redraw()


## Optional for visuals: this individual's own colour.
func set_coat(color: Color) -> void:
	_coat = color
	queue_redraw()


## 0 = just rescued (grey), 1 = fully healed (full colour).
## Becomes a saturation shader in M2.7.
func set_healing(progress: float) -> void:
	_healing = clampf(progress, 0.0, 1.0)
	queue_redraw()


## Optional for visuals: turn to look left (-1) or right (1).
func face(direction_x: float) -> void:
	if absf(direction_x) > 0.01:
		_facing = signf(direction_x)


## Animations: idle, hop, happy, sleep, eat.
func play(animation: StringName) -> void:
	if animation != _animation:
		_animation = animation
		_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _tint(color: Color) -> Color:
	var grey: float = color.get_luminance()
	return Color(grey, grey, grey, color.a).lerp(color, lerpf(0.12, 1.0, _healing))


func _draw() -> void:
	if _species == null:
		return
	var lift: float = 0.0
	var squash: float = 1.0
	var nibble: Vector2 = Vector2.ZERO
	match _animation:
		&"idle":
			squash = 1.0 + sin(_time * 2.5) * 0.03
		&"hop":
			lift = absf(sin(_time * 9.0)) * 8.0
		&"happy":
			lift = absf(sin(_time * 8.0)) * 18.0
		&"sleep":
			squash = 0.82 + sin(_time * 1.5) * 0.03
		&"eat":
			# Head down, quick little nibbles.
			nibble = Vector2(6, 9 + absf(sin(_time * 11.0)) * 4.0)

	var body: Color = _tint(_species.body_color if _coat == null else (_coat as Color))
	var dark: Color = _tint(Color("3a2e2a"))

	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -lift), 0.0, Vector2(_facing, squash))

	# Tail, body, head
	match _species.tail_shape:
		SpeciesData.TailShape.LONG:
			# A long tail that curls up and sways.
			var sway: float = sin(_time * 3.0) * 4.0
			draw_polyline(
				PackedVector2Array(
					[Vector2(-14, -8), Vector2(-26, -12), Vector2(-31 + sway * 0.5, -26), Vector2(-27 + sway, -38)]
				),
				body.darkened(0.12), 6.0, true
			)
			draw_circle(Vector2(-27 + sway, -38), 3.0, body.darkened(0.12))
			if _species.white_tips:
				draw_circle(Vector2(-27 + sway, -39), 5.5, _tint(Color("fffaf0")))
		SpeciesData.TailShape.TUFT:
			draw_colored_polygon(
				PackedVector2Array([Vector2(-12, -20), Vector2(-27, -27), Vector2(-15, -8)]),
				body.darkened(0.08)
			)
		_:
			draw_circle(Vector2(-17, -12), 6.0, body.lightened(0.35))
	if _species.angular:
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(-18, -9), Vector2(-13, -29), Vector2(4, -33), Vector2(18, -22), Vector2(15, -3), Vector2(-9, 1),
			]),
			body
		)
	else:
		draw_circle(Vector2(0, -15), 17.0, body)
	if _species.white_tips:
		draw_circle(Vector2(9, -17), 8.0, _tint(Color("fffaf0")))
	if _species.spiky:
		# Quills fanned over the back, away from the face.
		var quill: Color = body.darkened(0.4)
		for i: int in 7:
			var angle: float = lerpf(-2.9, -0.9, i / 6.0)
			var root: Vector2 = Vector2(-2, -15) + Vector2.RIGHT.rotated(angle) * 13.0
			var across: Vector2 = Vector2.RIGHT.rotated(angle + PI / 2.0) * 4.5
			draw_colored_polygon(
				PackedVector2Array([root - across, root + Vector2.RIGHT.rotated(angle) * 12.0, root + across]), quill
			)
	draw_set_transform(Vector2(0, -lift) + nibble * Vector2(_facing, 1.0), 0.0, Vector2(_facing, squash))
	if _species.angular:
		# A wedge of a head, coming to a point at the nose.
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(-9, -41), Vector2(3, -48), Vector2(15, -42), Vector2(22, -31), Vector2(9, -21), Vector2(-7, -24),
			]),
			body.lightened(0.06)
		)
	else:
		draw_circle(Vector2(4, -34), 13.0, body.lightened(0.06))

	match _species.ear_shape:
		SpeciesData.EarShape.LONG:
			for x: float in [-3.0, 10.0]:
				draw_line(Vector2(x, -44), Vector2(x - 2, -62), body, 7.0, true)
				draw_circle(Vector2(x - 2, -62), 3.5, body)
				draw_line(Vector2(x, -46), Vector2(x - 1.5, -58), _tint(Color("f3b6b6")), 3.0, true)
		SpeciesData.EarShape.POINTY:
			# Taller and narrower on the straight-edged animals.
			var tip: float = -64.0 if _species.angular else -56.0
			var half: float = 5.0 if _species.angular else 6.0
			for x: float in [-4.0, 12.0]:
				draw_colored_polygon(
					PackedVector2Array(
						[Vector2(x - half, -42), Vector2(x, tip), Vector2(x + half, -42)]
					),
					body
				)

	if _animation == &"sleep":
		draw_line(Vector2(-3, -35), Vector2(2, -35), dark, 2.0)
		draw_line(Vector2(8, -35), Vector2(13, -35), dark, 2.0)
	elif _species.big_eyes:
		for x: float in [-1.0, 10.0]:
			if _species.angular:
				_draw_diamond(Vector2(x, -36), Vector2(5.5, 6.0), _tint(Color("fff3c4")))
				_draw_diamond(Vector2(x, -36), Vector2(2.4, 3.2), dark)
			else:
				draw_circle(Vector2(x, -36), 5.0, _tint(Color("fff3c4")))
				draw_circle(Vector2(x, -36), 2.6, dark)
	elif _species.angular:
		# Slanted eyes.
		for x: float in [0.0, 10.0]:
			draw_colored_polygon(
				PackedVector2Array([Vector2(x - 3.5, -35), Vector2(x, -38.5), Vector2(x + 3.5, -37), Vector2(x, -34)]), dark
			)
	else:
		draw_circle(Vector2(0, -36), 2.2, dark)
		draw_circle(Vector2(10, -36), 2.2, dark)
	if _species.beak:
		draw_colored_polygon(
			PackedVector2Array([Vector2(9, -34), Vector2(24, -30), Vector2(9, -26)]),
			_tint(Color("f08a2c"))
		)
	elif _species.angular:
		draw_colored_polygon(PackedVector2Array([Vector2(17, -33), Vector2(23, -31), Vector2(17, -28)]), dark)
	else:
		draw_circle(Vector2(5, -31), 1.8, _tint(Color("d9828a")))
	draw_set_transform(Vector2.ZERO)


func _draw_diamond(c: Vector2, half: Vector2, color: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array([c + Vector2(-half.x, 0), c + Vector2(0, -half.y), c + Vector2(half.x, 0), c + Vector2(0, half.y)]),
		color
	)
