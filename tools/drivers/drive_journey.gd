extends SceneTree
## The adoption count: homes found are counted, saved with a level and a
## phase, and shown on the notice board's card, the adoption result screen and
## the Journey page in the bag. PHASE=2 checks the save, and an older save.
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

func set_homes(n: int) -> void:
	state.set(&"homes_found", n)
	state.set(&"points", n)
	state.set(&"level", state.call(&"level_for", n))

func ready_animal(id: String) -> String:
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
	rec(uid).needs_today = []
	rec(uid).status = "ready"
	return uid

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	var ids: Array = state.get(&"ADOPTER_IDS")
	if phase == "2":
		check(state.get(&"homes_found") == 10 and state.get(&"level") == 2 and state.get(&"phase") == 1, "after a relaunch the count, the level and the phase are back (%d, %d, %d)" % [state.get(&"homes_found"), state.get(&"level"), state.get(&"phase")])
		# A save from before homes were counted: the count is who was adopted.
		var old: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
		old.erase("homes_found")
		old.erase("level")
		old.erase("points")
		old.erase("phase")
		var adopted: int = (state.call(&"animals_with_status", &"adopted") as Array).size()
		var pals: int = (state.call(&"pals") as Array).size()
		state.call(&"load_save", old)
		check(adopted == 3 and pals == 1 and state.get(&"homes_found") == 3 and state.get(&"level") == 1 and state.get(&"phase") == 1, "an older save counts its %d adopted animals and not its %d pal (%d)" % [adopted, pals, state.get(&"homes_found")])
		for i: int in 20:
			var uid: String = ready_animal("bunny")
			rec(uid).status = "adopted"
		old = (state.call(&"to_save") as Dictionary).duplicate(true)
		old.erase("homes_found")
		old.erase("level")
		old.erase("points")
		old.erase("phase")
		state.call(&"load_save", old)
		check(state.get(&"homes_found") == 23 and state.get(&"level") == 3 and state.get(&"phase") == 1 and state.call(&"is_ticked", &"homes"), "and one with 23 adopted is at level 3 with the homes ticked, in phase 1 until its list is done")
		state.call(&"reset")
		check(state.get(&"homes_found") == 0 and state.get(&"level") == 1 and state.get(&"phase") == 1, "a new game starts at level 1 with nothing found")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var req_card: Control = find_script(main, "RequestCard")
	var bag_card: Control = find_script(main, "BagCard")
	check(state.get(&"homes_found") == 0 and state.get(&"level") == 1 and state.get(&"phase") == 1, "a new game has no homes found, level 1, phase 1")
	check(state.call(&"homes_line") == "0 of 20 homes found", "the line reads '0 of 20 homes found'")
	# The numbers.
	check(state.call(&"level_for", 0) == 1 and state.call(&"level_for", 9) == 1 and state.call(&"level_for", 10) == 2 and state.call(&"level_for", 19) == 2 and state.call(&"level_for", 20) == 3 and state.call(&"level_for", 37) == 4, "level 1 from the start and a level every 10 points")
	check(state.call(&"phase_for", 19) == 1 and state.call(&"phase_for", 20) == 2 and state.call(&"phase_for", 55) == 2, "phase 1 until 20 homes")
	set_homes(7)
	check(state.call(&"homes_line") == "7 of 20 homes found", "7 reads '7 of 20 homes found'")
	set_homes(20)
	check(state.call(&"homes_line") == "20 of 20 homes found", "20 reads '20 of 20 homes found'")
	set_homes(23)
	check(state.call(&"homes_line") == "23 homes found", "23 reads '23 homes found'")
	set_homes(0)
	# Three ready animals in the wagon, as the undo driver does.
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten", "duckling"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), wagon.position + Vector2(0, 120))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(5.0)
	# A pal is not a home found.
	var pal_uid: String = ready_animal("hedgehog")
	check(state.call(&"keep_as_pal", pal_uid) and state.get(&"homes_found") == 0, "keeping a pal does not count")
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
	# The notice board's card.
	set_homes(6)
	events.emit_signal(&"board_requested")
	await wait(0.5)
	check(req_card.visible and req_card.get(&"_board") and req_card.call(&"_homes_text") == "6 of 20 homes found", "the notice board's card reads '6 of 20 homes found'")
	await shot("c1_board")
	await click(center(req_card.get(&"_back")))
	await wait(0.3)
	# An adopter's card: no line while choosing, the line on the result.
	events.emit_signal(&"adopter_visited", StringName(ids[0]))
	await wait(0.5)
	check(not req_card.get(&"_board"), "an adopter's card is not the board: no line while choosing")
	await shot("c2_choosing")
	var tiles: Array = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.6)
	var undo: Control = req_card.get(&"_undo")
	var keep: Control = req_card.get(&"_keep")
	check(req_card.call(&"_homes_text") == "7 of 20 homes found" and state.get(&"homes_found") == 6, "the result reads '7 of 20 homes found' while 6 are saved")
	await shot("c3_result")
	await click(center(undo))
	await wait(0.4)
	check(state.get(&"homes_found") == 6, "undo leaves the count at 6")
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.4)
	await click(center(keep))
	await wait(0.5)
	check(state.get(&"homes_found") == 7 and state.get(&"level") == 1 and state.get(&"phase") == 1, "the tick makes it 7")
	# The bag: two tabs, the bag first.
	var bag_button: Control = find_script(main, "BagButton")
	await click(center(bag_button))
	await wait(0.4)
	var tabs: Dictionary = bag_card.get(&"_tabs")
	var panel: Control = bag_card.get(&"_panel")
	check(bag_card.visible and bag_card.get(&"_page") == &"bag" and tabs.size() == 2, "the bag opens on what it holds, with two tabs")
	for page: StringName in tabs:
		check(panel.get_global_rect().encloses((tabs[page] as Control).get_global_rect()), "the %s tab is inside the card" % page)
	check(not (tabs[&"bag"] as Control).get_global_rect().intersects((tabs[&"journey"] as Control).get_global_rect()), "the tabs do not overlap")
	await shot("c4_bag")
	await click(center(tabs[&"journey"]))
	await wait(0.3)
	check(bag_card.visible and bag_card.get(&"_page") == &"journey", "the badge tab shows the Journey page")
	await shot("c5_journey_7")
	await click(center(tabs[&"bag"]))
	await wait(0.3)
	check(bag_card.get(&"_page") == &"bag", "the satchel tab goes back to the bag")
	await click(center(tabs[&"journey"]))
	await wait(0.2)
	set_homes(0)
	await wait(0.2)
	await shot("c6_journey_0")
	set_homes(13)
	await wait(0.2)
	await shot("c7_journey_13")
	set_homes(20)
	await wait(0.2)
	await shot("c8_journey_20")
	set_homes(23)
	await wait(0.2)
	await shot("c9_journey_23")
	await click(Vector2(40, 700))
	await wait(0.3)
	check(not bag_card.visible and player.get(&"input_enabled"), "a tap off the card closes it")
	await click(center(bag_button))
	await wait(0.3)
	check(bag_card.get(&"_page") == &"bag", "opened again, the bag shows first")
	await click(Vector2(40, 700))
	await wait(0.3)
	# The tenth home is level 2; the twentieth is the end of phase 1.
	set_homes(19)
	events.emit_signal(&"adopter_visited", StringName(ids[1]))
	await wait(0.5)
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.5)
	check(req_card.call(&"_homes_text") == "20 of 20 homes found", "the twentieth result reads '20 of 20 homes found'")
	await shot("c10_result_20")
	await click(center(keep))
	await wait(0.5)
	check(state.get(&"homes_found") == 20 and state.get(&"level") == 3 and state.get(&"phase") == 1 and state.call(&"is_ticked", &"homes"), "20 homes: level 3, the homes ticked, and phase 1 goes on until its list is done")
	# Its 'Level 3!' banner is put away.
	await wait(1.6)
	await click(Vector2(120, 600))
	await wait(0.3)
	set_homes(9)
	events.emit_signal(&"adopter_visited", StringName(ids[2]))
	await wait(0.5)
	tiles = req_card.get(&"_tiles")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.4)
	await click(Vector2(40, 700))
	await wait(0.5)
	check(state.get(&"homes_found") == 10 and state.get(&"level") == 2 and state.get(&"phase") == 1, "the tenth home is level 2")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
