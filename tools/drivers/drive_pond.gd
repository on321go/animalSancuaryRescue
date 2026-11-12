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
	var card: Control = find_script(main, "FoundPlanCard")
	if phase == "2":
		check(state.call(&"owns_plan", &"duck_pond") and find_script(main, "FoundPlan") == null, "after a relaunch the plan is owned and no longer lies by the pond")
		check(sanc.call(&"piece_id", Vector2i(13, 6)) == &"duck_pond", "the duck pond is where it was built")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var scroll: Node2D = find_script(main, "FoundPlan")
	check(scroll != null, "a rolled-up plan lies in the world")
	var at_cell: Vector2i = biome.call(&"world_to_cell", scroll.position)
	print("plan at cell ", at_cell, " terrain ", biome.call(&"terrain_at", at_cell))
	check(Vector2(at_cell).distance_to(Vector2(34, 98)) < 9.0 and biome.call(&"section_at", at_cell) == 2, "it is beside the small pond in the west of Duck Pond")
	var route: PackedVector2Array = biome.call(&"find_path", player.position, scroll.position)
	check(route.size() > 10, "it can be walked to from home (%d steps)" % route.size())
	# Not for sale.
	var shop: Control = find_script(main, "ShopCard")
	check(not (shop.get(&"_buttons") as Dictionary).has(&"duck_pond"), "the shop does not list it")
	player.position = scroll.position + Vector2(-150, -120)
	player.position = biome.call(&"cell_to_world", biome.call(&"nearest_walkable", biome.call(&"world_to_cell", player.position)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	await shot("k1_plan_in_woods")
	await click(scroll.get_viewport().get_canvas_transform() * (scroll.global_position + Vector2(0, -10)))
	var t: float = 0.0
	while not card.visible and t < 10.0:
		await wait(0.1); t += 0.1
	check(card.visible and state.call(&"owns_plan", &"duck_pond"), "tapping it walks over, picks it up and shows what was found (%.1fs)" % t)
	await wait(0.3)
	check(not is_instance_valid(scroll) or scroll.is_queued_for_deletion(), "the plan is gone from the ground")
	check(FileAccess.get_file_as_string("user://save.json").contains("duck_pond"), "finding it saved the game")
	await shot("k2_found_card")
	await click(Vector2(100, 600))
	await wait(0.2)
	check(not card.visible and player.get("input_enabled") == true, "a tap puts the card away")
	# Next morning it does not come back.
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await wait(0.6)
	check(find_script(main, "FoundPlan") == null, "next morning there is no plan lying there")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	biome = sanc.get(&"_biome")
	grid = biome.get(&"grid")
	# Build the pond.
	(state.get(&"shed") as Dictionary)[&"stone"] = 8
	(state.get(&"shed") as Dictionary)[&"feather"] = 2
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	check((build.get(&"_items") as Array).size() == 1 and build.get(&"_item") == &"duck_pond", "the tray holds the duck pond plan")
	await click(screen_of(Vector2i(13, 6)))
	await wait(0.2)
	check(sanc.call(&"piece_id", Vector2i(13, 6)) == &"duck_pond" and shed(&"stone") == 0 and shed(&"feather") == 0, "a duck pond is built for 8 stone and 2 feathers")
	check(grid.is_point_solid(origin + Vector2i(13, 6)), "it blocks walking")
	var pond: Node2D = main.get_tree().get_first_node_in_group(&"duck_pond")
	check(pond != null and pond.get_parent() == sanc, "it lies flat on the ground, under everyone")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	# A healed duckling goes for a paddle; a healed bunny does not.
	var duck: String = state.call(&"add_rescued", state.call(&"species_by_id", "duckling"))
	var bunny: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	for uid: String in [duck, bunny]:
		rec(uid).care_days_done = 99
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
	await wait(1.5)
	check(resident(duck).call(&"is_playful"), "the duckling is well enough to wander")
	Engine.time_scale = 6.0
	var paddled: bool = false
	var bunny_there: bool = false
	t = 0.0
	while t < 240.0 and not paddled:
		await wait(1.0); t += 1.0
		paddled = resident(duck).position.distance_to(pond.global_position) < 20.0
		bunny_there = bunny_there or resident(bunny).position.distance_to(pond.global_position) < 20.0
	Engine.time_scale = 1.0
	check(paddled, "the duckling went to the pond (after %.0f game seconds)" % t)
	check(not bunny_there, "the bunny did not")
	await wait(0.3)
	await shot("k3_paddling")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
