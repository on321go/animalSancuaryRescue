extends SceneTree
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var sanc: Node2D
var player: Node2D
var build: Control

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

func drag(from: Vector2, to: Vector2) -> void:
	await mouse(from, true)
	for i: int in 8:
		var m: InputEventMouseMotion = InputEventMouseMotion.new()
		m.position = from.lerp(to, (i + 1) / 8.0)
		m.global_position = m.position
		m.relative = (to - from) / 8.0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)
		await process_frame
	await mouse(to, false)

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func count_script(node: Node, cls: String) -> int:
	var sc: Script = node.get_script()
	var n: int = 1 if sc and sc.get_global_name() == cls else 0
	for c: Node in node.get_children():
		n += count_script(c, cls)
	return n

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func screen_of(cell: Vector2i) -> Vector2:
	return sanc.get_canvas_transform() * (sanc.position + (Vector2(cell) + Vector2(0.5, 0.5)) * 64.0)

func on_screen_open() -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for cell: Vector2i in sanc.get(&"_open_cells"):
		var p: Vector2 = screen_of(cell)
		if p.x > 120 and p.x < 1160 and p.y > 110 and p.y < 540:
			res.append(cell)
	return res

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func resident(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func item_button(id: StringName) -> Control:
	for b: Control in build.get(&"_items"):
		if (b.get(&"data") as Resource).get(&"id") == id:
			return b
	return null

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var events: Node = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	build = find_script(main, "BuildMode")
	var card: Control = find_script(main, "AnimalCard")
	if phase == "2":
		var uids2: Array = (state.get(&"animals") as Dictionary).keys()
		check(count_script(main, "Resident") == 10, "ten residents after relaunch")
		check(state.call(&"bed_of", rec("kitten_2")) == Vector2i(5, 4) and rec("kitten_2").care_target == 2, "the comfy bed and its sleeper survive: target %d" % rec("kitten_2").care_target)
		check(sanc.call(&"piece_id", Vector2i(5, 4)) == &"comfy_bed", "the comfy bed stands where it was")
		var beds: int = 0
		var none: int = 0
		for u: String in uids2:
			if rec(u).status == "adopted": continue
			if state.call(&"bed_of", rec(u)).x >= 0: beds += 1
			else: none += 1
		check(beds == 8 and none == 2, "eight animals in beds, two waiting: %d, %d" % [beds, none])
		print("FAILS %d" % fails)
		quit(fails)
		return
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	var uids: Array[String] = []
	for i: int in 10:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling"][i % 3]))
		uids.append(uid)
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(640, 600))
	await wait(3.5)
	var ok: bool = true
	for i: int in 10:
		var has_bed: bool = state.call(&"bed_of", rec(uids[i])).x >= 0
		ok = ok and has_bed == (i < 6) and rec(uids[i]).care_target == (3 if i < 6 else 5)
	check(ok, "the first six have pen beds and need 3; the four waiting need 5")
	check(state.call(&"bed_of", rec(uids[0])) == Vector2i(3, 2) and state.call(&"bed_of", rec(uids[1])) == Vector2i(5, 4), "beds fill in the old order")
	check(state.call(&"room_left") == 0, "ten is full")
	await shot("d1_ten")
	for id: StringName in [&"bed", &"comfy_bed", &"fence"]:
		(state.get(&"plans") as Array).append(id)
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	(state.get(&"shed") as Dictionary)[&"feather"] = 20
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	await click(center(item_button(&"bed")))
	await wait(0.1)
	var open_all: Array = sanc.get(&"_open_cells")
	check(open_all.has(Vector2i(4, 3)) and not open_all.has(Vector2i(3, 2)), "with a bed picked, spots inside the pen glow; its fence line and taken beds do not")
	await click(center(item_button(&"fence")))
	await wait(0.1)
	check(not (sanc.get(&"_open_cells") as Array).has(Vector2i(4, 3)), "with a fence picked, nothing in the pen glows")
	await click(center(item_button(&"bed")))
	# A bed outside the pen, and one inside.
	var out_bed: Vector2i = Vector2i(13, 6)
	await click(screen_of(out_bed))
	await click(screen_of(Vector2i(4, 3)))
	await wait(0.2)
	check(sanc.call(&"piece_id", out_bed) == &"bed" and sanc.call(&"piece_id", Vector2i(4, 3)) == &"bed" and shed(&"wood") == 16 and shed(&"feather") == 16, "two beds built, 2 wood and 2 feathers each")
	check(state.call(&"room_left") == 2, "two more beds, room for two more")
	# Comfy: tap an occupied starter bed to upgrade it in place.
	await click(center(item_button(&"comfy_bed")))
	await wait(0.1)
	check((sanc.get(&"_open_cells") as Array).has(Vector2i(5, 4)), "with the comfy bed picked, plain beds glow")
	await click(screen_of(Vector2i(5, 4)))
	await wait(0.2)
	check(sanc.call(&"piece_id", Vector2i(5, 4)) == &"comfy_bed" and shed(&"wood") == 14 and shed(&"feather") == 12, "a tap makes the plain bed comfy: 2 more wood, 4 more feathers")
	check(state.call(&"bed_of", rec(uids[1])) == Vector2i(5, 4) and rec(uids[1]).care_target == 2, "its sleeper stays and now needs 2")
	await shot("d2_beds_built")
	# An occupied bed: the bin refuses, a move takes the sleeper along.
	await click(center(item_button(&"bed")))
	await click(screen_of(Vector2i(7, 4)))
	await wait(0.1)
	check(build.get(&"_piece") == Vector2i(7, 4), "tapping a bed picks it up")
	await click(center(build.get(&"_bin")))
	await wait(0.2)
	check(sanc.call(&"piece_id", Vector2i(7, 4)) == &"bed", "the bin does not take a bed someone sleeps in")
	await click(screen_of(Vector2i(7, 4)))
	await click(screen_of(Vector2i(7, 4)))
	await wait(0.1)
	var moved_to: Vector2i = Vector2i(15, 6)
	if build.get(&"_piece") != Vector2i(7, 4):
		await click(screen_of(Vector2i(7, 4)))
	await click(screen_of(moved_to))
	await wait(3.5)
	check(sanc.call(&"piece_id", moved_to) == &"bed" and state.call(&"bed_of", rec(uids[5])) == moved_to and rec(uids[5]).care_target == 4, "moved out of the pen, its sleeper comes along and now needs 4")
	var r5: Node2D = resident(uids[5])
	check(r5.position.distance_to(sanc.position + (Vector2(moved_to) + Vector2(0.5, 0.5)) * 64.0) < 40.0, "the animal hopped over to the moved bed")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	# Choose a bed for a waiting animal from its card.
	var waiter: String = uids[7]
	rec(waiter).needs_today = []
	events.emit_signal(&"animal_card_requested", waiter)
	await wait(0.4)
	var bed_button: Control = card.get(&"_bed")
	check(card.visible and bed_button.visible, "the card of an animal at the sanctuary has a bed button")
	await shot("d3_card")
	await click(center(bed_button))
	await wait(0.3)
	check(not card.visible and build.get(&"active") == true and build.get(&"_assigning") == waiter, "the bed button closes the card and asks for a bed")
	var glow: Array = sanc.get(&"_open_cells")
	check(glow.size() == 2 and glow.has(out_bed) and glow.has(Vector2i(4, 3)) and glow.has(Vector2i(7, 4)) == false, "only free beds glow: %s" % [glow])
	await shot("d4_choose_bed")
	await click(screen_of(Vector2i(5, 4)))
	await wait(0.2)
	check(build.get(&"active") == true and state.call(&"bed_of", rec(waiter)).x < 0, "a tap on a taken bed changes nothing")
	await click(screen_of(out_bed))
	await wait(3.5)
	check(build.get(&"active") == false and state.call(&"bed_of", rec(waiter)) == out_bed and rec(waiter).care_target == 4, "a tap on a free bed moves it in; it now needs 4")
	check(resident(waiter).position.distance_to(sanc.position + (Vector2(out_bed) + Vector2(0.5, 0.5)) * 64.0) < 40.0 and player.get("input_enabled") == true, "it hopped to its bed and the player is free")
	check((sanc.get(&"_spots") as Array).count("") == 1, "its waiting spot is free again")
	# Backing out of choosing.
	events.emit_signal(&"bed_pick_requested", uids[8])
	await wait(0.2)
	await click(center(build.get(&"_done")))
	await wait(0.2)
	check(build.get(&"active") == false and state.call(&"bed_of", rec(uids[8])).x < 0, "the tick backs out without choosing")
	# A newcomer takes the best free bed: the one in the pen.
	rec(uids[9]).status = "adopted"
	events.emit_signal(&"adoption_completed", uids[9], &"baker", 1)
	var newcomer: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	sanc.call(&"welcome", rec(newcomer), sanc.position + Vector2(640, 600))
	check(state.call(&"bed_of", rec(newcomer)) == Vector2i(4, 3) and rec(newcomer).care_target == 3, "a newcomer takes the free pen bed first")
	await wait(1.5)
	await shot("d5_after")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
