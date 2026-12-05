class_name IconButton
extends BaseButton
## Big round picture button. Icons: "home", "tree", "moon", "sun", "back", "gear",
## "hammer", "tick", "bin", "undo", "flip", "box".

var icon: StringName = &"home"


func _init() -> void:
	custom_minimum_size = Vector2(132, 132)
	focus_mode = Control.FOCUS_NONE


func _draw() -> void:
	var pressed_now: bool = get_draw_mode() == DRAW_PRESSED
	var radius: float = minf(size.x, size.y) / 2.0 - 8.0
	var center: Vector2 = size / 2.0
	draw_circle(center + Vector2(0, 4), radius, Color(0, 0, 0, 0.15))
	if pressed_now:
		center += Vector2(0, 3)
	draw_circle(center, radius, Color("ffe2a8") if pressed_now else Color("fff7e8"))
	match icon:
		&"home":
			draw_house(self, center, 1.0)
		&"moon":
			draw_moon(self, center, 1.0)
		&"sun":
			draw_sun(self, center, 1.0)
		&"back":
			draw_back(self, center, 1.0)
		&"gear":
			# A cog: teeth round a ring.
			var cog: Color = Color("8a7a6c")
			var reach: float = radius * 0.5
			for tooth: int in 8:
				var out: Vector2 = Vector2.RIGHT.rotated(TAU * tooth / 8.0)
				draw_line(center + out * reach * 0.7, center + out * reach * 1.25, cog, radius * 0.24, false)
			draw_circle(center, reach, cog)
			draw_circle(center, reach * 0.42, Color("ffe2a8") if pressed_now else Color("fff7e8"))
		&"hammer":
			var handle: Color = Color("96673f")
			draw_line(center + Vector2(-18, 22) * radius / 58.0, center + Vector2(10, -8) * radius / 58.0, handle, radius * 0.16, true)
			draw_set_transform(center + Vector2(12, -12) * radius / 58.0, -PI / 4.0, Vector2.ONE * radius / 58.0)
			draw_rect(Rect2(-22, -11, 44, 22), Color("8a949c"))
			draw_rect(Rect2(-22, -11, 10, 22), Color("6f7a82"))
			draw_set_transform(Vector2.ZERO)
		&"tick":
			TraitIcons.draw_tick(self, center, radius / 26.0)
		&"bin":
			var s: float = radius / 58.0
			var ink: Color = Color("e8574f")
			draw_rect(Rect2(center + Vector2(-18, -12) * s, Vector2(36, 38) * s), ink)
			draw_rect(Rect2(center + Vector2(-24, -22) * s, Vector2(48, 8) * s), ink.darkened(0.15))
			draw_rect(Rect2(center + Vector2(-8, -29) * s, Vector2(16, 8) * s), ink.darkened(0.15))
			for x: float in [-9.0, 0.0, 9.0]:
				draw_line(center + Vector2(x, -4) * s, center + Vector2(x, 18) * s, Color("fff7e8"), 3.0 * s, true)
		&"undo":
			# An arrow curling back round to the left.
			var s: float = radius / 58.0
			var ink: Color = Color("e0803a")
			var middle: Vector2 = center + Vector2(2, 6) * s
			draw_arc(middle, 22.0 * s, -PI * 0.75, PI * 0.6, 20, ink, 9.0 * s, true)
			var tip: Vector2 = middle + Vector2.RIGHT.rotated(-PI * 0.75) * 22.0 * s
			draw_colored_polygon(PackedVector2Array([
				tip + Vector2(-17, 2) * s, tip + Vector2(6, -15) * s, tip + Vector2(8, 13) * s,
			]), ink)
		&"flip":
			# Two arrowheads pointing apart either side of a line: turn it round.
			var s: float = radius / 58.0
			var ink: Color = Color("3f8fc8")
			draw_line(center + Vector2(0, -26) * s, center + Vector2(0, 26) * s, Color("8a7a6c"), 4.0 * s, true)
			for side: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([
					center + Vector2(side * 9, -16) * s, center + Vector2(side * 31, 0) * s, center + Vector2(side * 9, 16) * s,
				]), ink)
		&"box":
			# An open box with an arrow going into it: put it away.
			var s: float = radius / 58.0
			var wood: Color = Color("b9895a")
			draw_rect(Rect2(center + Vector2(-24, -2) * s, Vector2(48, 28) * s), wood)
			draw_rect(Rect2(center + Vector2(-28, -8) * s, Vector2(56, 9) * s), wood.darkened(0.18))
			var ink: Color = Color("e0803a")
			draw_line(center + Vector2(0, -34) * s, center + Vector2(0, -16) * s, ink, 7.0 * s, true)
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(-11, -19) * s, center + Vector2(11, -19) * s, center + Vector2(0, -7) * s,
			]), ink)
		_:
			draw_tree(self, center, 1.0)


static func draw_house(canvas: CanvasItem, center: Vector2, scale_by: float) -> void:
	var s: float = scale_by
	canvas.draw_colored_polygon(
		PackedVector2Array(
			[center + Vector2(-34, -4) * s, center + Vector2(0, -36) * s, center + Vector2(34, -4) * s]
		),
		Color("e8674f")
	)
	canvas.draw_rect(Rect2(center + Vector2(-24, -4) * s, Vector2(48, 32) * s), Color("f3d9a4"))
	canvas.draw_rect(Rect2(center + Vector2(-7, 8) * s, Vector2(14, 20) * s), Color("8a5a34"))


static func draw_tree(canvas: CanvasItem, center: Vector2, scale_by: float) -> void:
	var s: float = scale_by
	canvas.draw_rect(Rect2(center + Vector2(-6, 6) * s, Vector2(12, 26) * s), Color("8a5a34"))
	canvas.draw_circle(center + Vector2(-14, -4) * s, 18.0 * s, Color("3f8f4a"))
	canvas.draw_circle(center + Vector2(14, -4) * s, 18.0 * s, Color("3f8f4a"))
	canvas.draw_circle(center + Vector2(0, -20) * s, 22.0 * s, Color("4fa35a"))


static func draw_moon(canvas: CanvasItem, center: Vector2, scale_by: float) -> void:
	var s: float = scale_by
	# A crescent as a filled polygon: outer arc, then the inner arc back.
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var a: float = lerpf(-PI * 0.5, PI * 0.5, i / 24.0) + PI
		points.append(center + Vector2(cos(a), sin(a)) * 30.0 * s + Vector2(8, 0) * s)
	for i: int in 25:
		var a: float = lerpf(PI * 0.5, -PI * 0.5, i / 24.0) + PI
		points.append(center + Vector2(cos(a) * 14.0, sin(a) * 30.0) * s + Vector2(8, 0) * s)
	canvas.draw_colored_polygon(points, Color("f2c14a"))


static func draw_sun(canvas: CanvasItem, center: Vector2, scale_by: float) -> void:
	var s: float = scale_by
	for i: int in 10:
		var ray: Vector2 = Vector2.RIGHT.rotated(TAU * i / 10.0)
		canvas.draw_line(center + ray * 26.0 * s, center + ray * 38.0 * s, Color("ffd23f"), 5.0 * s, true)
	canvas.draw_circle(center, 20.0 * s, Color("ffd23f"))


static func draw_back(canvas: CanvasItem, center: Vector2, scale_by: float) -> void:
	var s: float = scale_by
	var ink: Color = Color("5a4a42")
	canvas.draw_line(center + Vector2(22, 0) * s, center + Vector2(-20, 0) * s, ink, 8.0 * s, true)
	canvas.draw_line(center + Vector2(-20, 0) * s, center + Vector2(-2, -18) * s, ink, 8.0 * s, true)
	canvas.draw_line(center + Vector2(-20, 0) * s, center + Vector2(-2, 18) * s, ink, 8.0 * s, true)
