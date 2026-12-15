extends SceneTree
## Phase 2's first slice: one bear visit. Nothing of it in a new game. When
## 'Phase 1 complete!' is put away the warning follows, on the screen, the
## player held still; put away, the shovel glows by the barn doors and the bear
## walks out of the woods above the sanctuary towards the planted bed. Bang and
## Carrot take the action bar's place, Bang faded until the shovel is taken.
## A bang out of range does nothing; in range it takes one part of the ring
## (the dots over its head, read from the screen) and the bear flinches back; the ring fills back a
## part after eight quiet seconds. A carrot lands three cells off on the far
## side from the bed, costs one, and the bear goes and eats it. Six bangs and
## it runs to the woods from behind: one attack defended, a note, the Journey
## page's five rows ('1 of 2'). Left alone it eats the bed's crop and leaves,
## not counted; with no bed planted it sniffs and leaves. A second scared off
## ticks the row. The settings' test button. A morning ends a visit. PHASE=2:
## the shovel, the count and the warning given are saved.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var island: Node2D
var sanc: Node2D
var player: Node2D

const GREEN: Color = Color("4fae5a")
const CREAM: Color = Color("fffaf0")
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

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func near(a: Color, b: Color, by: float = 0.06) -> bool:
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

func props(cls: String) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for n: Node in (island.get(&"entities") as Node).get_children():
		var sc: Script = n.get_script()
		if sc and sc.get_global_name() == cls and not n.is_queued_for_deletion():
			found.append(n as Node2D)
	return found

func bear() -> Node2D:
	var all: Array[Node2D] = props("Bear")
	return all[0] if not all.is_empty() else null

## Where a point of the world is on the screen.
func on_screen(world: Vector2) -> Vector2:
	return (island.get_viewport().get_canvas_transform() * world).round()

func stand(world: Vector2) -> void:
	player.call(&"stop")
	player.position = world
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

## Stand the player a number of cells to the right of the bear.
func stand_by(b: Node2D, cells: float) -> void:
	var cell: Vector2i = island.call(&"nearest_walkable", island.call(&"world_to_cell", b.position + Vector2(cells * CELL, 0)))
	await stand(island.call(&"cell_to_world", cell))

## How many of the ring's parts are drawn filled, read from the screen.
func ring_on_screen(b: Node2D) -> int:
	var seen: Image = await screen()
	var filled: int = 0
	for i: int in int(b.get(&"ring")):
		var at: Vector2i = Vector2i(on_screen(b.position + (b.call(&"pip_at", i) as Vector2)))
		if not Rect2i(0, 0, 1280, 720).has_point(at):
			return -1
		var c: Color = seen.get_pixelv(at)
		if near(c, ORANGE, 0.12):
			filled += 1
		elif not near(c, Color("fff7e8"), 0.12):
			print("dot %d reads %s" % [i, c.to_html()])
			return -1
	return filled

## Whether the bear's fur is drawn where it stands.
func bear_on_screen(b: Node2D) -> bool:
	var seen: Image = await screen()
	var tall: float = (b.call(&"drawn_size") as Vector2).y
	var brown: int = 0
	for dy: int in range(-6, 7, 2):
		for dx: int in range(-6, 7, 2):
			var c: Color = seen.get_pixelv(Vector2i(on_screen(b.position + Vector2(dx, -tall * 0.5 + dy))))
			if c.r > c.g * 1.25 and c.r > c.b * 1.25 and c.r > 0.2:
				brown += 1
	return brown >= 20

func build_bed() -> Vector2i:
	if not (state.get(&"plans") as Array).has(BED):
		(state.get(&"plans") as Array).append(BED)
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	var data: Resource = state.call(&"buildable_by_id", BED)
	var spot: Vector2i = Vector2i(-1, -1)
	for y: int in range(14, 0, -1):
		for x: int in range(8, 0, -1):
			if spot.x < 0 and sanc.call(&"can_build_at", Vector2i(x, y), data):
				spot = Vector2i(x, y)
	sanc.call(&"try_build", BED, spot)
	return spot

## Bring the bear close to what it is after, so a test need not wait its walk.
func hurry(b: Node2D, cells: float) -> void:
	var food: Vector2 = b.call(&"_food_world")
	var cell: Vector2i = island.call(&"nearest_walkable", island.call(&"world_to_cell", food + Vector2(0, -cells * CELL)))
	b.position = island.call(&"cell_to_world", cell)
	b.call(&"_head_for_food")

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var party: Control = hud_card("BuyCelebration")
	var bag: Control = hud_card("BagCard")
	var note: Control = hud_card("JourneyNote")
	var warning: Control = hud_card("BearWarning")
	var bar: Control = hud_card("ActionBar")
	var shovel: Node2D = sanc.get(&"shovel")
	if phase == "2":
		check(state.get(&"has_shovel") and state.get(&"attacks_defended") == 2 and state.get(&"bear_warned"), "after a relaunch the shovel, the two attacks defended and the warning given are back")
		check(not state.get(&"bear_about") and bear() == null and not warning.get(&"showing"), "with no bear about and no warning")
		var title: Control = hud_card("TitleCard")
		if title:
			title.call(&"close") if title.has_method(&"close") else title.queue_free()
		await wait(2.5)
		check(not warning.get(&"showing") and not state.get(&"bear_about"), "and none comes at once")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var bear_row: Control = bar.get(&"_bear_row")
	var bang: BaseButton = bar.get(&"bang_button")
	var throw: BaseButton = bar.get(&"throw_button")
	check(warning != null and shovel != null and not state.get(&"has_shovel") and state.get(&"attacks_defended") == 0, "a new game has no shovel and no attack defended")
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	await stand(yard)
	await wait(2.0)
	check(not shovel.visible and bear() == null and not bear_row.visible and not warning.get(&"showing"), "in phase 1, at the sanctuary: no shovel by the doors, no bear, no bear buttons, no warning")
	# A planted bed for the bear to want, and carrots that are counted.
	var bed: Vector2i = build_bed()
	check(bed.x >= 0 and state.call(&"plant_bed", bed) and state.call(&"bear_bed") == bed, "a planted bed is the one a bear would go for")
	state.set(&"carrots", 30)
	await wait(4.0)
	# Phase 1 completes: the banner, and the warning when it is put away.
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	events.emit_signal(&"journey_reached", &"phase", 3)
	var t: float = 0.0
	while not party.get(&"banner") and t < 5.0:
		await wait(0.1)
		t += 0.1
	check(party.get(&"banner") and not warning.get(&"showing") and bear() == null, "'Phase 1 complete!' is up, with no warning and no bear yet")
	await click(center(party.get(&"_done")))
	await wait(0.5)
	var panel: Rect2 = warning.call(&"panel_rect")
	var seen: Image = await screen()
	check(warning.get(&"showing") and state.get(&"bear_about") and state.get(&"bear_warned") and not player.get(&"input_enabled"), "put away, the warning follows and the player is held still")
	check(near(seen.get_pixelv(Vector2i(panel.position + Vector2(panel.size.x - 40, 100))), CREAM) and Rect2(0, 0, 1280, 720).encloses(panel), "on the screen: its card, whole")
	check(bear() == null, "no bear walks out while the warning is up")
	var map: Control = hud_card("MiniMap")
	check(map.call(&"bear_world") == island.call(&"cell_to_world", sanc.call(&"den_cell")) and map.call(&"shovel_world") == shovel.position, "the mini-map marks the woods the bear will come from, and the shovel")
	await shot("b1_warning")
	await click(center(warning.get(&"_done")))
	await wait(0.6)
	check(not warning.get(&"showing") and player.get(&"input_enabled"), "its tick puts it away and the player can walk")
	var b: Node2D = bear()
	check(b != null and state.get(&"bear_out") and b.get(&"nerve") == 6, "the bear walks out, its ring whole")
	if b == null:
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	var den: Vector2 = island.call(&"cell_to_world", sanc.call(&"den_cell"))
	var bed_world: Vector2 = island.call(&"cell_to_world", (sanc.get(&"origin") as Vector2i) + bed)
	check(b.position.distance_to(den) < CELL * 2.0 and den.y < sanc.position.y - CELL * 4.0, "from the woods above the sanctuary's land")
	var far: float = b.position.distance_to(bed_world)
	# The shovel by the barn doors, glowing; Bang faded until it is taken.
	seen = await screen()
	var at: Vector2 = on_screen(shovel.position + Vector2(-34, -46))
	var glow: Color = seen.get_pixelv(Vector2i(at))
	check(shovel.visible and glow.r > 0.75 and glow.g > 0.6 and glow.b < 0.6, "the shovel stands by the barn doors in its glow (read from the screen: %s)" % glow.to_html())
	check(bear_row.visible and not (bar.get(&"_row") as Control).visible and bang.disabled and not throw.disabled, "Bang and Carrot are on the bar at the sanctuary, Bang faded with no shovel")
	seen = await screen()
	check(near(seen.get_pixelv(Vector2i(center(throw) + Vector2(-30, 30))), Color("fff7e8")) and Rect2(0, 0, 1280, 720).encloses(bear_row.get_global_rect()), "on the screen: the two buttons, in the bar's place")
	check(map.call(&"bear_world") == b.position, "the mini-map's bear is where the bear walks")
	# The player's own dot would cover the shovel's from the yard: read it from further off.
	await stand(yard + Vector2(30.0 * CELL, 0))
	seen = await screen()
	var gold: Color = seen.get_pixelv(Vector2i((map.call(&"marker_at", shovel.position) as Vector2).round()))
	var brown: Color = seen.get_pixelv(Vector2i(((map.call(&"marker_at", b.position) as Vector2) + Vector2(4, -1)).round()))
	# The shovel's dot pulses beside the bear's head and its ring crosses it: read again until it is clear.
	t = 0.0
	while not (near(gold, Color("ffd24a"), 0.15) and near(brown, Color("8a4630"), 0.15)) and t < 2.0:
		await wait(0.15)
		t += 0.15
		seen = await screen()
		gold = seen.get_pixelv(Vector2i((map.call(&"marker_at", shovel.position) as Vector2).round()))
		brown = seen.get_pixelv(Vector2i(((map.call(&"marker_at", b.position) as Vector2) + Vector2(4, -1)).round()))
	check(near(gold, Color("ffd24a"), 0.15) and near(brown, Color("8a4630"), 0.15), "on the screen: the shovel's gold dot and the bear's brown head on the map (%s, %s)" % [gold.to_html(false), brown.to_html(false)])
	await shot("b2a_map")
	await stand(yard)
	await shot("b2_shovel_and_bar")
	await click(on_screen(shovel.position + Vector2(0, -46)))
	t = 0.0
	while not state.get(&"has_shovel") and t < 8.0:
		await wait(0.2)
		t += 0.2
	await wait(0.5)
	check(state.get(&"has_shovel") and not shovel.visible and note.get(&"text") == "You have the shovel", "a tap takes it: the player has the shovel, it is gone from the wall, and a note says so")
	check(map.call(&"shovel_world") == Vector2.INF, "and its dot leaves the mini-map")
	check(b.position.distance_to(bed_world) < far - 20.0 and b.get(&"state") == 0, "meanwhile the bear has come closer to the bed (%d of %d px left)" % [int(b.position.distance_to(bed_world)), int(far)])
	# A bang out of range does nothing.
	check(not b.call(&"in_reach", player.position), "the bear is still more than five cells off")
	await wait(0.6)
	await click(center(bang))
	await wait(0.2)
	check(b.get(&"nerve") == 6 and player.call(&"bear_cooldown_ratio", -1) > 0.5, "a bang out of range takes nothing from the ring")
	# In range: one part, a flinch back, and the ring on the screen.
	await stand_by(b, 3.0)
	await wait(1.6)
	check(await ring_on_screen(b) == 6 and await bear_on_screen(b), "on the screen: the bear, and six parts of its ring filled")
	await shot("b3_bear_and_ring")
	var was: Vector2 = b.position
	await click(center(bang))
	await wait(0.25)
	check(b.get(&"nerve") == 5 and b.get(&"state") == 1, "a bang in range takes one part and the bear flinches")
	await shot("b4_bang")
	await wait(0.5)
	check(b.position.x < was.x - 30.0, "a step back from the player (%d px)" % int(was.x - b.position.x))
	check(await ring_on_screen(b) == 5, "on the screen: five parts filled")
	await wait(0.6)
	check(b.get(&"state") == 0, "then it comes on again")
	# The carrot.
	var carrots: int = state.get(&"carrots")
	await click(center(throw))
	await wait(0.3)
	var landed: Vector2 = b.get(&"carrot_at")
	check(b.get(&"has_carrot") and state.get(&"carrots") == carrots - 1 and b.get(&"state") == 2, "a carrot costs one from the stock and the bear turns to it")
	check(absf(landed.distance_to(b.position) - 3.0 * CELL) < CELL * 1.6 and landed.distance_to(bed_world) > b.position.distance_to(bed_world), "it lands about three cells off, on the side away from the bed")
	check(throw.disabled, "no second carrot while one lies there")
	await shot("b5_carrot")
	t = 0.0
	while b.get(&"state") != 3 and t < 12.0:
		await wait(0.2)
		t += 0.2
	check(b.get(&"state") == 3 and b.get(&"eating") == &"carrot" and b.position.distance_to(landed) < 8.0, "the bear goes to it and eats")
	check(b.get(&"nerve") == 5, "the carrot takes nothing from the ring")
	await wait(4.4)
	check(not b.get(&"has_carrot") and b.get(&"state") == 0, "four seconds on the carrot is gone and the bear comes on")
	# Eight quiet seconds: a part comes back.
	t = 0.0
	while b.get(&"nerve") < 6 and t < 9.0:
		await wait(0.2)
		t += 0.2
	check(b.get(&"nerve") == 6, "left quiet for eight seconds the ring fills back a part")
	# Six bangs.
	for i: int in 6:
		await stand_by(b, 2.5)
		t = 0.0
		while not player.call(&"can_bang") and t < 3.0:
			await wait(0.1)
			t += 0.1
		await click(center(bang))
		await wait(0.3)
	check(b.get(&"nerve") == 0 and b.get(&"state") == 4, "six bangs empty the ring and the bear runs")
	check(not bear_row.visible, "the bear's buttons leave the bar")
	await wait(0.4)
	await shot("b6_running")
	t = 0.0
	while bear() != null and t < 15.0:
		await wait(0.2)
		t += 0.2
	await wait(0.3)
	check(bear() == null and not state.get(&"bear_about") and state.get(&"attacks_defended") == 1, "back in the woods it is gone: one attack defended")
	check(map.call(&"bear_world") == Vector2.INF, "and off the mini-map")
	check(note.get(&"text") == "The bear ran off · 1 of 2 · +3 Heart Tokens · +2 points", "and a note says so ('%s')" % note.get(&"text"))
	check(state.call(&"bed_state", bed) == &"planted", "the bed keeps its crop")
	# The Journey page.
	events.emit_signal(&"journey_requested")
	await wait(0.4)
	var rows: Array = bag.call(&"journey_rows")
	check(rows.size() == 5 and rows[0][0] == true and rows[0][1] == "Phase 1 complete" and rows[4] == [false, "Clear the dens", "0 of 2"], "the Journey page lists phase 1 complete, and phase 2's four rows after it")
	check(rows[1] == [false, "Defend the sanctuary", "1 of 2 attacks"] and rows[2] == [false, "Learn a class", "At the elder's farm"] and rows[3] == [false, "Find the Wolf Den and Bear Cave", "0 of 2"], "then phase 2's three rows: attacks '1 of 2', a class to learn and the dens '0 of 2'")
	var card: Control = bag.get(&"_panel")
	check(Rect2(0, 0, 1280, 720).encloses(card.get_global_rect()), "its card is whole on the screen")
	await shot("b7_journey")
	bag.call(&"close")
	# Left alone, the bear eats the bed's crop and leaves: not counted.
	var settings: Control = find_script(main, "SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var button: BaseButton = settings.find_child("TestBear", true, false)
	check(OS.is_debug_build() and button != null, "a debug build's settings have the bear button")
	await shot("b8_settings")
	await stand(yard)
	await click(center(button))
	t = 0.0
	while note.get(&"text") != "A bear is in the woods" and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(not settings.visible and not warning.get(&"showing") and state.get(&"bear_about") and note.get(&"text") == "A bear is in the woods", "it puts the settings away and a bear is about: a note this time, not the card ('%s')" % note.get(&"text"))
	await wait(0.6)
	b = bear()
	check(b != null and not shovel.visible, "the bear comes again, and no second shovel stands by the doors")
	if b == null:
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	hurry(b, 2.0)
	t = 0.0
	while b.get(&"state") != 3 and t < 12.0:
		await wait(0.2)
		t += 0.2
	check(b.get(&"eating") == &"crop", "nobody comes: at the bed it eats")
	await wait(4.3)
	check(state.call(&"bed_state", bed) == &"empty" and b.get(&"state") == 5, "the bed is left empty and the bear walks off")
	t = 0.0
	while bear() != null and t < 40.0:
		await wait(0.5)
		t += 0.5
	check(bear() == null and not state.get(&"bear_about") and state.get(&"attacks_defended") == 1, "gone, and not counted")
	# With no bed planted it sniffs about and leaves.
	await stand(yard)
	state.call(&"call_bear")
	await wait(0.9)
	b = bear()
	hurry(b, 2.0)
	t = 0.0
	while b.get(&"state") != 3 and t < 12.0:
		await wait(0.2)
		t += 0.2
	check(b.get(&"eating") == &"sniff", "with no bed planted it sniffs about the yard")
	# Scared off a second time: the row is ticked.
	for i: int in 6:
		await stand_by(b, 2.5)
		t = 0.0
		while not player.call(&"can_bang") and t < 3.0:
			await wait(0.1)
			t += 0.1
		await click(center(bang))
		await wait(0.3)
	t = 0.0
	while bear() != null and t < 15.0:
		await wait(0.2)
		t += 0.2
	await wait(0.3)
	check(state.get(&"attacks_defended") == 2 and note.get(&"text") == "Defend the sanctuary from 2 attacks", "a second bear scared off: two attacks defended, with the row's note")
	events.emit_signal(&"journey_requested")
	await wait(0.4)
	rows = bag.call(&"journey_rows")
	check(rows[1] == [true, "Defend the sanctuary", "2 of 2 attacks"], "the row is ticked, '2 of 2 attacks'")
	seen = await screen()
	var tick_at: Vector2i = Vector2i((card.global_position + (bag.call(&"list_row", 1) as Vector2) + Vector2(0, -9)).round())
	var soon_at: Vector2i = Vector2i((card.global_position + (bag.call(&"list_row", 2) as Vector2) + Vector2(0, -9)).round())
	check(near(seen.get_pixelv(tick_at), GREEN) and not near(seen.get_pixelv(soon_at), GREEN), "on the screen: its tick, and none on the row below")
	await shot("b9_journey_ticked")
	bag.call(&"close")
	# A morning ends a visit that was out; one only warned of still comes.
	await stand(yard)
	state.call(&"call_bear")
	await wait(0.9)
	check(bear() != null and state.get(&"bear_out"), "a bear is out again")
	state.call(&"end_bear_visit")
	check(not state.get(&"bear_about") and state.get(&"attacks_defended") == 2, "a morning ends its visit, nothing counted")
	bear().queue_free()
	await wait(0.2)
	main.call(&"save_game")
	await wait(0.2)
	print("FAILS %d" % fails)
	quit(fails)
