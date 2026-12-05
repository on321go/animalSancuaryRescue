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
	var events: Node = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	build = find_script(main, "BuildMode")
	var card: Control = find_script(main, "ShopCard")
	if phase == "2":
		check(state.call(&"owns_plan", &"fence") and state.call(&"owns_plan", &"lantern") and not state.call(&"owns_plan", &"path"), "plans survive a relaunch: %s" % [state.get(&"plans")])
		check(state.get(&"tokens") == 1, "tokens survive a relaunch")
		check(count_script(main, "BuiltPiece") == 8, "the lantern stands after relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	# No plans yet: build mode has an empty tray and a hint.
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	for i: int in 6: state.call(&"add_item", &"wood")
	for i: int in 3: state.call(&"add_item", &"stone")
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	var hint: Control = build.get(&"_hint")
	check(build.get(&"active") == true and hint.visible and (build.get(&"_items") as Array).is_empty(), "with no plans the tray is empty and the hint shows")
	await shot("s1_no_plans")
	await click(screen_of(Vector2i(13, 6)))
	check((state.get(&"placed") as Array).size() == 6 and shed(&"wood") == 6, "a tap builds nothing without a plan")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	# To town, and the shop.
	events.emit_signal(&"fast_travel_requested", &"town")
	await wait(0.6)
	check(not (build.get(&"_hammer") as Control).visible, "no hammer in town")
	# The plans are sold inside the shop now: in through the hall's door.
	var island_now: Node2D = main.get_tree().get_first_node_in_group(&"island")
	island_now.call(&"enter_shop")
	await wait(1.2)
	check(island_now.call(&"in_shop"), "the hall's door leads into the shop")
	var shop: Node2D = find_script(main, "PlanShop")
	check(shop != null and card != null, "the plan board and the shop card exist")
	var at: Vector2 = shop.get_viewport().get_canvas_transform() * (shop.global_position + Vector2(0, -40))
	print("stall on screen at ", at)
	await shot("s2_town")
	await click(at)
	var t: float = 0.0
	while not card.visible and t < 10.0:
		await wait(0.1); t += 0.1
	check(card.visible and player.position.distance_to(shop.global_position) < 110.0, "tapping the plan board in the shop walks over and opens the plan shop (%.1fs)" % t)
	await wait(0.2)
	await shot("s3_shop_no_tokens")
	var buttons: Dictionary = card.get(&"_buttons")
	await click(center(buttons[&"fence"]))
	check(not state.call(&"owns_plan", &"fence"), "with no tokens a tap on a price buys nothing")
	state.set(&"tokens", 10)
	await wait(0.1)
	await click(center(buttons[&"fence"]))
	await wait(0.1)
	check(state.call(&"owns_plan", &"fence") and state.get(&"tokens") == 7, "tapping the fence price buys the plan for 3 tokens")
	await click(center(buttons[&"fence"]))
	check(state.get(&"tokens") == 7, "tapping an owned plan does nothing")
	await click(center(buttons[&"lantern"]))
	await wait(0.1)
	check(state.call(&"owns_plan", &"lantern") and state.get(&"tokens") == 1, "the lantern plan costs 6")
	await click(center(buttons[&"path"]))
	check(not state.call(&"owns_plan", &"path") and state.get(&"tokens") == 1, "a plan that costs more than the purse is refused")
	await wait(0.5)
	await shot("s4_shop_bought")
	await click(Vector2(40, 360))
	await wait(0.2)
	check(not card.visible and player.get("input_enabled") == true, "a tap outside closes the shop")
	var save_text: String = FileAccess.get_file_as_string("user://save.json")
	check(save_text.contains("\"plans\"") and save_text.contains("lantern"), "buying saved the game")
	# Home again: the tray now has the two plans; build a lantern.
	events.emit_signal(&"fast_travel_requested", &"home")
	await wait(0.6)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	var items: Array = build.get(&"_items")
	check(items.size() == 2 and not hint.visible, "the tray shows the two plans owned")
	await click(center(items[1]))
	var spot: Vector2i = on_screen_open()[8]
	await click(screen_of(spot))
	await wait(0.2)
	var biome: Node = sanc.get(&"_biome")
	var grid: AStarGrid2D = biome.get(&"grid")
	check(sanc.call(&"has_piece", spot) and shed(&"wood") == 4 and shed(&"stone") == 2, "a lantern is built for 2 wood and 1 stone")
	check(grid.is_point_solid((sanc.get(&"origin") as Vector2i) + spot), "a lantern blocks its cell")
	await shot("s5_lantern")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	print("FAILS %d" % fails)
	quit(fails)
