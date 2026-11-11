class_name Adopter
extends Interactable
## Someone in town waiting to give an animal a home. Their wishes float above
## them as pictures; tapping them opens the adoption card.

var data: AdopterData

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


## The placeholder look of an adopter, with feet at `at`. Shared with cards.
static func draw_person(canvas: CanvasItem, at: Vector2, s: float, adopter: AdopterData, time: float = 0.0) -> void:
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
		_:
			# A navy cap and a white beard.
			canvas.draw_circle(head + Vector2(0, 10), 11.0, Color("f4f1ea"))
			canvas.draw_circle(head + Vector2(-6, -1), 2.5, ink)
			canvas.draw_circle(head + Vector2(6, -1), 2.5, ink)
			canvas.draw_rect(Rect2(-17, -74, 34, 10), Color("1f2d55"))
			canvas.draw_rect(Rect2(-17, -66, 44, 5), Color("1f2d55"))
			canvas.draw_circle(Vector2(0, -70), 3.5, Color("ffd23f"))
	canvas.draw_set_transform(Vector2.ZERO)
