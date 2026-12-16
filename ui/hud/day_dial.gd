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


## How much of the dial's cloud is a storm's: 1 while one is warned of,
## else as much as the storm is here.
static func storm_mark() -> float:
	return 1.0 if Weather.warn_left > 0.0 else Weather.storm_amount


## The weather's cloud in squares of `px`, eight wide: pale with three drops
## for rain (`rain` is how much they show), slate with a yellow bolt as
## `dark` goes to 1. Shared with the storm's card.
static func draw_cloud(canvas: CanvasItem, corner: Vector2, px: float, seen: float, dark: float, rain: float) -> void:
	var cloud: Color = Color(0.93, 0.95, 1.0).lerp(Color(0.4, 0.42, 0.55), dark)
	var under: Color = Color(0.72, 0.77, 0.88).lerp(Color(0.24, 0.25, 0.36), dark)
	cloud.a = seen
	under.a = seen
	canvas.draw_rect(Rect2(corner + Vector2(2, 0) * px, Vector2(3, 1) * px), cloud)
	canvas.draw_rect(Rect2(corner + Vector2(1, 1) * px, Vector2(6, 1) * px), cloud)
	canvas.draw_rect(Rect2(corner + Vector2(0, 2) * px, Vector2(8, 1) * px), cloud)
	canvas.draw_rect(Rect2(corner + Vector2(0, 3) * px, Vector2(8, 1) * px), under)
	for drop: int in 3:
		# The bolt takes the middle drop's place.
		if drop == 1 and dark > 0.5:
			continue
		canvas.draw_rect(Rect2(corner + Vector2(1.0 + drop * 2.4, 4.8) * px, Vector2(px, px)), Color(0.6, 0.78, 1.0, rain))
	if dark > 0.5:
		# The bolt: three squares stepping down from the cloud's middle.
		var bolt: Color = Color(1.0, 0.86, 0.25, seen)
		for step: Vector2 in [Vector2(4, 4), Vector2(3, 5), Vector2(4, 6), Vector2(3, 7)]:
			canvas.draw_rect(Rect2(corner + step * px, Vector2(px, px)), bolt)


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
	# A small cloud over the sun or moon while it rains, with three drops. A
	# storm warned of or here makes it a dark cloud with a bolt, there at
	# once and pulsing until the storm breaks.
	var dark: float = storm_mark()
	var seen: float = maxf(Weather.amount, dark)
	if seen > 0.0:
		if Weather.warn_left > 0.0:
			seen *= 0.7 + 0.3 * sin(_time * 6.0)
		draw_cloud(self, at + Vector2(-16, -4), 5.0, seen, dark, Weather.amount)
	# No fireflies across the screen while the player is indoors.
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	if DayClock.is_dusk() and not (island and island.under_roof()):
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
