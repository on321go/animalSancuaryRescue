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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	if phase == "2":
		# An older save: 3 beds, 3 waiting, six animals, a fence on what is now a waiting spot.
		state.call(&"reset")
		var old: Dictionary = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
		old.erase("starter_beds")
		old.pen_capacity = 3
		old.waiting_capacity = 3
		old.placed = [{"id": "fence", "x": 9, "y": 8}, {"id": "fence", "x": 12, "y": 12}]
		old.shed = {"wood": 1}
		state.call(&"load_save", old)
		for i: int in 6:
			state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling"][i % 3]))
		check(state.call(&"room_left") == 4, "an older save now has room for 10: %d left after 6" % state.call(&"room_left"))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	if phase == "2":
		check((state.get(&"placed") as Array).size() == 7 and shed(&"wood") == 3 and count_script(main, "BuiltPiece") == 8, "the fence on the new waiting spot was handed back as 2 wood; the other stays")
		check(count_script(main, "Resident") == 6, "six residents")
		player.position = sanc.position + Vector2(6.5, 7.2) * 64.0
		player.get("camera").call(&"reset_smoothing")
		await wait(0.5)
		await shot("p2_old_save_six")
		print("FAILS %d" % fails)
		quit(fails)
		return
	check(state.call(&"room_left") == 10, "a new game has room for 10")
	for i: int in 10:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling"][i % 3]))
		sanc.call(&"welcome", (state.get(&"animals") as Dictionary)[uid], sanc.position + Vector2(640, 600))
	await wait(4.0)
	check(state.call(&"room_left") == 0 and state.call(&"can_explore") == &"full", "ten animals fill it; trips stop")
	check(count_script(main, "Resident") == 10, "ten residents have a spot")
	var spots: Array = sanc.get(&"_spots")
	check(spots.size() == 4 and not spots.has(""), "six beds and four waiting spots all taken")
	var eleventh: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	sanc.call(&"welcome", (state.get(&"animals") as Dictionary)[eleventh], sanc.position)
	check(count_script(main, "Resident") == 10, "an eleventh gets no spot (the wagon never brings one)")
	player.position = sanc.position + Vector2(6.5, 7.2) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	await shot("p1_ten_animals")
	print("FAILS %d" % fails)
	quit(fails)
