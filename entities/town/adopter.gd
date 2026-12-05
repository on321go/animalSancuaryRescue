class_name Adopter
extends Interactable
## Someone in town waiting to give an animal a home. Their wishes float above
## them as pictures; tapping them opens the adoption card.

var data: AdopterData

const PICTURES: String = "res://art/town/pixel/%s.png"

static var _pictures: Dictionary[StringName, Texture2D] = {}

var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -34)
	pick_radius = 60.0


func setup(adopter: AdopterData, world_pos: Vector2) -> void:
	data = adopter
	position = world_pos


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	Events.adopter_visited.emit(data.id)


func _draw() -> void:
	super._draw()
	draw_person(self, Vector2.ZERO, 1.0, data, _time)
	# The pictures are taller than the old placeholder: lift what floats above.
	var lift: float = maxf(0.0, person_height(data.id) - 84.0)
	draw_set_transform(Vector2(0, -lift))
	_draw_wishes()
	draw_set_transform(Vector2.ZERO)


func _draw_wishes() -> void:
	var bob: float = sin(_time * 2.4) * 2.0
	var request: Dictionary = GameState.requests.get(String(data.id), {})
	if request.is_empty():
		# Nothing wished for today: a contented heart.
		Emote.draw_heart(self, Vector2(0, -112 + bob), 18.0, Color("ff6f8f"))
		return
	var wishes: Array = request.wishes
	var width: float = wishes.size() * 46.0 + 14.0
	var box: Rect2 = Rect2(-width / 2.0, -150 + bob, width, 52)
	draw_rect(Rect2(box.position + Vector2(0, 3), box.size), Color(0, 0, 0, 0.12))
	draw_rect(box, Color(1, 1, 1, 0.97))
	draw_colored_polygon(
		PackedVector2Array([Vector2(-8, box.end.y), Vector2(8, box.end.y), Vector2(0, box.end.y + 12)]),
		Color(1, 1, 1, 0.97)
	)
	for i: int in wishes.size():
		var at: Vector2 = Vector2((i - (wishes.size() - 1) / 2.0) * 46.0, box.position.y + 26.0)
		TraitIcons.draw(self, wishes[i].axis, wishes[i].value, at, 0.7)


## The picture of someone in town, by id; null if there is none. Made by
## tools/make_pixel_people.py.
static func picture(id: StringName) -> Texture2D:
	if not _pictures.has(id):
		var path: String = PICTURES % id
		_pictures[id] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _pictures[id]


## How tall someone stands, in pixels at scale 1.
static func person_height(id: StringName) -> float:
	var art: Texture2D = picture(id)
	return art.get_height() if art else 84.0


## Someone in town with feet at `at`: their picture, breathing a little, on a
## shadow. Shared with cards and with the townsfolk who have no home yet.
static func draw_picture(canvas: CanvasItem, at: Vector2, s: float, id: StringName, time: float = 0.0, fit: bool = false) -> bool:
	var art: Texture2D = picture(id)
	if art == null:
		return false
	var extent: Vector2 = art.get_size()
	if fit:
		# On a card: from the waist up, so the face can be seen, with its lower
		# edge where the feet would be. Whole scales keep the pixels square.
		var bust: Texture2D = picture(StringName(String(id) + "_bust"))
		if bust:
			var by: float = maxf(1.0, roundf(s))
			canvas.draw_set_transform(at, 0.0, Vector2(by, by))
			var before: CanvasItem.TextureFilter = canvas.texture_filter
			canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var rise: float = roundf(sin(time * 2.0) * 0.5 + 0.5)
			canvas.draw_texture(bust, Vector2(roundf(-bust.get_width() / 2.0), -bust.get_height() + 4.0 - rise))
			canvas.texture_filter = before
			canvas.draw_set_transform(Vector2.ZERO)
			return true
		s *= minf(1.0, 84.0 / extent.y)
	canvas.draw_set_transform(at + Vector2(0, 2 * s), 0.0, Vector2(1.0, 0.4))
	canvas.draw_circle(Vector2.ZERO, 22.0 * s, Color(0, 0, 0, 0.18))
	var breath: float = roundf(sin(time * 2.0) * 0.5 + 0.5)
	canvas.draw_set_transform(at, 0.0, Vector2(s, s))
	var was: CanvasItem.TextureFilter = canvas.texture_filter
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if is_equal_approx(s, roundf(s)) else CanvasItem.TEXTURE_FILTER_LINEAR
	# The top of the picture (head and shoulders) rises one pixel and falls.
	var upper: float = roundf(extent.y * 0.45)
	canvas.draw_texture_rect_region(art, Rect2(roundf(-extent.x / 2.0), -extent.y + 3.0 - breath, extent.x, upper), Rect2(0, 0, extent.x, upper))
	canvas.draw_texture_rect_region(art, Rect2(roundf(-extent.x / 2.0), -extent.y + 3.0 + upper - breath, extent.x, extent.y - upper + breath), Rect2(0, upper, extent.x, extent.y - upper))
	canvas.texture_filter = was
	canvas.draw_set_transform(Vector2.ZERO)
	return true


## An adopter with feet at `at`: their picture, or the old placeholder look
## if they have none. Shared with cards.
static func draw_person(canvas: CanvasItem, at: Vector2, s: float, adopter: AdopterData, time: float = 0.0, fit: bool = false) -> void:
	if draw_picture(canvas, at, s, adopter.id, time, fit):
		return
	var ink: Color = Color("3a2e2a")
	var skin: Color = Color("f1c9a5")
	var bob: float = sin(time * 2.0) * 1.0 * s
	canvas.draw_set_transform(at + Vector2(0, 2 * s), 0.0, Vector2(1.0, 0.4))
	canvas.draw_circle(Vector2.ZERO, 22.0 * s, Color(0, 0, 0, 0.18))
	canvas.draw_set_transform(at + Vector2(0, bob), 0.0, Vector2(s, s))
	canvas.draw_circle(Vector2(0, -20), 20.0, adopter.body_color)
	canvas.draw_rect(Rect2(-20, -20, 40, 16), adopter.body_color)
	var head: Vector2 = Vector2(0, -52)
	canvas.draw_circle(head, 17.0, skin)
	canvas.draw_circle(head + Vector2(-6, -1), 2.5, ink)
	canvas.draw_circle(head + Vector2(6, -1), 2.5, ink)
	canvas.draw_arc(head + Vector2(0, 3), 6.0, 0.2 * PI, 0.8 * PI, 8, ink, 2.0, true)
	match adopter.id:
		&"baker":
			# Apron and a tall white hat.
			canvas.draw_rect(Rect2(-11, -30, 22, 24), Color("ffffff"))
			canvas.draw_rect(Rect2(-13, -76, 26, 12), Color("ffffff"))
			for x: float in [-10.0, 0.0, 10.0]:
				canvas.draw_circle(Vector2(x, -80), 9.0, Color("ffffff"))
		&"gardener":
			# A wide straw hat and a flower.
			canvas.draw_set_transform(at + Vector2(0, bob - 64.0 * s), 0.0, Vector2(s, s * 0.35))
			canvas.draw_circle(Vector2.ZERO, 28.0, Color("e6c36a"))
			canvas.draw_set_transform(at + Vector2(0, bob), 0.0, Vector2(s, s))
			canvas.draw_circle(Vector2(0, -70), 12.0, Color("e6c36a"))
			canvas.draw_circle(Vector2(12, -26), 5.0, Color("ff8fb0"))
			canvas.draw_circle(Vector2(12, -26), 2.0, Color("ffd23f"))
		&"librarian":
			# Hair in a bun, round glasses and a book under one arm.
			canvas.draw_circle(head + Vector2(0, -6), 17.0, Color("7a5236"))
			canvas.draw_circle(head + Vector2(0, -22), 8.0, Color("7a5236"))
			canvas.draw_circle(head + Vector2(0, 1), 15.0, skin)
			canvas.draw_circle(head + Vector2(-6, -1), 2.5, ink)
			canvas.draw_circle(head + Vector2(6, -1), 2.5, ink)
			canvas.draw_arc(head + Vector2(0, 4), 5.0, 0.2 * PI, 0.8 * PI, 8, ink, 2.0, true)
			canvas.draw_arc(head + Vector2(-6, -1), 6.0, 0.0, TAU, 12, ink, 1.5, true)
			canvas.draw_arc(head + Vector2(6, -1), 6.0, 0.0, TAU, 12, ink, 1.5, true)
			canvas.draw_rect(Rect2(8, -32, 14, 18), Color("5a8fd0"))
		&"fisher":
			# A yellow rain hat with a wide brim.
			canvas.draw_circle(Vector2(0, -66), 14.0, Color("f2c230"))
			canvas.draw_set_transform(at + Vector2(0, bob - 62.0 * s), 0.0, Vector2(s, s * 0.3))
			canvas.draw_circle(Vector2.ZERO, 26.0, Color("f2c230"))
			canvas.draw_set_transform(at + Vector2(0, bob), 0.0, Vector2(s, s))
			canvas.draw_rect(Rect2(-4, -30, 8, 24), Color("d9a81f"))
		&"teacher":
			# Dark hair, a white collar and an apple in hand.
			canvas.draw_circle(head + Vector2(0, -7), 17.0, Color("3d2b24"))
			canvas.draw_circle(head + Vector2(0, 2), 15.0, skin)
			canvas.draw_circle(head + Vector2(-6, 0), 2.5, ink)
			canvas.draw_circle(head + Vector2(6, 0), 2.5, ink)
			canvas.draw_arc(head + Vector2(0, 5), 5.0, 0.2 * PI, 0.8 * PI, 8, ink, 2.0, true)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(-9, -36), Vector2(9, -36), Vector2(0, -26)]), Color.WHITE)
			canvas.draw_circle(Vector2(15, -24), 6.0, Color("e8574f"))
		&"carpenter":
			# A yellow hard hat and a tool belt.
			canvas.draw_circle(Vector2(0, -64), 15.0, Color("f2b830"))
			canvas.draw_rect(Rect2(-19, -64, 38, 5), Color("f2b830"))
			canvas.draw_circle(head + Vector2(0, 4), 14.0, skin)
			canvas.draw_circle(head + Vector2(-6, 1), 2.5, ink)
			canvas.draw_circle(head + Vector2(6, 1), 2.5, ink)
			canvas.draw_arc(head + Vector2(0, 6), 5.0, 0.2 * PI, 0.8 * PI, 8, ink, 2.0, true)
			canvas.draw_rect(Rect2(-20, -16, 40, 6), Color("7a5236"))
			canvas.draw_rect(Rect2(6, -14, 8, 10), Color("b9895a"))
		&"mailcarrier":
			# A blue cap with a peak and a satchel across the chest.
			canvas.draw_rect(Rect2(-16, -74, 32, 10), Color("2f5fa8"))
			canvas.draw_rect(Rect2(-16, -66, 40, 5), Color("2f5fa8"))
			canvas.draw_line(Vector2(-16, -34), Vector2(14, -10), Color("7a5236"), 4.0, true)
			canvas.draw_rect(Rect2(6, -18, 18, 14), Color("b9895a"))
			canvas.draw_rect(Rect2(10, -14, 10, 6), Color("f4e3c1"))
		_:
			# A navy cap and a white beard.
			canvas.draw_circle(head + Vector2(0, 10), 11.0, Color("f4f1ea"))
			canvas.draw_circle(head + Vector2(-6, -1), 2.5, ink)
			canvas.draw_circle(head + Vector2(6, -1), 2.5, ink)
			canvas.draw_rect(Rect2(-17, -74, 34, 10), Color("1f2d55"))
			canvas.draw_rect(Rect2(-17, -66, 44, 5), Color("1f2d55"))
			canvas.draw_circle(Vector2(0, -70), 3.5, Color("ffd23f"))
	canvas.draw_set_transform(Vector2.ZERO)
