extends SceneTree
## The upright fence. Its plan is sold from the start for 3 Heart Tokens and
## sits next to the fence's in the tray. A length costs 2 wood, stands on one
## cell and blocks it. Fences stand next to each other: an upright reaches
## the rails of a fence above or below it, and beside a fence in its own row
## it stops at the rails and a short rail closes the corner. Taken away, it
## gives its wood back; a fence already built is not turned. An older save
## keeps its fences and finds the new plan in the shop.
## PHASE=2: the uprights are saved and meet their neighbours again.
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

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func joins(cell: Vector2i) -> int:
	return ((sanc.get(&"_pieces") as Dictionary)[cell] as Node2D).get(&"joins")

func fences(id: String) -> int:
	var count: int = 0
	for piece: Dictionary in state.get(&"placed"):
		if piece.id == id:
			count += 1
	return count

## Where a point measured from a fence's foot on a cell is on the screen.
func screen_of(cell: Vector2i, from_foot: Vector2 = Vector2.ZERO) -> Vector2:
	return sanc.get_canvas_transform() * (sanc.position + (Vector2(cell) + Vector2(0.5, 0.8)) * 64.0 + from_foot)

## Fence wood at a point measured from a fence's foot: dark or red-brown,
## never the green or sand of the ground.
func wood(seen: Image, cell: Vector2i, from_foot: Vector2) -> bool:
	var c: Color = seen.get_pixelv(Vector2i(screen_of(cell, from_foot).round()))
	return c.r > c.g + 0.04 and c.g < 0.5

func picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var grid: AStarGrid2D = island.get(&"grid")
	var origin: Vector2i = sanc.get(&"origin")
	var H: StringName = &"fence"
	var V: StringName = &"fence_v"
	var data: Resource = state.call(&"buildable_by_id", V)
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		var ups: Array[Vector2i] = []
		for piece: Dictionary in state.get(&"placed"):
			if piece.id == "fence_v":
				ups.append(Vector2i(int(piece.x), int(piece.y)))
		check(ups.size() == 4 and state.call(&"owns_plan", V), "four uprights and the plan are in the save (%d)" % ups.size())
		var found: Array[int] = []
		for cell: Vector2i in ups:
			check(sanc.call(&"piece_id", cell) == V and grid.is_point_solid(origin + cell), "an upright stands and blocks at %s after a relaunch" % cell)
			found.append(joins(cell))
		found.sort()
		check(found == [5, 10, 18, 24], "and each meets its neighbours as before: %s" % str(found))
		await click(center(title.get(&"_continue")))
		await wait(0.4)
		player.position = sanc.position + (Vector2(ups[0]) + Vector2(-1.5, 3.5)) * 64.0
		player.get("camera").call(&"reset_smoothing")
		await wait(0.5)
		await shot("f9_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var shop: Control = find_script(main, "ShopCard")
	var build: Node = find_script(main, "BuildMode")
	check(data != null and data.get(&"display_name") == "Fence, upright" and data.get(&"cost_tokens") == 3 and data.get(&"cost_materials") == {&"wood": 2} and data.get(&"blocks"), "the upright fence: a plan for 3 Heart Tokens, 2 wood to build, and it blocks")
	var ids: Array = state.get(&"BUILDABLE_IDS")
	check(ids.find(V) == ids.find(H) + 1, "it comes straight after the fence")
	# The plan.
	check(state.call(&"plan_on_sale", V) and not state.call(&"farm_open"), "its plan is on sale from the start")
	state.set(&"tokens", 2)
	check(not state.call(&"buy_plan", V), "2 tokens do not buy it")
	state.set(&"tokens", 7)
	shop.call(&"open")
	await wait(0.2)
	var shelf: Array = shop.get(&"_shelf")
	check(shelf.find(V) == shelf.find(H) + 1, "it is on the shop's shelf under the fence")
	var panel: Control = shop.get(&"_panel")
	check(panel.get_global_rect().end.y <= 720.0 and panel.get_global_rect().position.y >= 0.0, "%d rows are on the screen" % shelf.size())
	await shot("f1_shop")
	await click(center((shop.get(&"_buttons") as Dictionary)[V]))
	await wait(0.3)
	check(state.call(&"owns_plan", V) and state.get(&"tokens") == 4 and not state.call(&"owns_plan", H), "a tap on its price buys the plan for 3, and not the fence's")
	shop.call(&"close")
	await wait(0.2)
	(state.get(&"plans") as Array).append(H)
	check((state.call(&"owned_buildables") as Array).slice(0, 2) == [H, V], "the tray lists the fence, then the upright")
	# A clear patch four cells wide and three tall.
	var at: Vector2i = Vector2i(-1, -1)
	for y: int in range(12, 0, -1):
		for x: int in range(15, 0, -1):
			var clear: bool = at.x < 0
			for dy: int in 3:
				for dx: int in 4:
					clear = clear and sanc.call(&"can_build_at", Vector2i(x + dx, y + dy), data)
			if clear:
				at = Vector2i(x, y)
	print("patch at ", at)
	check(at.x >= 0, "a clear patch to build on")
	player.position = sanc.position + (Vector2(at) + Vector2(4.5, 1.5)) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	var lone: Vector2i = at + Vector2i(3, 1)
	var seen: Image = await picture()
	check(not wood(seen, lone, Vector2(0, -20)), "(bare ground where the first upright will stand)")
	# Building one.
	check(sanc.call(&"try_build", V, lone) == &"poor", "no wood in the shed builds no upright")
	(state.get(&"shed") as Dictionary)[&"wood"] = 30
	check(sanc.call(&"try_build", V, lone) == &"ok" and shed(&"wood") == 28, "an upright costs 2 wood from the shed")
	check(sanc.call(&"piece_id", lone) == V and grid.is_point_solid(origin + lone), "it stands on its cell and blocks it")
	check(joins(lone) == 0, "by itself it meets nothing")
	await wait(0.3)
	seen = await picture()
	check(wood(seen, lone, Vector2(0, -20)) and wood(seen, lone, Vector2(0, -48)) and wood(seen, lone, Vector2(0, 10)), "on the screen: posts down the middle of its cell, top to bottom")
	check(not wood(seen, lone, Vector2(-16, -12)) and not wood(seen, lone, Vector2(0, -60)), "and nothing beside it or above its cell")
	await shot("f2_lone")
	# A pen of fences: two rows, a column with a corner at each end, and a post between the rows.
	#   H H H V      V at the corners: a fence to its left, an upright below or above
	#   V . . V      left: a fence above and below; right: an upright above and below
	#   H H H V
	for dx: int in 3:
		sanc.call(&"try_build", H, at + Vector2i(dx, 0))
		sanc.call(&"try_build", H, at + Vector2i(dx, 2))
	var top: Vector2i = at + Vector2i(3, 0)
	var foot: Vector2i = at + Vector2i(3, 2)
	var post: Vector2i = at + Vector2i(0, 1)
	for cell: Vector2i in [top, foot, post]:
		check(sanc.call(&"try_build", V, cell) == &"ok", "an upright at %s" % cell)
	check(shed(&"wood") == 10, "nine more lengths, 2 wood each (%d)" % shed(&"wood"))
	check(joins(top) == 16 + 8, "the top corner: a fence to its left and an upright below (%d)" % joins(top))
	check(joins(lone) == 2 + 8, "the middle: an upright above and below (%d)" % joins(lone))
	check(joins(foot) == 16 + 2, "the bottom corner: a fence to its left and an upright above (%d)" % joins(foot))
	check(joins(post) == 1 + 4, "the post between the rows: a fence above and below (%d)" % joins(post))
	await wait(0.3)
	seen = await picture()
	check(wood(seen, top, Vector2(-18, -12)) and wood(seen, foot, Vector2(-18, -12)), "on the screen: a short rail closes each corner")
	check(not wood(seen, top, Vector2(18, -12)), "and none on the side with no fence")
	check(not wood(seen, top, Vector2(0, -40)) and wood(seen, top, Vector2(0, -26)), "the top corner's posts start at the rails, not above them")
	check(wood(seen, top, Vector2(0, 10)) and wood(seen, lone, Vector2(0, -48)) and wood(seen, lone, Vector2(0, 10)) and wood(seen, foot, Vector2(0, -48)), "the column runs unbroken from corner to corner")
	check(not wood(seen, foot, Vector2(0, 8)), "the bottom corner's posts stop at the rails")
	check(wood(seen, post, Vector2(0, -56)) and wood(seen, post, Vector2(0, 30)), "the post between the rows reaches the rails above and the rails below")
	await shot("f3_pen")
	# Neighbours change.
	sanc.call(&"remove_built", at + Vector2i(2, 0))
	check(joins(top) == 8 and shed(&"wood") == 12, "the fence beside the corner taken away: the corner lets go of it")
	sanc.call(&"try_build", H, at + Vector2i(2, 0))
	check(joins(top) == 24, "and built again, it is met again")
	# A fence is not turned; an upright moves and is taken away like any piece.
	check(sanc.call(&"piece_id", at) == H and fences("fence") == 6, "the six fences are still fences")
	var spare: Vector2i = at + Vector2i(1, 1)
	check(sanc.call(&"try_move", post, spare) == &"ok" and sanc.call(&"piece_id", spare) == V and joins(spare) == 5 and not grid.is_point_solid(origin + post), "an upright moved keeps its kind and meets its new neighbours")
	check(sanc.call(&"try_move", spare, post) == &"ok", "and moved back")
	sanc.call(&"remove_built", post)
	check(sanc.call(&"piece_id", post) == &"" and shed(&"wood") == 12 and not grid.is_point_solid(origin + post), "taken away, it gives its 2 wood back and frees its cell")
	sanc.call(&"try_build", V, post)
	# From the tray, by a tap.
	await click(center(build.get(&"_hammer")))
	await wait(0.4)
	var button: Control = null
	for b: Control in build.get(&"_items"):
		if (b.get(&"data") as Resource).get(&"id") == V:
			button = b
	check(button != null and button.get_global_rect().end.x <= 1280.0, "the upright has a button in the tray, on the screen")
	await click(center(button))
	await wait(0.2)
	check(build.get(&"_item") == V, "a tap picks it")
	await shot("f4_tray")
	var tapped: Vector2i = at + Vector2i(2, 1)
	await click(sanc.get_canvas_transform() * (sanc.position + (Vector2(tapped) + Vector2(0.5, 0.5)) * 64.0))
	await wait(0.3)
	check(sanc.call(&"piece_id", tapped) == V and shed(&"wood") == 8, "and a tap on a glowing spot builds one")
	sanc.call(&"remove_built", tapped)
	build.call(&"close")
	await wait(0.3)
	await shot("f5_done")
	# Older saves.
	var kept: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	var older: Dictionary = kept.duplicate(true)
	older.plans = ["fence"]
	older.placed = [{"id": "fence", "x": at.x, "y": at.y}, {"id": "fence", "x": at.x, "y": at.y + 1}]
	state.call(&"load_save", older)
	check(not state.call(&"owns_plan", V) and state.call(&"plan_on_sale", V), "an older save does not own the new plan and finds it on sale")
	check(fences("fence") == 2 and fences("fence_v") == 0, "and its fences, one above the other, are both still fences")
	state.call(&"load_save", kept)
	check(state.call(&"owns_plan", V) and state.call(&"placed_at", top) >= 0, "and the game is as it was")
	main.call(&"save_game")
	var saved: String = FileAccess.get_file_as_string("user://save.json")
	check(saved.count("fence_v") >= 5, "the save file holds the plan and the four uprights")
	print("FAILS %d" % fails)
	quit(fails)
