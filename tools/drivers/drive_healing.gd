extends SceneTree
## Healing by stages and time played, not by nights: a care round, then a
## mending wait that only the time played ends; what shows over the animal,
## on its card and on the bedtime card; a night changing nothing; a stage
## ending with nobody there; and (PHASE=2) the save, with a round finished
## under the old rules.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var sanc: Node2D
var player: Node2D
var advanced: Array[String] = []
var ready: Array[String] = []

const MEND: float = 240.0
const YELLOW: Color = Color("ffc93f")
const GREY: Color = Color("d9d2c4")

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func grab() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func shot(name: String) -> void:
	(await grab()).save_png(out + "/" + name + ".png")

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

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func resident(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func now() -> float:
	return state.get(&"play_seconds")

func skip(seconds: float) -> void:
	state.set(&"play_seconds", now() + seconds)
	await wait(0.8)

func like(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.2

func at(img: Image, p: Vector2) -> Color:
	return img.get_pixelv(Vector2i(p.round()).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE))

## Where the mark over an animal is on the screen, and how big a world pixel is there.
func mark_of(node: Node2D) -> Vector2:
	var bubbles: Node2D = node.get(&"_bubbles")
	return node.get_viewport().get_canvas_transform() * (bubbles.global_position + Vector2(0, 32))

func zoom_of(node: Node2D) -> float:
	return node.get_viewport().get_canvas_transform().get_scale().x

func stand_by(node: Node2D) -> void:
	player.position = node.position + Vector2(0, 90)
	(player.get(&"camera") as Camera2D).reset_smoothing()
	await wait(0.6)

func rescue(id: String, welcome: bool = true) -> String:
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
	if welcome:
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
	rec(uid).needs_today = []
	rec(uid).next_need_at = 1.0e12
	return uid

func healing_of(id: String) -> Dictionary:
	for record: Dictionary in (state.get(&"animals") as Dictionary).values():
		if record.species_id == id and record.status == "healing":
			return record
	return {}

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	events.connect(&"healing_advanced", func(uid: String, _p: float) -> void: advanced.append(uid))
	events.connect(&"animal_ready", func(uid: String) -> void: ready.append(uid))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	if phase == "2":
		await _second()
		print("FAILS %d" % fails)
		quit(fails)
		return
	var card: Control = find_script(main, "AnimalCard")
	var clock: Node = root.get_node("DayClock")

	# --- The care round ends by a tap, and mending starts ---------------------
	var bunny: String = rescue("bunny")
	var duck: String = rescue("duckling")
	await wait(2.0)
	var who: Node2D = resident(bunny)
	await stand_by(who)
	var target: int = int(rec(bunny).care_target)
	check(target >= 2 and target <= 5 and not rec(bunny).get("mend_until", 0.0) > 0.0, "a newcomer has a round of %d needs and is not mending" % target)
	var img: Image = await grab()
	check(not like(at(img, mark_of(who) + Vector2(6.5 * zoom_of(who), 0)), GREY), "no mending mark over it yet")
	rec(bunny).met_today = target - 1
	rec(bunny).needs_today = ["hungry"]
	who.call(&"refresh")
	await click(mark_of(who) + Vector2(0, 30))
	var t: float = await until(func() -> bool: return rec(bunny).met_today == target, 10.0)
	check(rec(bunny).met_today == target and absf(float(rec(bunny).mend_until) - now() - MEND) < 12.0, "the round's last need met by a tap starts a wait of four minutes (%.1f s, %.0f left)" % [t, float(rec(bunny).mend_until) - now()])
	check(rec(bunny).care_days_done == 0 and rec(bunny).status == "healing" and advanced.is_empty(), "and the stage is not done yet")
	await wait(2.0)
	await stand_by(who)
	img = await grab()
	var m: Vector2 = mark_of(who)
	var z: float = zoom_of(who)
	check(like(at(img, m + Vector2(4.5 * z, 0)), GREY) and like(at(img, m + Vector2(-4.5 * z, 0)), GREY), "on the screen: a pale ring under the animal, empty at the start (%s %s)" % [at(img, m + Vector2(4.5 * z, 0)).to_html(false), at(img, m + Vector2(-4.5 * z, 0)).to_html(false)])
	await shot("h1_mending_start")
	rec(bunny).next_need_at = 0.0
	await wait(1.0)
	check((rec(bunny).needs_today as Array).is_empty(), "it asks for nothing while it mends")

	# --- Half way: the ring and the card's sun ---------------------------------
	state.set(&"play_seconds", float(rec(bunny).mend_until) - MEND / 2.0)
	await wait(0.4)
	img = await grab()
	m = mark_of(who)
	check(like(at(img, m + Vector2(4.5 * z, 0)), YELLOW) and like(at(img, m + Vector2(-4.5 * z, 0)), GREY), "half way, the ring's right half is filled and its left is not (%s %s)" % [at(img, m + Vector2(4.5 * z, 0)).to_html(false), at(img, m + Vector2(-4.5 * z, 0)).to_html(false)])
	await shot("h2_mending_half")
	events.emit_signal(&"animal_card_requested", bunny)
	await wait(0.6)
	var panel: Control = card.get(&"_panel")
	var sun: Vector2 = panel.get_global_transform() * Vector2(470 + 24, 392)
	var sun2: Vector2 = panel.get_global_transform() * Vector2(470 + 24 + 52, 392)
	img = await grab()
	check(card.visible and like(at(img, sun + Vector2(6, 0)), YELLOW) and like(at(img, sun + Vector2(-6, 0)), GREY), "its card: the first sun is half filled (%s %s)" % [at(img, sun + Vector2(6, 0)).to_html(false), at(img, sun + Vector2(-6, 0)).to_html(false)])
	check(not like(at(img, sun2 + Vector2(6, 0)), YELLOW), "and the second sun is still empty")
	await shot("h3_card_half")
	await click((card.get(&"_ok") as Control).get_global_rect().get_center())
	await wait(0.3)

	# --- A night changes nothing ------------------------------------------------
	rec(duck).met_today = 1
	var left: float = float(rec(bunny).mend_until) - now()
	var day: int = state.get(&"day")
	clock.call(&"sleep")
	events.emit_signal(&"morning_started", state.get(&"day"))
	await wait(1.5)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	check(state.get(&"day") == day + 1 and rec(bunny).care_days_done == 0 and rec(bunny).status == "healing", "after a night it is the next day and the bunny's stage has not moved")
	check(absf(float(rec(bunny).mend_until) - now() - left) < 4.0 and rec(bunny).met_today == target, "its wait is where it was (%.0f s left, %.0f before)" % [float(rec(bunny).mend_until) - now(), left])
	check(rec(duck).met_today == 1 and rec(duck).care_days_done == 0, "and a round part done is kept through the night")
	check(advanced.is_empty() and ready.is_empty(), "nothing was announced")

	# --- The wait runs out: the stage ends --------------------------------------
	who = resident(bunny)
	await stand_by(who)
	await skip(left + 1.0)
	check(rec(bunny).care_days_done == 1 and rec(bunny).status == "healing" and rec(bunny).met_today == 0 and not float(rec(bunny).mend_until) > 0.0, "when the time is played the first stage is done and a new round starts")
	check(advanced == [bunny] and ready.is_empty(), "the stage's end is announced once, and it is not ready yet")
	check(is_equal_approx(who.call(&"progress"), 0.5), "the bunny is half way to well")
	await shot("h4_stage_done")
	t = await until(func() -> bool: return not (rec(bunny).needs_today as Array).is_empty(), 9.0)
	check(not (rec(bunny).needs_today as Array).is_empty(), "and it asks for something again (%.1f s)" % t)
	await wait(1.5)
	img = await grab()
	check(not like(at(img, mark_of(who) + Vector2(6.5 * z, 0)), GREY), "the ring is gone from under it")

	# --- The last stage makes it ready, in the middle of the day -----------------
	rec(bunny).needs_today = []
	rec(bunny).met_today = target
	await wait(0.8)
	check(absf(float(rec(bunny).mend_until) - now() - MEND) < 3.0, "a round found done starts its wait by itself")
	await skip(MEND + 1.0)
	check(rec(bunny).status == "ready" and rec(bunny).care_days_done == 2 and ready == [bunny] and state.get(&"day") == day + 1, "four more minutes and the bunny is ready for a home, the same day")
	await wait(1.0)
	await stand_by(who)
	img = await grab()
	var pink: bool = false
	var b: Vector2 = who.get_viewport().get_canvas_transform() * (who.get(&"_bubbles") as Node2D).global_position
	for dx: int in range(-10, 11, 2):
		for dy: int in range(-16, 10, 2):
			pink = pink or like(at(img, b + Vector2(dx, dy)), Color("ff6f8f"))
	check(pink, "on the screen: its heart is over it")
	await shot("h5_ready")
	await skip(MEND * 3.0)
	check(rec(bunny).care_days_done == 2 and ready.size() == 1, "a ready animal does not change with more time")

	# --- With nobody there ---------------------------------------------------------
	var fox: String = rescue("fox", false)
	rec(fox).met_today = 5
	await wait(0.8)
	check(resident(fox) == null and float(rec(fox).mend_until) > now(), "an animal not at the sanctuary to be seen mends all the same")
	await skip(MEND + 1.0)
	check(rec(fox).care_days_done == 1 and advanced.has(fox), "and its stage ends with nobody there")
	state.get(&"animals").erase(fox)

	# --- The bedtime card ------------------------------------------------------------
	rec(duck).met_today = int(rec(duck).care_target)
	await wait(0.8)
	state.set(&"play_seconds", float(rec(duck).mend_until) - MEND / 2.0)
	var sleep_card: Control = find_script(main, "SleepCard")
	events.emit_signal(&"sleep_requested")
	await wait(0.5)
	var rows: Control = sleep_card.get(&"_rows")
	var row: Control = null
	for r: Control in rows.get_children():
		if (r.get(&"record") as Dictionary).uid == duck:
			row = r
	img = await grab()
	var dot: Vector2 = row.get_global_transform() * Vector2(134, 32)
	check(sleep_card.visible and like(at(img, dot + Vector2(6, 0)), YELLOW) and like(at(img, dot + Vector2(-6, 0)), GREY), "the bedtime card: the duckling's first stage is a half-filled ring (%s %s)" % [at(img, dot + Vector2(6, 0)).to_html(false), at(img, dot + Vector2(-6, 0)).to_html(false)])
	await shot("h6_bedtime")
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(0.5)
	img = await grab()
	rows = sleep_card.get(&"_rows")
	for r: Control in rows.get_children():
		if (r.get(&"record") as Dictionary).uid == duck:
			row = r
	dot = row.get_global_transform() * Vector2(134, 32)
	check(sleep_card.get(&"_mode") == 1 and rec(duck).care_days_done == 0 and like(at(img, dot + Vector2(6, 0)), YELLOW) and like(at(img, dot + Vector2(-6, 0)), GREY), "the morning's card shows the same, with nothing earned in the night")
	await shot("h7_morning")
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(1.5)

	# --- For phase 2: the duckling mending, one whose round was finished under the old rules, one part done
	var kit: String = rescue("kitten", false)
	rec(kit).care_days_done = 1
	rec(kit).met_today = 3
	rec(kit).erase("mend_until")
	var owl: String = rescue("owl", false)
	rec(owl).met_today = 2
	rec(owl).erase("mend_until")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)

func _second() -> void:
	var title: Control = find_script(main, "TitleCard")
	check(title != null and title.visible, "a saved game opens behind the title card")
	await click((title.get(&"_continue") as Control).get_global_rect().get_center())
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var hog: Dictionary = healing_of("duckling")
	var kit: Dictionary = healing_of("kitten")
	var owl: Dictionary = healing_of("owl")
	var bunny: Dictionary = {}
	for record: Dictionary in (state.get(&"animals") as Dictionary).values():
		if record.species_id == "bunny":
			bunny = record
	check(bunny.get("status", "") == "ready" and bunny.care_days_done == 2, "the ready bunny is still ready")
	var left: float = float(hog.get("mend_until", 0.0)) - now()
	check(left > MEND / 2.0 - 8.0 and left <= MEND / 2.0 and hog.care_days_done == 0, "the mending duckling's wait is saved (%.0f s left)" % left)
	check(kit.care_days_done == 1 and absf(float(kit.get("mend_until", 0.0)) - now() - MEND) < 5.0, "a round finished under the old rules starts a full wait, its care days kept as stages (%.0f s left)" % (float(kit.get("mend_until", 0.0)) - now()))
	check(owl.met_today == 2 and not float(owl.get("mend_until", 0.0)) > 0.0 and owl.care_days_done == 0, "a round part done is kept as it was")
	var who: Node2D = resident(hog.uid)
	check(who != null, "the duckling is at the sanctuary")
	await stand_by(who)
	await wait(1.0)
	await stand_by(who)
	var img: Image = await grab()
	var m: Vector2 = mark_of(who)
	var z: float = zoom_of(who)
	check(like(at(img, m + Vector2(4.5 * z, -1.5 * z)), YELLOW) and like(at(img, m + Vector2(-4.5 * z, 0)), GREY), "on the screen: its ring is there, about half filled (%s %s)" % [at(img, m + Vector2(4.5 * z, -1.5 * z)).to_html(false), at(img, m + Vector2(-4.5 * z, 0)).to_html(false)])
	await shot("h8_loaded")
	await skip(left + 1.0)
	check(hog.care_days_done == 1 and kit.care_days_done == 1 and advanced == [hog.uid], "its stage ends on time, and the kitten's has not")
