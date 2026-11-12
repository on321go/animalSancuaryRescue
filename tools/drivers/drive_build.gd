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
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	build = find_script(main, "BuildMode")
	var biome: Node = sanc.get(&"_biome")
	var grid: AStarGrid2D = biome.get(&"grid")
	var origin: Vector2i = sanc.get(&"origin")
	if phase == "2":
		var title: Node = find_script(main, "TitleCard")
		check(title != null, "relaunch found the save")
		var placed: Array = state.get(&"placed")
		check(placed.size() == 9, "3 built things and 6 beds in the save")
		check(count_script(main, "BuiltPiece") == 10, "3 pieces standing after relaunch")
		for p: Dictionary in placed:
			if p.id == "bed": continue
			var solid: bool = grid.is_point_solid(origin + Vector2i(int(p.x), int(p.y)))
			check(solid == (p.id == "fence"), "%s at (%d,%d) blocks walking: %s" % [p.id, p.x, p.y, solid])
		await shot("b7_relaunch_under_title")
		# A new morning rebuilds the island: pieces come back.
		main.call(&"show_world", "res://scenes/island/island.tscn")
		await wait(0.5)
		check(count_script(main, "BuiltPiece") == 10, "3 pieces standing after the island is rebuilt")
		print("FAILS %d" % fails)
		quit(fails)
		return
	(state.get(&"plans") as Array).append(&"fence")
	(state.get(&"plans") as Array).append(&"path")
	var hammer: Control = build.get(&"_hammer")
	check(build != null and hammer.visible, "hammer shows at the sanctuary")
	# Out in the meadow there is no hammer.
	var home: Vector2 = player.position
	player.position = home + Vector2(-64 * 30, 0)
	await wait(0.2)
	check(not hammer.visible, "no hammer away from the sanctuary")
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	for i: int in 8: state.call(&"add_item", &"wood")
	for i: int in 6: state.call(&"add_item", &"stone")
	state.call(&"add_item", &"berry")
	await shot("b1_hammer")
	await click(center(hammer))
	await wait(0.3)
	check(build.get(&"active") == true, "tapping the hammer starts build mode")
	check(shed(&"wood") == 8 and shed(&"stone") == 6 and state.call(&"slots_used") == 1, "the bag was tipped into the shed, berries kept")
	check(player.get("input_enabled") == false, "player stands still while building")
	var open: Array[Vector2i] = on_screen_open()
	check(open.size() > 20, "glowing spots on screen: %d (of %d)" % [open.size(), (sanc.get(&"_open_cells") as Array).size()])
	await shot("b2_build_mode")
	# No spot is on the road, in the pen, on a prop or reserved.
	var bad: int = 0
	for cell: Vector2i in sanc.get(&"_open_cells"):
		if grid.is_point_solid(origin + cell) or biome.call(&"terrain_at", origin + cell) != 8:
			bad += 1
	check(bad == 0, "no glowing spot is on a road or something solid")
	# Build two fences in a row: the fence stays picked.
	var a: Vector2i = open[0]
	var b: Vector2i = Vector2i(-1, -1)
	for c: Vector2i in open:
		if c == a + Vector2i(1, 0): b = c
	if b.x < 0: b = open[1]
	await click(screen_of(a))
	await click(screen_of(b))
	await wait(0.2)
	check(sanc.call(&"has_piece", a) and sanc.call(&"has_piece", b) and shed(&"wood") == 4, "two taps build two fences for 4 wood")
	check(grid.is_point_solid(origin + a), "a fence blocks its cell")
	# Pick the stone path in the tray and lay one.
	var items: Array = build.get(&"_items")
	await click(center(items[1]))
	var c2: Vector2i = on_screen_open()[5]
	await click(screen_of(c2))
	await wait(0.2)
	check(sanc.call(&"has_piece", c2) and shed(&"stone") == 4 and not grid.is_point_solid(origin + c2), "a stone path is laid for 2 stone and can be walked on")
	await shot("b3_built")
	# A tap where nothing can go builds nothing.
	var before: int = (state.get(&"placed") as Array).size()
	var pen_cell: Vector2i = Vector2i(4, 3)
	var road_cell: Vector2i = Vector2i(-1, -1)
	for y: int in 15:
		for x: int in 20:
			if road_cell.x < 0 and biome.call(&"terrain_at", origin + Vector2i(x, y)) == 5:
				var sp: Vector2 = screen_of(Vector2i(x, y))
				if sp.x > 120 and sp.x < 1160 and sp.y > 110 and sp.y < 540:
					road_cell = Vector2i(x, y)
	await click(screen_of(road_cell))
	await click(screen_of(pen_cell))
	await click(screen_of(sanc.get(&"shed_cell") + Vector2i(0, 1)))
	check((state.get(&"placed") as Array).size() == before and shed(&"stone") == 4, "taps on the road %s, in the pen and by the shed build nothing" % road_cell)
	# Pick up a fence, move it, then bin it.
	await click(screen_of(a))
	await wait(0.1)
	var bin: Control = build.get(&"_bin")
	check(bin.visible and build.get(&"_piece") == a, "tapping a fence picks it up and shows the bin")
	await shot("b4_picked")
	var d: Vector2i = on_screen_open()[10]
	await click(screen_of(d))
	await wait(0.2)
	check(sanc.call(&"has_piece", d) and not sanc.call(&"has_piece", a) and shed(&"wood") == 4, "tapping a free spot moves it, at no cost")
	check(grid.is_point_solid(origin + d) and not grid.is_point_solid(origin + a), "the block moves with it")
	await click(center(bin))
	await wait(0.2)
	check(not sanc.call(&"has_piece", d) and shed(&"wood") == 6 and not grid.is_point_solid(origin + d), "the bin takes it away and gives back 2 wood")
	check(not bin.visible and build.get(&"_item") == &"fence", "after the bin, the fence is picked again")
	# Dragging slides the view and builds nothing.
	before = (state.get(&"placed") as Array).size()
	var cam: Camera2D = player.get("camera")
	await drag(Vector2(640, 300), Vector2(440, 380))
	check(cam.offset.length() > 50.0 and (state.get(&"placed") as Array).size() == before, "a drag slides the view (%s) and builds nothing" % cam.offset)
	await drag(Vector2(440, 380), Vector2(640, 300))
	# Run the wood out: 6 wood = 3 fences, the 4th is refused.
	open = on_screen_open()
	var built: int = 0
	for i: int in 4:
		await click(screen_of(open[20 + i]))
		if sanc.call(&"has_piece", open[20 + i]): built += 1
	check(built == 3 and shed(&"wood") == 0, "wood for three more fences, the fourth is refused (built %d)" % built)
	await wait(0.1)
	check((items[0] as Control).modulate.a < 0.6 and (items[1] as Control).modulate.a > 0.9, "the fence button greys when the shed cannot pay; the path does not")
	await shot("b5_out_of_wood")
	# Walling something off is refused. Ring the cottage door with solid cells but one.
	(state.get(&"shed") as Dictionary)[&"wood"] = 2
	var door: Vector2i = (sanc.get(&"_keys") as Array)[0]
	var gap: Vector2i = Vector2i(-1, -1)
	var ring: Array[Vector2i] = []
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var c: Vector2i = door + Vector2i(dx, dy)
			if maxi(absi(dx), absi(dy)) != 2 or grid.is_point_solid(origin + c):
				continue
			if gap.x < 0 and sanc.call(&"can_build_at", c):
				gap = c
			else:
				ring.append(c)
				grid.set_point_solid(origin + c, true)
	var res: StringName = sanc.call(&"try_build", &"fence", gap)
	check(res == &"walled" and shed(&"wood") == 2 and not sanc.call(&"has_piece", gap), "a fence that would wall off the cottage door is refused (%s at %s)" % [res, gap])
	for c: Vector2i in ring:
		grid.set_point_solid(origin + c, false)
	res = sanc.call(&"try_build", &"fence", gap)
	check(res == &"ok", "the same spot is fine when it walls nothing off")
	sanc.call(&"remove_built", gap)
	(state.get(&"shed") as Dictionary)[&"wood"] = 0
	# Done.
	await click(center(build.get(&"_done")))
	await wait(0.3)
	check(build.get(&"active") == false and player.get("input_enabled") == true and cam.offset == Vector2.ZERO, "the tick ends build mode and frees the player")
	check((sanc.get(&"_open_cells") as Array).is_empty() and hammer.visible, "the glow is gone and the hammer is back")
	# Walk across: the path finds a way round the fences.
	var path: PackedVector2Array = biome.call(&"find_path", player.position, sanc.position + (Vector2(b) + Vector2(1.5, 0.5)) * 64.0)
	var through: bool = false
	for p: Vector2 in path:
		through = through or grid.is_point_solid(biome.call(&"world_to_cell", p))
	check(not path.is_empty() and not through, "walking routes go round the fences")
	await shot("b6_after")
	var placed_now: Array = state.get(&"placed")
	print("placed: ", placed_now)
	# Leave exactly 3 for the relaunch check.
	while placed_now.size() > 9:
		sanc.call(&"remove_built", Vector2i(int(placed_now[placed_now.size() - 1].x), int(placed_now[placed_now.size() - 1].y)))
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
