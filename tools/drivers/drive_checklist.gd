extends SceneTree
## Phase 1's checklist. Five requirements, all needed: 20 homes found, 30
## mushrooms picked, a home bought, a piece of furniture bought, a garden bed
## built and planted. Each is ticked once and kept; a tick shows a small note
## at the top of the screen (read from the screen) and a tick on the Journey
## page (read from the screen). The twentieth home with the list not done is
## 'Level 3!' and phase 1 goes on. The last tick, whichever it is, plays
## 'Phase 1 complete!': after 'Welcome home!' is put away when the home is
## the last, a moment after the pick when a mushroom is. An older save counts
## the mushrooms it holds and has the ticks for what it has done, with no
## notes; one that has had the celebration stays complete (after it the page
## lists phase 1 as one ticked row and phase 2's four rows); one marked past
## phase 1 but never celebrated follows the list. PHASE=2: the ticks and the
## count of mushrooms picked are saved.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var island: Node2D
var sanc: Node2D
var player: Node2D
var card: Control
var wagon: Node2D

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

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]


const GREEN: Color = Color("4fae5a")
const CREAM: Color = Color("fffaf0")
const BED: StringName = &"garden_bed"

func near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.06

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

func banner_up(party: Control, within: float) -> bool:
	var t: float = 0.0
	while not party.get(&"banner") and t < within:
		await wait(0.1)
		t += 0.1
	return party.get(&"banner")

func ticks() -> Array:
	return (state.get(&"ticked") as Array).duplicate()

## The Journey page as drawn: for each row, whether a green tick shows there.
func ticks_on_screen(bag: Control, rows: int = 5) -> Array[bool]:
	var seen: Image = await screen()
	var panel: Control = bag.get(&"_panel")
	var drawn: Array[bool] = []
	for i: int in rows:
		var at: Vector2i = Vector2i((panel.global_position + (bag.call(&"list_row", i) as Vector2) + Vector2(0, -9)).round())
		var c: Color = seen.get_pixelv(at)
		if not near(c, GREEN) and not near(c, CREAM):
			print("row %d reads %s" % [i, c.to_html()])
		drawn.append(near(c, GREEN))
	return drawn

## Whether the note is drawn: its cream pill with the green tick in it.
func note_on_screen(note: Control) -> bool:
	if note.get(&"text") == "":
		return false
	var seen: Image = await screen()
	var box: Rect2 = note.call(&"note_rect")
	box.position = box.position.round()
	return near(seen.get_pixelv(Vector2i(box.position + Vector2(32, 18))), GREEN) and near(seen.get_pixelv(Vector2i(box.position + Vector2(box.size.x - 20, 28))), CREAM)

func ready_animal(id: String) -> String:
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
	rec(uid).needs_today = []
	rec(uid).status = "ready"
	return uid

func adopt_one(n: int) -> void:
	var ids: Array = state.get(&"ADOPTER_IDS")
	var who: String = ids[n % ids.size()]
	if not (state.get(&"requests") as Dictionary).has(who):
		state.call(&"_post_request", who)
	state.call(&"adopt", ready_animal("bunny"), who)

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
	var all: Array = state.get(&"CHECKLIST")
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		check(state.get(&"mushrooms_picked") == 17 and ticks() == [&"furniture", &"garden"] and state.get(&"phase") == 1, "after a relaunch the mushrooms picked and the two ticks are back (%d, %s)" % [state.get(&"mushrooms_picked"), ticks()])
		check(note.get(&"text") == "" and (note.get(&"_next") as Array).is_empty(), "with no note for them")
		print("FAILS %d" % fails)
		quit(fails)
		return
	check(note != null and all.size() == 5, "the list has five requirements")
	check(ticks().is_empty() and state.get(&"phase") == 1 and state.get(&"mushrooms_picked") == 0, "a new game has nothing ticked and is in phase 1")
	# The Journey page.
	events.emit_signal(&"journey_requested")
	await wait(0.4)
	var panel: Control = bag.get(&"_panel")
	check(bag.visible and panel.size.y == 674.0 and Rect2(0, 0, 1280, 720).encloses(panel.get_global_rect()), "the Journey page is taller for its list and whole on the screen")
	check(await ticks_on_screen(bag) == [false, false, false, false, false], "on the screen: five rows, none ticked")
	check(state.call(&"list_count", &"homes") == "0 of 20" and state.call(&"list_count", &"mushrooms") == "0 of 30" and state.call(&"list_count", &"home") == "", "homes and mushrooms are counted: '0 of 20', '0 of 30'")
	await shot("k1_journey_new")
	bag.call(&"show_page", &"bag")
	await wait(0.2)
	check(panel.size.y == 470.0, "the bag's page keeps its size")
	bag.call(&"close")
	# Mushrooms: 30 picked in all.
	for i: int in 29:
		state.call(&"add_item", &"mushroom")
	await wait(0.2)
	check(state.get(&"mushrooms_picked") == 29 and ticks().is_empty() and note.get(&"text") == "", "29 mushrooms picked tick nothing and show no note")
	state.set(&"eggs", 3)
	var before: int = state.get(&"purse")
	state.call(&"sell_eggs")
	check(int(state.get(&"purse")) > before and state.get(&"mushrooms_picked") == 29 and ticks().is_empty(), "mushrooms from selling eggs are not mushrooms picked")
	state.set(&"purse", 0)
	state.call(&"add_item", &"mushroom")
	await wait(0.6)
	check(ticks() == [&"mushrooms"] and state.get(&"purse") == 1, "the thirtieth ticks it, however many have been spent")
	check(note.get(&"text") == "Pick 30 mushrooms" and await note_on_screen(note), "a note says so, on the screen")
	check(Rect2(0, 0, 1280, 140).encloses(note.call(&"note_rect")), "at the top, clear of where a banner stands")
	check(note.mouse_filter == Control.MOUSE_FILTER_IGNORE and player.get(&"input_enabled"), "it takes no taps and holds nobody")
	await shot("k2_note")
	check(party.get(&"last") == &"" and state.get(&"phase") == 1, "nothing is celebrated: four are left")
	await wait(3.6)
	check(note.get(&"text") == "" and not await note_on_screen(note), "the note goes by itself")
	state.call(&"add_item", &"mushroom")
	await wait(0.3)
	check(note.get(&"text") == "" and state.call(&"list_count", &"mushrooms") == "30 of 30", "a thirty-first is no second note, and the count stays '30 of 30'")
	# Furniture: any piece from the shopkeeper.
	state.set(&"purse", 50)
	check(not state.get(&"home_owned") and state.call(&"buy_furniture", &"stool"), "a stool is bought with no home in town")
	await wait(0.5)
	check(ticks() == [&"mushrooms", &"furniture"] and note.get(&"text") == "Buy a piece of furniture", "and ticks the furniture, with its note")
	await wait(3.8)
	# The garden bed: built is not enough, planted is.
	(state.get(&"plans") as Array).append(BED)
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	var data: Resource = state.call(&"buildable_by_id", BED)
	var spot: Vector2i = Vector2i(-1, -1)
	for y: int in range(14, 0, -1):
		for x: int in range(19, 0, -1):
			if spot.x < 0 and sanc.call(&"can_build_at", Vector2i(x, y), data):
				spot = Vector2i(x, y)
	check(sanc.call(&"try_build", BED, spot) == &"ok" and not ticks().has(&"garden"), "a bed built and empty ticks nothing")
	check(state.call(&"plant_bed", spot) and ticks().has(&"garden"), "planted, it ticks the garden")
	await wait(0.5)
	check(note.get(&"text") == "Build and plant a garden bed", "with its note")
	sanc.call(&"remove_built", spot)
	check(state.call(&"garden_beds") == 0 and ticks().has(&"garden") and not state.call(&"list_met", &"garden"), "the bed taken away, the tick is kept")
	await wait(3.8)
	var later: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	# The twentieth home with the list not done: a level, not the phase.
	var town: Node = island.get(&"town")
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (town.get(&"home_door_cell") as Vector2i) + Vector2i(0, 2)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	state.set(&"homes_found", 19)
	state.set(&"points", 19)
	state.set(&"level", 2)
	state.set(&"celebrated_level", 2)
	state.call(&"_open_carrot_stock")
	adopt_one(0)
	await wait(0.3)
	check(state.get(&"homes_found") == 20 and state.get(&"level") == 3 and state.get(&"phase") == 1 and ticks().has(&"homes"), "the twentieth home ticks the homes; level 3, and still phase 1")
	check(party.get(&"last") == &"level" and party.get(&"title") == "Level 3!" and (party.get(&"lines") as Array)[0] == "20 points", "it is celebrated as 'Level 3!', '20 points'")
	check(note.get(&"text") == "Find 20 homes", "with the note 'Find 20 homes'")
	check(await banner_up(party, 3.0), "the level's banner comes up")
	await wait(0.4)
	check(await note_on_screen(note) and not (note.call(&"note_rect") as Rect2).intersects(Rect2(380, 145, 520, 430)), "the note is on the screen above the banner, not over it")
	await shot("k3_level3_and_note")
	check(not state.call(&"has_keepsake") and props("Keepsake").is_empty(), "there is no keepsake yet")
	await click(Vector2(120, 600))
	await wait(0.4)
	events.emit_signal(&"journey_requested")
	await wait(0.4)
	check(await ticks_on_screen(bag) == [true, true, false, true, true], "the Journey page shows four ticks and the home still to buy")
	await shot("k4_journey_four")
	bag.call(&"close")
	await wait(3.0)
	# The home is the last: 'Welcome home!' first, then the phase.
	adopt_one(1)
	adopt_one(2)
	await wait(0.3)
	check(state.get(&"homes_found") == 22 and party.get(&"last") == &"level" and not party.get(&"banner") and state.get(&"phase") == 1, "two more homes celebrate nothing")
	state.set(&"purse", 30)
	party.set(&"last", &"")
	events.emit_signal(&"home_sign_opened")
	await wait(0.4)
	var home_card: Control = hud_card("HomeCard")
	await click((home_card.get(&"_buy") as BaseButton).get_global_rect().get_center())
	await wait(0.5)
	check(state.get(&"home_owned") and ticks().size() == 5 and state.get(&"phase") == 2, "the home bought is the fifth tick: phase 1 is complete")
	check(party.get(&"last") == &"home" and party.get(&"title") == "Welcome home!", "the home's own celebration plays first")
	check(note.get(&"text") == "Buy a home in town", "with the home's note")
	check(await banner_up(party, 4.0) and party.get(&"title") == "Welcome home!", "its banner comes up: 'Welcome home!'")
	await shot("k5_welcome_home")
	check(props("Keepsake").size() == 1, "the keepsake stands at the gate already")
	await click(center(party.get(&"_done")))
	await wait(0.4)
	check(party.get(&"last") == &"phase" and party.call(&"pieces") >= 80 and not player.get(&"input_enabled"), "put away, the phase's celebration plays (%d pieces)" % party.call(&"pieces"))
	check(await banner_up(party, 4.0), "then its banner")
	var lines: Array = party.get(&"lines")
	check(party.get(&"title") == "Phase 1 complete!" and lines[0] == "22 homes found · Level 3" and state.get(&"level") >= 3, "it reads 'Phase 1 complete!', '22 homes found · Level 3': phase 2 begins at level 3")
	await wait(0.4)
	var seen: Image = await screen()
	check(near(seen.get_pixel(420, 300), CREAM), "its panel is on the screen")
	await shot("k6_phase_banner")
	await click(center(party.get(&"_done")))
	await wait(0.4)
	# Phase 2 opens: the bear's warning follows (drive_bear checks the visit).
	var warning: Control = hud_card("BearWarning")
	check(not party.get(&"banner") and warning.get(&"showing") and not player.get(&"input_enabled"), "the tick puts it away, and the bear's warning follows")
	warning.call(&"close")
	state.set(&"bear_about", false)
	check(player.get(&"input_enabled"), "that put away, the player can walk")
	await wait(4.0)
	check(party.get(&"last") == &"phase" and not party.get(&"banner") and party.call(&"pieces") == 0 and state.call(&"celebration_owed") == &"", "once only")
	events.emit_signal(&"journey_requested")
	await wait(0.4)
	var rows: Array = bag.call(&"journey_rows")
	check(rows.size() == 5 and rows[4] == [false, "Clear the dens", "0 of 2"] and rows[0] == [true, "Phase 1 complete", ""] and rows[1] == [false, "Defend the sanctuary", "0 of 2 attacks"] and rows[2] == [false, "Learn a class", "At the elder's farm"] and rows[3] == [false, "Find the Wolf Den and Bear Cave", "0 of 2"], "the Journey page's list is now five rows: phase 1 complete, then phase 2's four")
	check(await ticks_on_screen(bag, 5) == [true, false, false, false, false] and panel.size.y == 674.0 and Rect2(0, 0, 1280, 720).encloses(panel.get_global_rect()), "on the screen: the first ticked, the others not, on a card as tall as phase 1's and whole on the screen")
	await shot("k7_journey_done")
	bag.call(&"close")
	var done: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	# A mushroom as the last tick: the phase's celebration a moment after.
	state.set(&"phase", 1)
	state.set(&"celebrated_phase", 1)
	state.set(&"mushrooms_picked", 29)
	(state.get(&"ticked") as Array).erase(&"mushrooms")
	party.set(&"last", &"")
	state.call(&"add_item", &"mushroom")
	check(state.get(&"phase") == 2, "a mushroom as the last tick completes the phase")
	await wait(0.3)
	check(party.get(&"last") == &"phase" and party.call(&"pieces") >= 80, "and its celebration plays where the player stands")
	check(await banner_up(party, 4.0) and party.get(&"title") == "Phase 1 complete!", "with its banner")
	await click(center(party.get(&"_done")))
	await wait(4.0)
	# Saves.
	done["ticked"] = ["homes"]
	done["home_owned"] = false
	state.call(&"load_save", done)
	check(state.get(&"phase") == 2 and state.call(&"has_keepsake") and state.call(&"celebration_owed") == &"", "a save that has had the celebration stays complete, owed nothing")
	check(ticks() == [&"homes", &"mushrooms", &"furniture"], "its list shows what it has done (%s)" % [ticks()])
	check((bag.call(&"journey_rows") as Array)[0] == [true, "Phase 1 complete", "3 of 5"], "as '3 of 5' beside 'Phase 1 complete'")
	check(note.get(&"text") == "" and (note.get(&"_next") as Array).is_empty(), "and loading it shows no note")
	var old: Dictionary = done.duplicate(true)
	for key: String in ["ticked", "mushrooms_picked", "celebrated_phase", "celebrated_level", "levels_from_one"]:
		old.erase(key)
	old["purse"] = 12
	old["home_owned"] = true
	old["homes_found"] = 23
	old.erase("points")
	old["level"] = 2
	old.erase("points")
	old["phase"] = 2
	old["furniture"] = []
	state.call(&"load_save", old)
	check(state.get(&"mushrooms_picked") == 12 and ticks() == [&"homes", &"home"], "a save from before the list counts the 12 mushrooms it holds and has the ticks for its homes and its home (%s)" % [ticks()])
	check(state.get(&"phase") == 1 and state.call(&"celebration_owed") == &"level" and not state.call(&"has_keepsake"), "marked past phase 1 but never celebrated, it follows the list: phase 1, owed its level only")
	old["purse"] = 40
	old["furniture"] = ["stool"]
	old["placed"] = [{"id": "garden_bed", "x": 3, "y": 3, "planted": 1, "crop": "carrot"}]
	state.call(&"load_save", old)
	check(ticks().size() == 5 and state.get(&"phase") == 2 and state.call(&"celebration_owed") == &"phase", "one that has done all five is complete and owed the phase's celebration")
	state.call(&"reset")
	check(ticks().is_empty() and state.get(&"mushrooms_picked") == 0 and state.get(&"phase") == 1, "a new game starts with nothing ticked")
	# Left for PHASE=2: two ticks and 17 mushrooms.
	state.call(&"load_save", later)
	state.set(&"mushrooms_picked", 17)
	(state.get(&"ticked") as Array).erase(&"mushrooms")
	main.call(&"save_game")
	await wait(0.2)
	print("FAILS %d" % fails)
	quit(fails)
