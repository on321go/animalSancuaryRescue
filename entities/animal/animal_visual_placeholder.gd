class_name AnimalVisualPlaceholder
extends Node2D
## An animal, drawn from its pixel picture in art/animals/pixel and moved by
## code. Other art can replace this scene if it keeps the same three calls:
## set_species(), set_healing(), play(). A species with no picture is not drawn.

## Each coat in the species' list has its own picture: <id>.png for the
## first (as drawn), then <id>_1.png and so on.
const PIXEL_ART: String = "res://art/animals/pixel/%s.png"
## The same pictures at twice the detail (two pixels for each one), for cards
## and other close-ups, where the faces can be seen properly. Used once one
## of the usual picture's pixels is this many screen pixels or more.
const FINE_ART: String = "res://art/animals/pixel/fine/%s.png"
const FINE_FROM: float = 4.0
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
## True while the close-up picture is the one being drawn.
var _fine: bool = false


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
## world: clear of the picture, and never lower than the usual.
static func top(species: SpeciesData) -> float:
	var usual: float = 78.0 * species.visual_scale
	var path: String = PIXEL_ART % species.id
	if not ResourceLoader.exists(path):
		return usual
	return maxf(usual, (load(path) as Texture2D).get_height() + 14.0)


## This individual's picture, or null when its species has none. `fine` asks
## for the close-up picture, and gets the usual one if there is none.
func _pixel_texture(fine: bool = false) -> Texture2D:
	var coat: int = _coat_index()
	var named: String = String(_species.id) if coat == 0 else "%s_%d" % [_species.id, coat]
	var tries: Array[String] = [PIXEL_ART % named, PIXEL_ART % _species.id]
	if fine:
		tries.push_front(FINE_ART % _species.id)
		tries.push_front(FINE_ART % named)
	if not _pixel_textures.has(tries[0]):
		# No picture for this coat: fall back to the one as drawn.
		var found: Texture2D = null
		for path: String in tries:
			if found == null and ResourceLoader.exists(path):
				found = load(path) as Texture2D
		_pixel_textures[tries[0]] = found
	return _pixel_textures[tries[0]]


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
func _draw_pixel(lift: float, squash: float, eating: bool) -> void:
	var paint: ShaderMaterial = material as ShaderMaterial
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = PIXEL_SHADER
		material = paint
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paint.set_shader_parameter(&"healing", _healing)
	var on_screen: float = maxf(0.01, absf(get_global_transform().get_scale().y))
	var whole: float = maxf(1.0, roundf(on_screen / _species.visual_scale + 0.01))
	var picture: Texture2D = _pixel_texture(whole >= FINE_FROM)
	if picture == null:
		return
	var each: float = whole / on_screen
	_fine = picture.resource_path.begins_with(FINE_ART.get_base_dir())
	if _fine:
		# Two of its pixels for each one of the usual picture's: the same size.
		each /= 2.0
	var extent: Vector2 = picture.get_size()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4) * each)
	draw_circle(Vector2.ZERO, extent.x * 0.38, Color(0, 0, 0, 0.18))
	var tilt: float = 0.0
	var dip: float = 0.0
	if eating:
		tilt = _facing * 0.16
		dip = absf(sin(_time * 11.0)) * 2.0
	draw_set_transform(Vector2(0, dip - lift), tilt, Vector2(_facing, squash) * each)
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), (2.0 if _fine else 1.0) - extent.y))
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	if _species == null:
		return
	var lift: float = 0.0
	var squash: float = 1.0
	match _animation:
		&"idle":
			squash = 1.0 + sin(_time * 2.5) * 0.03
		&"hop":
			lift = absf(sin(_time * 9.0)) * 8.0 * _bounce
		&"happy":
			lift = absf(sin(_time * 8.0)) * 18.0
		&"sleep":
			squash = 0.82 + sin(_time * 1.5) * 0.03

	_draw_pixel(lift, squash, _animation == &"eat")
