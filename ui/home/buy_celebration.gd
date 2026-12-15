class_name BuyCelebration
extends Control
## The celebration when something is bought with mushrooms, sized to what it
## was. The home: confetti falls, the player and any pals along jump, the
## townsfolk near by hop and send up hearts, fireworks burst if it is after
## dark, and then a "Welcome home!" banner waits for a tap. A room: confetti
## pops up from the player, who jumps. A piece of furniture: stars sparkle
## round its tile in the store. It all sits over the game on the HUD, so it
## is as bright at night as by day. There is no sound yet.
##
## The journey is celebrated here too. A level reached: confetti pops up from
## the player, who jumps, pals along hop, and a banner says which level. A
## phase completed: everything the home has, and its own banner. Both banners
## show the badge.

const COLOURS: Array[Color] = [Color("ff6f8f"), Color("ffc93f"), Color("6fc3ff"), Color("7bd67b"), Color("c79bff"), Color("fffaf0")]
const PANEL_SIZE: Vector2 = Vector2(520, 430)
## How long the home's celebration plays before its banner comes up.
const BANNER_AFTER: float = 1.9
## A level's banner comes sooner: there is less to watch first.
const LEVEL_BANNER_AFTER: float = 1.0
## Townsfolk within this far of the player join in (world pixels).
const CHEER_REACH: float = 900.0
## Fireworks when the evening is at least this dark.
const DARK_ENOUGH: float = 0.35
const GRAVITY: float = 520.0

## What was last celebrated: "home", "room" or "furniture", or of the
## journey "level" or "phase".
var last: StringName = &""
## The words on the banner that is up or coming: its title, then two lines.
## The home's banner has no lines.
var title: String = "Welcome home!"
var lines: Array[String] = []
## The banner is up and waiting for a tap.
var banner: bool = false
## How many townsfolk cheered, and whether there were fireworks, last time.
var cheered: int = 0
var fireworks: bool = false

var _confetti: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _stars: Array[Dictionary] = []
var _rockets: Array[float] = []
var _time: float = 0.0
var _banner_in: float = -1.0
var _banner_time: float = 0.0
var _hold: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _done: IconButton
var _badge_level: int = 0
## The power a level's banner names, its picture beside the badge; &"" for
## a level that brings none.
var new_power: StringName = &""
## A phase completed while another celebration was still playing: it waits
## for that one's banner to be put away.
var _waiting: Array[int] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.randomize()
	_done = IconButton.new()
	_done.icon = &"tick"
	_done.custom_minimum_size = Vector2(88, 88)
	_done.size = Vector2(88, 88)
	_done.pressed.connect(close_banner)
	_done.visible = false
	add_child(_done)
	Events.bought_at_card.connect(_on_bought)
	Events.journey_reached.connect(_on_reached)
	# A new morning or a new game: nothing is left hanging.
	Events.morning_started.connect(func(_day: int) -> void: _clear())


func pieces() -> int:
	return _confetti.size() + _sparks.size() + _stars.size()


func _on_bought(what: StringName, id: StringName) -> void:
	last = what
	_time = 0.0
	match what:
		&"home":
			_home()
		&"room":
			_pop(_player_on_screen() + Vector2(0, -60), 46)
			_jump(2)
		&"furniture":
			_sparkle(id)


## A level reached, or a phase completed. At a phase's end the level is one
## line of its banner, not a celebration of its own.
func _on_reached(what: StringName, level: int) -> void:
	if what == &"phase" and (_hold or banner or _banner_in >= 0.0):
		_waiting = [level]
		return
	last = what
	_time = 0.0
	_badge_level = level
	if what == &"phase":
		var done: int = GameState.phase - 1
		_big()
		title = "Phase %d complete!" % done
		lines = ["%d homes found · Level %d" % [GameState.homes_found, level], "A keepsake waits at the sanctuary's gate"]
		return
	_hold = true
	_pop(_player_on_screen() + Vector2(0, -60), 46)
	_jump(2)
	title = "Level %d!" % level
	# A power of her class that came with a level since the last celebration.
	new_power = GameState.power_between(GameState.celebrated_from, level)
	lines = ["%d points" % GameState.points, "The farm is open" if level == GameState.FARM_LEVEL else "Health %d" % GameState.health_for(level)]
	if new_power != &"":
		lines = ["New power: %s" % GameState.POWER_NAMES[new_power], "The elder will show you"]
	_banner_in = LEVEL_BANNER_AFTER


func _home() -> void:
	_big()
	title = "Welcome home!"
	lines = []


## The big one: confetti falls and pops, the player and pals jump, townsfolk
## near by cheer, fireworks after dark, and then the banner.
func _big() -> void:
	_hold = true
	_rain(150)
	_pop(_player_on_screen() + Vector2(0, -60), 40)
	_jump(3)
	cheered = _townsfolk_cheer()
	fireworks = DayClock.darkness() >= DARK_ENOUGH
	_rockets.clear()
	if fireworks:
		_rockets.assign([0.15, 0.6, 1.0, 1.5, 2.1, 2.8, 3.6])
	_banner_in = BANNER_AFTER


## A celebration is playing or its banner is up.
func busy() -> bool:
	return _hold or banner or _banner_in >= 0.0


func close_banner() -> void:
	if not banner:
		return
	banner = false
	_done.visible = false
	_hold = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_player_input(true)
	# With the confetti long gone nothing else would draw again, and the
	# banner's picture would stay on the screen.
	queue_redraw()
	if not _waiting.is_empty():
		_on_reached(&"phase", _waiting.pop_back())
	elif last == &"phase" and GameState.phase == 2 and not GameState.bear_warned:
		# Phase 2 opens: the warning follows phase 1's banner.
		GameState.call_bear()


func _clear() -> void:
	_confetti.clear()
	_sparks.clear()
	_stars.clear()
	_rockets.clear()
	_banner_in = -1.0
	_waiting.clear()
	if banner or _hold:
		banner = true
		close_banner()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if banner and click and click.pressed:
		accept_event()
		close_banner()


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _set_player_input(enabled: bool) -> void:
	var player: Player = _player()
	if player:
		player.input_enabled = enabled


func _player_on_screen() -> Vector2:
	var player: Player = _player()
	return player.get_global_transform_with_canvas().origin if player else size / 2.0


## The player turns to the viewer and jumps, and pals that are along hop.
func _jump(times: int) -> void:
	var player: Player = _player()
	if player == null or player.is_driving():
		return
	player.stop()
	player.visual.set_motion(Vector2.DOWN)
	player.visual.set_motion(Vector2.ZERO)
	var hop: Tween = player.visual.create_tween()
	for i: int in times:
		hop.tween_property(player.visual, "position:y", -30.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		hop.tween_property(player.visual, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	for pal: Pal in get_tree().get_nodes_in_group(&"pal"):
		if pal.is_along() and pal.position.distance_to(player.position) < CHEER_REACH:
			pal.cheer()


## Townsfolk near enough to see hop where they stand, with hearts.
func _townsfolk_cheer() -> int:
	var player: Player = _player()
	if player == null:
		return 0
	var count: int = 0
	for person: Node in player.get_parent().get_children():
		var who: StringName = &""
		if person is Adopter:
			who = (person as Adopter).data.id
		elif person is Townsperson:
			who = (person as Townsperson).id
		else:
			continue
		var body: Node2D = person as Node2D
		if body.position.distance_to(player.position) > CHEER_REACH:
			continue
		var ground: float = body.position.y
		var hop: Tween = body.create_tween()
		hop.tween_interval(0.1 + 0.09 * (count % 5))
		for i: int in 3:
			hop.tween_property(body, "position:y", ground - 20.0, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			hop.tween_property(body, "position:y", ground, 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			hop.tween_callback(_heart.bind(body, who, i))
		count += 1
	return count


func _heart(body: Node2D, who: StringName, nth: int) -> void:
	var emote: Emote = Emote.new()
	emote.kind = Emote.Kind.BIG_HEART if nth == 0 else Emote.Kind.HEART
	# Beside the head, clear of the wish bubble above it.
	emote.position = Vector2((-1.0 if nth % 2 == 0 else 1.0) * (38.0 + 6.0 * nth), -Adopter.person_height(who) * 0.8)
	body.add_child(emote)


## Confetti falling from above the top of the screen.
func _rain(count: int) -> void:
	for i: int in count:
		_confetti.append({
			"at": Vector2(_rng.randf_range(0.0, size.x), _rng.randf_range(-size.y * 0.7, -10.0)),
			"speed": Vector2(_rng.randf_range(-30.0, 30.0), _rng.randf_range(240.0, 400.0)),
			"colour": COLOURS[i % COLOURS.size()],
			"turn": _rng.randf_range(0.0, TAU),
			"pull": 0.0,
		})


## Confetti thrown up from one place, to fall again.
func _pop(from: Vector2, count: int) -> void:
	for i: int in count:
		var way: float = _rng.randf_range(-PI * 0.85, -PI * 0.15)
		_confetti.append({
			"at": from,
			"speed": Vector2.RIGHT.rotated(way) * _rng.randf_range(260.0, 520.0),
			"colour": COLOURS[i % COLOURS.size()],
			"turn": _rng.randf_range(0.0, TAU),
			"pull": GRAVITY,
		})


## One firework: sparks flying out from a point in the sky.
func _burst() -> void:
	var from: Vector2 = Vector2(_rng.randf_range(0.18, 0.82) * size.x, _rng.randf_range(0.1, 0.36) * size.y)
	var colour: Color = COLOURS[_rng.randi() % (COLOURS.size() - 1)]
	for i: int in 26:
		var way: float = TAU * i / 26.0 + _rng.randf_range(-0.08, 0.08)
		_sparks.append({
			"at": from,
			"speed": Vector2.RIGHT.rotated(way) * _rng.randf_range(150.0, 250.0) * (0.6 if i % 2 == 0 else 1.0),
			"colour": colour if i % 3 != 0 else Color("fffaf0"),
			"age": 0.0,
		})


## Stars twinkling round the tile of a piece just bought in the store.
func _sparkle(id: StringName) -> void:
	for sibling: Node in get_parent().get_children():
		var store: StoreCard = sibling as StoreCard
		if store == null or not store.visible:
			continue
		var tile: Rect2 = store.tile_rect(id).grow(6.0)
		for i: int in 16:
			var along: float = (i + _rng.randf_range(0.0, 0.6)) / 16.0
			var around: float = along * 2.0 * (tile.size.x + tile.size.y)
			var at: Vector2
			if around < tile.size.x:
				at = tile.position + Vector2(around, 0)
			elif around < tile.size.x + tile.size.y:
				at = tile.position + Vector2(tile.size.x, around - tile.size.x)
			elif around < 2.0 * tile.size.x + tile.size.y:
				at = tile.end - Vector2(around - tile.size.x - tile.size.y, 0)
			else:
				at = tile.position + Vector2(0, 2.0 * (tile.size.x + tile.size.y) - around)
			_stars.append({"at": at, "wait": 0.04 * (i % 5), "age": 0.0, "colour": Color("ffc93f") if i % 2 == 0 else Color("fffaf0")})


func _process(delta: float) -> void:
	if _hold:
		var player: Player = _player()
		if player and player.input_enabled:
			player.input_enabled = false
	if _confetti.is_empty() and _sparks.is_empty() and _stars.is_empty() and _rockets.is_empty() and _banner_in < 0.0 and not banner:
		return
	_time += delta
	while not _rockets.is_empty() and _time >= _rockets[0]:
		_rockets.remove_at(0)
		_burst()
	for piece: Dictionary in _confetti:
		piece.speed.y += piece.pull * delta
		piece.at += piece.speed * delta
		piece.turn += delta * 6.0
	_confetti = _confetti.filter(func(piece: Dictionary) -> bool: return piece.at.y < size.y + 20.0)
	for spark: Dictionary in _sparks:
		spark.age += delta
		spark.speed = spark.speed * (1.0 - 1.6 * delta) + Vector2(0, 90.0 * delta)
		spark.at += spark.speed * delta
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark.age < 1.2)
	for star: Dictionary in _stars:
		if star.wait > 0.0:
			star.wait -= delta
		else:
			star.age += delta
	_stars = _stars.filter(func(star: Dictionary) -> bool: return star.age < 0.9)
	if _banner_in >= 0.0:
		_banner_in -= delta
		if _banner_in < 0.0:
			banner = true
			_banner_time = 0.0
			mouse_filter = Control.MOUSE_FILTER_STOP
			_done.visible = true
	if banner:
		_banner_time += delta
		_done.position = (_panel_corner() + Vector2((PANEL_SIZE.x - 88.0) / 2.0, PANEL_SIZE.y - 100.0)).round()
	queue_redraw()


func _panel_corner() -> Vector2:
	# It drops in from a little above and settles.
	var settle: float = 1.0 - clampf(_banner_time / 0.25, 0.0, 1.0)
	return ((size - PANEL_SIZE) / 2.0 - Vector2(0, 40.0 * settle * settle)).round()


func _draw() -> void:
	for spark: Dictionary in _sparks:
		# Each spark trails a short tail behind it.
		var left: float = 1.0 - spark.age / 1.2
		var side: float = 8.0 if left > 0.4 else 4.0
		for tail: int in 3:
			var at: Vector2 = spark.at - spark.speed * 0.05 * tail
			draw_rect(Rect2((at - Vector2(side, side) / 2.0).round(), Vector2(side, side)), Color(spark.colour, clampf(left * 2.0, 0.0, 1.0) / (1.0 + tail * 1.5)))
	for piece: Dictionary in _confetti:
		# A square of paper turning over: full, then edge on.
		var wide: float = 10.0 if sin(piece.turn) > 0.0 else 4.0
		var sway: float = roundf(sin(piece.turn * 0.5) * 6.0)
		draw_rect(Rect2((piece.at + Vector2(sway - wide / 2.0, -5.0)).round(), Vector2(wide, 10.0)), piece.colour)
	if banner:
		_draw_banner()
	for star: Dictionary in _stars:
		if star.wait > 0.0:
			continue
		var grown: float = sin(star.age / 0.9 * PI)
		var arm: float = roundf((3.0 + 13.0 * grown) / 2.0) * 2.0
		var at: Vector2 = star.at.round()
		draw_rect(Rect2(at - Vector2(3, arm), Vector2(6, arm * 2.0)), Color("e09a1c"))
		draw_rect(Rect2(at - Vector2(arm, 3), Vector2(arm * 2.0, 6)), Color("e09a1c"))
		draw_rect(Rect2(at - Vector2(2, arm - 2.0), Vector2(4, arm * 2.0 - 4.0)), star.colour)
		draw_rect(Rect2(at - Vector2(arm - 2.0, 2), Vector2(arm * 2.0 - 4.0, 4)), star.colour)


func _draw_banner() -> void:
	var corner: Vector2 = _panel_corner()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.border_color = Color("e2c98f")
	style.set_border_width_all(4)
	style.set_corner_radius_all(32)
	draw_style_box(style, Rect2(corner, PANEL_SIZE))
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(font, corner + Vector2((PANEL_SIZE.x - width) / 2.0, 64), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("5a4a42"))
	if last == &"level" or last == &"phase":
		# The journey's banner: the badge, bobbing a little, and two lines.
		var with_power: bool = last == &"level" and new_power != &""
		Badge.draw(self, corner + Vector2(PANEL_SIZE.x / 2.0 - (70.0 if with_power else 0.0), 172.0 + roundf(sin(_banner_time * 3.0) * 3.0)), 4, _badge_level)
		if with_power:
			# The power that came with the level, as its button has it.
			var middle: Vector2 = corner + Vector2(PANEL_SIZE.x / 2.0 + 96.0, 172.0 - roundf(sin(_banner_time * 3.0) * 3.0))
			draw_circle(middle + Vector2(0, 4), 56.0, Color(0, 0, 0, 0.15))
			draw_circle(middle, 56.0, Color("fff7e8"))
			draw_arc(middle, 56.0, 0.0, TAU, 40, Color("e2c98f"), 4.0, true)
			PowerButton.draw_icon(self, middle, new_power)
		var sizes: Array[int] = [26, 20]
		for i: int in lines.size():
			width = font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[i]).x
			draw_string(font, corner + Vector2((PANEL_SIZE.x - width) / 2.0, 288.0 + 30.0 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sizes[i], Color("5a4a42") if i == 0 else Color("8a7a6c"))
		return
	PixelLook.draw(self, &"cottage_0", corner + Vector2(PANEL_SIZE.x / 2.0 - 50.0, 322.0), 0.0)
	_draw_key(corner + Vector2(PANEL_SIZE.x / 2.0 + 140.0, 196.0 + roundf(sin(_banner_time * 3.0) * 3.0)))


## A brass key in big pixels, hanging with its bow at the top.
func _draw_key(at: Vector2) -> void:
	var p: float = 6.0
	var rows: Array[String] = [
		".ooo.",
		"o###o",
		"o#.#o",
		"o###o",
		".o#o.",
		".o#o.",
		".o#oo",
		".o##o",
		".o#oo",
		".o##o",
		".ooo.",
	]
	for y: int in rows.size():
		for x: int in rows[y].length():
			var mark: String = rows[y][x]
			if mark != ".":
				draw_rect(Rect2(at + Vector2(x - 2.5, y) * p, Vector2(p, p)), Color("8a5a14") if mark == "o" else Color("f6c13a"))
