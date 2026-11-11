class_name BagButton
extends BaseButton
## The bag, bottom left. It bounces when something goes in, shakes when there
## is no room, and opens the bag card when tapped.

var _bump: float = 0.0
var _shake: float = 0.0
var _time: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(104, 104)
	size = Vector2(104, 104)
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 18
	offset_top = -122
	offset_right = 122
	offset_bottom = -18
	Events.bag_changed.connect(func(added: bool) -> void:
		if added:
			_bump = 1.0
		else:
			_shake = 1.0
	)


func _process(delta: float) -> void:
	_time += delta
	if _bump > 0.0 or _shake > 0.0:
		_bump = maxf(0.0, _bump - delta * 3.0)
		_shake = maxf(0.0, _shake - delta * 2.2)
		queue_redraw()


func _draw() -> void:
	var pressed_now: bool = get_draw_mode() == DRAW_PRESSED
	var c: Vector2 = size / 2.0 + Vector2(sin(_time * 40.0) * 6.0 * _shake, -10.0 * sin(_bump * PI))
	draw_circle(size / 2.0 + Vector2(0, 4), 46.0, Color(0, 0, 0, 0.15))
	draw_circle(c, 46.0, Color("ffe2a8") if pressed_now else Color("fff7e8"))
	# A satchel: a rounded bag with a flap and a strap.
	var leather: Color = Color("b98556")
	draw_arc(c + Vector2(0, -8), 20.0, PI, TAU, 16, leather.darkened(0.2), 5.0, true)
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = leather
	body.set_corner_radius_all(10)
	draw_style_box(body, Rect2(c + Vector2(-25, -10), Vector2(50, 38)))
	var flap: StyleBoxFlat = StyleBoxFlat.new()
	flap.bg_color = leather.darkened(0.14)
	flap.corner_radius_bottom_left = 14
	flap.corner_radius_bottom_right = 14
	flap.corner_radius_top_left = 8
	flap.corner_radius_top_right = 8
	draw_style_box(flap, Rect2(c + Vector2(-25, -10), Vector2(50, 20)))
	draw_circle(c + Vector2(0, 10), 4.5, Color("ffd23f"))
	# How full it is: a dot per slot along the bottom.
	var used: int = GameState.slots_used()
	for i: int in GameState.BAG_SLOTS:
		var dot: Vector2 = c + Vector2((i - (GameState.BAG_SLOTS - 1) / 2.0) * 9.0, 37)
		draw_circle(dot, 3.0, Color("e8674f") if i < used else Color("d9cfbd"))
