extends SceneTree
## Kind Woods filled in: its two landmarks (the old tree in the north clearing,
## the stone circle on the river island) stand where they should, block their
## cells and keep the ground round them clear; its woods have willows, trees
## with lights, toadstools and mossy rocks; and mushrooms grow there each
## morning, are picked into the bag by a tap, and are kept by the supply shed.
## PHASE=2 checks picked mushrooms are saved.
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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	if phase == "2":
		check(state.call(&"item_count", &"mushroom") == 1 and (state.get(&"shed") as Dictionary).get(&"mushroom", 0) == 2, "after a relaunch: one mushroom in the bag and two in the shed")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var things: Array[Node] = (island.get(&"entities") as Node).get_children()
	# Landmarks.
	var kinds: Dictionary = {}
	var at_cell: Dictionary = {}
	for n: Node in things:
		if named(n) == "Obstacle":
			kinds[n.get(&"kind")] = kinds.get(n.get(&"kind"), 0) + 1
			at_cell[n.get(&"cell")] = n
	var landmarks: Array = island.get_script().get_script_constant_map().LANDMARKS
	check(kinds.get(11, 0) == 1 and kinds.get(12, 0) == 1, "one old tree and one stone circle on the island")
	for landmark: Array in landmarks:
		var base: Vector2i = landmark[1]
		# Other sections' landmarks have drivers of their own.
		if island.call(&"section_at", base) != 1:
			continue
		var blocked: Rect2i = landmark[2]
		var all_solid: bool = true
		for dy: int in range(blocked.position.y, blocked.end.y):
			for dx: int in range(blocked.position.x, blocked.end.x):
				all_solid = all_solid and not island.call(&"is_walkable", base + Vector2i(dx, dy))
		var crowded: int = 0
		for cell: Vector2i in at_cell:
			if cell != base and Vector2(cell - base).length() <= landmark[3]:
				crowded += 1
		var way: PackedVector2Array = island.call(&"find_path", island.call(&"cell_to_world", Vector2i(80, 80)), island.call(&"cell_to_world", island.call(&"nearest_walkable", base + Vector2i(0, 2))))
		check(at_cell.has(base) and at_cell[base].get(&"kind") == landmark[0] and island.call(&"section_at", base) == 1, "landmark %d stands at %s, in Kind Woods" % [landmark[0], base])
		check(all_solid and crowded == 0 and way.size() > 2, "its cells cannot be walked, nothing grows within %.1f cells, and it can be walked to from the meadow sign (%d steps)" % [landmark[3], way.size()])
	# The woods' own plants.
	var only_here: bool = true
	for n: Node in things:
		if named(n) == "Obstacle" and (n.get(&"kind") as int) >= 7 and (n.get(&"kind") as int) <= 10:
			# Willows (7) and mossy rocks (10) grow in Duck Pond as well.
			var section: int = island.call(&"section_at", n.get(&"cell"))
			var shared: bool = (n.get(&"kind") as int) == 7 or (n.get(&"kind") as int) == 10
			only_here = only_here and (section == 1 or (shared and section == 2))
	check(kinds.get(7, 0) > 20 and kinds.get(8, 0) > 20 and kinds.get(9, 0) > 10 and kinds.get(10, 0) > 20 and only_here, "willows %d, light trees %d, toadstools %d and mossy rocks %d grow, light trees and toadstools only in Kind Woods, the others only there and in Duck Pond" % [kinds.get(7, 0), kinds.get(8, 0), kinds.get(9, 0), kinds.get(10, 0)])
	var pieces: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	var pictured: bool = true
	for piece: String in ["old_tree", "stone_circle", "willow_0", "willow_1", "glow_tree_0", "glow_tree_1", "toadstool_0", "toadstool_1", "moss_rock_0", "moss_rock_1", "mushroom", "mushroom_red", "mushroom_gold"]:
		pictured = pictured and pieces.has(StringName(piece))
	check(pictured, "every new piece has its picture in the sheet")
	# Mushrooms.
	var mushrooms: Array[Node2D] = []
	var in_woods: bool = true
	for n: Node in things:
		if named(n) == "Forage" and n.get(&"item") == &"mushroom":
			mushrooms.append(n)
			var cell: Vector2i = island.call(&"world_to_cell", (n as Node2D).position)
			in_woods = in_woods and island.call(&"section_at", cell) == 1 and island.call(&"is_walkable", cell)
	check(mushrooms.size() == 20 and in_woods, "20 mushrooms grow this morning, all on open ground in Kind Woods (%d)" % mushrooms.size())
	var first: Node2D = mushrooms[0]
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", first.position) + Vector2i(2, 1)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	await shot("k1_mushroom")
	await click(first.get_viewport().get_canvas_transform() * (first.global_position + (first.get(&"pick_offset") as Vector2)))
	var t: float = 0.0
	while state.call(&"item_count", &"mushroom") == 0 and t < 8.0:
		await wait(0.1); t += 0.1
	await wait(0.8)
	check(state.call(&"item_count", &"mushroom") == 1 and not is_instance_valid(first), "a tap on a mushroom walks over and picks it into the bag, and it is gone (%.1fs)" % t)
	check((state.call(&"bag_stacks") as Array).has([&"mushroom", 1]), "the bag shows it in a slot of its own")
	state.call(&"add_item", &"mushroom")
	state.call(&"add_item", &"wood")
	# The shed keeps mushrooms with the materials.
	var card: Control = find_script(main, "ShedCard")
	root.get_node("Events").emit_signal(&"shed_opened", state.call(&"stow_bag"))
	await wait(0.5)
	var held: Dictionary = state.get(&"shed")
	var panel: Control = card.get(&"_panel")
	check(held.get(&"mushroom", 0) == 2 and held.get(&"wood", 0) == 1 and state.call(&"item_count", &"mushroom") == 0, "the supply shed takes the mushrooms with the wood")
	check(card.visible and Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(panel.get_global_rect()), "and its card, with four things now, fits the screen")
	await shot("k2_shed")
	card.call(&"close")
	await wait(0.3)
	state.call(&"add_item", &"mushroom")
	# To look at.
	for spot: Array in [["k3_old_tree", Vector2i(82, 31)], ["k4_stone_circle", Vector2i(82, 53)], ["k5_spring", Vector2i(47, 27)]]:
		player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", spot[1]))
		player.get("camera").call(&"reset_smoothing")
		await wait(1.0)
		await shot(spot[0])
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
