class_name ActionButton
extends BaseButton
## Big round picture button for the trust encounter. No text needed.

var action: TrustEncounter.Action = TrustEncounter.Action.WAIT
## &"bang" draws the shovel in place of the action's picture: a bear's button.
## &"lure" draws an egg on the ground, and &"call" a paw: the pals' button.
var icon: StringName = &"":
	set(value):
		icon = value
		queue_redraw()
## Pulses a ring to suggest "try this one".
var hinting: bool = false:
	set(value):
		hinting = value
		queue_redraw()

## 1 = just used, 0 = ready. Drawn as a shrinking shade over the button.
var cooldown: float = 0.0:
	set(value):
		if not is_equal_approx(value, cooldown):
			cooldown = clampf(value, 0.0, 1.0)
			queue_redraw()

## Shown as a number badge when 0 or more: how many are left in the bag.
var count: int = -1:
	set(value):
		if value != count:
			# A little bounce when one is picked.
			if value > count and count >= 0:
				_bump = 1.0
			count = value
			queue_redraw()

## Turns the number badge amber: down to the last few.
var low: bool = false:
	set(value):
		if value != low:
			low = value
			queue_redraw()

var _time: float = 0.0
var _bump: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(124, 124)
	focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	if hinting:
		_time += delta
		queue_redraw()
	if _bump > 0.0:
		_bump = maxf(0.0, _bump - delta * 3.0)
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = size / 2.0
	var radius: float = minf(size.x, size.y) / 2.0 - 8.0
	var pressed_now: bool = get_draw_mode() == DRAW_PRESSED
	var fill: Color = Color("fff7e8")
	if disabled:
		fill = Color("e9e4d8")
	elif pressed_now:
		fill = Color("ffe2a8")
	if hinting:
		var pulse: float = 0.5 + 0.5 * sin(_time * 6.0)
		draw_arc(center, radius + 3.0 + pulse * 5.0, 0.0, TAU, 48, Color(1, 0.75, 0.2, 0.9), 5.0, true)
	draw_circle(center + Vector2(0, 4), radius, Color(0, 0, 0, 0.15))
	draw_circle(center + (Vector2(0, 3) if pressed_now else Vector2.ZERO), radius, fill)
	var c: Vector2 = center + (Vector2(0, 3) if pressed_now else Vector2.ZERO)
	var ink: Color = Color("5a4a42")
	if icon == &"bang":
		# A shovel coming down, and the noise it makes.
		draw_set_transform(c + Vector2(-4, 4), 0.5)
		draw_line(Vector2(0, -40), Vector2(0, 10), Color("8a5a34"), 8.0, true)
		draw_line(Vector2(-9, -40), Vector2(9, -40), Color("8a5a34"), 7.0, true)
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 8), Vector2(15, 8), Vector2(13, 30), Vector2(0, 40), Vector2(-13, 30)]), Color("8f9aa6"))
		draw_set_transform(Vector2.ZERO)
		for i: int in 3:
			var angle: float = -PI * 0.55 + i * 0.45
			var from: Vector2 = c + Vector2(-30, 26) + Vector2.RIGHT.rotated(angle + PI * 0.75) * 16.0
			draw_line(from, from + Vector2.RIGHT.rotated(angle + PI * 0.75) * 12.0, Color("e0902a"), 4.5, true)
	if icon == &"lure":
		# An egg laid on the ground, with the ring it lies in.
		draw_set_transform(c + Vector2(0, 26), 0.0, Vector2(1.0, 0.4))
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 28, Color("e0b23a"), 5.0, true)
		draw_set_transform(Vector2.ZERO)
		Coop.draw_egg(self, c + Vector2(0, -2), 6.0)
	if icon == &"call":
		# A paw print: the pals' button.
		var paw: Color = Color("8a5a34")
		draw_set_transform(c + Vector2(0, 14), 0.0, Vector2(1.0, 0.85))
		draw_circle(Vector2.ZERO, 19.0, paw)
		draw_set_transform(Vector2.ZERO)
		for toe: Vector2 in [Vector2(-25, -6), Vector2(-10, -22), Vector2(10, -22), Vector2(25, -6)]:
			draw_circle(c + toe, 8.5, paw)
	match action if icon == &"" else -1:
		TrustEncounter.Action.WAIT:
			# A calm face with closed eyes: sit quietly.
			draw_circle(c, 28.0, Color("f6d2b0"))
			draw_arc(c + Vector2(-11, -3), 6.0, 0.15 * PI, 0.85 * PI, 10, ink, 3.5, true)
			draw_arc(c + Vector2(11, -3), 6.0, 0.15 * PI, 0.85 * PI, 10, ink, 3.5, true)
			draw_arc(c + Vector2(0, 6), 9.0, 0.2 * PI, 0.8 * PI, 10, ink, 3.5, true)
		TrustEncounter.Action.TREAT:
			# A carrot.
			draw_colored_polygon(
				PackedVector2Array([c + Vector2(-14, -10), c + Vector2(14, -10), c + Vector2(0, 32)]),
				Color("f28c38")
			)
			draw_circle(c + Vector2(0, -10), 14.0, Color("f28c38"))
			draw_line(c + Vector2(0, -22), c + Vector2(-10, -36), Color("4fa35a"), 6.0, true)
			draw_line(c + Vector2(0, -22), c + Vector2(0, -38), Color("4fa35a"), 6.0, true)
			draw_line(c + Vector2(0, -22), c + Vector2(10, -36), Color("4fa35a"), 6.0, true)
		TrustEncounter.Action.HUM:
			# A music note.
			draw_circle(c + Vector2(-8, 18), 11.0, ink)
			draw_line(c + Vector2(2, 18), c + Vector2(2, -28), ink, 5.0, true)
			draw_line(c + Vector2(2, -28), c + Vector2(20, -18), ink, 7.0, true)
		TrustEncounter.Action.BERRY:
			# A cluster of berries with a leaf.
			draw_line(c + Vector2(0, -16), c + Vector2(6, -34), Color("4fa35a"), 6.0, true)
			draw_circle(c + Vector2(13, -30), 9.0, Color("4fa35a"))
			BerryBush.draw_berry(self, c + Vector2(-13, -2), 15.0)
			BerryBush.draw_berry(self, c + Vector2(13, -2), 15.0)
			BerryBush.draw_berry(self, c + Vector2(0, 18), 15.0)
	if cooldown > 0.0:
		# A pie that empties clockwise as the action becomes ready again.
		var points: PackedVector2Array = PackedVector2Array([c])
		var steps: int = maxi(3, int(40 * cooldown))
		for i: int in steps + 1:
			var angle: float = -PI / 2.0 + TAU * (1.0 - cooldown) + TAU * cooldown * i / steps
			points.append(c + Vector2.RIGHT.rotated(angle) * radius)
		draw_colored_polygon(points, Color(0.2, 0.22, 0.25, 0.55))
	if count >= 0:
		var badge: Vector2 = Vector2(size.x - 24.0, 24.0)
		var badge_radius: float = 19.0 + _bump * 7.0
		draw_circle(badge, badge_radius + 3.0, Color.WHITE)
		draw_circle(badge, badge_radius, Color("9a9a9a") if count <= 0 else Color("e0902a") if low else Color("c8364b"))
		var font: Font = get_theme_default_font()
		var text: String = str(count)
		var font_size: int = 24
		var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(
			font, badge + Vector2(-text_size.x / 2.0, font_size * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE
		)
