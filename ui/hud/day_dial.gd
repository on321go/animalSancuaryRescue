class_name DayDial
extends Control
## A small arc in the corner with the sun travelling along it, so the time
## of day can be read without numbers. At dusk the sun becomes a moon and
## fireflies drift across the screen.

const FIREFLY_COUNT: int = 16

var _time: float = 0.0


func _ready() -> void:
	# Created in code under a CanvasLayer, so the offsets must be set too.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = Vector2(size.x - 92.0, 86.0)
	var radius: float = 54.0
	draw_arc(center, radius, PI, TAU, 32, Color(1, 1, 1, 0.75), 6.0, true)
	draw_line(center + Vector2(-radius - 8, 0), center + Vector2(radius + 8, 0), Color(1, 1, 1, 0.75), 4.0, true)
	var angle: float = PI + PI * DayClock.day_ratio()
	var at: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
	if DayClock.is_dusk():
		draw_circle(at, 17.0, Color(0.2, 0.22, 0.4, 0.55))
		IconButton.draw_moon(self, at, 0.42)
	else:
		draw_circle(at, 17.0, Color(1, 1, 1, 0.85))
		IconButton.draw_sun(self, at, 0.36)
	# A small cloud over the sun or moon while it rains, with three drops.
	if Weather.amount > 0.0:
		var cloud: Color = Color(0.93, 0.95, 1.0, Weather.amount)
		var under: Color = Color(0.72, 0.77, 0.88, Weather.amount)
		var corner: Vector2 = at + Vector2(-16, -4)
		draw_rect(Rect2(corner + Vector2(10, 0), Vector2(15, 5)), cloud)
		draw_rect(Rect2(corner + Vector2(5, 5), Vector2(30, 5)), cloud)
		draw_rect(Rect2(corner + Vector2(0, 10), Vector2(40, 5)), cloud)
		draw_rect(Rect2(corner + Vector2(0, 15), Vector2(40, 5)), under)
		for drop: int in 3:
			draw_rect(Rect2(corner + Vector2(5 + drop * 12, 24), Vector2(5, 5)), Color(0.6, 0.78, 1.0, Weather.amount))
	# No fireflies across the screen while the player is indoors.
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	if DayClock.is_dusk() and not (island and island.indoors()):
		# They keep out of the rain.
		var fade: float = clampf((DayClock.day_seconds - DayClock.DUSK_AT) / 10.0, 0.0, 1.0) * (1.0 - Weather.amount)
		for i: int in FIREFLY_COUNT:
			var seed_value: float = i * 12.9898
			# A slow drift: each takes about half a minute to cross the screen.
			# (Without the last factor they crossed it six to ten times a second.)
			var x: float = fposmod(sin(seed_value) * 43758.5 + _time * (6.0 + i % 5) * 0.004, 1.0) * size.x
			var y: float = (0.15 + 0.7 * fposmod(cos(seed_value) * 9631.7, 1.0)) * size.y
			y += sin(_time * 0.9 + i) * 18.0
			var glow: float = (0.5 + 0.5 * sin(_time * 2.2 + i * 1.7)) * fade
			draw_circle(Vector2(x, y), 9.0, Color(1.0, 0.95, 0.5, 0.18 * glow))
			draw_circle(Vector2(x, y), 3.5, Color(1.0, 0.97, 0.6, 0.9 * glow))
