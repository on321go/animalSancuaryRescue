class_name Badge
## The player's badge: the avatar's face in a round frame, with the level's
## number once there is a level.

const FACE: String = "res://art/player/pixel/girl_front.png"
## The square of the front picture that holds the face; the frame shows the
## circle inside it.
const FACE_BOX: Rect2i = Rect2i(5, 3, 36, 36)
const RADIUS: float = 18.0

static var _face: Texture2D


## The face, with everything outside the frame's circle rubbed out.
static func _round_face() -> Texture2D:
	var image: Image = (load(FACE) as Texture2D).get_image().get_region(FACE_BOX)
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			if Vector2(x + 0.5 - RADIUS, y + 0.5 - RADIUS).length() > RADIUS:
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(image)


## `scale_by` is how many screen pixels one of the face's pixels takes: keep
## it whole. The frame is RADIUS times that.
static func draw(canvas: CanvasItem, centre: Vector2, scale_by: int, level: int) -> void:
	if _face == null:
		_face = _round_face()
	var radius: float = RADIUS * scale_by
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw_circle(centre + Vector2(0, scale_by), radius + 2.0 * scale_by, Color(0, 0, 0, 0.15))
	canvas.draw_circle(centre, radius + 2.0 * scale_by, Color("e2a53f"))
	canvas.draw_circle(centre, radius, Color("cfe9f2"))
	var side: Vector2 = Vector2(FACE_BOX.size) * scale_by
	canvas.draw_texture_rect(_face, Rect2((centre - side / 2.0).round(), side), false)
	canvas.draw_arc(centre, radius + scale_by, 0.0, TAU, 48, Color("e2a53f"), 2.0 * scale_by, true)
	canvas.draw_arc(centre, radius + 2.0 * scale_by, 0.0, TAU, 48, Color("b97a2a"), maxf(1.0, scale_by * 0.5), true)
	if level <= 0:
		return
	# The level, on a little disc at the bottom right of the frame.
	var disc: Vector2 = centre + Vector2(radius, radius) * 0.72
	var disc_radius: float = radius * 0.4
	canvas.draw_circle(disc, disc_radius + scale_by, Color("b97a2a"))
	canvas.draw_circle(disc, disc_radius, Color("e8674f"))
	var font: Font = ThemeDB.fallback_font
	var font_size: int = int(disc_radius * 1.3)
	var text: String = str(level)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	canvas.draw_string(font, disc + Vector2(-width / 2.0, font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
