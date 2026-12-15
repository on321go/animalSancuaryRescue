extends SceneTree
## The journey's celebrations. The tenth home: nothing until the result
## closes, then a level's celebration (a pop of confetti, the jump, no
## townsfolk or fireworks) and a banner that says "Level 2!" and that the farm
## is open; the Farm sign stands at the first field. An undone adoption
## celebrates nothing. The twentieth, after dark and the last of the checklist: the big one, once, with
## "Phase 1 complete!", and the keepsake stands at the gate; a tap on it opens
## the Journey page. A later level has its number and no farm line. A save
## from before celebrations is owed the biggest one, once. PHASE=2: a save
## past 20 that was never celebrated has the keepsake and the sign at once,
## and its celebration when the title card is put away, and never again.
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

func pal_of(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"pal"):
		if not n.is_queued_for_deletion() and (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func cells_from_player(node: Node2D) -> float:
	return node.position.distance_to(player.position) / 64.0

func on_ground(node: Node2D) -> bool:
	return island.call(&"is_walkable", island.call(&"world_to_cell", node.position))

func refind() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	card = find_script(main, "AnimalCard")

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func item_button(id: StringName) -> Control:
	for b: Control in build.get(&"_items"):
		if (b.get(&"data") as Resource).get(&"id") == id:
			return b
	return null

var build: Control

func count_script(node: Node, cls: String) -> int:
	var sc: Script = node.get_script()
	var n: int = 1 if sc and sc.get_global_name() == cls else 0
	for c: Node in node.get_children():
		n += count_script(c, cls)
	return n

func yard_pets() -> int:
	return count_script(main, "YardPet")

## A count, with everything up to it already celebrated.
func set_homes(n: int) -> void:
	state.set(&"homes_found", n)
	state.set(&"points", n)
	state.set(&"level", state.call(&"level_for", n))
	state.set(&"phase", state.call(&"phase_for", n))
	state.set(&"celebrated_level", state.get(&"level"))
	state.set(&"celebrated_phase", state.get(&"phase"))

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

## True while the banner's cream panel is drawn in the middle of the screen.
func panel_on_screen() -> bool:
	await RenderingServer.frame_post_draw
	var at: Color = root.get_texture().get_image().get_pixel(420, 300)
	return at.is_equal_approx(Color("fffaf0"))

func stand_at(cell: Vector2i) -> void:
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", cell))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)

func ready_animal(id: String) -> String:
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
	rec(uid).needs_today = []
	rec(uid).status = "ready"
	return uid

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	var clock: Node = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	var party: Control = hud_card("BuyCelebration")
	var bag_card: Control = hud_card("BagCard")
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		check(state.get(&"homes_found") == 23 and state.call(&"celebration_owed") == &"phase", "the save is past 20 homes and was never celebrated")
		check(props("Keepsake").size() == 1 and props("FarmSign").size() == 1, "its keepsake and its Farm sign stand at once")
		await wait(1.0)
		check(party.get(&"last") == &"" and party.call(&"pieces") == 0, "nothing is celebrated behind the title card")
		await click(center(title.get(&"_continue")))
		await wait(0.4)
		check(hud_card("TitleCard") == null or hud_card("TitleCard").is_queued_for_deletion(), "the title card is put away")
		check(party.get(&"last") == &"phase" and party.call(&"pieces") >= 80, "and the phase's celebration plays (%d pieces)" % party.call(&"pieces"))
		check(await banner_up(party, 4.0) and party.get(&"title") == "Phase 1 complete!", "with its banner")
		check(state.get(&"celebrated_level") == 3 and state.get(&"celebrated_phase") == 2 and state.call(&"celebration_owed") == &"", "nothing more is owed")
		var saved: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("user://save.json")) as Dictionary).game
		check(int(saved.celebrated_level) == 3 and int(saved.celebrated_phase) == 2, "and the save file says so")
		await click(Vector2(120, 600))
		await wait(0.3)
		check(not party.get(&"banner") and player.get(&"input_enabled"), "a tap puts the banner away")
		party.set(&"last", &"")
		state.call(&"celebrate_owed")
		await wait(0.3)
		check(party.get(&"last") == &"" and not party.get(&"banner"), "asked again, nothing plays")
		print("FAILS %d" % fails)
		quit(fails)
		return
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	var town: Node = island.get(&"town")
	var req_card: Control = find_script(main, "RequestCard")
	var ids: Array = state.get(&"ADOPTER_IDS")
	check(party != null and party.get(&"last") == &"" and state.call(&"celebration_owed") == &"", "a new game is owed nothing")
	check(not state.call(&"farm_open") and not state.call(&"has_keepsake") and props("Keepsake").is_empty() and props("FarmSign").is_empty(), "with no farm, no Farm sign and no keepsake")
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten", "duckling"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), wagon.position + Vector2(0, 120))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(5.0)
	var residents: Dictionary = {}
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		residents[(n.get(&"record") as Dictionary).uid] = n
	for uid: String in uids:
		(residents[uid] as Node).call(&"toggle_ride")
		await wait(0.3)
	await wait(5.0)
	check((state.get(&"travelling") as Array).size() == 3, "three ready animals ride in the wagon")
	var requests: Dictionary = state.get(&"requests")
	for id: String in ids:
		if not requests.has(id):
			state.call(&"_post_request", id)
	await stand_at((town.get(&"home_door_cell") as Vector2i) + Vector2i(0, 2))
	var undo: Control = req_card.get(&"_undo")
	var keep: Control = req_card.get(&"_keep")
	var visual: Node2D = player.get(&"visual")
	# The ninth home: nothing, and an undone choice is nothing either.
	set_homes(8)
	events.emit_signal(&"adopter_visited", StringName(ids[0]))
	await wait(0.5)
	var tiles: Array = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.5)
	await click(center(undo))
	await wait(0.4)
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.4)
	await click(center(keep))
	await wait(0.6)
	check(state.get(&"homes_found") == 9 and party.get(&"last") == &"" and party.call(&"pieces") == 0 and not party.get(&"banner"), "the ninth home, undone once and then kept, celebrates nothing")
	# The tenth: an undo at the result that would be the tenth is nothing.
	events.emit_signal(&"adopter_visited", StringName(ids[1]))
	await wait(0.5)
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.6)
	check(req_card.call(&"_homes_text") == "10 of 20 homes found" and party.get(&"last") == &"" and party.call(&"pieces") == 0, "while the tenth result shows, nothing plays yet")
	await click(center(undo))
	await wait(0.6)
	check(state.get(&"homes_found") == 9 and state.get(&"level") == 1 and party.get(&"last") == &"" and party.call(&"pieces") == 0 and props("FarmSign").is_empty(), "undone, the tenth celebrates nothing and opens nothing")
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.4)
	party.set(&"cheered", 0)
	await click(center(keep))
	await wait(0.25)
	check(state.get(&"homes_found") == 10 and state.get(&"level") == 2 and not req_card.visible, "the tick makes it 10 and level 2")
	check(party.get(&"last") == &"level" and party.call(&"pieces") >= 30 and party.call(&"pieces") < 80, "the level's celebration starts as the result closes: a pop of confetti (%d)" % party.call(&"pieces"))
	check(int(party.get(&"cheered")) == 0 and not party.get(&"fireworks") and (party.get(&"_sparks") as Array).is_empty(), "with no townsfolk cheering and no fireworks")
	check(not player.get(&"input_enabled") and not party.get(&"banner"), "the player is held for the moment, the banner not up yet")
	var highest: float = 0.0
	for i: int in 8:
		await wait(0.05)
		highest = minf(highest, visual.position.y)
		if i == 3:
			await shot("r1_level_pop")
	check(highest < -15.0, "the player jumps (%.0f)" % highest)
	check(await banner_up(party, 3.0), "then the banner comes up")
	var lines: Array = party.get(&"lines")
	check(party.get(&"title") == "Level 2!" and lines[0] == "10 points" and lines[1] == "The farm is open", "it reads 'Level 2!', '10 points', 'The farm is open'")
	await wait(0.5)
	await shot("r2_level_banner")
	check(state.call(&"farm_open") and props("FarmSign").size() == 1 and props("Keepsake").is_empty(), "the farm is open: the Farm sign stands, and no keepsake yet")
	check(state.get(&"celebrated_level") == 2 and state.call(&"celebration_owed") == &"", "the level is marked as celebrated")
	# Long enough for every piece of confetti to be gone: nothing else is drawing.
	await wait(2.0)
	check(party.call(&"pieces") == 0 and await panel_on_screen(), "the banner is still up with the confetti gone")
	await click(Vector2(120, 600))
	await wait(0.3)
	check(not party.get(&"banner") and player.get(&"input_enabled"), "a tap puts the banner away and the player can walk again")
	check(not await panel_on_screen(), "and its picture is gone from the screen")
	await wait(3.0)
	check(party.call(&"pieces") == 0 and not party.get(&"banner"), "it is over in a few seconds, with nothing more to come")
	# The Journey page says the farm is open.
	events.emit_signal(&"journey_requested")
	await wait(0.4)
	check(bag_card.visible and bag_card.get(&"_page") == &"journey", "asked for, the bag opens at the Journey page")
	await shot("r3_journey_10")
	await click(Vector2(40, 700))
	await wait(0.3)
	# The twentieth, after dark, as the last of phase 1's checklist: the big
	# one, and only that.
	set_homes(19)
	state.set(&"ticked", [&"mushrooms", &"home", &"furniture", &"garden"] as Array[StringName])
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 70.0)
	await wait(0.5)
	events.emit_signal(&"adopter_visited", StringName(ids[2]))
	await wait(0.5)
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.5)
	await click(center(keep))
	await wait(1.3)
	check(state.get(&"homes_found") == 20 and state.get(&"level") == 3 and state.get(&"phase") == 2, "the twentieth home is level 3 and the end of phase 1")
	check(party.get(&"last") == &"phase" and party.call(&"pieces") >= 80, "the big celebration plays (%d pieces)" % party.call(&"pieces"))
	check(int(party.get(&"cheered")) >= 2, "townsfolk near by cheer (%d)" % party.get(&"cheered"))
	check(party.get(&"fireworks") and (party.get(&"_sparks") as Array).size() > 20, "with fireworks after dark (%d sparks)" % (party.get(&"_sparks") as Array).size())
	await shot("r4_phase_night")
	check(await banner_up(party, 3.0), "then its banner comes up")
	lines = party.get(&"lines")
	check(party.get(&"title") == "Phase 1 complete!" and lines[0] == "20 homes found · Level 3" and lines[1] == "A keepsake waits at the sanctuary's gate", "it reads 'Phase 1 complete!', '20 homes found · Level 3' and where the keepsake is")
	await wait(0.5)
	await shot("r5_phase_banner")
	var done: Control = party.get(&"_done")
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	# Phase 2 opens: the bear's warning follows (drive_bear checks the visit).
	var warning: Control = hud_card("BearWarning")
	check(not party.get(&"banner") and warning.get(&"showing") and not player.get(&"input_enabled"), "the tick puts it away, and the bear's warning follows")
	warning.call(&"close")
	state.set(&"bear_about", false)
	check(player.get(&"input_enabled"), "that put away, the player can walk")
	await wait(4.5)
	check(party.get(&"last") == &"phase" and not party.get(&"banner") and party.call(&"pieces") == 0, "there is no second celebration for level 3")
	check(state.get(&"celebrated_level") == 3 and state.get(&"celebrated_phase") == 2, "both are marked as celebrated")
	# The keepsake at the gate.
	clock.set(&"day_seconds", 60.0)
	var keeps: Array[Node2D] = props("Keepsake")
	check(keeps.size() == 1 and props("FarmSign").size() == 1, "the keepsake stands, once, and the Farm sign still once")
	var keepsake: Node2D = keeps[0]
	var gate: Vector2i = (sanc.get(&"origin") as Vector2i) + (sanc.get(&"keepsake_cell") as Vector2i)
	check(island.call(&"world_to_cell", keepsake.position) == gate and not island.call(&"is_walkable", gate), "on its cell beside the gate, which cannot be walked through")
	check(island.call(&"terrain_at", gate + Vector2i(0, 1)) == 1 or island.call(&"is_walkable", gate + Vector2i(0, 1)), "with the road beside it to stand on")
	await stand_at(gate + Vector2i(-2, 1))
	await shot("r6_keepsake")
	await click(player.get_viewport().get_canvas_transform() * (keepsake.position + (keepsake.get(&"pick_offset") as Vector2)))
	await wait(2.5)
	check(bag_card.visible and bag_card.get(&"_page") == &"journey", "a tap on the keepsake opens the Journey page")
	await shot("r7_journey_20")
	await click(Vector2(40, 700))
	await wait(0.3)
	var sign: Node2D = props("FarmSign")[0]
	var field: Vector2i = (sanc.get(&"origin") as Vector2i) + (sanc.get(&"farm_sign_cell") as Vector2i)
	check(island.call(&"world_to_cell", sign.position) == field, "the Farm sign is at the edge of the first field")
	await stand_at(field + Vector2i(1, 2))
	await shot("r8_farm_sign")
	check(not (sanc.call(&"can_build_at", sanc.get(&"keepsake_cell")) as bool) and not (sanc.call(&"can_build_at", sanc.get(&"farm_sign_cell")) as bool), "nothing can be built where either stands")
	# A later level: its own number, no farm line, the keepsake follows.
	set_homes(29)
	var late: String = ready_animal("bunny")
	if not requests.has(ids[3]):
		state.call(&"_post_request", ids[3])
	state.call(&"adopt", late, ids[3])
	await wait(0.3)
	lines = party.get(&"lines")
	check(party.get(&"last") == &"level" and party.get(&"title") == "Level 4!" and lines[0] == "30 points" and lines[1] == "Health 16", "the thirtieth home is 'Level 4!', '30 points', 'Health 16', with no farm line")
	check(await banner_up(party, 3.0), "with its banner")
	await wait(0.4)
	await shot("r9_level_4")
	await click(Vector2(120, 600))
	await wait(0.3)
	check(props("Keepsake").size() == 1, "there is still one keepsake")
	# A save from before celebrations: owed the biggest one, once.
	var old: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	old.erase("celebrated_level")
	old.erase("celebrated_phase")
	old.erase("levels_from_one")
	# The rest of its checklist is done; the homes go by its count.
	old["ticked"] = ["mushrooms", "home", "furniture", "garden"]
	old["homes_found"] = 12
	old.erase("points")
	old["level"] = 1
	old.erase("points")
	old["phase"] = 1
	state.call(&"load_save", old)
	check(state.call(&"celebration_owed") == &"level", "an older save at 12 homes is owed its level")
	party.set(&"last", &"")
	state.call(&"celebrate_owed")
	await wait(0.2)
	check(party.get(&"last") == &"level" and party.get(&"title") == "Level 2!", "and gets 'Level 2!'")
	check(await banner_up(party, 3.0), "with its banner")
	await click(Vector2(120, 600))
	await wait(0.3)
	party.set(&"last", &"")
	state.call(&"celebrate_owed")
	await wait(0.2)
	check(party.get(&"last") == &"" and state.call(&"celebration_owed") == &"", "once only")
	old["homes_found"] = 23
	old.erase("points")
	old["level"] = 2
	old.erase("points")
	old["phase"] = 2
	state.call(&"load_save", old)
	check(state.call(&"celebration_owed") == &"phase", "an older save at 23 homes is owed the phase's, not a level's")
	old["homes_found"] = 7
	old.erase("points")
	old["level"] = 0
	old.erase("points")
	old["phase"] = 1
	state.call(&"load_save", old)
	check(state.call(&"celebration_owed") == &"", "and one at 7 homes is owed nothing")
	# A save from when levels started at 0 that had its 'Level 1!' at 10 homes.
	old["homes_found"] = 12
	old.erase("points")
	old["celebrated_level"] = 1
	state.call(&"load_save", old)
	check(state.get(&"level") == 2 and state.get(&"celebrated_level") == 2 and state.call(&"celebration_owed") == &"", "a save from when levels started at 0, celebrated at 10 homes, is level 2 now and owed nothing")
	old.erase("celebrated_level")
	# Left for PHASE=2: past 20 and never celebrated.
	old["homes_found"] = 23
	old.erase("points")
	old["level"] = 2
	old.erase("points")
	old["phase"] = 2
	state.call(&"load_save", old)
	main.call(&"save_game")
	await wait(0.3)
	print("FAILS %d" % fails)
	quit(fails)
