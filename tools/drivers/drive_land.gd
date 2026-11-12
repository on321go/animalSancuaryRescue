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
	var biome: Node = sanc.get(&"_biome")
	var grid: AStarGrid2D = biome.get(&"grid")
	var origin: Vector2i = sanc.get(&"origin")
	var card: Control = find_script(main, "LandCard")
	var fence: Resource = state.call(&"buildable_by_id", &"fence")
	if phase == "2":
		check(state.get(&"land") == 2 and biome.call(&"terrain_at", origin + Vector2i(5, -3)) == 8 and biome.call(&"terrain_at", origin + Vector2i(5, 18)) == 8, "both fields are sanctuary ground after a relaunch")
		check(find_script(main, "LandSign") == null, "no sign when every field is owned")
		check(sanc.call(&"piece_id", Vector2i(5, -3)) == &"fence" and (state.get(&"pens") as Array).size() == 2, "the fence and the pen in the north field are still there")
		check(biome.call(&"terrain_at", origin + Vector2i(10, 18)) == 5 and not sanc.call(&"can_build_at", Vector2i(10, 18), fence), "the beach road through the south field is still a road")
		player.position = sanc.position + Vector2(10.5, 17.5) * 64.0
		player.get("camera").call(&"reset_smoothing")
		await wait(0.5)
		check(sanc.call(&"contains", player.position), "standing in the south field counts as at the sanctuary")
		await shot("l5_south_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var sign: Node2D = find_script(main, "LandSign")
	check(sign != null and biome.call(&"world_to_cell", sign.position) == origin + Vector2i(6, -1), "a for-sale sign stands in the north field, just past the hedge")
	check(biome.call(&"terrain_at", origin + Vector2i(5, -3)) == 2 and not sanc.call(&"can_build_at", Vector2i(5, -3), fence), "the north field is plain grass and cannot be built on yet")
	player.position = sanc.position + Vector2(8.5, 0.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	await shot("l1_sign")
	# Standing past the hedge there is no hammer.
	player.position = sanc.position + Vector2(8.5, -2.5) * 64.0
	await wait(0.2)
	check(not (build.get(&"_hammer") as Control).visible, "no hammer on land not owned")
	player.position = sanc.position + Vector2(8.5, 0.5) * 64.0
	await wait(0.2)
	await click(sign.get_viewport().get_canvas_transform() * (sign.global_position + Vector2(0, -40)))
	var t: float = 0.0
	while not card.visible and t < 8.0:
		await wait(0.1); t += 0.1
	check(card.visible, "tapping the sign opens the land card")
	await wait(0.2)
	await shot("l2_card_poor")
	var buy: Control = card.get(&"_buy")
	await click(center(buy))
	check(state.get(&"land") == 0 and card.visible, "with no tokens a tap on the price buys nothing")
	state.set(&"tokens", 65)
	await wait(0.1)
	await shot("l2_card")
	await click(center(buy))
	await wait(0.4)
	check(state.get(&"land") == 1 and state.get(&"tokens") == 45 and not card.visible and player.get("input_enabled") == true, "with enough, a tap buys the field for 20 and closes the card")
	check(biome.call(&"terrain_at", origin + Vector2i(5, -3)) == 8, "its grass becomes sanctuary ground")
	var sign2: Node2D = find_script(main, "LandSign")
	check(sign2 != null and is_instance_valid(sign2) and biome.call(&"world_to_cell", sign2.position) == origin + Vector2i(6, 15), "the sign moves to the south field")
	check(not grid.is_point_solid(origin + Vector2i(6, -1)), "where the old sign stood can be walked on")
	check(FileAccess.get_file_as_string("user://save.json").contains("\"land\": 1"), "buying saved the game")
	await shot("l3_bought")
	# Build in the new field.
	for id: StringName in [&"fence", &"pen_small"]:
		(state.get(&"plans") as Array).append(id)
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	(state.get(&"shed") as Dictionary)[&"stone"] = 6
	player.position = sanc.position + Vector2(8.5, -2.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	check((build.get(&"_hammer") as Control).visible, "the hammer shows while standing in the new field")
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	var glow: Array = sanc.get(&"_open_cells")
	check(glow.has(Vector2i(5, -3)) and glow.has(Vector2i(0, -8)) and not glow.has(Vector2i(5, -9)) and not glow.has(Vector2i(5, 15)), "the new field glows for building, and nothing past its hedge")
	await click(screen_of(Vector2i(5, -3)))
	await wait(0.2)
	check(sanc.call(&"piece_id", Vector2i(5, -3)) == &"fence", "a fence is built in the north field")
	await click(center(item_button(&"pen_small")))
	await click(screen_of(Vector2i(14, -4)))
	await click(screen_of(Vector2i(14, -4)))
	await wait(0.2)
	check((state.get(&"pens") as Array).size() == 2, "and a pen")
	await click(screen_of(Vector2i(14, -8)))
	check(not sanc.call(&"ghost_fits"), "a pen hanging over the hedge does not fit")
	await shot("l4_built_north")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	# The south field.
	check(state.call(&"buy_land") and state.get(&"land") == 2 and state.get(&"tokens") == 5, "the south field costs 40")
	await wait(0.3)
	check(find_script(main, "LandSign") == null or not is_instance_valid(sign2) or sign2.is_queued_for_deletion(), "the sign goes when both are owned")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
