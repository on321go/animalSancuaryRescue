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
		&"path":
			# Flat stepping stones.
			var grey: Color = Color("b7bec3")
			for stone: Vector3 in [Vector3(-13, -12, 14), Vector3(14, -9, 12), Vector3(-9, 13, 12), Vector3(15, 14, 13)]:
				var at: Vector2 = base + Vector2(stone.x, stone.y) * s
				canvas.draw_circle(at + Vector2(0, 2) * s, stone.z * s, grey.darkened(0.14))
				canvas.draw_circle(at, (stone.z - 1.0) * s, grey)


## Where the middle of the picture is, measured up from `base`.
static func lift(buildable_id: StringName) -> float:
	match buildable_id:
		&"fence":
			return 20.0
		&"lantern":
			return 36.0
	return 0.0
