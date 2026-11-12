class_name TraitIcons
extends RefCounted
## Picture icons for traits and wishes, so nothing has to be read. Each has
## its own shape as well as its own colour.

const NAMES: Dictionary[String, String] = {
	"calm": "Calm", "playful": "Playful", "zoomy": "Zoomy",
	"shy": "Shy", "friendly": "Friendly", "cuddly": "Cuddly",
	"bunny": "Bunny", "kitten": "Kitten", "duckling": "Duckling",
	"hedgehog": "Hedgehog", "owl": "Owl", "fox": "Fox",
}


static func label(value: String) -> String:
	return NAMES.get(value, value.capitalize())


## A wish or a trait, on a white disc about 30 * scale across... radius.
static func draw(canvas: CanvasItem, axis: String, value: String, c: Vector2, s: float = 1.0) -> void:
	canvas.draw_circle(c + Vector2(0, 2) * s, 30.0 * s, Color(0, 0, 0, 0.1))
	canvas.draw_circle(c, 30.0 * s, Color("fffdf6"))
	canvas.draw_arc(c, 30.0 * s, 0.0, TAU, 40, Color("e2d6bd"), 2.0 * s, true)
	var ink: Color = Color("5a4a42")
	if axis == "species":
		_species(canvas, value, c, s)
		return
	match value:
		"calm":
			# A crescent moon over a pillow.
			canvas.draw_set_transform(c + Vector2(0, 10) * s, 0.0, Vector2(1.0, 0.5))
			canvas.draw_circle(Vector2.ZERO, 20.0 * s, Color("8fb7e8"))
			canvas.draw_set_transform(Vector2.ZERO)
			IconButton.draw_moon(canvas, c + Vector2(-2, -8) * s, 0.42 * s)
		"playful":
			# A striped ball.
			canvas.draw_circle(c, 18.0 * s, Color("e8574f"))
			canvas.draw_arc(c, 18.0 * s, -0.9, 0.9, 12, Color("ffd23f"), 6.0 * s, true)
			canvas.draw_arc(c, 18.0 * s, PI - 0.9, PI + 0.9, 12, Color("ffd23f"), 6.0 * s, true)
			canvas.draw_circle(c + Vector2(-6, -7) * s, 4.0 * s, Color(1, 1, 1, 0.7))
		"zoomy":
			# A lightning bolt.
			canvas.draw_colored_polygon(
				PackedVector2Array([
					c + Vector2(4, -22) * s, c + Vector2(-13, 3) * s, c + Vector2(-2, 3) * s,
					c + Vector2(-6, 22) * s, c + Vector2(13, -4) * s, c + Vector2(2, -4) * s,
				]),
				Color("f2b01e")
			)
		"shy":
			# Two eyes peeking over a leaf.
			canvas.draw_circle(c + Vector2(-7, -6) * s, 4.0 * s, ink)
			canvas.draw_circle(c + Vector2(7, -6) * s, 4.0 * s, ink)
			canvas.draw_set_transform(c + Vector2(0, 8) * s, 0.0, Vector2(1.0, 0.62))
			canvas.draw_circle(Vector2.ZERO, 21.0 * s, Color("7a6fc2"))
			canvas.draw_set_transform(Vector2.ZERO)
			canvas.draw_line(c + Vector2(-14, 8) * s, c + Vector2(14, 8) * s, Color("5b51a3"), 2.5 * s, true)
		"friendly":
			# A big smile.
			canvas.draw_circle(c, 19.0 * s, Color("ffb347"))
			canvas.draw_circle(c + Vector2(-7, -5) * s, 3.0 * s, ink)
			canvas.draw_circle(c + Vector2(7, -5) * s, 3.0 * s, ink)
			canvas.draw_arc(c + Vector2(0, 1) * s, 10.0 * s, 0.15 * PI, 0.85 * PI, 12, ink, 3.0 * s, true)
		"cuddly":
			# Two hearts side by side.
			Emote.draw_heart(canvas, c + Vector2(-6, -6) * s, 20.0 * s, Color("ff6f8f"))
			Emote.draw_heart(canvas, c + Vector2(9, 3) * s, 13.0 * s, Color("ffa3b8"))
		_:
			draw_unknown(canvas, c, s)


## A trait nobody has found out yet.
static func draw_unknown(canvas: CanvasItem, c: Vector2, s: float = 1.0) -> void:
	canvas.draw_circle(c, 30.0 * s, Color("ece6da"))
	var ink: Color = Color("9a8f80")
	canvas.draw_arc(c + Vector2(0, -6) * s, 9.0 * s, -PI, PI * 0.5, 14, ink, 5.0 * s, true)
	canvas.draw_line(c + Vector2(0, 3) * s, c + Vector2(0, 8) * s, ink, 5.0 * s, true)
	canvas.draw_circle(c + Vector2(0, 16) * s, 3.2 * s, ink)


## A green tick, for a wish this animal meets.
static func draw_tick(canvas: CanvasItem, c: Vector2, s: float = 1.0) -> void:
	canvas.draw_circle(c, 12.0 * s, Color("4fae5a"))
	canvas.draw_polyline(
		PackedVector2Array([c + Vector2(-6, 0) * s, c + Vector2(-1, 5) * s, c + Vector2(7, -5) * s]),
		Color.WHITE, 3.5 * s, true
	)


## A Heart Token: a gold coin with a heart on it.
static func draw_token(canvas: CanvasItem, c: Vector2, s: float = 1.0) -> void:
	canvas.draw_circle(c + Vector2(0, 2) * s, 18.0 * s, Color("c98a1a"))
	canvas.draw_circle(c, 18.0 * s, Color("ffd23f"))
	canvas.draw_arc(c, 14.0 * s, 0.0, TAU, 28, Color("f2b01e"), 2.0 * s, true)
	Emote.draw_heart(canvas, c + Vector2(0, -3) * s, 13.0 * s, Color("ff6f8f"))


static func _species(canvas: CanvasItem, value: String, c: Vector2, s: float) -> void:
	var ink: Color = Color("3a2e2a")
	var head: Vector2 = c + Vector2(0, 5) * s
	match value:
		"bunny":
			var fur: Color = Color("e9cba6")
			for x: float in [-7.0, 7.0]:
				canvas.draw_line(head + Vector2(x, -8) * s, head + Vector2(x * 1.3, -27) * s, fur, 8.0 * s, true)
				canvas.draw_line(head + Vector2(x, -10) * s, head + Vector2(x * 1.25, -23) * s, Color("f3b6b6"), 3.0 * s, true)
			canvas.draw_circle(head, 15.0 * s, fur)
			canvas.draw_circle(head + Vector2(0, 4) * s, 2.2 * s, Color("d9828a"))
		"hedgehog":
			var quills: Color = Color("6b5140")
			for i: int in 7:
				var spike: Vector2 = Vector2.RIGHT.rotated(lerpf(-2.9, -0.25, i / 6.0))
				canvas.draw_line(head + spike * 10.0 * s, head + spike * 21.0 * s, quills, 5.0 * s, true)
			canvas.draw_circle(head, 15.0 * s, Color("d9b99a"))
			canvas.draw_circle(head + Vector2(0, 4) * s, 2.6 * s, ink)
		"owl":
			var feathers: Color = Color("9a7754")
			for x: float in [-1.0, 1.0]:
				canvas.draw_colored_polygon(
					PackedVector2Array([
						head + Vector2(x * 14, -7) * s, head + Vector2(x * 15, -22) * s, head + Vector2(x * 5, -12) * s,
					]),
					feathers
				)
			canvas.draw_circle(head, 15.0 * s, feathers)
			for x: float in [-6.0, 6.0]:
				canvas.draw_circle(head + Vector2(x, -2) * s, 5.0 * s, Color("fff3c4"))
				canvas.draw_circle(head + Vector2(x, -2) * s, 2.4 * s, ink)
			canvas.draw_colored_polygon(
				PackedVector2Array([head + Vector2(-3, 3) * s, head + Vector2(3, 3) * s, head + Vector2(0, 9) * s]),
				Color("f08a2c")
			)
		"fox":
			var coat: Color = Color("e8802f")
			for x: float in [-1.0, 1.0]:
				canvas.draw_colored_polygon(
					PackedVector2Array([
						head + Vector2(x * 15, -5) * s, head + Vector2(x * 14, -26) * s, head + Vector2(x * 2, -12) * s,
					]),
					coat
				)
			canvas.draw_circle(head, 15.0 * s, coat)
			canvas.draw_colored_polygon(
				PackedVector2Array([head + Vector2(-11, 2) * s, head + Vector2(11, 2) * s, head + Vector2(0, 16) * s]),
				Color("fffaf0")
			)
			canvas.draw_circle(head + Vector2(0, 9) * s, 2.4 * s, ink)
		"kitten":
			var fur: Color = Color("f0a04f")
			for x: float in [-1.0, 1.0]:
				canvas.draw_colored_polygon(
					PackedVector2Array([
						head + Vector2(x * 15, -6) * s, head + Vector2(x * 13, -24) * s, head + Vector2(x * 2, -12) * s,
					]),
					fur
				)
			canvas.draw_circle(head, 15.0 * s, fur)
			canvas.draw_circle(head + Vector2(0, 4) * s, 2.2 * s, Color("d9828a"))
			for x: float in [-1.0, 1.0]:
				canvas.draw_line(head + Vector2(x * 6, 5) * s, head + Vector2(x * 19, 3) * s, ink, 1.5 * s, true)
		_:
			var down: Color = Color("f7d64d")
			canvas.draw_circle(head, 15.0 * s, down)
			canvas.draw_colored_polygon(
				PackedVector2Array([
					head + Vector2(-8, 3) * s, head + Vector2(8, 3) * s, head + Vector2(0, 12) * s,
				]),
				Color("f08a2c")
			)
			canvas.draw_line(head + Vector2(0, -14) * s, head + Vector2(3, -21) * s, down, 3.0 * s, true)
	canvas.draw_circle(head + Vector2(-6, -3) * s, 2.4 * s, ink)
	canvas.draw_circle(head + Vector2(6, -3) * s, 2.4 * s, ink)
