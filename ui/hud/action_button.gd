class_name ActionButton
extends BaseButton
## Big round picture button for the trust encounter. No text needed.

var action: TrustEncounter.Action = TrustEncounter.Action.WAIT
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

var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(124, 124)
	focus_mode = Control.FOCUS_NONE


func _process(delta: float) -> void:
	if hinting:
		_time += delta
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
	match action:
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
	if cooldown > 0.0:
		# A pie that empties clockwise as the action becomes ready again.
		var points: PackedVector2Array = PackedVector2Array([c])
		var steps: int = maxi(3, int(40 * cooldown))
		for i: int in steps + 1:
			var angle: float = -PI / 2.0 + TAU * (1.0 - cooldown) + TAU * cooldown * i / steps
			points.append(c + Vector2.RIGHT.rotated(angle) * radius)
		draw_colored_polygon(points, Color(0.2, 0.22, 0.25, 0.55))
