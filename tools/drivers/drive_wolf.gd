extends SceneTree
## Phase 2's third slice: the wolf at dusk and the food lure. See
## tools/README.md for what it checks.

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
	# By daylight: the dusk's light changes every colour on the screen.
	var late: float = clock.get(&"day_seconds")
	clock.set(&"day_seconds", 100.0)
	await wait(0.15)
	var seen: Image = await screen()
	clock.set(&"day_seconds", late)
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

func next_morning() -> void:
	state.set(&"day", int(state.get(&"day")) + 1)
	clock.set(&"day_seconds", 0.0)
	events.emit_signal(&"day_ended", state.get(&"day"))
	await wait(0.3)

func is_wolf(b: Node2D) -> bool:
	return b != null and (b.get_script() as Script).get_global_name() == "Wolf"

func lures() -> Array[Node2D]:
	return group(&"lure")

## Bring a dusk on: just before it, and let it begin.
func dusk_begins() -> void:
	clock.set(&"day_seconds", float(clock.get(&"DUSK_AT")) - 0.4)
	await wait(1.0)

## The wolf that has howled walks out now, with the player on the land.
func wolf_out(yard: Vector2) -> Node2D:
	await stand(yard)
	state.set(&"wolf_howled", float(state.get(&"play_seconds")) - 30.0)
	await until(func() -> bool: return bear() != null, 3.0)
	return bear()

func put(b: Node2D, world: Vector2) -> void:
	b.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", world)))
	b.call(&"_head_for_food")

func note_says(note: Control, words: String, longest: float = 12.0) -> bool:
	await until(func() -> bool: return note.get(&"text") == words, longest)
	return note.get(&"text") == words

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
	var map: Control = hud_card("MiniMap")
	var played: float = state.get(&"play_seconds")
	var due: float = state.get(&"wolf_due")
	if phase == "2":
		check(state.get(&"wolf_visits") == 4 and state.get(&"wolf_warned") and absf(due - played - 600.0) < 5.0 and not state.get(&"wolf_about"), "after a relaunch the wolf's visits and its first howl are back, and a save made in the middle of a visit may have the next from 10 minutes of play on (%d s)" % int(due - played))
		check(state.get(&"eggs") == 3 and state.get(&"lures_out") == 0, "and the two eggs that lay as lures at the save are back in the bag with the one that was there (%d)" % state.get(&"eggs"))
		# A save from before wolves, with a bear already faced.
		var data: Dictionary = state.call(&"to_save")
		data.erase("wolf_due")
		data.erase("wolf_visits")
		data.erase("wolf_warned")
		state.call(&"load_save", data)
		due = state.get(&"wolf_due")
		played = state.get(&"play_seconds")
		check(absf(due - played - 600.0) < 1.0 and state.get(&"wolf_visits") == 0 and not state.get(&"wolf_warned"), "a save from before wolves that has faced a bear may have one from 10 minutes of play on")
		data.erase("wolf_due")
		data["bear_visits"] = 0
		data["bear_warned"] = false
		data.erase("bear_due")
		data["attacks_defended"] = 0
		state.call(&"load_save", data)
		check(state.get(&"wolf_due") < 0.0, "and one that has faced no bear has none on its way")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var bang: BaseButton = bar.get(&"bang_button")
	var lay: BaseButton = bar.get(&"throw_button")
	check(due < 0.0 and state.get(&"wolf_visits") == 0 and not state.get(&"wolf_about"), "a new game has no wolf on its way")
	var rings: Array[int] = []
	for turned: int in [0, 1, 2, 3, 4, 6, 20]:
		state.set(&"attacks_defended", turned)
		rings.append(state.call(&"wolf_ring"))
	state.set(&"attacks_defended", 0)
	check(rings == [4, 4, 5, 5, 6, 6, 6], "the wolf's ring: four parts, one more for every two predators turned away, six at most (%s)" % str(rings))
	# Phase 2, past the bear's first warning, with the shovel.
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"carrots", 30)
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	var away: Vector2 = yard + Vector2(40.0 * CELL, 0)
	await stand(away)
	# The first bear visit over: a wolf may come from 10 minutes of play on.
	state.call(&"call_bear")
	await wait(0.3)
	warning.call(&"close")
	state.set(&"bear_out", true)
	state.call(&"bear_left", false)
	played = state.get(&"play_seconds")
	due = state.get(&"wolf_due")
	check(absf(due - played - 600.0) < 1.0, "when the first bear's visit is over a wolf may come from 10 minutes of play on")
	state.set(&"bear_due", played + 99999.0)
	# No coop: no wolf, however due.
	state.set(&"play_seconds", due + 1.0)
	await dusk_begins()
	check(not state.get(&"wolf_about") and float(state.get(&"wolf_due")) == due, "with no coop built a dusk brings no wolf")
	await next_morning()
	# A coop, and eggs lying at it.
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
	check(coop != null and coop.call(&"eggs") == 4, "with four eggs lying at it after two mornings (%d)" % (coop.call(&"eggs") if coop else -1))
	# Two animals in care and a pal along.
	var cared: Array[String] = []
	for id: String in ["bunny", "kitten"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(640, 600))
		cared.append(uid)
	var pal_uid: String = state.call(&"add_rescued", state.call(&"species_by_id", "owl"))
	sanc.call(&"welcome", rec(pal_uid), sanc.position + Vector2(400, 300))
	rec(pal_uid).needs_today = []
	rec(pal_uid).status = "ready"
	await wait(4.0)
	check(state.call(&"keep_as_pal", pal_uid), "kept a pal")
	await wait(1.5)
	var along: Node2D = of(pal_uid, &"pal")
	await stand(away)
	# A dusk before its time, by day when due, and with a bear about: no wolf.
	state.set(&"wolf_due", float(state.get(&"play_seconds")) + 300.0)
	await dusk_begins()
	check(not state.get(&"wolf_about"), "a dusk before its time brings no wolf")
	await next_morning()
	state.set(&"wolf_due", float(state.get(&"play_seconds")) - 1.0)
	clock.set(&"day_seconds", 100.0)
	await wait(0.6)
	check(not state.get(&"wolf_about"), "by day, with its time come, it does not come")
	state.call(&"call_bear")
	await dusk_begins()
	check(not state.get(&"wolf_about") and float(state.get(&"wolf_due")) >= 0.0 and state.get(&"bear_about"), "a bear still about at dusk puts the wolf off")
	state.set(&"bear_out", true)
	state.call(&"bear_left", false)
	state.set(&"bear_due", float(state.get(&"play_seconds")) + 99999.0)
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 30.0)
	await wait(0.6)
	check(not state.get(&"wolf_about"), "nor does it come in the middle of the night")
	await next_morning()
	# The first howl: the card.
	await dusk_begins()
	check(state.get(&"wolf_about") and state.get(&"bear_about") and not state.get(&"bear_out") and float(state.get(&"wolf_due")) < 0.0, "as a dusk begins, its time come, a wolf howls")
	check(warning.get(&"showing") and warning.get(&"wolf") and not player.get(&"input_enabled"), "the first howl shows its card, and the player is held still")
	var seen: Image = await screen()
	var panel: Rect2 = warning.call(&"panel_rect")
	var grey: int = 0
	for y: int in range(int(panel.position.y) + 118, int(panel.position.y) + 244, 2):
		for x: int in range(int(panel.position.x) + 31, int(panel.position.x) + 190, 2):
			var c: Color = seen.get_pixel(x, y)
			if absf(c.r - c.b) < 0.12 and c.r < 0.5:
				grey += 1
	check(near(seen.get_pixelv(Vector2i(panel.position) + Vector2i(330, 20)), Color("fffaf0")) and grey > 400, "on the screen: the card, with the wolf's dark grey picture on it (%d samples)" % grey)
	await shot("w1_card")
	await click(center(warning.get(&"_done")))
	await wait(0.3)
	check(not warning.get(&"showing") and player.get(&"input_enabled"), "its tick puts it away")
	# From the howl, outdoors: Bang and Lay food, before the wolf is out.
	await wait(0.3)
	check(bar.get(&"_bear_row").visible and lay.get(&"icon") == &"lure" and bear() == null, "from the howl the two buttons show, the second as Lay food, with no wolf out yet")
	check(lay.disabled and bang.disabled, "with no egg in the bag Lay food is faded, and Bang with no wolf to hear it")
	seen = await screen()
	var shell: Color = seen.get_pixelv(Vector2i(center(lay)) + Vector2i(0, 4))
	check(near(shell, Color("f3d3a6"), 0.2), "on the screen: an egg on the second button (%s)" % shell.to_html(false))
	await shot("w2_buttons")
	state.set(&"eggs", 5)
	await stand(yard)
	await wait(1.0)
	check(bear() == null and not state.get(&"bear_out"), "at the sanctuary the wolf does not walk out at once: there is time to lay food")
	# Laying food: an egg at the player's feet, three at most.
	await until(func() -> bool: return player.call(&"can_lay"), 3.0)
	await click(center(lay))
	await wait(0.8)
	check(lures().size() == 1 and state.get(&"eggs") == 4 and state.get(&"lures_out") == 1 and lures()[0].position.distance_to(player.position) < 12.0, "Lay food puts an egg from the bag on the ground at the player's feet")
	var first: Node2D = lures()[0]
	await stand(yard + Vector2(2.0 * CELL, 0))
	seen = await screen()
	shell = seen.get_pixelv(Vector2i(on_screen(first.position + Vector2(0, -10))))
	check(near(shell, Color("f3d3a6").lerp(Color("f3d3a6") * clock.call(&"light"), 1.0), 0.25), "on the screen: the egg lying there (%s)" % shell.to_html(false))
	await shot("w3_lure")
	for i: int in 2:
		await until(func() -> bool: return player.call(&"can_lay"), 3.0)
		await click(center(lay))
		await wait(0.6)
		await stand(yard + Vector2((3.0 + i) * CELL, 0))
	await until(func() -> bool: return player.get(&"_action_lock") <= 0.0, 3.0)
	await wait(1.6)
	check(lures().size() == 3 and state.get(&"eggs") == 2 and not player.call(&"can_lay") and lay.disabled, "three lures may lie at once and no more")
	# For the first visit, no lures: take them back.
	for lure: Node2D in lures():
		lure.call(&"eaten")
	state.set(&"eggs", 0)
	state.set(&"lures_out", 0)
	await wait(0.3)
	# The wolf walks out, in line with the coop; those in care keep to beds.
	along.call(&"set_along", true)
	var w: Node2D = await wolf_out(yard)
	check(is_wolf(w) and w.get(&"ring") == 4 and float(w.get(&"nerve")) == 4.0 and state.get(&"bear_out"), "twenty seconds after the howl the wolf walks out, its ring of four whole")
	if not is_wolf(w):
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	var den: Vector2 = island.call(&"cell_to_world", sanc.call(&"den_cell"))
	check(absf(den.x - coop.global_position.x) < 2.5 * CELL and den.y < coop.global_position.y, "out of the woods above the land, in line with the coop (%d px off)" % int(absf(den.x - coop.global_position.x)))
	check(absf((w.call(&"drawn_size") as Vector2).y - 78.0) < 0.01, "it stands 78 tall")
	await wait(3.0)
	var all_scared: bool = true
	for uid: String in cared:
		all_scared = all_scared and of(uid, &"resident").call(&"is_scared")
	check(all_scared, "the animals in care outside are scared, as of a bear")
	check(not w.call(&"throw_carrot", player.position) and not w.get(&"has_carrot"), "a wolf takes no carrot")
	# The mini-map's mark: a grey wolf's head.
	await stand(away)
	seen = await screen()
	var mark: Color = seen.get_pixelv(Vector2i(((map.call(&"marker_at", w.position) as Vector2) + Vector2(4, -1)).round()))
	check(near(mark, Color("8c8fa3"), 0.2), "on the screen: the mini-map marks it with a grey head (%s)" % mark.to_html(false))
	await shot("w4_map")
	# Scared off: four bangs empty a ring of four, a pal near adding nothing
	# (since the Call button; see drive_call).
	await stand(yard)
	put(w, yard + Vector2(4.0 * CELL, 0))
	await bang_at(w, bang, along)
	check(float(w.get(&"nerve")) == 3.0, "a bang with a pal near takes one whole part (%.2f left)" % float(w.get(&"nerve")))
	var before: Vector2 = w.position
	await wait(1.2)
	var read: Array[int] = await dots(w)
	check(read == [3, 0, 1], "on the screen: three dots whole, one empty (%s)" % str(read))
	await shot("w5_ring")
	await bang_at(w, bang, along)
	await bang_at(w, bang, along)
	await bang_at(w, bang, along)
	check(w.get(&"turned_away") and not w.call(&"is_about") and not w.get(&"fed"), "four bangs and it turns and runs")
	var tokens: int = state.get(&"tokens")
	await until(func() -> bool: return not state.get(&"bear_about"), 30.0)
	played = state.get(&"play_seconds")
	due = state.get(&"wolf_due")
	check(state.get(&"attacks_defended") == 1 and state.get(&"tokens") == tokens + 3 and state.get(&"wolf_visits") == 1 and not state.get(&"wolf_about"), "a wolf scared off counts as an attack defended and pays 3 Heart Tokens")
	check(due - played > 1190.0 and due - played < 1810.0, "the next may come from 20 to 30 minutes of play on (%d s)" % int(due - played))
	check(await note_says(note, "The wolf ran off · 1 of 2 · +3 Heart Tokens · +2 points"), "and the note says so ('%s')" % note.get(&"text"))
	await wait(0.5)
	check(not of(cared[0], &"resident").call(&"is_scared"), "and nobody is scared any more")
	along.call(&"set_along", false)
	await wait(6.0)
	# A later howl: a note. Fed with two lures laid away from the coop.
	state.call(&"call_wolf")
	check(await note_says(note, "A wolf is howling") and note.get(&"alert") and not warning.get(&"showing") and player.get(&"input_enabled"), "a later howl is a note, with no card ('%s')" % note.get(&"text"))
	state.set(&"eggs", 3)
	var feed: Vector2 = yard + Vector2(3.0 * CELL, 0)
	for i: int in 2:
		await stand(feed + Vector2(i * 2.0 * CELL, 0))
		await until(func() -> bool: return player.call(&"can_lay"), 3.0)
		await click(center(lay))
		await wait(0.8)
	check(lures().size() == 2 and not lures()[0].call(&"by_a_coop") and not lures()[1].call(&"by_a_coop"), "two lures laid well away from the coop")
	w = await wolf_out(yard)
	put(w, feed + Vector2(0, -4.0 * CELL))
	await stand(yard + Vector2(-7.0 * CELL, 0))
	await until(func() -> bool: return w.get(&"eating") == &"lure", 12.0)
	check(w.get(&"eating") == &"lure" and float(w.get(&"nerve")) == 4.0, "a wolf that smells a lure goes to it and eats, its ring still whole")
	await shot("w6_eating")
	await until(func() -> bool: return lures().size() == 1, 8.0)
	check(lures().size() == 1 and float(w.get(&"nerve")) == 2.0, "the lure eaten takes two parts of its ring (%.2f left)" % float(w.get(&"nerve")))
	await wait(0.3)
	if w.is_inside_tree() and w.call(&"is_about"):
		await stand(w.position + Vector2(-7.5 * CELL, 0))
		read = await dots(w)
		check(read == [2, 0, 2], "on the screen: two dots whole and two empty (%s)" % str(read))
	tokens = state.get(&"tokens")
	await until(func() -> bool: return w.get(&"fed"), 14.0)
	check(w.get(&"fed") and w.get(&"turned_away") and lures().is_empty() and state.get(&"lures_out") == 0, "the second sends it home fed")
	await until(func() -> bool: return not state.get(&"bear_about"), 40.0)
	check(state.get(&"attacks_defended") == 2 and state.get(&"tokens") == tokens + 3 and state.get(&"wolf_visits") == 2 and state.get(&"eggs") == 1, "a wolf sent home fed counts and pays the same, and the eggs it ate are gone from the bag")
	check(await note_says(note, "Defend the sanctuary from 2 attacks"), "the second attack defended ticks the Journey page's row ('%s')" % note.get(&"text"))
	check(await note_says(note, "The wolf went home fed · +3 Heart Tokens · +2 points"), "and then the note for the wolf ('%s')" % note.get(&"text"))
	check(coop.call(&"eggs") == 6, "the six eggs lying at the coop by now were never touched (%d)" % coop.call(&"eggs"))
	await wait(5.0)
	# Nobody comes: a lure by the coop is eaten for nothing, three eggs are
	# taken, and a lure it never smelt goes back into the bag.
	state.call(&"call_wolf")
	state.set(&"eggs", 2)
	await stand(coop.global_position + Vector2(1.5 * CELL, 1.0 * CELL))
	await until(func() -> bool: return player.call(&"can_lay"), 3.0)
	await click(center(lay))
	await wait(0.8)
	var by_coop: Node2D = lures()[0]
	await stand(yard + Vector2(10.0 * CELL, 0))
	await until(func() -> bool: return player.call(&"can_lay"), 3.0)
	await click(center(lay))
	await wait(0.8)
	check(lures().size() == 2 and by_coop.call(&"by_a_coop") and state.get(&"eggs") == 0, "a lure laid by the coop, and one far off")
	w = await wolf_out(yard)
	check(w.get(&"ring") == 5, "after two turned away its ring has five parts")
	put(w, coop.global_position + Vector2(0, -4.0 * CELL))
	await stand(yard + Vector2(-9.0 * CELL, 5.0 * CELL))
	await until(func() -> bool: return w.get(&"eating") == &"eggs", 20.0)
	check(w.get(&"eating") == &"eggs" and float(w.get(&"nerve")) == 5.0 and (not is_instance_valid(by_coop) or by_coop.is_queued_for_deletion()), "it eats the lure by the coop, which takes nothing from its ring, and goes on to the eggs")
	await stand(coop.global_position + Vector2(0, 5.0 * CELL))
	await shot("w7_at_the_coop")
	await stand(yard + Vector2(-9.0 * CELL, 5.0 * CELL))
	tokens = state.get(&"tokens")
	await until(func() -> bool: return not w.call(&"is_about"), 8.0)
	check(coop.call(&"eggs") == 3 and not w.get(&"turned_away"), "it takes three of the six eggs and leaves (%d left)" % coop.call(&"eggs"))
	await until(func() -> bool: return not state.get(&"bear_about"), 40.0)
	await wait(0.5)
	check(state.get(&"attacks_defended") == 2 and state.get(&"tokens") == tokens and state.get(&"wolf_visits") == 3, "that is not counted and pays nothing")
	check(lures().is_empty() and state.get(&"eggs") == 1 and state.get(&"lures_out") == 0, "and the lure it never ate is back in the bag")
	# No eggs lying: it sniffs at the coop and leaves with nothing.
	state.call(&"collect_eggs", spot)
	check(coop.call(&"eggs") == 0, "the last egg taken in")
	await wait(5.0)
	state.call(&"call_wolf")
	w = await wolf_out(yard)
	put(w, coop.global_position + Vector2(0, -3.0 * CELL))
	await stand(yard + Vector2(-9.0 * CELL, 5.0 * CELL))
	await until(func() -> bool: return w.get(&"eating") != &"", 15.0)
	check(w.get(&"eating") == &"sniff", "with no eggs lying it sniffs at the coop")
	await until(func() -> bool: return not state.get(&"bear_about"), 40.0)
	check(state.get(&"wolf_visits") == 4 and state.get(&"attacks_defended") == 2, "and leaves with nothing, not counted")
	# At night: how it shows in the dark (a picture to look at).
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 120.0)
	state.call(&"call_wolf")
	w = await wolf_out(yard)
	put(w, yard + Vector2(3.0 * CELL, 0))
	await stand_by(w, 2.5)
	await wait(0.5)
	await shot("w8_night")
	# A morning ends its visit, walked out or not; lures come back.
	state.set(&"eggs", 3)
	await stand(yard + Vector2(-9.0 * CELL, 3.0 * CELL))
	for i: int in 2:
		await until(func() -> bool: return player.call(&"can_lay"), 3.0)
		await click(center(lay))
		await wait(0.8)
		await stand(yard + Vector2(-9.0 * CELL, 5.0 * CELL))
	check(state.get(&"eggs") == 1 and state.get(&"lures_out") == 2, "two lures out and one egg in the bag")
	check((state.call(&"to_save") as Dictionary).eggs == 3, "a save counts the eggs lying as lures with those in the bag")
	main.call(&"save_game")
	await wait(0.2)
	state.call(&"end_bear_visit")
	w.queue_free()
	await wait(0.4)
	played = state.get(&"play_seconds")
	due = state.get(&"wolf_due")
	check(not state.get(&"wolf_about") and not state.get(&"bear_about") and state.get(&"wolf_visits") == 5 and due - played > 1190.0, "a morning ends the wolf's visit, and the next may come later")
	check(state.get(&"eggs") == 3 and state.get(&"lures_out") == 0 and lures().is_empty(), "and the lures are back in the bag")
	print("FAILS %d" % fails)
	quit(fails)
