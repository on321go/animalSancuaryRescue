class_name AnimalVisualPlaceholder
extends Node2D
## Code-drawn animal. Final art replaces this scene and keeps the same
## three calls: set_species(), set_healing(), play().
##
## A trial (4 Dec 2026): with the "pixels" switch on in the settings, a
## species that has a picture in art/animals/pixel is drawn with it instead,
## moved by the same code. Switch it off and nothing here has changed.

## Each coat in the species' list has its own picture: <id>.png for the
## first (as drawn), then <id>_1.png and so on.
const PIXEL_ART: String = "res://art/animals/pixel/%s.png"
const PIXEL_SHADER: Shader = preload("res://shaders/animal_sprite.gdshader")
static var _pixel_textures: Dictionary[String, Texture2D] = {}

var _species: SpeciesData
## This individual's coat. Null until set, which means the species' own colour.
var _coat: Variant = null
var _healing: float = 1.0
var _animation: StringName = &"idle"
var _time: float = 0.0
var _facing: float = 1.0
## How high it hops, as a multiple of the usual. A happy pal trots bouncier.
var _bounce: float = 1.0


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


## Optional for visuals: how springy its hop is. 1 is the usual.
func set_bounce(amount: float) -> void:
	_bounce = amount


## Animations: idle, hop, happy, sleep, eat.
func play(animation: StringName) -> void:
	if animation != _animation:
		_animation = animation
		_time = 0.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## How far above its feet the things over an animal's head start (need
## bubbles, badges, emotes), in the units of whatever holds the animal in the
## world. The pixel pictures stand taller than the code-drawn animals.
static func top(species: SpeciesData) -> float:
	var usual: float = 78.0 * species.visual_scale
	var path: String = PIXEL_ART % species.id
	if not GameState.helper_on(&"pixels") or not ResourceLoader.exists(path):
		return usual
	return maxf(usual, (load(path) as Texture2D).get_height() + 14.0)


## This species' pixel picture, or null when the switch is off or it has none.
func _pixel_texture() -> Texture2D:
	if not GameState.helper_on(&"pixels"):
		return null
	var coat: int = _coat_index()
	var named: String = String(_species.id) if coat == 0 else "%s_%d" % [_species.id, coat]
	if not _pixel_textures.has(named):
		var path: String = PIXEL_ART % named
		_pixel_textures[named] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if _pixel_textures[named] == null and coat != 0:
		# No picture for this coat: fall back to the one as drawn.
		_pixel_textures[named] = _pixel_textures.get(String(_species.id), load(PIXEL_ART % _species.id) as Texture2D if ResourceLoader.exists(PIXEL_ART % _species.id) else null)
	return _pixel_textures[named]


## Which of the species' coats this individual has: the nearest in its list.
func _coat_index() -> int:
	if _coat == null or _species.coat_colors.is_empty():
		return 0
	var mine: Color = _coat as Color
	var best: int = 0
	var nearest: float = INF
	for i: int in _species.coat_colors.size():
		var other: Color = _species.coat_colors[i]
		var apart: float = Vector3(mine.r - other.r, mine.g - other.g, mine.b - other.b).length_squared()
		if apart < nearest:
			nearest = apart
			best = i
	return best


## Draw the pixel picture with its feet at the origin. Each of its pixels is
## a whole number of screen pixels, whatever size the card or world asks for.
func _draw_pixel(picture: Texture2D, lift: float, squash: float, eating: bool) -> void:
	var paint: ShaderMaterial = material as ShaderMaterial
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = PIXEL_SHADER
		material = paint
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paint.set_shader_parameter(&"healing", _healing)
	var on_screen: float = maxf(0.01, absf(get_global_transform().get_scale().y))
	var each: float = maxf(1.0, roundf(on_screen / _species.visual_scale + 0.01)) / on_screen
	var extent: Vector2 = picture.get_size()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4) * each)
	draw_circle(Vector2.ZERO, extent.x * 0.38, Color(0, 0, 0, 0.18))
	var tilt: float = 0.0
	var dip: float = 0.0
	if eating:
		tilt = _facing * 0.16
		dip = absf(sin(_time * 11.0)) * 2.0
	draw_set_transform(Vector2(0, dip - lift), tilt, Vector2(_facing, squash) * each)
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 1.0 - extent.y))
	draw_set_transform(Vector2.ZERO)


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
			lift = absf(sin(_time * 9.0)) * 8.0 * _bounce
		&"happy":
			lift = absf(sin(_time * 8.0)) * 18.0
		&"sleep":
			squash = 0.82 + sin(_time * 1.5) * 0.03
		&"eat":
			# Head down, quick little nibbles.
			nibble = Vector2(6, 9 + absf(sin(_time * 11.0)) * 4.0)

	var picture: Texture2D = _pixel_texture()
	if picture:
		_draw_pixel(picture, lift, squash, _animation == &"eat")
		return
	if material:
		material = null
		texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE

	var body: Color = _tint(_species.body_color if _coat == null else (_coat as Color))
	var dark: Color = _tint(Color("3a2e2a"))

	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -lift), 0.0, Vector2(_facing, squash))
	# Some animals have a drawing of their own.
	if _species.look != &"":
		match _species.look:
			&"fox":
				_draw_fox(body, dark, nibble)
			&"hedgehog":
				_draw_hedgehog(body, dark, nibble)
			&"owl":
				_draw_owl(body, dark, nibble)
		draw_set_transform(Vector2.ZERO)
		return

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
		SpeciesData.TailShape.TUFT:
			draw_colored_polygon(
				PackedVector2Array([Vector2(-12, -20), Vector2(-27, -27), Vector2(-15, -8)]),
				body.darkened(0.08)
			)
		_:
			draw_circle(Vector2(-17, -12), 6.0, body.lightened(0.35))
	draw_circle(Vector2(0, -15), 17.0, body)
	draw_set_transform(Vector2(0, -lift) + nibble * Vector2(_facing, 1.0), 0.0, Vector2(_facing, squash))
	draw_circle(Vector2(4, -34), 13.0, body.lightened(0.06))

	match _species.ear_shape:
		SpeciesData.EarShape.LONG:
			for x: float in [-3.0, 10.0]:
				draw_line(Vector2(x, -44), Vector2(x - 2, -62), body, 7.0, true)
				draw_circle(Vector2(x - 2, -62), 3.5, body)
				draw_line(Vector2(x, -46), Vector2(x - 1.5, -58), _tint(Color("f3b6b6")), 3.0, true)
		SpeciesData.EarShape.POINTY:
			for x: float in [-4.0, 12.0]:
				draw_colored_polygon(
					PackedVector2Array(
						[Vector2(x - 6, -42), Vector2(x, -56), Vector2(x + 6, -42)]
					),
					body
				)

	if _animation == &"sleep":
		draw_line(Vector2(-3, -35), Vector2(2, -35), dark, 2.0)
		draw_line(Vector2(8, -35), Vector2(13, -35), dark, 2.0)
	else:
		draw_circle(Vector2(0, -36), 2.2, dark)
		draw_circle(Vector2(10, -36), 2.2, dark)
	if _species.beak:
		draw_colored_polygon(
			PackedVector2Array([Vector2(9, -34), Vector2(24, -30), Vector2(9, -26)]),
			_tint(Color("f08a2c"))
		)
	else:
		draw_circle(Vector2(5, -31), 1.8, _tint(Color("d9828a")))
	draw_set_transform(Vector2.ZERO)


# --- Animals with their own drawing ------------------------------------------
# Each is drawn inside the same space as the shared body: feet at y = 0, about
# 60 tall, facing right. `nod` is how far the head dips while eating.


func _oval(c: Vector2, radius: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 20:
		points.append(c + Vector2(cos(TAU * i / 20.0), sin(TAU * i / 20.0)) * radius)
	return points


func _moved(points: Array, by: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in points:
		out.append(point + by)
	return out


## Eyes: dots when awake, short lines when asleep.
func _draw_eyes(at: Array, dark: Color, size: float) -> void:
	for eye: Vector2 in at:
		if _animation == &"sleep":
			draw_line(eye + Vector2(-size, 0), eye + Vector2(size, 0), dark, 2.0)
		else:
			draw_circle(eye, size, dark)
			draw_circle(eye + Vector2(size * 0.35, -size * 0.35), size * 0.3, _tint(Color.WHITE))


## A fox sitting and facing forward: big ears, pale cheek tufts and bib, dark
## front legs, and a bushy tail with a pale tip curling up beside it.
func _draw_fox(coat: Color, dark: Color, nod: Vector2) -> void:
	var cream: Color = _tint(Color("f6dcb8"))
	var socks: Color = _tint(Color("5a2f1c"))
	var sway: float = sin(_time * 2.5) * 2.5
	# Tail.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-8, -5), Vector2(-24, -2), Vector2(-37, -10), Vector2(-41, -24), Vector2(-35 + sway, -38),
			Vector2(-26 + sway, -43), Vector2(-22, -30), Vector2(-17, -18),
		]),
		coat.darkened(0.08)
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-40, -27), Vector2(-35 + sway, -38), Vector2(-26 + sway, -43), Vector2(-23, -33), Vector2(-28, -30),
			Vector2(-31, -34), Vector2(-33, -28), Vector2(-37, -31),
		]),
		cream
	)
	# Body, bib and front legs.
	draw_colored_polygon(_oval(Vector2(1, -13), Vector2(14, 14)), coat)
	draw_colored_polygon(
		PackedVector2Array([Vector2(-6, -24), Vector2(8, -24), Vector2(7, -12), Vector2(4, -8), Vector2(1, -12), Vector2(-2, -8), Vector2(-5, -12)]),
		cream
	)
	for x: float in [-5.0, 3.0]:
		draw_rect(Rect2(x, -9, 5, 9), socks)
	draw_colored_polygon(_oval(Vector2(-9, -1), Vector2(5, 2.5)), coat)
	draw_colored_polygon(_oval(Vector2(11, -1), Vector2(5, 2.5)), coat)
	# Head: ears first, then the face over them.
	for side: float in [-1.0, 1.0]:
		var ear: Vector2 = Vector2(1 + side * 10.0, -44) + nod
		draw_colored_polygon(
			PackedVector2Array([ear + Vector2(-6 * side, 4), ear + Vector2(4 * side, -20), ear + Vector2(8 * side, 6)]), socks
		)
		draw_colored_polygon(
			PackedVector2Array([ear + Vector2(-3 * side, 3), ear + Vector2(3.5 * side, -13), ear + Vector2(5.5 * side, 5)]), cream
		)
	draw_colored_polygon(
		_moved([
			Vector2(1, -51), Vector2(12, -47), Vector2(18, -38), Vector2(13, -30), Vector2(1, -24), Vector2(-11, -30),
			Vector2(-16, -38), Vector2(-10, -47),
		], nod),
		coat
	)
	# Cheek tufts that sweep out to a point on each side, and the muzzle.
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(
			_moved([
				Vector2(1 + side * 3.0, -37), Vector2(1 + side * 13.0, -38), Vector2(1 + side * 22.0, -35),
				Vector2(1 + side * 17.0, -32), Vector2(1 + side * 19.0, -29), Vector2(1 + side * 9.0, -26), Vector2(1, -30),
			], nod),
			cream
		)
	draw_colored_polygon(_moved([Vector2(-4, -31), Vector2(6, -31), Vector2(1, -23)], nod), cream)
	draw_circle(Vector2(1, -26) + nod, 2.4, dark)
	_draw_eyes([Vector2(-5, -38) + nod, Vector2(7, -38) + nod], dark, 2.3)


## A hedgehog seen from the side: a dome of zigzag spines over its back, and
## a pale face that comes to a pointed snout.
func _draw_hedgehog(coat: Color, dark: Color, nod: Vector2) -> void:
	var cream: Color = _tint(Color("f3d3a4"))
	var peach: Color = _tint(Color("e8a877"))
	# Feet under the body.
	for x: float in [-13.0, -3.0, 9.0]:
		draw_colored_polygon(_oval(Vector2(x, -1), Vector2(4, 2.5)), peach)
	# Spines: a zigzag edge all the way over the back, then the dome itself.
	var centre: Vector2 = Vector2(-5, -15)
	for i: int in 13:
		var angle: float = lerpf(PI * 0.98, PI * 2.05, i / 12.0)
		var out: Vector2 = Vector2(cos(angle) * 22.0, sin(angle) * 19.0)
		var across: Vector2 = Vector2(-sin(angle), cos(angle)) * 5.5
		draw_colored_polygon(
			PackedVector2Array([centre + out * 0.8 - across, centre + out * 1.24, centre + out * 0.8 + across]),
			coat.darkened(0.22)
		)
	draw_colored_polygon(_oval(centre, Vector2(21, 17)), coat)
	# A second, lighter row of spines inside the first.
	for i: int in 9:
		var angle: float = lerpf(PI * 1.08, PI * 1.92, i / 8.0)
		var at: Vector2 = centre + Vector2(cos(angle) * 13.0, sin(angle) * 10.0)
		draw_colored_polygon(
			PackedVector2Array([at + Vector2(-4, 3), at + Vector2(-1, -5), at + Vector2(4, 3)]), coat.lightened(0.14)
		)
	# Belly and face.
	draw_colored_polygon(_oval(Vector2(0, -5), Vector2(15, 5)), cream)
	draw_colored_polygon(
		_moved([Vector2(3, -24), Vector2(12, -22), Vector2(27, -10), Vector2(25, -6), Vector2(12, -3), Vector2(1, -6)], nod),
		cream
	)
	draw_circle(Vector2(6, -22) + nod, 4.5, peach)
	draw_circle(Vector2(6, -22) + nod, 2.2, cream)
	draw_circle(Vector2(26, -9) + nod, 2.8, dark)
	draw_circle(Vector2(11, -8) + nod, 2.6, _tint(Color("f0a08a")))
	_draw_eyes([Vector2(15, -14) + nod], dark, 2.2)


## An owl facing forward: an egg of a body with ear tufts, two pale face
## discs with large eyes, a small beak, a wing at each side and orange feet.
func _draw_owl(coat: Color, dark: Color, nod: Vector2) -> void:
	var cream: Color = _tint(Color("fbe6cc"))
	var orange: Color = _tint(Color("f0a23c"))
	for x: float in [-6.0, 6.0]:
		draw_colored_polygon(_oval(Vector2(x, -1), Vector2(5, 3)), orange)
	# Ear tufts, then the body over their roots.
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(
			_moved([Vector2(side * 4.0, -44), Vector2(side * 16.0, -58), Vector2(side * 16.0, -40)], nod * 0.5), coat
		)
	draw_colored_polygon(_oval(Vector2(0, -25), Vector2(18, 24)), coat)
	# A paler belly with rows of feather marks.
	draw_colored_polygon(_oval(Vector2(0, -15), Vector2(11, 12)), coat.lightened(0.28))
	for mark: Vector2 in [Vector2(-5, -17), Vector2(0, -17), Vector2(5, -17), Vector2(-2.5, -11), Vector2(2.5, -11)]:
		draw_arc(mark, 2.2, 0.15, PI - 0.15, 8, coat.darkened(0.12), 1.6, true)
	# Wings folded at the sides.
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(
			PackedVector2Array([
				Vector2(side * 13.0, -32), Vector2(side * 21.0, -26), Vector2(side * 22.0, -13), Vector2(side * 16.0, -5),
				Vector2(side * 13.0, -14),
			]),
			coat.darkened(0.2)
		)
	# Face discs, eyes and beak.
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(side * 7.0, -34) + nod * 0.5, 9.5, cream)
	if _animation == &"sleep":
		_draw_eyes([Vector2(-7, -34) + nod * 0.5, Vector2(7, -34) + nod * 0.5], dark, 4.0)
	else:
		for side: float in [-1.0, 1.0]:
			var eye: Vector2 = Vector2(side * 7.0, -34) + nod * 0.5
			draw_circle(eye, 5.0, dark)
			draw_circle(eye + Vector2(1.6, -1.8), 1.6, _tint(Color.WHITE))
	draw_colored_polygon(_moved([Vector2(-3.5, -30), Vector2(3.5, -30), Vector2(0, -23)], nod * 0.5), orange)
