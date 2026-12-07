extends SceneTree
## The player's room at the sanctuary: the house door of the sanctuary's
## building leads into a room on a screen of its own, which is there from the
## start and costs nothing; it has a bed, a rug and a house plant; the door
## inside leads back out; furniture is bought with no home in town, waits in
## the drawer and is placed in the room; the last bed there cannot be put
## away; the bed opens the bedtime card and the next morning starts in the
## room. PHASE=2 checks the piece placed there is saved.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var island: Node2D
var player: Node2D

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

func named(n: Node) -> String:
	var sc: Script = n.get_script()
	return sc.get_global_name() if sc else ""

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		if named(c) == cls:
			return c as Control
	return null

func spot(kind: int) -> Node2D:
	island = main.get_tree().get_first_node_in_group(&"island")
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == kind:
			return n as Node2D
	return null

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	var room: Node = island.get(&"home_room")
	var corner: Vector2i = (room.get_script().get_script_constant_map().FLOORS as Array)[4].position
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		await wait(0.3)
		check(not state.get(&"home_owned") and state.call(&"furniture_room", &"stool") == 4 and state.call(&"furniture_cell", &"stool") == Vector2i(3, 3) and not island.call(&"is_walkable", corner + Vector2i(3, 3)), "after a relaunch the stool is in the room at the sanctuary, where it was put")
		check(not (state.get(&"home_stored") as Array).has(&"bed_s") and state.call(&"beds_out", true) == 2, "and both of the room's beds are out")
		print("FAILS %d" % fails)
		quit(fails)
		return
	# What a new game has.
	var pieces: Array = state.call(&"home_pieces")
	check(not state.get(&"home_owned") and pieces.has(&"bed_s") and pieces.has(&"rug_s") and pieces.has(&"plant_s"), "with no home in town the room at the sanctuary has a bed, a rug and a house plant")
	check(state.call(&"furniture_room", &"bed_s") == 4 and state.call(&"owns_room", 4) and state.get(&"home_rooms") == 1, "they stand in the sanctuary's room, which is not one of the home's rooms")
	check(state.call(&"furniture_count", &"bed") == 1 and state.call(&"furniture_count", &"plant_a") == 1 and state.call(&"furniture_count", &"armchair") == 0, "the count has the room's pieces and not the town home's, which is not owned")
	check(state.call(&"beds_out", true) == 1 and not state.call(&"can_store", &"bed_s"), "the room's one bed cannot be put away")
	# The door: lit from near, leads in.
	var door: Node2D = spot(8)
	check(door != null, "the sanctuary's house door is there to tap")
	player.position = door.position + Vector2(0, 60)
	await wait(0.8)
	check(door.call(&"lit"), "the door lights up when the player is near")
	await shot("s1_door")
	var before: Vector2 = player.position
	await click(door.get_viewport().get_canvas_transform() * (door.position + Vector2(-9, -40)))
	var t: float = 0.0
	while not island.call(&"in_home") and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(island.call(&"in_home") and room.call(&"current_room") == 4 and island.call(&"world_to_cell", player.position) == corner + Vector2i(7, 0), "tapping it leads into the room, just inside its door (%.1f s)" % t)
	check(not hud_card("SleepCard").visible, "and does not open the bedtime card")
	check(not island.call(&"actions_allowed_at", player.position) and (room.get(&"_curtain") as Node2D).visible, "indoors the curtain is up and the wild-animal actions are off")
	check(not island.call(&"is_walkable", corner + Vector2i(10, 1)) and not island.call(&"is_walkable", corner + Vector2i(0, 0)) and island.call(&"is_walkable", corner + Vector2i(7, 4)), "the bed and the plant are in the way, the rug is not")
	await shot("s2_room")
	# Buying with no home, and placing it here.
	state.set(&"purse", 20)
	check(state.call(&"buy_furniture", &"stool") and state.get(&"purse") == 18 and (state.get(&"home_stored") as Array).has(&"stool"), "a stool is bought with no home in town, and waits in the drawer")
	var spots: Array = room.call(&"spots_for", &"stool")
	check(spots.has(Vector2i(3, 3)) and not spots.has(Vector2i(7, 0)) and not spots.has(Vector2i(10, 1)), "it may go on a free square of this room, not in the doorway or on the bed")
	state.call(&"move_furniture", &"stool", Vector2i(3, 3), 4)
	await wait(0.3)
	check(not island.call(&"is_walkable", corner + Vector2i(3, 3)) and state.call(&"furniture_room", &"stool") == 4, "placed, it stands in the room")
	# A second bed frees the first.
	state.set(&"purse", 20)
	state.call(&"buy_furniture", &"bed")
	state.call(&"move_furniture", &"bed#2" if (state.get(&"furniture") as Array).has(&"bed#2") else &"bed", Vector2i(1, 2), 4)
	await wait(0.3)
	check(state.call(&"beds_out", true) == 2 and state.call(&"can_store", &"bed_s") and state.call(&"beds_out") == 1, "with a second bed in the room either can be put away, and the home's count of beds is its own")
	check(state.call(&"store_furniture", &"bed_s") and not state.call(&"can_store", (state.get(&"furniture") as Array).back()), "one is put away and the other must stay")
	state.call(&"move_furniture", &"bed_s", Vector2i(10, 1), 4)
	await wait(0.3)
	# The hammer shows here.
	var arrange: Control = hud_card("HomeArrange")
	check(arrange != null and (arrange.get(&"_hammer") as Control).visible, "the hammer shows in the room")
	await shot("s3_furnished")
	# Out again.
	var exit_door: Node2D = null
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == 2 and room.call(&"room_at", (n as Node2D).position + Vector2(0, 40)) == 4:
			exit_door = n as Node2D
	await click(exit_door.get_viewport().get_canvas_transform() * (exit_door.position + Vector2(0, -40)))
	t = 0.0
	while island.call(&"in_home") and t < 8.0:
		await wait(0.2)
		t += 0.2
	await wait(0.6)
	check(not island.call(&"indoors") and player.position.distance_to(before) < 200.0, "the door inside leads back out to the front of the building (%.1f s)" % t)
	# Bed: the bedtime card, and the next morning starts in the room.
	island.call(&"enter_sanctuary", true)
	await wait(0.4)
	var bed: Node2D = null
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == 3 and not n.is_queued_for_deletion() and room.call(&"room_at", (n as Node2D).position) == 4:
			bed = n as Node2D
	await click(bed.get_viewport().get_canvas_transform() * (bed.position + Vector2(0, -50)))
	var sleep_card: Control = hud_card("SleepCard")
	t = 0.0
	while not sleep_card.visible and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(sleep_card.visible and state.get(&"wake_at_sanctuary") and not state.get(&"wake_in_home"), "tapping the bed opens the bedtime card (%.1f s)" % t)
	var day_before: int = state.get(&"day")
	var old_island: Node = island
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(0.6)
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(2.5)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	room = island.get(&"home_room")
	check(state.get(&"day") == day_before + 1 and island != old_island and island.call(&"in_home") and room.call(&"current_room") == 4, "the next morning the island is made anew and the player starts in the room (day %d)" % state.get(&"day"))
	await shot("s4_morning")
	# With nowhere remembered, the door inside leads to the sanctuary's door.
	island.call(&"leave_home")
	t = 0.0
	while island.call(&"indoors") and t < 8.0:
		await wait(0.2)
		t += 0.2
	await wait(0.6)
	var sanc: Node2D = island.get(&"sanctuary")
	check(not island.call(&"indoors") and Vector2(island.call(&"world_to_cell", player.position) - (sanc.get(&"door_cell") as Vector2i)).length() < 2.5, "and from there the door leads out to the sanctuary's door")
	await shot("s5_outside")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
