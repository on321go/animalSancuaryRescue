class_name BuildIcons
extends RefCounted
## Pictures of things that can be built. Shared by the piece standing in the
## sanctuary and its button in the build tray. The fence, the pens, the
## path, the pond and the carts are pixel pictures; the lantern and the beds
## are still drawn here, until they have pictures of their own.

const CART_PICTURES: String = "res://art/wagon/pixel/%s.png"
## The cart pictures, kept: one let go before the frame is drawn shows blank.
static var _carts: Dictionary[StringName, Texture2D] = {}


## Draw a buildable. For one that stands up, `base` is its foot on the
## ground; for one that lies flat, its centre. At size 1 it fills a cell.
static func draw(canvas: CanvasItem, buildable_id: StringName, base: Vector2, s: float = 1.0) -> void:
	match buildable_id:
		&"fence":
			# A length of rail fence, a cell wide so a row joins up.
			_piece(canvas, &"fence_h", base, s)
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
			# A small round pond with a lily pad.
			_piece(canvas, &"pond", base + Vector2(0, 26) * s, s)
			_piece(canvas, &"lily_1", base + Vector2(12, 16) * s, s)
		&"cart_small", &"cart_big":
			# The cart as it looks behind the wagon, small enough for a cell.
			if not _carts.has(buildable_id):
				_carts[buildable_id] = load(CART_PICTURES % buildable_id)
			var picture: Texture2D = _carts[buildable_id]
			var extent: Vector2 = picture.get_size() * 0.42 * s
			canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			canvas.draw_texture_rect(picture, Rect2(base + Vector2(-extent.x / 2.0, 14.0 * s - extent.y / 2.0 - 8.0 * s), extent), false)
		&"path":
			# A cell of flat stones.
			_piece(canvas, &"path", base + Vector2(0, 32) * s, s)


## A piece from the sheet with the middle of its foot on `foot`, at a scale.
static func _piece(canvas: CanvasItem, piece: StringName, foot: Vector2, s: float = 1.0, tint: Color = Color.WHITE) -> void:
	var region: Rect2 = PixelThings.REGIONS[piece]
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw_texture_rect_region(PixelLook.sheet(), Rect2(foot + Vector2(-region.size.x / 2.0, -region.size.y) * s, region.size * s), region, tint)


## A run of rail fence from `from_x` to `to_x`, its rails level with `y`: as
## many whole lengths as fit, and part of one to finish.
static func _rail(canvas: CanvasItem, from_x: float, to_x: float, y: float, s: float, tint: Color) -> void:
	var region: Rect2 = PixelThings.REGIONS[&"fence_h"]
	var x: float = from_x
	while x < to_x - 0.5:
		var part: float = minf(region.size.x * s, to_x - x)
		canvas.draw_texture_rect_region(
			PixelLook.sheet(), Rect2(x, y - region.size.y * s * 0.75, part, region.size.y * s),
			Rect2(region.position, Vector2(part / s, region.size.y)), tint
		)
		x += region.size.x * s


## A pen: a sandy floor inside a post-and-rail fence, with a gap in the
## bottom fence as the way in. `s` scales the posts; `tint` multiplies the
## colours, for the see-through pen shown before one is built.
static func draw_pen(canvas: CanvasItem, pen: Rect2, s: float = 1.0, tint: Color = Color.WHITE) -> void:
	canvas.draw_rect(pen, Color("e7d9a8") * tint)
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var gate_x: float = pen.position.x + pen.size.x / 2.0
	var gap: float = minf(48.0 * s, pen.size.x * 0.22)
	# The far rail, the two sides, then the near rail either side of the way in.
	_rail(canvas, pen.position.x, pen.end.x, pen.position.y, s, tint)
	var side: Rect2 = PixelThings.REGIONS[&"fence_v"]
	var y: float = pen.position.y
	while y < pen.end.y - 0.5:
		var tall: float = minf(side.size.y * s, pen.end.y - y + 8.0 * s)
		for x: float in [pen.position.x, pen.end.x]:
			canvas.draw_texture_rect_region(
				PixelLook.sheet(), Rect2(x - side.size.x * s / 2.0, y - 8.0 * s, side.size.x * s, tall),
				Rect2(side.position, Vector2(side.size.x, tall / s)), tint
			)
		y += 64.0 * s
	_rail(canvas, pen.position.x, gate_x - gap, pen.end.y, s, tint)
	_rail(canvas, gate_x + gap, pen.end.x, pen.end.y, s, tint)


static func _oval(c: Vector2, radius: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in 24:
		points.append(c + Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)) * radius)
	return points


## Where the middle of the picture is, measured up from `base`.
static func lift(buildable_id: StringName) -> float:
	match buildable_id:
		&"fence":
			return 12.0
		&"lantern":
			return 36.0
	return 0.0
