extends SceneTree
## Phase 2's second slice: the bell, the pals, the reward and the bear's
## return. The ring's parts as bears are turned away (six, one more for every
## two, nine at most). A bear after the first comes with a note at the top of
## the screen and no card. While it is out the animals in care outside keep to
## their beds, scared, and cannot be cared for; a pal at home keeps to its
## cushion. The bell by the barn's doors then also sends hens and chicks into
## the coop, and the animals it calls into the barn are calm. A pal along and
## near the bear adds nothing to a bang since the Call button (drive_call):
## six bangs empty a ring of six.
## Turning it away pays 3 Heart Tokens, said in its note. The hens come out
## when it has gone. The next comes by itself: 15 minutes of play after the
## first visit ends, 30 to 45 after a later one, by day only. A ring of seven
## after two turned away (read from the screen). PHASE=2: the visits and the
## time the next is due are saved, and a save from before bears came back has
## one due in 15 minutes.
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

## The ring's dots read from the screen: [whole, partly gone, empty], or [] if
## one reads as nothing known. A part partly gone is orange at its middle and
## the empty dot's cream five pixels out.
func dots(b: Node2D) -> Array[int]:
	var seen: Image = await screen()
	var found: Array[int] = [0, 0, 0]
	for i: int in int(b.get(&"ring")):
		var at: Vector2i = Vector2i(on_screen(b.position + (b.call(&"pip_at", i) as Vector2)))
		if not Rect2i(6, 0, 1268, 720).has_point(at):
			return []
		var mid: Color = seen.get_pixelv(at)
		var edge: Color = seen.get_pixelv(at + Vector2i(5, 0))
		if near(mid, ORANGE) and near(edge, CREAM):
			found[1] += 1
		elif near(mid, ORANGE):
			found[0] += 1
		elif near(mid, CREAM):
			found[2] += 1
		else:
			print("dot %d reads %s %s" % [i, mid.to_html(), edge.to_html()])
			return []
	return found

## The screen with the pals out of the picture: a duckling's coat can be the
## yellow of a chick's down.
func screen_without_pals() -> Image:
	for pal: Node2D in group(&"pal"):
		pal.visible = false
	await wait(0.1)
	var seen: Image = await screen()
	for pal: Node2D in group(&"pal"):
		pal.visible = true
	return seen

## How many pixels of a chick's down show round a place on the screen.
func down(seen: Image, at: Vector2, reach: float) -> int:
	var count: int = 0
	for y: int in range(int(at.y - reach), int(at.y + reach)):
		for x: int in range(int(at.x - reach), int(at.x + reach)):
			if x < 0 or y < 0 or x >= seen.get_width() or y >= seen.get_height():
				continue
			var c: Color = seen.get_pixel(x, y)
			if c.r > 0.9 and c.g > 0.75 and c.g < 0.92 and c.b > 0.2 and c.b < 0.4:
				count += 1
	return count

func next_morning() -> void:
	state.set(&"day", int(state.get(&"day")) + 1)
	clock.set(&"day_seconds", 0.0)
	events.emit_signal(&"day_ended", state.get(&"day"))
	await wait(0.3)

func hens_all_in() -> bool:
	for hen: Node2D in group(&"hen"):
		if not hen.get(&"inside"):
			return false
	return true

func all_in_barn(uids: Array[String]) -> bool:
	for uid: String in uids:
		if not of(uid, &"resident").call(&"is_inside"):
			return false
	return true

func bang_at(b: Node2D, button: BaseButton, pal: Node2D) -> void:
	await stand_by(b, 2.5)
	await until(func() -> bool: return player.call(&"can_bang") and (pal == null or b.call(&"in_reach", pal.position)), 6.0)
	await click(center(button))
	await wait(0.3)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var note: Control = hud_card("JourneyNote")
	var warning: Control = hud_card("BearWarning")
	var bar: Control = hud_card("ActionBar")
	if phase == "2":
		var due: float = state.get(&"bear_due")
		var played: float = state.get(&"play_seconds")
		check(state.get(&"bear_visits") == 3 and due > played + 1700.0 and due < played + 2710.0 and not state.get(&"bear_about"), "after a relaunch the three visits and the time the next bear is due are back (%d s off)" % int(due - played))
		check(state.get(&"attacks_defended") == 2 and state.call(&"bear_ring") == 7, "and the two bears turned away, so the next ring is seven")
		# A save from before bears came back: warned, with nothing due.
		var data: Dictionary = state.call(&"to_save")
		data.erase("bear_due")
		data.erase("bear_visits")
		state.call(&"load_save", data)
		due = state.get(&"bear_due")
		played = state.get(&"play_seconds")
		check(absf(due - played - 900.0) < 1.0 and state.get(&"bear_visits") == 1, "a save from before bears came back has one due in 15 minutes of play")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var bang: BaseButton = bar.get(&"bang_button")
	check(state.get(&"bear_due") < 0.0 and state.get(&"bear_visits") == 0, "a new game has no bear on its way")
	# The ring grows as bears are turned away.
	var rings: Array[int] = []
	for turned: int in [0, 1, 2, 3, 4, 6, 7, 20]:
		state.set(&"attacks_defended", turned)
		rings.append(state.call(&"bear_ring"))
	state.set(&"attacks_defended", 0)
	check(rings == [6, 6, 7, 7, 8, 9, 9, 9], "the ring: six parts, one more for every two bears turned away, nine at most (%s)" % str(rings))
	# Phase 2, past the first warning, with the shovel.
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"carrots", 30)
	# A coop with chicks, three animals in care, a pal at home and one along.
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
	check(coop != null and group(&"hen").size() == 2 and group(&"chick").size() == 3, "with two hens and three chicks, and it is in the coops' group")
	var cared: Array[String] = []
	for id: String in ["bunny", "kitten", "fox"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(640, 600))
		cared.append(uid)
	var pal_uids: Array[String] = []
	for id: String in ["duckling", "owl"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		pal_uids.append(uid)
	await wait(4.0)
	for uid: String in pal_uids:
		check(state.call(&"keep_as_pal", uid), "kept a pal")
	await wait(1.5)
	var along: Node2D = of(pal_uids[0], &"pal")
	var at_home: Node2D = of(pal_uids[1], &"pal")
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	await stand(yard + Vector2(40.0 * CELL, 0))
	along.call(&"set_along", true)
	await wait(1.0)
	check(along.get(&"mode") == 1 and at_home.get(&"mode") == 0, "one pal is along and one at home")
	# One animal in care has wandered from its bed, and one is hungry.
	var homes: Dictionary = {}
	for uid: String in cared:
		var r: Node2D = of(uid, &"resident")
		homes[uid] = r.get(&"_home")
	var strayed: Node2D = of(cared[0], &"resident")
	strayed.position += Vector2(150, 40)
	rec(cared[1]).needs_today = ["hungry"]
	at_home.position = (at_home.get(&"_home") as Vector2) + Vector2(90, 30)
	# A bear after the first: a note, not the card.
	var tokens: int = state.get(&"tokens")
	state.call(&"call_bear")
	await wait(0.6)
	var seen: Image = await screen()
	var box: Rect2 = note.call(&"note_rect")
	var mark: Color = seen.get_pixelv(Vector2i((box.position + Vector2(32 - 9, 28)).round()))
	check(state.get(&"bear_about") and not warning.get(&"showing") and player.get(&"input_enabled") and note.get(&"text") == "A bear is in the woods" and note.get(&"alert"), "a bear after the first comes with a note, no card, and the player free to walk ('%s')" % note.get(&"text"))
	check(near(mark, Color("8a5a34")) and near(seen.get_pixelv(Vector2i((box.position + Vector2(box.size.x - 20, 28)).round())), Color("fffaf0")), "on the screen: the note, with a brown mark where a tick would be (%s)" % mark.to_html(false))
	await shot("c1_note")
	check(bear() == null and of(cared[0], &"resident").call(&"is_scared") == false, "the bear waits in the woods while the player is away, and nobody is scared yet")
	# At the sanctuary it walks out; those outside keep to their beds.
	await stand(yard)
	await until(func() -> bool: return bear() != null, 3.0)
	var b: Node2D = bear()
	check(b != null and b.get(&"ring") == 6 and b.get(&"nerve") == 6.0, "at the sanctuary the bear walks out, its ring of six whole")
	if b == null:
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	await wait(3.0)
	var all_scared: bool = true
	var on_beds: bool = true
	for uid: String in cared:
		var r: Node2D = of(uid, &"resident")
		all_scared = all_scared and r.call(&"is_scared")
		on_beds = on_beds and r.position.distance_to(homes[uid]) < 6.0
	check(all_scared and on_beds, "the animals in care outside are scared and on their beds, the one that had wandered too")
	var hungry: Node2D = of(cared[1], &"resident")
	hungry.call(&"interact", player)
	await wait(2.2)
	check(rec(cared[1]).needs_today == ["hungry"], "a scared animal cannot be cared for: it is still hungry after a tap")
	check(at_home.position.distance_to(at_home.get(&"_home")) < 6.0, "the pal at home is back on its cushion")
	await wait(3.0)
	check(at_home.position.distance_to(at_home.get(&"_home")) < 6.0 and strayed.position.distance_to(homes[cared[0]]) < 6.0, "and three seconds on nobody has left their place")
	await stand(hungry.position + Vector2(120, 60))
	await shot("c2_scared")
	# The hens are out until the bell is rung.
	await stand(coop.global_position + Vector2(0, 150))
	await wait(0.5)
	var hens_out: bool = true
	for hen: Node2D in group(&"hen"):
		hens_out = hens_out and hen.visible and not hen.get(&"inside") and not hen.get(&"sheltered")
	seen = await screen_without_pals()
	var down_before: int = down(seen, on_screen(coop.global_position), 260.0)
	check(hens_out and down_before > 20, "before the bell the hens and chicks are out (on the screen: %d pixels of down)" % down_before)
	await shot("c3_hens_out")
	check(sanc.call(&"ring_bell", false) == 3, "the bell by the barn's doors calls the three in care")
	await until(hens_all_in, 10.0)
	await wait(0.4)
	var hens_in: bool = true
	for hen: Node2D in group(&"hen"):
		hens_in = hens_in and not hen.visible and hen.get(&"inside") and hen.get(&"sheltered")
	var chicks_in: bool = true
	for chick: Node2D in group(&"chick"):
		chicks_in = chicks_in and not chick.visible and chick.get(&"inside")
	seen = await screen_without_pals()
	var down_after: int = down(seen, on_screen(coop.global_position), 260.0)
	check(hens_in and chicks_in and down_after < 5, "and sends the hens and chicks into the coop (on the screen: %d pixels of down)" % down_after)
	await shot("c4_hens_in")
	await until(all_in_barn.bind(cared), 10.0)
	var calm: bool = true
	for uid: String in cared:
		var r: Node2D = of(uid, &"resident")
		calm = calm and r.call(&"is_inside") and not r.call(&"is_scared")
	check(calm, "the three are in the barn, and calm there")
	await wait(1.0)
	hungry.call(&"interact", player)
	await wait(2.4)
	check(not (rec(cared[1]).needs_today as Array).has("hungry"), "in the barn the hungry one is fed as usual")
	# A pal along hops with a bang and adds nothing to it (since the Call
	# button: what a pal takes, it takes by charging; see drive_call).
	b.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", yard + Vector2(4.0 * CELL, 0))))
	b.call(&"_head_for_food")
	await bang_at(b, bang, along)
	check(float(b.get(&"nerve")) == 5.0, "with a pal near, a bang still takes one whole part (%.2f left)" % float(b.get(&"nerve")))
	var read: Array[int] = await dots(b)
	check(read == [5, 0, 1], "on the screen: five dots whole, one empty (%s)" % str(read))
	await shot("c5_pal_bang")
	var bangs: int = 1
	while b.get(&"state") != 4 and bangs < 8:
		await bang_at(b, bang, along)
		bangs += 1
	check(bangs == 6 and b.get(&"state") == 4, "six bangs empty a ring of six, pal or no pal, and the bear runs (%d)" % bangs)
	await until(func() -> bool: return bear() == null, 15.0)
	await wait(0.4)
	check(state.get(&"attacks_defended") == 1 and state.get(&"tokens") == tokens + 3, "turned away: one attack defended and 3 Heart Tokens paid")
	check(note.get(&"text") == "The bear ran off · 1 of 2 · +3 Heart Tokens · +2 points" and not note.get(&"alert"), "and its note says so ('%s')" % note.get(&"text"))
	seen = await screen()
	box = note.call(&"note_rect")
	check(Rect2(0, 0, 1280, 720).encloses(box) and near(seen.get_pixelv(Vector2i((box.position + Vector2(box.size.x - 20, 28)).round())), Color("fffaf0")), "on the screen: the note, whole")
	await shot("c6_reward")
	var due: float = state.get(&"bear_due")
	var played: float = state.get(&"play_seconds")
	check(state.get(&"bear_visits") == 1 and due - played > 890.0 and due - played <= 900.0, "the first visit over, the next bear is due in 15 minutes of play (%d s)" % int(due - played))
	# The hens come out; the animals in the barn wait for their bell.
	await stand(coop.global_position + Vector2(0, 150))
	await wait(1.5)
	hens_out = true
	for hen: Node2D in group(&"hen"):
		hens_out = hens_out and hen.visible and not hen.get(&"inside") and not hen.get(&"sheltered")
	seen = await screen_without_pals()
	check(hens_out and down(seen, on_screen(coop.global_position), 260.0) > 20, "with the bear gone the hens and chicks are out again")
	check(of(cared[0], &"resident").call(&"is_inside"), "the animals in the barn stay until their bell")
	sanc.call(&"ring_bell", true)
	await until(func() -> bool: return not of(cared[0], &"resident").call(&"is_inside"), 10.0)
	await wait(1.5)
	check(not of(cared[0], &"resident").call(&"is_scared") and not of(cared[0], &"resident").call(&"is_inside"), "and come out to their beds unafraid")
	# With no bear about the bell leaves the hens alone.
	sanc.call(&"ring_bell", false)
	await wait(0.6)
	hens_out = true
	for hen: Node2D in group(&"hen"):
		hens_out = hens_out and hen.visible and not hen.get(&"sheltered")
	check(hens_out, "with no bear about the bell leaves the hens alone")
	sanc.call(&"ring_bell", true)
	# The next comes by itself when its time has come, by day.
	await stand(yard + Vector2(40.0 * CELL, 0))
	state.set(&"play_seconds", float(state.get(&"bear_due")) - 0.6)
	await wait(0.3)
	check(not state.get(&"bear_about"), "not before its time")
	await wait(0.8)
	await wait(0.3)
	check(state.get(&"bear_about") and state.get(&"bear_due") < 0.0 and not warning.get(&"showing"), "then a bear is about by itself, with no card")
	# It leaves without being scared: nothing paid, and the next in 30 to 45 minutes.
	await stand(yard)
	await until(func() -> bool: return bear() != null, 3.0)
	b = bear()
	b.position = (island.call(&"cell_to_world", sanc.call(&"den_cell")) as Vector2) + Vector2(0, 2.0 * CELL)
	b.call(&"_go_home", false)
	await until(func() -> bool: return bear() == null, 15.0)
	due = state.get(&"bear_due")
	played = state.get(&"play_seconds")
	check(state.get(&"bear_visits") == 2 and state.get(&"attacks_defended") == 1 and state.get(&"tokens") == tokens + 3, "a bear that leaves by itself is a visit over, not counted and not paid")
	check(due - played >= 1799.0 and due - played <= 2700.0, "and the next is due in 30 to 45 minutes of play (%d s)" % int(due - played))
	# Due at dusk, it waits for the morning. (No wolf in this driver: one
	# would howl as this dusk begins, the first bear's visit long over.)
	state.set(&"wolf_due", -1.0)
	await stand(yard + Vector2(40.0 * CELL, 0))
	clock.set(&"day_seconds", float(clock.get(&"DUSK_AT")) + 1.0)
	state.set(&"play_seconds", due + 1.0)
	await wait(1.0)
	check(not state.get(&"bear_about"), "one due at dusk does not come")
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 60.0)
	await wait(0.6)
	check(not state.get(&"bear_about"), "nor at night")
	clock.set(&"day_seconds", 10.0)
	await wait(0.6)
	check(state.get(&"bear_about"), "it comes in the morning")
	# Two turned away: a ring of seven. No pal near: a bang takes one part.
	along.call(&"set_along", false)
	state.set(&"attacks_defended", 2)
	await stand(yard)
	await until(func() -> bool: return bear() != null, 3.0)
	b = bear()
	b.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", yard + Vector2(4.0 * CELL, 0))))
	b.call(&"_head_for_food")
	await stand_by(b, 2.5)
	await wait(0.4)
	read = await dots(b)
	check(b.get(&"ring") == 7 and read == [7, 0, 0], "after two turned away the bear's ring has seven parts (on the screen: %s)" % str(read))
	await shot("c7_ring_of_seven")
	await bang_at(b, bang, null)
	check(float(b.get(&"nerve")) == 6.0, "with no pal near a bang takes one part")
	# A morning ends a visit: the next bear is on its way.
	state.call(&"end_bear_visit")
	b.queue_free()
	await wait(0.2)
	due = state.get(&"bear_due")
	played = state.get(&"play_seconds")
	check(state.get(&"bear_visits") == 3 and not state.get(&"bear_about") and due - played >= 1799.0, "a morning ends the visit, and the next bear is due")
	main.call(&"save_game")
	await wait(0.2)
	print("FAILS %d" % fails)
	quit(fails)
