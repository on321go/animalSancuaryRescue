extends SceneTree
## Duck Pond filled in: its landmark (the ruined arch, between the lagoon and
## the sea in the west) stands where it should, blocks its cells and keeps the
## ground round it clear; its marsh has willows, bare twisted trees, giant
## marsh mushrooms and mossy rocks; and the sheet has the cattails, reeds and
## lily pads drawn on the banks and ponds. No phase 2.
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
	var things: Array[Node] = (island.get(&"entities") as Node).get_children()
	var kinds: Dictionary = {}
	var here: Dictionary = {}
	var at_cell: Dictionary = {}
	for n: Node in things:
		if named(n) == "Obstacle":
			var kind: int = n.get(&"kind")
			kinds[kind] = kinds.get(kind, 0) + 1
			at_cell[n.get(&"cell")] = n
			if island.call(&"section_at", n.get(&"cell")) == 2:
				here[kind] = here.get(kind, 0) + 1
	# The ruined arch.
	var arch: Array = []
	for landmark: Array in island.get_script().get_script_constant_map().LANDMARKS:
		if landmark[0] == 15:
			arch = landmark
	check(not arch.is_empty() and kinds.get(15, 0) == 1, "one ruined arch on the island")
	var base: Vector2i = arch[1]
	var blocked: Rect2i = arch[2]
	var all_solid: bool = true
	for dy: int in range(blocked.position.y, blocked.end.y):
		for dx: int in range(blocked.position.x, blocked.end.x):
			all_solid = all_solid and not island.call(&"is_walkable", base + Vector2i(dx, dy))
	var crowded: int = 0
	for cell: Vector2i in at_cell:
		if cell != base and Vector2(cell - base).length() <= arch[3]:
			crowded += 1
	var way: PackedVector2Array = island.call(&"find_path", island.call(&"cell_to_world", Vector2i(80, 80)), island.call(&"cell_to_world", island.call(&"nearest_walkable", base + Vector2i(0, 2))))
	check(at_cell.has(base) and at_cell[base].get(&"kind") == 15 and island.call(&"section_at", base) == 2, "the arch stands at %s, in Duck Pond" % base)
	check(all_solid and crowded == 0 and way.size() > 2, "its cells cannot be walked, nothing grows within %.1f cells, and it can be walked to from the meadow sign (%d steps)" % [arch[3], way.size()])
	# A way past it on each side, so the shore is not cut in two.
	var north: Vector2i = island.call(&"nearest_walkable", base + Vector2i(0, -4))
	var south: Vector2i = island.call(&"nearest_walkable", base + Vector2i(0, 4))
	var past: PackedVector2Array = island.call(&"find_path", island.call(&"cell_to_world", north), island.call(&"cell_to_world", south))
	check(past.size() > 2 and past.size() < 30, "the shore can still be walked past the arch (%d steps)" % past.size())
	# The marsh's own plants.
	check(here.get(13, 0) == kinds.get(13, 0) and here.get(14, 0) == kinds.get(14, 0) and kinds.get(13, 0) >= 8 and kinds.get(14, 0) >= 5, "bare trees %d and marsh mushrooms %d grow, and only in Duck Pond" % [kinds.get(13, 0), kinds.get(14, 0)])
	check(here.get(7, 0) > 20 and here.get(10, 0) > 40 and here.get(1, 0) == 0, "willows %d and mossy rocks %d grow in Duck Pond, and no plain rocks" % [here.get(7, 0), here.get(10, 0)])
	check(here.get(0, 0) > 100 and here.get(4, 0) > 10, "its bushes are still there to hide in (%d and %d flowering)" % [here.get(0, 0), here.get(4, 0)])
	var pieces: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	var pictured: bool = true
	for piece: String in ["arch", "bare_tree_0", "bare_tree_1", "marsh_mushroom_0", "marsh_mushroom_1", "marsh_mushroom_2", "cattail_0", "cattail_1", "reed_0", "reed_1", "reed_2", "lily_0", "lily_1", "lily_2", "lily_3", "lily_4"]:
		pictured = pictured and pieces.has(StringName(piece))
	check(pictured, "every new piece has its picture in the sheet")
	# Look at the arch, and at a bank with cattails and a pond with lily pads.
	for place: Array in [["d1_arch", base + Vector2i(0, 3)], ["d2_pond", Vector2i(36, 103)]]:
		player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", place[1]))
		player.get("camera").call(&"reset_smoothing")
		await wait(0.8)
		await shot(place[0])
	print("FAILS %d" % fails)
	quit(fails)
