extends SceneTree
## Phase 2's fourth slice: storms and shelter. A storm takes a shower's place
## when one is due (10 minutes of play after the first bear's visit is over,
## then 40 to 60 minutes after each storm), never while a bear or a wolf is
## about, and none of them comes while a storm is warned of or here. The
## warning is a minute ahead: the first time its card (the minute starting
## when the card is put away), after that a note; the day dial's cloud dark
## with a bolt (read from the screen) and a gold dot on the mini-map at the
## barn's bell (read from the screen). The bell then also sends the hens in.
## Everyone under a roof and the player indoors when it breaks pays 3 Heart
## Tokens with a note and counts for no attack; anyone out, or the player
## out, pays nothing. The storm: more streaks, darker light, lightning with a
## flash (the bolt read from the screen, by day and at night) that never lands
## near anyone, gusts, nothing indoors. Animals in care left out keep to
## their beds under a shelter bubble (read from the screen) and can still be
## cared for; the bell still brings them in. It lasts two to three minutes
## and the next is 40 to 60 minutes of play off; the hens come out. Going to
## bed with everyone in during a warning pays in the morning. The settings'
## storm button. PHASE=2: a storm that was on is on with nothing to earn, the
## counts are saved, and a save from before storms that has faced a bear has
## one due in 10 minutes of play.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var clock: Node
var island: Node2D
var sanc: Node2D
var player: Node2D

const CREAM: Color = Color("fff7e8")
const ORANGE: Color = Color("ff6a3d")
const BED: StringName = &"garden_bed"
const CELL: float = 64.0

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func mouse(pos: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func click(pos: Vector2) -> void:
	await mouse(pos, true)
	await mouse(pos, false)

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func near(a: Color, b: Color, by: float = 0.12) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < by

func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func group(name: StringName) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for n: Node in main.get_tree().get_nodes_in_group(name):
		if not n.is_queued_for_deletion():
			found.append(n as Node2D)
	return found

func bear() -> Node2D:
	var all: Array[Node2D] = group(&"bear")
	return all[0] if not all.is_empty() else null

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func of(uid: String, among: StringName) -> Node2D:
	for n: Node2D in group(among):
		if (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func on_screen(world: Vector2) -> Vector2:
	return (island.get_viewport().get_canvas_transform() * world).round()

func stand(world: Vector2) -> void:
	player.call(&"stop")
	player.position = world
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

func stand_by(b: Node2D, cells: float) -> void:
	var cell: Vector2i = island.call(&"nearest_walkable", island.call(&"world_to_cell", b.position + Vector2(cells * CELL, 0)))
	await stand(island.call(&"cell_to_world", cell))

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t

func next_morning() -> void:
	state.set(&"day", int(state.get(&"day")) + 1)
	clock.set(&"day_seconds", 0.0)
	events.emit_signal(&"day_ended", state.get(&"day"))
	await wait(0.3)

func hens_all_in() -> bool:
	for hen: Node2D in group(&"hen"):
		if not (hen.get(&"inside") or hen.get(&"sheltered")):
			return false
	return true

func all_in_barn(uids: Array[String]) -> bool:
	for uid: String in uids:
		if not of(uid, &"resident").call(&"is_inside"):
			return false
	return true

## How many pixels a node's drawing changes on the screen, with everything
## standing still.
func drawn(node: CanvasItem) -> int:
	paused = true
	node.queue_redraw()
	await process_frame
	var with: Image = await screen()
	node.visible = false
	await process_frame
	var without: Image = await screen()
	node.visible = true
	paused = false
	await process_frame
	var n: int = 0
	for y: int in range(0, with.get_height(), 2):
		for x: int in range(0, with.get_width(), 2):
			if not near(with.get_pixel(x, y), without.get_pixel(x, y), 0.04):
				n += 1
	return n

## Pixels of a bolt's pale blue-white in a box on the screen.
func whites(seen: Image, box: Rect2i) -> int:
	var n: int = 0
	box = box.intersection(Rect2i(0, 0, seen.get_width(), seen.get_height()))
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			var c: Color = seen.get_pixel(x, y)
			if c.b > 0.9 and c.g > 0.7 and c.r < c.b + 0.01 and c.r + c.g > 0.9:
				n += 1
	return n

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	clock = root.get_node("DayClock")
	var weather: Node = root.get_node("Weather")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var note: Control = hud_card("JourneyNote")
	var warning: Control = hud_card("BearWarning")
	var dial: Control = hud_card("DayDial")
	var map: Control = hud_card("MiniMap")
	var streaks: Control = hud_card("RainStreaks")
	var settings: Control = hud_card("SettingsCard")
	var fx: Node2D = main.get_node("Sky").get_child(0)
	var LEAD: float = weather.get(&"STORM_LEAD")
	if phase == "2":
		check(weather.get(&"storm") and weather.get(&"raining") and weather.get(&"storm_amount") == 1.0 and weather.get(&"warn_left") <= 0.0, "after a relaunch the storm that was on is on, at full strength")
		check(weather.get(&"storms") == 4 and weather.get(&"storms_sheltered") == 2 and weather.get(&"storm_warned"), "the storms that have broken, the two that found everyone in and the first card shown are back (%d, %d)" % [weather.get(&"storms"), weather.get(&"storms_sheltered")])
		var tokens2: int = state.get(&"tokens")
		await wait(1.0)
		check(state.get(&"tokens") == tokens2 and weather.get(&"storms_sheltered") == 2, "and it pays nothing more")
		# A save from before storms.
		var old: Dictionary = weather.call(&"to_save")
		for key: String in ["storm", "storm_due", "storms", "storms_sheltered", "storm_warned"]:
			old.erase(key)
		old.raining = false
		state.set(&"bear_visits", 2)
		weather.call(&"load_save", old)
		var due2: float = weather.get(&"storm_due")
		check(absf(due2 - float(state.get(&"play_seconds")) - 600.0) < 1.0 and not weather.get(&"storm") and weather.get(&"storms") == 0, "a save from before storms that has faced a bear has one due in 10 minutes of play")
		state.set(&"bear_visits", 0)
		weather.call(&"load_save", old)
		check(weather.get(&"storm_due") < 0.0, "and one that has faced no bear has none on its way")
		print("FAILS %d" % fails)
		quit(fails)
		return
	check(weather.get(&"storm_due") < 0.0 and not weather.call(&"storm_near") and weather.get(&"storms") == 0, "a new game has no storm on its way")
	# Phase 2, past the first bear and wolf warnings, with the shovel.
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"carrots", 30)
	# A coop with chicks and three animals in care.
	var COOP: StringName = state.get(&"COOP")
	(state.get(&"plans") as Array).append(COOP)
	(state.get(&"shed") as Dictionary)[&"wood"] = 40
	(state.get(&"shed") as Dictionary)[&"feather"] = 20
	var data_coop: Resource = state.call(&"buildable_by_id", COOP)
	var spot: Vector2i = Vector2i(-1, -1)
	for y: int in range(13, 0, -1):
		for x: int in range(17, 2, -1):
			if spot.x < 0 and sanc.call(&"can_build_at", Vector2i(x, y), data_coop) and sanc.call(&"can_build_at", Vector2i(x, y + 1), data_coop) and x % 3 == 1 and y % 3 == 1:
				spot = Vector2i(x, y)
	check(sanc.call(&"try_build", COOP, spot) == &"ok", "a coop is built")
	await next_morning()
	await next_morning()
	await wait(0.5)
	var coop: Node2D = null
	for n: Node2D in group(&"coop"):
		coop = n
	check(coop != null and group(&"hen").size() == 2 and group(&"chick").size() == 3, "with two hens and three chicks")
	var cared: Array[String] = []
	for id: String in ["bunny", "kitten", "fox"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(640, 600))
		cared.append(uid)
	await wait(4.0)
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	var away: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", yard + Vector2(40.0 * CELL, 0))))
	await stand(yard)
	# The first bear faced: a storm is due ten minutes of play on.
	state.call(&"_bear_visit_over")
	var played: float = state.get(&"play_seconds")
	check(absf(float(weather.get(&"storm_due")) - played - 600.0) < 1.0, "once the first bear's visit is over a storm is due 10 minutes of play on")
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	# A shower before its time is a shower.
	weather.call(&"turn", false)
	weather.set(&"seconds_left", 0.3)
	await wait(0.8)
	check(weather.get(&"raining") and not weather.get(&"storm") and not weather.call(&"storm_near"), "a shower before that is a shower, with no warning")
	weather.call(&"turn", false)
	weather.set(&"amount", 0.0)
	# Due, but a bear is about: the shower comes, and the storm waits.
	state.set(&"play_seconds", played + 700.0)
	state.set(&"bear_about", true)
	state.set(&"bear_out", true)
	weather.set(&"seconds_left", 0.3)
	await wait(0.8)
	check(weather.get(&"raining") and not weather.call(&"storm_near") and float(weather.get(&"storm_due")) >= 0.0, "due with a bear about: a shower comes and the storm waits for the next")
	state.set(&"bear_about", false)
	state.set(&"bear_out", false)
	weather.call(&"turn", false)
	weather.set(&"amount", 0.0)
	await wait(1.5)
	# Due, and a shower a minute off: the warning, the first time with a card.
	var before_dial: Image = await screen()
	weather.set(&"seconds_left", 59.0)
	await wait(0.6)
	check(float(weather.get(&"warn_left")) > LEAD - 1.5 and not weather.get(&"raining") and not weather.get(&"storm") and float(weather.get(&"storm_due")) < 0.0, "due, with a shower a minute off: a storm is warned of, a minute ahead (%.1f s)" % weather.get(&"warn_left"))
	check(warning.get(&"showing") and warning.get(&"storm") and not player.get(&"input_enabled"), "the first time with its card, the player held still")
	await wait(2.0)
	check(float(weather.get(&"warn_left")) > LEAD - 0.2, "the minute does not run while the card is up (%.1f s)" % weather.get(&"warn_left"))
	var panel: Rect2 = warning.call(&"panel_rect")
	var seen: Image = await screen()
	var cloud_at: Vector2i = Vector2i((panel.position + Vector2(44 + 4 * 18.0, 134 + 2.5 * 18.0)).round())
	var bolt_seen: int = 0
	for y: int in range(int(panel.position.y) + 100, int(panel.position.y) + 300):
		for x: int in range(int(panel.position.x) + 30, int(panel.position.x) + 200):
			if near(seen.get_pixel(x, y), Color(1.0, 0.86, 0.25), 0.1):
				bolt_seen += 1
	check(near(seen.get_pixelv(cloud_at), Color(0.4, 0.42, 0.55), 0.1) and bolt_seen > 600, "on the screen: the card's dark cloud and its yellow bolt (%s, %d pixels)" % [seen.get_pixelv(cloud_at).to_html(false), bolt_seen])
	await shot("s1_card")
	await click(panel.position + Vector2(panel.size.x / 2.0, panel.size.y - 30.0))
	await wait(0.4)
	check(not warning.get(&"showing") and player.get(&"input_enabled") and float(weather.get(&"warn_left")) > LEAD - 1.0, "put away, the player walks and the minute starts")
	await wait(1.0)
	check(float(weather.get(&"warn_left")) < LEAD - 0.8, "and runs")
	# The dial's cloud: dark, with a bolt, pulsing; none before.
	var sun: Vector2 = Vector2(dial.size.x - 92.0, 86.0) + Vector2.from_angle(PI + PI * float(clock.call(&"day_ratio"))) * 54.0
	var corner: Vector2 = sun + Vector2(-16, -4)
	var darkest: float = 9.0
	var bolt_ok: bool = false
	var lightest: float = 0.0
	for i: int in 24:
		seen = await screen()
		var c: Color = seen.get_pixelv(Vector2i((corner + Vector2(32, 12)).round()))
		darkest = minf(darkest, c.r + c.g + c.b)
		lightest = maxf(lightest, c.r + c.g + c.b)
		bolt_ok = bolt_ok or near(seen.get_pixelv(Vector2i((corner + Vector2(17, 27)).round())), Color(1.0, 0.86, 0.25), 0.25)
		await wait(0.05)
	var was: Color = before_dial.get_pixelv(Vector2i((corner + Vector2(32, 12)).round()))
	check(darkest < 1.45 and darkest < was.r + was.g + was.b - 0.2 and bolt_ok and lightest > darkest + 0.1, "on the screen: the day dial's cloud is dark where there was none, with its yellow bolt, and pulses (%.2f to %.2f, was %.2f)" % [darkest, lightest, was.r + was.g + was.b])
	await shot("s2_warning")
	# The mini-map's gold dot at the bell.
	var bell: Node2D = sanc.get(&"bell")
	var dot: Vector2 = map.call(&"marker_at", bell.position)
	await stand(away)
	seen = await screen()
	await stand(yard)
	check(map.call(&"bell_world") == bell.position and near(seen.get_pixelv(Vector2i(dot.round())), Color("ffd24a"), 0.15), "the mini-map has a gold dot at the barn's bell (on the screen: %s)" % seen.get_pixelv(Vector2i(dot.round())).to_html(false))
	# No bear and no wolf while a storm is warned of.
	state.set(&"bear_due", float(state.get(&"play_seconds")) - 1.0)
	await wait(0.5)
	check(not state.get(&"bear_about"), "a bear whose time has come waits while a storm is warned of")
	state.set(&"bear_due", -1.0)
	# Nobody is in yet.
	check(weather.call(&"sheltered") == -1 and sanc.call(&"under_a_roof") == -1, "with the animals and hens out, not everyone is under a roof")
	# The bell: the animals in care and, in a warning, the hens.
	check(sanc.call(&"ring_bell", false) == 3, "the bell by the barn's doors calls the three in care")
	var t: float = await until(func() -> bool: return hens_all_in() and all_in_barn(cared), 15.0)
	check(hens_all_in() and all_in_barn(cared) and sanc.call(&"under_a_roof") == 5, "and, a storm warned of, the hens too: three in the barn, two hens and their chicks in the coop (%.1f s)" % t)
	check(weather.call(&"sheltered") == -1, "with the player still outdoors that is not yet everyone")
	island.call(&"enter_barn")
	await until(func() -> bool: return island.call(&"in_barn"), 6.0)
	await wait(0.5)
	check(island.call(&"indoors") and weather.call(&"sheltered") == 5, "in the barn with them, everyone is under a roof")
	# It breaks.
	var tokens: int = state.get(&"tokens")
	var attacks: int = state.get(&"attacks_defended")
	weather.set(&"warn_left", 0.2)
	await wait(0.8)
	var left: float = weather.get(&"seconds_left")
	check(weather.get(&"storm") and weather.get(&"raining") and weather.get(&"storms") == 1 and left >= 119.0 and left <= 180.0, "the minute over, the storm breaks, for two to three minutes (%.0f s)" % left)
	check(state.get(&"tokens") == tokens + 3 and weather.get(&"storms_sheltered") == 1 and note.get(&"text") == "Everyone stayed dry · +3 Heart Tokens" and not note.get(&"alert"), "everyone in: 3 Heart Tokens and its note ('%s')" % note.get(&"text"))
	check(state.get(&"attacks_defended") == attacks and state.call(&"bear_ring") == 6, "it counts for no attack, and the rings do not grow")
	check(map.call(&"bell_world") == Vector2.INF, "the mini-map's dot is gone once it has broken")
	await wait(7.0)
	check(weather.get(&"storm_amount") == 1.0 and not fx.call(&"showing") and fx.get(&"struck") == 0 and (fx.get(&"_gusts") as Array).is_empty(), "indoors there is no lightning and no gust")
	check((main.get(&"_light") as CanvasModulate).color == clock.call(&"light"), "and no dimming")
	await shot("s3_in_the_barn")
	# Out in it.
	island.call(&"leave_home")
	await until(func() -> bool: return not island.call(&"indoors"), 8.0)
	await stand(away)
	weather.set(&"amount", 1.0)
	weather.set(&"seconds_left", 170.0)
	clock.set(&"day_seconds", 100.0)
	await wait(0.5)
	var storm_light: Color = weather.call(&"light")
	check(near(storm_light, weather.get(&"STORM_LIGHT"), 0.01) and storm_light.r < (weather.get(&"RAIN_LIGHT") as Color).r - 0.1 and (main.get(&"_light") as CanvasModulate).color == (clock.call(&"light") as Color) * storm_light, "outdoors the storm's light is darker than a shower's (%s)" % storm_light.to_html(false))
	var heavy: int = await drawn(streaks)
	weather.set(&"storm_amount", 0.0)
	paused = true
	var light_rain: int = await drawn(streaks)
	weather.set(&"storm_amount", 1.0)
	check(heavy > light_rain * 1.5 and light_rain > 300, "on the screen: the storm's streaks cover more than a shower's (%d against %d)" % [heavy, light_rain])
	# Gusts come by themselves.
	t = await until(func() -> bool: return not (fx.get(&"_gusts") as Array).is_empty(), 9.0)
	check(not (fx.get(&"_gusts") as Array).is_empty(), "a gust of wind crosses the view (%.1f s)" % t)
	# Read while one is at its fullest.
	await until(func() -> bool: return (fx.get(&"_gusts") as Array).any(func(one: Array) -> bool: return one[1] >= 0.2 and one[1] <= 0.38), 14.0)
	var gust_px: int = await drawn(fx)
	check(gust_px > 150, "on the screen: the gust (%d pixels)" % gust_px)
	await shot("s4_gust")
	# Lightning: a flash, and a bolt on open ground away from everyone.
	var bolt: Vector2 = Vector2.INF
	for i: int in 6:
		if bolt == Vector2.INF:
			bolt = fx.call(&"strike")
	check(bolt != Vector2.INF and fx.get(&"flash") == 1.0, "lightning: the flash, and a bolt that finds open ground in view")
	if bolt != Vector2.INF:
		check(bolt.distance_to(player.position) >= 300.0 and island.call(&"is_walkable", island.call(&"world_to_cell", bolt)), "at least 300 from the player, on ground that can be walked (%.0f)" % bolt.distance_to(player.position))
		var foot: Vector2 = on_screen(bolt)
		var box: Rect2i = Rect2i(int(foot.x) - 80, int(foot.y) - 240, 200, 260)
		var white: int = 0
		for i: int in 8:
			var frame: Image = await screen()
			if whites(frame, box) > white:
				white = whites(frame, box)
				frame.save_png(out + "/s5_bolt_day.png")
		await wait(1.6)
		var bare: int = whites(await screen(), box)
		check(white > bare + 1500, "on the screen by day: the bolt, white (%d pixels, %d without it)" % [white, bare])
	# The flash pales the whole view.
	await wait(1.0)
	paused = true
	fx.set(&"flash", 1.0)
	var flashed: int = await drawn(fx)
	paused = false
	check(flashed > 150000, "on the screen: the flash pales the whole view (%d pixels of 230400)" % flashed)
	fx.set(&"flash", 0.0)
	# At night the bolt is as white.
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 90.0)
	await wait(0.5)
	bolt = Vector2.INF
	for i: int in 6:
		if bolt == Vector2.INF:
			bolt = fx.call(&"strike")
	if bolt != Vector2.INF:
		var foot2: Vector2 = on_screen(bolt)
		var box2: Rect2i = Rect2i(int(foot2.x) - 80, int(foot2.y) - 240, 200, 260)
		var white2: int = 0
		for i: int in 8:
			var frame2: Image = await screen()
			if whites(frame2, box2) > white2:
				white2 = whites(frame2, box2)
				frame2.save_png(out + "/s6_bolt_night.png")
		check(white2 > 1500, "on the screen at night: the bolt is still white (%d pixels)" % white2)
	else:
		check(false, "a bolt at night found open ground")
	clock.set(&"day_seconds", 100.0)
	await wait(1.2)
	# At the sanctuary, among everyone: never near anyone.
	await stand(yard)
	var keep: Array[Vector2] = []
	for g: StringName in [&"resident", &"hen", &"chick", &"coop", &"wagon", &"pal"]:
		for n: Node2D in group(g):
			keep.append(n.global_position)
	var landed: int = 0
	var too_near: int = 0
	for i: int in 60:
		var at: Vector2 = fx.call(&"strike")
		if at == Vector2.INF:
			continue
		landed += 1
		if at.distance_to(player.position) < 300.0 or (sanc.call(&"rect_world") as Rect2).has_point(at):
			too_near += 1
		for other: Vector2 in keep:
			if other.distance_to(at) < 220.0:
				too_near += 1
	check(too_near == 0, "sixty strikes at the sanctuary: none on its land, near the player or near an animal (%d landed)" % landed)
	await wait(1.6)
	# Sent back out into it: on their beds, wanting a roof, and still cared for.
	sanc.call(&"ring_bell", true)
	t = await until(func() -> bool:
		for uid: String in cared:
			if not of(uid, &"resident").call(&"is_huddling"):
				return false
		return true, 20.0)
	await wait(2.5)
	var huddled: bool = true
	for uid: String in cared:
		var r: Node2D = of(uid, &"resident")
		huddled = huddled and r.call(&"is_huddling") and not r.call(&"is_scared") and r.position.distance_to(r.get(&"_home")) < 6.0
	check(huddled, "animals in care out in the storm keep to their beds, wanting a roof, and are not scared (%.1f s)" % t)
	var one: Node2D = of(cared[1], &"resident")
	await stand(one.position + Vector2(130, 70))
	var roof: int = 0
	var bubble: Vector2 = on_screen((one.get(&"_bubbles") as Node2D).global_position + Vector2(0, -46))
	for i: int in 12:
		seen = await screen()
		for y: int in range(int(bubble.y) - 16, int(bubble.y) + 6):
			for x: int in range(int(bubble.x) - 14, int(bubble.x) + 14):
				if near(seen.get_pixel(x, y), Color("c8553d") * (weather.call(&"light") as Color), 0.12):
					roof += 1
		if roof > 0:
			break
		await wait(0.1)
	check(roof > 20, "on the screen: the shelter bubble's red roof over one (%d pixels)" % roof)
	await shot("s7_left_out")
	rec(cared[1]).needs_today = ["hungry"]
	one.call(&"interact", player)
	await wait(2.6)
	check(rec(cared[1]).needs_today != ["hungry"], "one left out can still be cared for: fed by a tap")
	tokens = state.get(&"tokens")
	check(sanc.call(&"ring_bell", false) == 3, "the bell in the middle of a storm still calls them in")
	t = await until(func() -> bool: return all_in_barn(cared), 15.0)
	check(all_in_barn(cared) and state.get(&"tokens") == tokens and weather.get(&"storms_sheltered") == 1, "and in they go, for no reward (%.1f s)" % t)
	# No wolf at a dusk in a storm.
	state.set(&"wolf_due", float(state.get(&"play_seconds")) - 1.0)
	clock.set(&"day_seconds", float(clock.get(&"DUSK_AT")) - 0.3)
	await wait(1.0)
	check(not state.get(&"wolf_about"), "a wolf whose time has come does not howl at a dusk in a storm")
	state.set(&"wolf_due", -1.0)
	clock.set(&"day_seconds", 100.0)
	await wait(1.5)
	# It ends.
	played = state.get(&"play_seconds")
	weather.set(&"seconds_left", 0.2)
	await wait(0.8)
	var due: float = weather.get(&"storm_due")
	check(not weather.get(&"storm") and not weather.get(&"raining") and due >= played + 2400.0 and due <= played + 3601.0, "its time over, the storm ends dry and the next is 40 to 60 minutes of play off (%.0f s)" % (due - played))
	var fading: float = weather.get(&"storm_amount")
	check(fading < 1.0 and fading > 0.9, "fading over twenty seconds, not at once (%.2f)" % fading)
	t = await until(func() -> bool:
		for hen: Node2D in group(&"hen"):
			if hen.get(&"inside"):
				return false
		return true, 6.0)
	check(t < 6.0 and all_in_barn(cared), "the hens come out by themselves; the animals in the barn wait for their bell (%.1f s)" % t)
	weather.set(&"amount", 0.0)
	weather.set(&"storm_amount", 0.0)
	sanc.call(&"ring_bell", true)
	await wait(4.0)
	# The settings' storm button: a later storm comes with a note.
	settings.call(&"open")
	await wait(0.3)
	var button: Control = settings.find_child("TestStorm", true, false)
	var rain_button: Control = settings.find_child("TestRain", true, false)
	check(OS.is_debug_build() and button != null and rain_button != null and button.position.y > rain_button.position.y and button.position.x == rain_button.position.x, "a debug build's settings have the storm button under rain's")
	await shot("s8_settings")
	if button:
		await click(button.global_position + button.size / 2.0)
	await wait(0.6)
	check(float(weather.get(&"warn_left")) > LEAD - 1.5 and not settings.visible and not warning.get(&"showing") and player.get(&"input_enabled") and note.get(&"text") == "A storm is coming" and note.get(&"alert"), "pressed: a storm is warned of, a minute ahead, with a note and no card ('%s')" % note.get(&"text"))
	# Missed: nobody in. Nothing is paid, and nothing is lost.
	tokens = state.get(&"tokens")
	var mending: Dictionary = rec(cared[0]).duplicate(true)
	await wait(3.5)
	weather.set(&"warn_left", 0.2)
	await wait(0.8)
	check(weather.get(&"storm") and weather.get(&"storms") == 2 and weather.get(&"storms_sheltered") == 1 and state.get(&"tokens") == tokens and note.get(&"text") == "The storm has broken", "a storm that finds them out pays nothing ('%s')" % note.get(&"text"))
	check(rec(cared[0]).get("stage", 0) == mending.get("stage", 0) and rec(cared[0]).status == mending.status, "and takes nothing from an animal's healing")
	# Everyone in but the player.
	weather.set(&"seconds_left", 0.2)
	await wait(0.8)
	weather.set(&"amount", 0.0)
	weather.set(&"storm_amount", 0.0)
	weather.call(&"call_storm")
	sanc.call(&"ring_bell", false)
	await until(func() -> bool: return hens_all_in() and all_in_barn(cared), 15.0)
	tokens = state.get(&"tokens")
	weather.set(&"warn_left", 0.2)
	await wait(0.8)
	check(weather.get(&"storms") == 3 and weather.get(&"storms_sheltered") == 1 and state.get(&"tokens") == tokens, "everyone in but the player: nothing")
	weather.set(&"seconds_left", 0.2)
	await wait(0.8)
	weather.set(&"amount", 0.0)
	weather.set(&"storm_amount", 0.0)
	# To bed during a warning with everyone in: it blows over, and pays.
	weather.call(&"call_storm")
	await wait(0.3)
	sanc.call(&"ring_bell", false)
	island.call(&"enter_sanctuary", true)
	await until(func() -> bool: return island.call(&"indoors"), 6.0)
	await wait(0.5)
	tokens = state.get(&"tokens")
	await next_morning()
	check(not weather.call(&"storm_near") and not weather.get(&"raining") and weather.get(&"storms") == 4 and weather.get(&"storms_sheltered") == 2 and state.get(&"tokens") == tokens + 3, "to bed in a warning with everyone in: the storm blows over in the night and pays")
	due = weather.get(&"storm_due")
	check(due > float(state.get(&"play_seconds")) + 2399.0, "and the next is a good while off")
	events.emit_signal(&"morning_started", state.get(&"day"))
	await until(func() -> bool: return note.get(&"text") == "Everyone stayed dry · +3 Heart Tokens", 30.0)
	check(note.get(&"text") == "Everyone stayed dry · +3 Heart Tokens", "the morning says so ('%s')" % note.get(&"text"))
	# A storm on, for the save.
	weather.call(&"call_storm")
	weather.set(&"warn_left", 0.2)
	await wait(0.8)
	check(weather.get(&"storm") and weather.get(&"storms") == 5 - 0, "a fifth storm is on")
	weather.set(&"storms", 4)
	main.call(&"save_game")
	await wait(0.3)
	print("FAILS %d" % fails)
	quit(fails)
