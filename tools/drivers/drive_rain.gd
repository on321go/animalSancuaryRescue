extends SceneTree
## Rain as a look and a cycle: the weather's clock on its own, then the
## streaks, the splashes, the dimmed light and the dial's cloud read from the
## screen, by day, at night and indoors; the test button; a new game; and
## (PHASE=2) that the rain and its timer come back from the save.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var weather: Node
var clock: Node
var island: Node2D
var player: Node2D

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func shot(name: String) -> void:
	(await picture()).save_png(out + "/" + name + ".png")

## A place in the HUD, in the window's pixels.
func win(pos: Vector2) -> Vector2:
	return root.get_final_transform() * pos

func click(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = win(pos)
		e.global_position = e.position
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func rain(on: bool) -> void:
	weather.set(&"raining", on)
	weather.set(&"seconds_left", 5000.0)
	weather.set(&"amount", 1.0 if on else 0.0)

## How many places on the screen (one in sixteen) change when a node is
## hidden: what that node draws.
func drawn(node: CanvasItem) -> int:
	# Everything stands still meanwhile, so only this node's drawing differs.
	paused = true
	await process_frame
	var with: Image = await picture()
	node.visible = false
	await process_frame
	var without: Image = await picture()
	node.visible = true
	paused = false
	await process_frame
	var n: int = 0
	for y: int in range(0, with.get_height(), 4):
		for x: int in range(0, with.get_width(), 4):
			var a: Color = with.get_pixel(x, y)
			var b: Color = without.get_pixel(x, y)
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.04:
				n += 1
	return n

## The mean colour of the screen with neither streaks nor splashes drawn.
func ground_light(streaks: CanvasItem, splashes: CanvasItem) -> Color:
	streaks.visible = false
	splashes.visible = false
	await process_frame
	var img: Image = await picture()
	streaks.visible = true
	splashes.visible = true
	var sum: Vector3 = Vector3.ZERO
	var n: int = 0
	# A patch of plain ground left of the middle, clear of the HUD.
	for y: int in range(int(img.get_height() * 0.3), int(img.get_height() * 0.6), 3):
		for x: int in range(int(img.get_width() * 0.2), int(img.get_width() * 0.45), 3):
			var c: Color = img.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
			n += 1
	return Color(sum.x / n, sum.y / n, sum.z / n)

## The mean colour of a patch of open water near the player, from the screen,
## with neither streaks nor splashes drawn. Alpha 0 if no water is in view.
func water_light(streaks: CanvasItem, splashes: CanvasItem) -> Color:
	var wet: Array = island.get(&"PIXEL_WET")
	var here: Vector2i = Vector2i((player.position / 64.0).floor())
	for dy: int in range(-4, 5):
		for dx: int in range(-8, 9):
			var cell: Vector2i = here + Vector2i(dx, dy)
			var open: bool = true
			for ny: int in range(-1, 2):
				for nx: int in range(-1, 2):
					open = open and wet.has(island.call(&"terrain_at", cell + Vector2i(nx, ny)))
			if not open:
				continue
			var at: Vector2 = root.get_final_transform() * (player.get_canvas_transform() * ((Vector2(cell) + Vector2(0.5, 0.5)) * 64.0))
			streaks.visible = false
			splashes.visible = false
			await process_frame
			var img: Image = await picture()
			streaks.visible = true
			splashes.visible = true
			var sum: Vector3 = Vector3.ZERO
			for y: int in range(-8, 9, 2):
				for x: int in range(-8, 9, 2):
					var c: Color = img.get_pixel(int(at.x) + x, int(at.y) + y)
					sum += Vector3(c.r, c.g, c.b)
			return Color(sum.x / 81.0, sum.y / 81.0, sum.z / 81.0, 1.0)
	return Color(0, 0, 0, 0)

func stand(cell: Vector2i) -> void:
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", cell))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)

func world() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")

func _run() -> void:
	await process_frame
	weather = root.get_node("Weather")
	clock = root.get_node("DayClock")
	if phase == "2":
		await _second()
		return
	var dry_min: float = weather.get(&"DRY_MIN")
	var dry_max: float = weather.get(&"DRY_MAX")
	var rain_min: float = weather.get(&"RAIN_MIN")
	var rain_max: float = weather.get(&"RAIN_MAX")
	# The weather's clock on its own.
	weather.call(&"reset")
	var left: float = weather.get(&"seconds_left")
	check(not weather.get(&"raining") and weather.get(&"amount") == 0.0 and left >= dry_min and left <= dry_max, "a new game is dry with a dry spell of 10 to 20 minutes ahead: %.0f s" % left)
	check((weather.call(&"light") as Color) == Color.WHITE, "dry: the weather leaves the light alone")
	weather.set(&"seconds_left", 0.05)
	await wait(0.3)
	left = weather.get(&"seconds_left")
	var amount: float = weather.get(&"amount")
	check(weather.get(&"raining") and left >= rain_min - 1.0 and left <= rain_max, "when the dry spell runs out a shower of 3 to 5 minutes starts: %.0f s" % left)
	check(amount > 0.0 and amount < 0.1, "the rain fades in: %.3f after a moment" % amount)
	weather.call(&"_process", 10.0)
	amount = weather.get(&"amount")
	check(amount > 0.45 and amount < 0.6, "half here after ten seconds: %.2f" % amount)
	weather.call(&"_process", 10.0)
	check(is_equal_approx(weather.get(&"amount"), 1.0), "all here after twenty")
	check((weather.call(&"light") as Color).is_equal_approx(weather.get(&"RAIN_LIGHT")), "full rain: the rain's light")
	weather.set(&"seconds_left", 0.05)
	await wait(0.3)
	left = weather.get(&"seconds_left")
	amount = weather.get(&"amount")
	check(not weather.get(&"raining") and left >= dry_min - 1.0 and left <= dry_max and amount < 1.0 and amount > 0.9, "when the shower runs out it clears and fades away: %.0f s, %.3f" % [left, amount])
	rain(true)
	weather.set(&"seconds_left", 200.0)
	var day: int = root.get_node("GameState").get(&"day")
	clock.call(&"sleep")
	left = weather.get(&"seconds_left")
	check(root.get_node("GameState").get(&"day") == day + 1 and weather.get(&"raining") and left > 199.0 and left <= 200.0, "a night's sleep does not change the weather")
	weather.call(&"load_save", {})
	left = weather.get(&"seconds_left")
	check(not weather.get(&"raining") and weather.get(&"amount") == 0.0 and left >= dry_min and left <= dry_max, "a save from before the weather starts dry with a full dry spell: %.0f s" % left)
	weather.call(&"load_save", {"raining": true, "seconds_left": 123.5})
	check(weather.get(&"raining") and weather.get(&"amount") == 1.0 and weather.get(&"seconds_left") == 123.5, "saved rain comes back falling, with its time left")
	weather.call(&"load_save", {"raining": false, "seconds_left": 77.0})
	check(not weather.get(&"raining") and weather.get(&"amount") == 0.0 and weather.get(&"seconds_left") == 77.0, "a saved dry spell comes back with its time left")
	var saved: Dictionary = weather.call(&"to_save")
	check(saved.size() == 7 and saved.raining == false and saved.seconds_left == 77.0 and saved.storm == false, "what is saved: raining, the seconds left, and five of the storm's (drive_storm)")

	# In the world.
	rain(false)
	clock.set(&"day_seconds", 100.0)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	world()
	var streaks: Control = find_script(main, "RainStreaks")
	var splashes: Node2D = find_script(main, "RainSplashes")
	var light: CanvasModulate = null
	for c: Node in main.get_children():
		if c is CanvasModulate: light = c
	check(streaks != null and splashes != null and light != null, "the streaks are in the HUD, the splashes on the island")
	check(streaks.get_index() == 0, "the streaks are under everything else in the HUD")
	# Open grass with the river in view to the right.
	await stand(Vector2i(130, 86))
	var dry_streaks: int = await drawn(streaks)
	var dry_splashes: int = await drawn(splashes)
	check(dry_streaks == 0 and dry_splashes == 0, "dry: no streaks and no splashes on the screen: %d, %d" % [dry_streaks, dry_splashes])
	var dry_light: Color = await ground_light(streaks, splashes)
	var dial: Control = find_script(main, "DayDial")
	var ratio: float = clock.call(&"day_ratio")
	var sun: Vector2 = Vector2(dial.size.x - 92.0, 86.0) + Vector2(cos(PI + PI * ratio), sin(PI + PI * ratio)) * 54.0
	# The middle one of the cloud's three drops, clear of the sun's white disc.
	var cloud_at: Vector2i = Vector2i(win(sun + Vector2(3, 22)))
	var dry_dial: Color = (await picture()).get_pixel(cloud_at.x, cloud_at.y)
	await shot("r1_dry_day")
	rain(true)
	await wait(0.3)
	var wet_streaks: int = await drawn(streaks)
	var wet_splashes: int = await drawn(splashes)
	check(wet_streaks > 150, "rain: streaks all over the screen: %d places" % wet_streaks)
	check(wet_splashes > 30, "rain: splashes on the ground: %d places" % wet_splashes)
	var wet_light: Color = await ground_light(streaks, splashes)
	var kept: float = wet_light.g / dry_light.g
	check(light.color.is_equal_approx(weather.get(&"RAIN_LIGHT")), "rain by day: the world's light is the rain's light")
	check(kept > 0.68 and kept < 0.8, "on the screen the grass is wet: darker than the rain's light alone (0.84): green kept %.2f" % kept)
	var ground: ShaderMaterial = island.get(&"_pixel_ground")
	check(is_equal_approx(ground.get_shader_parameter(&"rain"), 1.0), "the ground's shader is told it is raining")
	# Water is not made wet: it only loses the light. A water cell with water
	# all round it, in view, read from the screen dry and in rain.
	var wet_now: Color = await water_light(streaks, splashes)
	rain(false)
	await wait(0.2)
	var dry_water: Color = await water_light(streaks, splashes)
	rain(true)
	await wait(0.2)
	check(wet_now.a > 0.0 and absf(wet_now.b / dry_water.b - 0.92) < 0.03, "water keeps its colour but for the light: blue kept %.2f" % (wet_now.b / maxf(dry_water.b, 0.001)))
	var wet_dial: Color = (await picture()).get_pixel(cloud_at.x, cloud_at.y)
	var drop: Color = Color(0.6, 0.78, 1.0)
	check(absf(wet_dial.r - drop.r) + absf(wet_dial.g - drop.g) + absf(wet_dial.b - drop.b) < 0.06 and absf(dry_dial.r - drop.r) + absf(dry_dial.g - drop.g) + absf(dry_dial.b - drop.b) > 0.2, "the day dial has a cloud with drops over the sun (on the screen: %s, dry %s)" % [wet_dial, dry_dial])
	await shot("r2_rain_day")
	# Half a rain has about half the streaks.
	weather.set(&"amount", 0.5)
	await wait(0.1)
	var half: int = await drawn(streaks)
	check(half > wet_streaks * 0.3 and half < wet_streaks * 0.75, "half faded in, about half the streaks: %d" % half)
	weather.set(&"amount", 1.0)

	# Night.
	clock.set(&"day_seconds", 2000.0)
	await wait(0.5)
	var night: Node = find_script(main, "NightLife")
	check((night.get(&"_fireflies") as Array).is_empty() and (night.get(&"_bats") as Array).is_empty(), "rain at night: no fireflies and no bats")
	var night_streaks: int = await drawn(streaks)
	check(night_streaks > 100, "the streaks still show at night: %d places" % night_streaks)
	check(light.color.is_equal_approx((clock.call(&"light") as Color) * (weather.get(&"RAIN_LIGHT") as Color)), "night rain: the night's light, dimmed by the rain")
	await shot("r3_rain_night")
	rain(false)
	await wait(0.5)
	check((night.get(&"_fireflies") as Array).size() == 26, "a dry night has its fireflies: %d" % (night.get(&"_fireflies") as Array).size())
	check((await drawn(streaks)) == 0, "dry night: no streaks")

	# Indoors.
	clock.set(&"day_seconds", 100.0)
	rain(true)
	island.call(&"enter_sanctuary", true)
	await wait(1.0)
	check(island.call(&"indoors"), "in the room at the sanctuary")
	var in_streaks: int = await drawn(streaks)
	var in_splashes: int = await drawn(splashes)
	check(in_streaks == 0 and in_splashes == 0, "indoors while it rains: no streaks and no splashes: %d, %d" % [in_streaks, in_splashes])
	check(light.color.is_equal_approx(Color.WHITE), "indoors by day the light is not dimmed")
	await shot("r4_rain_indoors")
	island.call(&"enter_barn")
	await wait(1.2)
	check(island.call(&"in_barn") and (await drawn(streaks)) == 0 and light.color.is_equal_approx(Color.WHITE), "the same in the barn")
	island.call(&"leave_home")
	await wait(1.2)
	check(not island.call(&"indoors") and (await drawn(streaks)) > 150 and light.color.is_equal_approx(weather.get(&"RAIN_LIGHT")), "back outside it is raining and dim again")

	# The test button in the settings (a debug build).
	var settings: Control = find_script(main, "SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var button: Control = settings.find_child("TestRain", true, false)
	check(OS.is_debug_build() and button != null, "a debug build's settings have the rain button")
	if button:
		await shot("r5_settings")
		await click(button.global_position + button.size / 2.0)
		check(not weather.get(&"raining"), "pressed while it rains: the rain stops")
		left = weather.get(&"seconds_left")
		check(left >= dry_min - 1.0 and left <= dry_max, "and a dry spell starts: %.0f s" % left)
		await click(button.global_position + button.size / 2.0)
		left = weather.get(&"seconds_left")
		check(weather.get(&"raining") and left >= rain_min - 1.0 and left <= rain_max, "pressed again: a shower starts: %.0f s" % left)
	settings.call(&"close")

	# A new game starts dry; then leave rain in the save for phase 2.
	rain(true)
	main.call(&"_start_new_game")
	await wait(1.0)
	check(not weather.get(&"raining") and weather.get(&"amount") == 0.0, "a new game starts dry")
	rain(true)
	weather.set(&"seconds_left", 4000.0)
	main.call(&"save_game")
	var text: String = FileAccess.get_file_as_string("user://save.json")
	var data: Dictionary = JSON.parse_string(text)
	check(data.has("weather") and data.weather.raining == true and absf(float(data.weather.seconds_left) - 4000.0) < 1.0, "the save file has the weather in it")
	print("FAILS %d" % fails)
	quit(fails)

func _second() -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var left: float = weather.get(&"seconds_left")
	check(weather.get(&"raining") and weather.get(&"amount") == 1.0 and left > 3990.0 and left <= 4000.0, "from the save: raining at once, with its time left: %.0f s" % left)
	await wait(1.0)
	var title: Node = find_script(main, "TitleCard")
	if title:
		title.call(&"close") if title.has_method(&"close") else null
	await wait(0.5)
	world()
	var streaks: Control = find_script(main, "RainStreaks")
	var n: int = await drawn(streaks)
	check(n > 150 or title != null, "and it is on the screen: %d places" % n)
	await shot("r6_from_save")
	print("FAILS %d" % fails)
	quit(fails)
