extends SceneTree
## Sherman Mills filled in: the windmill by the north road, the barn and the
## hay shed stand where they should, block their cells and keep the ground
## round them clear; the fenced meadow has a fence all round with one gap, and
## can be walked into only through it; and saplings and young trees grow there
## beside stumps and grown trees. No phase 2.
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
			if not at_cell.has(n.get(&"cell")):
				at_cell[n.get(&"cell")] = []
			at_cell[n.get(&"cell")].append(kind)
			if island.call(&"section_at", n.get(&"cell")) == 3:
				here[kind] = here.get(kind, 0) + 1
	var constants: Dictionary = island.get_script().get_script_constant_map()
	var paddock: Rect2i = constants.PADDOCK
	var gate: Vector2i = constants.PADDOCK_GATE
	var sign_at: Vector2 = island.call(&"cell_to_world", Vector2i(186, 102))
	# The windmill (18), the barn (19) and the hay shed (20).
	var names: Dictionary = {18: "windmill", 19: "barn", 20: "hay shed"}
	var found: int = 0
	for landmark: Array in constants.LANDMARKS:
		if not names.has(landmark[0]):
			continue
		found += 1
		var base: Vector2i = landmark[1]
		var blocked: Rect2i = landmark[2]
		var all_solid: bool = true
		for dy: int in range(blocked.position.y, blocked.end.y):
			for dx: int in range(blocked.position.x, blocked.end.x):
				all_solid = all_solid and not island.call(&"is_walkable", base + Vector2i(dx, dy))
		var crowded: int = 0
		for cell: Vector2i in at_cell:
			if cell != base and Vector2(cell - base).length() <= landmark[3]:
				crowded += 1
		var way: PackedVector2Array = island.call(&"find_path", sign_at, island.call(&"cell_to_world", island.call(&"nearest_walkable", base + Vector2i(0, 2))))
		check(kinds.get(landmark[0], 0) == 1 and at_cell.get(base, []).has(landmark[0]) and island.call(&"section_at", base) == 3, "one %s, at %s, in Sherman Mills" % [names[landmark[0]], base])
		check(all_solid and crowded == 0 and way.size() > 2, "its cells cannot be walked, nothing stands within %.1f cells, and it can be walked to from the sanctuary (%d steps)" % [landmark[3], way.size()])
	check(found == 3, "the three buildings are landmarks")
	# The fenced meadow.
	var fenced: bool = true
	var inside_clear: bool = true
	for y: int in range(paddock.position.y, paddock.end.y):
		for x: int in range(paddock.position.x, paddock.end.x):
			var cell: Vector2i = Vector2i(x, y)
			var edge: bool = x == paddock.position.x or x == paddock.end.x - 1 or y == paddock.position.y or y == paddock.end.y - 1
			if cell == gate or not edge:
				inside_clear = inside_clear and island.call(&"is_walkable", cell) and not at_cell.has(cell)
			else:
				var fence: bool = false
				for kind: int in at_cell.get(cell, []):
					fence = fence or kind == 21 or kind == 22
				fenced = fenced and fence and not island.call(&"is_walkable", cell)
	check(fenced and kinds.get(21, 0) + kinds.get(22, 0) >= 26, "a fence stands on every cell round the meadow but the gate, and none can be walked (%d rails across, %d down)" % [kinds.get(21, 0), kinds.get(22, 0)])
	check(inside_clear, "the meadow inside and the gate are open ground with nothing growing")
	var middle: Vector2 = island.call(&"cell_to_world", paddock.position + paddock.size / 2)
	var in_way: PackedVector2Array = island.call(&"find_path", sign_at, middle)
	var through_gate: bool = false
	for point: Vector2 in in_way:
		through_gate = through_gate or island.call(&"world_to_cell", point) == gate
	check(in_way.size() > 2 and through_gate, "the meadow can be walked into from the sanctuary, and the way goes through the gate (%d steps)" % in_way.size())
	# Woods at every age.
	check(here.get(16, 0) == kinds.get(16, 0) and here.get(17, 0) == kinds.get(17, 0) and kinds.get(16, 0) >= 4 and kinds.get(17, 0) >= 10, "saplings %d and young trees %d grow, and only in Sherman Mills" % [kinds.get(16, 0), kinds.get(17, 0)])
	check(here.get(2, 0) >= 10 and here.get(6, 0) >= 10 and here.get(0, 0) > 30, "beside grown trees %d and stumps %d, with its bushes still there to hide in (%d)" % [here.get(2, 0), here.get(6, 0), here.get(0, 0)])
	var pieces: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	var pictured: bool = true
	for piece: String in ["windmill", "barn", "hay_shed", "fence_h", "fence_v", "sapling_0", "sapling_1", "sapling_2", "sapling_3", "young_tree_0", "young_tree_1", "fish_0", "fish_8"]:
		pictured = pictured and pieces.has(StringName(piece))
	check(pictured, "every new piece has its picture in the sheet")
	for place: Array in [["s1_windmill", Vector2i(200, 78)], ["s2_meadow", Vector2i(204, 87)]]:
		player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", place[1]))
		player.get("camera").call(&"reset_smoothing")
		await wait(0.8)
		await shot(place[0])
	print("FAILS %d" % fails)
	quit(fails)
