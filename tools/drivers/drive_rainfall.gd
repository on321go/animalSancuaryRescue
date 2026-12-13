extends SceneTree
## The rain falls down, at any moment of a long session: steady, while a
## storm clears (the rain once fell up then: the streaks' place was session
## time times a speed that was dropping) and while one comes on. Measured on
## the screen: the streaks at two moments 1/240 s apart, and how far down the
## second lies from the first. Then a whole storm run by the weather itself,
## on and off, with the distance fallen only ever growing, a frame's fall at
## a time.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0
var main: Node
var weather: Node
var streaks: Control

const STEP: float = 1.0 / 240.0
## The part of the screen that is read, and how far a shift is looked for.
const BOX: Rect2i = Rect2i(340, 160, 600, 400)
const REACH: int = 40

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

## Where the streaks are in the box: 1 for a pixel the rain changes.
func rain_mask(dry: Image) -> PackedByteArray:
	streaks.queue_redraw()
	await process_frame
	var seen: Image = await screen()
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(BOX.size.x * BOX.size.y)
	for y: int in BOX.size.y:
		for x: int in BOX.size.x:
			var a: Color = seen.get_pixel(BOX.position.x + x, BOX.position.y + y)
			var b: Color = dry.get_pixel(BOX.position.x + x, BOX.position.y + y)
			mask[y * BOX.size.x + x] = 1 if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.1 else 0
	return mask

## How many pixels down the second lot of streaks lies from the first (below
## zero: up), going by where they overlap most. A streak leans `lean` pixels
## left for three down.
func shift(first: PackedByteArray, second: PackedByteArray, lean: float) -> int:
	var w: int = BOX.size.x
	var h: int = BOX.size.y
	var lit: PackedInt32Array = PackedInt32Array()
	for i: int in first.size():
		if first[i] == 1:
			lit.append(i)
	var best: int = 0
	var most: int = -1
	for dy: int in range(-REACH, REACH + 1):
		var dx: int = roundi(-dy * lean / 3.0)
		var n: int = 0
		for i: int in lit:
			var x: int = i % w + dx
			var y: int = i / w + dy
			if x >= 0 and x < w and y >= 0 and y < h and second[y * w + x] == 1:
				n += 1
		if n > most:
			most = n
			best = dy
	return best

## The streaks now and a step later, with the storm's strength changing by
## `change` a second between them, in a session `played` seconds old.
func fall_seen(dry: Image, played: float, storm: float, change: float) -> int:
	weather.set(&"storm_amount", storm)
	# As far as a storm at this strength would have fallen in that time.
	streaks.set(&"fallen", played * float(streaks.call(&"fall_speed")))
	var first: PackedByteArray = await rain_mask(dry)
	weather.set(&"storm_amount", storm + change * STEP)
	streaks.call(&"_process", STEP)
	var second: PackedByteArray = await rain_mask(dry)
	return shift(first, second, 2.0 if storm > 0.5 else 1.0)

func _run() -> void:
	await process_frame
	weather = root.get_node("Weather")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.5)
	var island: Node = main.get_tree().get_first_node_in_group(&"island")
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == "RainStreaks":
			streaks = c
	check(streaks != null and not island.call(&"indoors"), "outdoors, with the rain's streaks in the HUD")
	weather.set(&"raining", true)
	weather.set(&"seconds_left", 5000.0)
	weather.set(&"amount", 1.0)
	paused = true
	streaks.visible = false
	await process_frame
	var dry: Image = await screen()
	streaks.visible = true
	var fade: float = -1.0 / float(weather.get(&"FADE_SECONDS"))
	var come: float = 1.0 / float(weather.get(&"STORM_FADE"))
	# name, seconds played, the storm's strength, its change a second
	var cases: Array = [
		["a shower, 5 minutes in", 300.0, 0.0, 0.0],
		["a full storm, 5 minutes in", 300.0, 1.0, 0.0],
		["a storm clearing, 1 minute in", 60.0, 0.9, fade],
		["a storm clearing, 5 minutes in", 300.0, 0.9, fade],
		["a storm clearing, 30 minutes in", 1800.0, 0.9, fade],
		["a storm clearing, 3 hours in", 10800.0, 0.7, fade],
		["a storm coming on, 5 minutes in", 300.0, 0.7, come],
		["a storm coming on, 30 minutes in", 1800.0, 0.6, come],
	]
	for one: Array in cases:
		var speed: float = float(streaks.get(&"FALL")) * lerpf(1.0, float(streaks.get(&"STORM_FALL")), one[2])
		var want: float = speed * STEP
		var seen: int = await fall_seen(dry, one[1], one[2], one[3])
		check(seen > 0 and absf(seen - want) <= 2.0, "on the screen, %s: the streaks are %d pixels lower a 240th of a second on (%.1f at their speed)" % [one[0], seen, want])
	(await screen()).save_png(out + "/r1_clearing.png")
	# A whole storm run by the weather: on in 6 seconds, off in 20.
	paused = false
	weather.set(&"storm_amount", 0.0)
	weather.set(&"storm", true)
	var last: float = streaks.get(&"fallen")
	var back: int = 0
	var frames: int = 0
	var top: float = 0.0
	for part: int in 2:
		var t: float = 0.0
		while t < (7.0 if part == 0 else 21.0):
			await process_frame
			var now: float = streaks.get(&"fallen")
			if now < last:
				back += 1
			top = maxf(top, float(weather.get(&"storm_amount")))
			last = now
			frames += 1
			t += root.get_process_delta_time()
		if part == 0:
			weather.set(&"storm", false)
	check(top == 1.0 and float(weather.get(&"storm_amount")) == 0.0 and frames > 200 and back == 0, "a storm comes on and clears by the weather's own clock: over %d frames the distance fallen never goes back (%d times)" % [frames, back])
	print("FAILS %d" % fails)
	quit(fails)
