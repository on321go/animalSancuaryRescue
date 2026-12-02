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
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	build = find_script(main, "BuildMode")
	var pens: Array = state.get(&"pens")
	if phase == "2":
		check(pens.size() == 2 and state.call(&"pen_rect", pens[0]) == Rect2i(2, 3, 7, 4) and state.call(&"pen_rect", pens[1]) == Rect2i(11, 11, 4, 3), "both pens are where they were left: %s" % [pens])
		check(rec("bunny_1").care_target == 3 and rec("kitten_2").care_target == 4 and rec("duckling_3").care_target == 4, "healing by pen survives a relaunch: %d %d %d" % [rec("bunny_1").care_target, rec("kitten_2").care_target, rec("duckling_3").care_target])
		check(count_script(main, "BuiltPiece") == 10, "two pens and eight beds stand")
		print("FAILS %d" % fails)
		quit(fails)
		return
	check(pens.size() == 1 and count_script(main, "BuiltPiece") == 7, "a new game shows the first pen and its six beds")
	player.position = sanc.position + Vector2(10.5, 10.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	var uids: Array[String] = []
	for i: int in 3:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling"][i % 3]))
		uids.append(uid)
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(640, 600))
	await wait(2.5)
	for id: StringName in [&"bed", &"pen_small", &"pen_big", &"fence"]:
		(state.get(&"plans") as Array).append(id)
	(state.get(&"shed") as Dictionary)[&"wood"] = 40
	(state.get(&"shed") as Dictionary)[&"stone"] = 20
	(state.get(&"shed") as Dictionary)[&"feather"] = 10
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	check((build.get(&"_items") as Array).size() == 4, "the tray shows the four plans owned")
	await shot("n1_tray")
	# A small pen, put down centred on a tap.
	await click(center(item_button(&"pen_small")))
	await wait(0.1)
	var glow: Array = sanc.get(&"_open_cells")
	check(glow.has(Vector2i(13, 12)) and glow.has(Vector2i(12, 14)) and not glow.has(Vector2i(17, 14)) and not glow.has(Vector2i(5, 4)) and not glow.has(Vector2i(13, 9)), "the glow covers the ground a small pen could stand on: not the first pen, the road or the pal space")
	await click(screen_of(Vector2i(13, 12)))
	await wait(0.2)
	check(pens.size() == 1 and shed(&"wood") == 40 and sanc.call(&"ghost_fits") and sanc.call(&"ghost_at", Vector2i(11, 11)) and sanc.call(&"ghost_at", Vector2i(14, 13)) and not sanc.call(&"ghost_at", Vector2i(15, 13)), "the first tap only shows a see-through pen, 4 by 3 round the tap")
	await shot("n0_ghost")
	await click(screen_of(Vector2i(13, 9)))
	await wait(0.1)
	check(pens.size() == 1 and not sanc.call(&"ghost_fits") and sanc.call(&"ghost_at", Vector2i(13, 9)), "tapped over the road, it moves there and shows it does not fit")
	await shot("n0_ghost_red")
	await click(screen_of(Vector2i(13, 9)))
	check(pens.size() == 1, "tapping one that does not fit builds nothing")
	await click(screen_of(Vector2i(13, 12)))
	await click(screen_of(Vector2i(12, 11)))
	await wait(0.2)
	check(not sanc.call(&"ghost_at", Vector2i(12, 11)), "once built, the see-through pen is gone")
	check(pens.size() == 2 and state.call(&"pen_rect", pens[1]) == Rect2i(11, 11, 4, 3) and shed(&"wood") == 34 and shed(&"stone") == 18, "a small pen is built round the tap for 6 wood and 2 stone")
	check(not sanc.call(&"can_build_at", Vector2i(12, 12), state.call(&"buildable_by_id", &"fence")) and sanc.call(&"can_build_at", Vector2i(12, 12), state.call(&"buildable_by_id", &"bed")), "only a bed can go inside a pen")
	await click(screen_of(Vector2i(12, 12)))
	check(pens.size() == 2 and shed(&"wood") == 34, "a second pen cannot overlap the first")
	# A bed in the new pen heals at the pen rate.
	await click(center(item_button(&"bed")))
	await click(screen_of(Vector2i(12, 12)))
	await wait(0.2)
	check(sanc.call(&"piece_id", Vector2i(12, 12)) == &"bed", "with a bed picked, a tap on the pen floor builds a bed")
	sanc.call(&"assign_bed", uids[0], Vector2i(12, 12))
	check(rec(uids[0]).care_target == 3, "a bed in the built pen needs 3")
	# A bed outside, then a pen put down over it.
	await click(screen_of(Vector2i(6, 12)))
	sanc.call(&"assign_bed", uids[1], Vector2i(6, 12))
	check(rec(uids[1]).care_target == 4, "a bed outside a pen needs 4")
	await click(center(item_button(&"pen_small")))
	await click(screen_of(Vector2i(6, 12)))
	check(pens.size() == 2 and sanc.call(&"ghost_fits") and build.get(&"_piece") == Vector2i(-1, -1), "tapping the bed with a pen picked shows the see-through pen over it")
	await click(screen_of(Vector2i(6, 12)))
	await wait(0.2)
	check(pens.size() == 3 and rec(uids[1]).care_target == 3, "a pen put down over that bed makes it a pen bed: 3")
	await shot("n2_pens")
	# Pick that pen up by its floor, move it away: the bed stays and is outside again.
	await click(screen_of(Vector2i(5, 13)))
	await wait(0.1)
	check(build.get(&"_pen") == 2 and (build.get(&"_bin") as Control).visible, "tapping a pen's floor picks the pen up")
	await shot("n3_pen_picked")
	await click(screen_of(Vector2i(2, 12)))
	check(state.call(&"pen_rect", pens[2]) == Rect2i(4, 11, 4, 3) and sanc.call(&"ghost_fits"), "a tap shows where the picked-up pen would go, without moving it")
	await click(screen_of(Vector2i(1, 13)))
	await wait(0.2)
	check(state.call(&"pen_rect", pens[2]) == Rect2i(0, 11, 4, 3) and shed(&"wood") == 24, "a tap moves the pen there, free of charge")
	check(sanc.call(&"piece_id", Vector2i(6, 12)) == &"bed" and rec(uids[1]).care_target == 4, "its bed stays behind and is a bed outside a pen again: 4")
	await click(center(build.get(&"_bin")))
	await wait(0.2)
	check(pens.size() == 2 and shed(&"wood") == 30 and shed(&"stone") == 18, "the bin takes the pen away and gives back 6 wood and 2 stone")
	# The first pen is a pen like any other: move it down one row.
	await drag(Vector2(500, 200), Vector2(500, 520))
	await click(screen_of(Vector2i(4, 3)))
	await wait(0.1)
	check(build.get(&"_pen") == 0, "the first pen can be picked up")
	await click(screen_of(Vector2i(6, 4)))
	await click(screen_of(Vector2i(6, 4)))
	check(state.call(&"pen_rect", pens[0]) == Rect2i(2, 2, 7, 4) and not sanc.call(&"ghost_fits"), "it cannot be moved onto the notice board's standing spot")
	await click(screen_of(Vector2i(5, 5)))
	await click(screen_of(Vector2i(5, 5)))
	await wait(0.2)
	check(state.call(&"pen_rect", pens[0]) == Rect2i(2, 3, 7, 4), "moved down a row")
	check(rec(uids[2]).care_target == 4 and state.call(&"bed_of", rec(uids[2])) == Vector2i(7, 2), "the top-row bed is now outside it: its sleeper needs 4")
	await shot("n4_first_pen_moved")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
