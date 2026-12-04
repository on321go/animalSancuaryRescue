class_name BuildIcons
extends RefCounted
## Pictures of things that can be built. Shared by the piece standing in the
## sanctuary and its button in the build tray. Placeholder art.


## Draw a buildable. For one that stands up, `base` is its foot on the
## ground; for one that lies flat, its centre. At size 1 it fills a cell.
static func draw(canvas: CanvasItem, buildable_id: StringName, base: Vector2, s: float = 1.0) -> void:
	match buildable_id:
		&"fence":
			# Two posts and two rails, a cell wide so a row joins up.
			var wood: Color = Color("b9895a")
			for x: float in [-32.0, 32.0]:
				canvas.draw_rect(Rect2(base + Vector2(x - 5, -40) * s, Vector2(10, 40) * s), wood.darkened(0.15))
			for y: float in [-32.0, -16.0]:
				canvas.draw_rect(Rect2(base + Vector2(-32, y) * s, Vector2(64, 7) * s), wood)
		&"lantern":
			# A post with a glowing lamp on top.
			canvas.draw_rect(Rect2(base + Vector2(-4, -44) * s, Vector2(8, 44) * s), Color("6b5a4e"))
			canvas.draw_rect(Rect2(base + Vector2(-11, -6) * s, Vector2(22, 6) * s), Color("57483e"))
			canvas.draw_circle(base + Vector2(0, -54) * s, 20.0 * s, Color(1.0, 0.86, 0.4, 0.3))
			canvas.draw_rect(Rect2(base + Vector2(-11, -66) * s, Vector2(22, 24) * s), Color("ffd96b"))
			canvas.draw_rect(Rect2(base + Vector2(-11, -66) * s, Vector2(22, 24) * s), Color("57483e"), false, 3.0 * s)
			canvas.draw_rect(Rect2(base + Vector2(-14, -72) * s, Vector2(28, 7) * s), Color("57483e"))
		&"bed", &"comfy_bed":
			# A round basket bed seen from above; the comfy one has a blanket
			# and a pillow.
			var comfy: bool = buildable_id == &"comfy_bed"
			var c: Vector2 = base + Vector2(0, 8) * s
			canvas.draw_colored_polygon(_oval(c, Vector2(30, 18) * s), Color("c98f6b"))
			canvas.draw_colored_polygon(_oval(c, Vector2(22, 13) * s), Color("8fbfe8") if comfy else Color("f3c9a8"))
			if comfy:
				canvas.draw_colored_polygon(_oval(c + Vector2(-9, -3) * s, Vector2(9, 6) * s), Color("fffaf0"))
				canvas.draw_colored_polygon(_oval(c + Vector2(10, 4) * s, Vector2(4, 3) * s), Color("ff8fa8"))
		&"pen_small", &"pen_big":
			# A little fenced floor; the big pen is wider.
			var half: Vector2 = (Vector2(30, 17) if buildable_id == &"pen_big" else Vector2(20, 15)) * s
			draw_pen(canvas, Rect2(base + Vector2(0, 6) * s - half, half * 2.0), 0.4 * s)
		&"duck_pond":
			# A round pond with a stone rim and a lily pad.
			canvas.draw_colored_polygon(_oval(base, Vector2(38, 27) * s), Color("b7bec3"))
			canvas.draw_colored_polygon(_oval(base, Vector2(32, 22) * s), Color("5fb0e0"))
			canvas.draw_colored_polygon(_oval(base + Vector2(-6, -5) * s, Vector2(18, 8) * s), Color("8ccbee"))
			canvas.draw_colored_polygon(_oval(base + Vector2(14, 8) * s, Vector2(8, 5) * s), Color("66b35c"))
		&"cart_small", &"cart_big":
			# A wooden box on two wheels with a bar to hitch it; the big one
			# is longer.
			var half: float = (34.0 if buildable_id == &"cart_big" else 24.0) * s
			var c: Vector2 = base + Vector2(-4, 2) * s
			canvas.draw_line(c + Vector2(half, 2 * s), c + Vector2(half + 12 * s, 2 * s), Color("47606a"), 4.0 * s)
			canvas.draw_rect(Rect2(c + Vector2(-half, -12 * s), Vector2(half * 2.0, 20 * s)), Color("b9895a"))
			canvas.draw_rect(Rect2(c + Vector2(-half, -12 * s), Vector2(half * 2.0, 5 * s)), Color("d3a676"))
			for x: float in [-half + 11 * s, half - 11 * s]:
				canvas.draw_circle(c + Vector2(x, 12 * s), 9.0 * s, Color("3d3a3a"))
				canvas.draw_circle(c + Vector2(x, 12 * s), 4.0 * s, Color("d5d0c8"))
		&"path":
			# Flat stepping stones.
			var grey: Color = Color("b7bec3")
			for stone: Vector3 in [Vector3(-13, -12, 14), Vector3(14, -9, 12), Vector3(-9, 13, 12), Vector3(15, 14, 13)]:
				var at: Vector2 = base + Vector2(stone.x, stone.y) * s
				canvas.draw_circle(at + Vector2(0, 2) * s, stone.z * s, grey.darkened(0.14))
				canvas.draw_circle(at, (stone.z - 1.0) * s, grey)


## A pen: a sandy floor inside a post-and-rail fence, with a gap in the
## bottom fence as the way in. `s` scales the posts; `tint` multiplies the
## colours, for the see-through pen shown before one is built.
static func draw_pen(canvas: CanvasItem, pen: Rect2, s: float = 1.0, tint: Color = Color.WHITE) -> void:
	canvas.draw_rect(pen, Color("e7d9a8") * tint)
	var post: Color = Color("9a6b3f") * tint
	var gate_x: float = pen.position.x + pen.size.x / 2.0
	var gap: float = minf(48.0 * s, pen.size.x * 0.22)
	var x: float = pen.position.x
	while x <= pen.end.x + 0.5:
		canvas.draw_rect(Rect2(x - 4 * s, pen.position.y - 10 * s, 8 * s, 20 * s), post)
		if absf(x - gate_x) > gap:
			canvas.draw_rect(Rect2(x - 4 * s, pen.end.y - 10 * s, 8 * s, 20 * s), post)
		x += 32.0 * s
	var y: float = pen.position.y
	while y <= pen.end.y + 0.5:
		canvas.draw_rect(Rect2(pen.position.x - 4 * s, y - 10 * s, 8 * s, 20 * s), post)
		canvas.draw_rect(Rect2(pen.end.x - 4 * s, y - 10 * s, 8 * s, 20 * s), post)
		y += 32.0 * s
	canvas.draw_rect(Rect2(pen.position.x, pen.position.y - 3 * s, pen.size.x, 5 * s), post)
	canvas.draw_rect(Rect2(pen.position.x, pen.end.y - 3 * s, pen.size.x / 2.0 - gap, 5 * s), post)
	canvas.draw_rect(Rect2(gate_x + gap, pen.end.y - 3 * s, pen.size.x / 2.0 - gap, 5 * s), post)


static func _oval(c: Vector2, radius: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 24:
		points.append(c + Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * radius)
	return points


## Where the middle of the picture is, measured up from `base`.
static func lift(buildable_id: StringName) -> float:
	match buildable_id:
		&"fence":
			return 20.0
		&"lantern":
			return 36.0
	return 0.0
