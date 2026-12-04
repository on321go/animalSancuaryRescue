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

func bushes() -> Array:
	var res: Array = []
	for n: Node in main.get_tree().get_nodes_in_group(&"hiding_place"):
		if main.is_ancestor_of(n) and not n.is_queued_for_deletion():
			res.append(n)
	return res

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var clock: Node = root.get_node("DayClock")
	for spec: Array in [["hedgehog", 2, 1, &"flowers"], ["owl", 3, 2, &"woods"], ["fox", 4, 3, &""]]:
		var sp: Resource = state.call(&"species_by_id", spec[0])
		check(sp != null and sp.get(&"nocturnal") == true and sp.get(&"care_days") == spec[1] and sp.get(&"skittishness") == spec[2] and sp.get(&"habitat") == spec[3] and sp.get(&"favourite_treat") == &"berry", "%s: night animal, %d care days, bolts %d times" % spec.slice(0, 3))
	check(state.call(&"species_by_id", "bunny").get(&"nocturnal") == false, "the bunny is a day animal")
	clock.set(&"day_seconds", 100.0)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var biome: Node = sanc.get(&"_biome")
	var grid: AStarGrid2D = biome.get(&"grid")
	var night: Node2D = find_script(main, "NightLife")
	var by_day: Array = bushes()
	var day_nocturnal: int = 0
	for bush: Node in by_day:
		if (bush.get(&"species") as Resource).get(&"nocturnal"): day_nocturnal += 1
	check(by_day.size() == 4 and day_nocturnal == 0, "by day four animals hide and none is a night animal")
	check(night.call(&"light_on", (by_day[0] as Node2D).position) == 0.0, "by day no light counts on a bush")
	# What they look like, at the sanctuary by day.
	var uids: Array[String] = []
	for id: String in ["hedgehog", "owl", "fox", "kitten"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		uids.append(uid)
		rec(uid).care_days_done = 99
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
	check(rec(uids[2]).species_id == "fox" and state.call(&"room_left") == 6, "night animals take room like any other")
	player.position = sanc.position + Vector2(6.5, 6.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(2.5)
	player.position = sanc.position + Vector2(5.5, 4.2) * 64.0
	player.get("camera").set(&"zoom", Vector2(2.2, 2.2))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	await shot("a1_looks")
	player.get("camera").set(&"zoom", Vector2.ONE)
	# Night falls.
	var from_cell: Vector2i = biome.call(&"world_to_cell", player.position)
	clock.set(&"day_seconds", 2000.0)
	await wait(1.0)
	var by_night: Array = bushes()
	var newcomers: Array = []
	for bush: Node in by_night:
		if (bush.get(&"species") as Resource).get(&"nocturnal"): newcomers.append(bush)
	check(by_night.size() == 3 and newcomers.size() == 3, "when night falls the day animals slip away and three night animals hide (%d hiding, %d of them night animals)" % [by_night.size(), newcomers.size()])
	var slipped: int = 0
	for bush: Node in by_day:
		if is_instance_valid(bush) and bush.call(&"is_found") and not is_instance_valid(bush.get(&"trail")):
			slipped += 1
	await wait(0.1)
	check(slipped == 4 and count_script(main, "Animal") == 0, "the four day bushes are left as ordinary bushes with no prints, and no animal came out of them")
	var a: Resource = (newcomers[0] as Node).get(&"species")
	var c: Resource = (newcomers[1] as Node).get(&"species")
	var kinds: Array = [String(a.get(&"id")), String(c.get(&"id")), String(((newcomers[2] as Node).get(&"species") as Resource).get(&"id"))]
	kinds.sort()
	check(kinds == ["fox", "hedgehog", "owl"], "one of each: %s" % [kinds])
	var far_enough: bool = true
	var reachable: bool = true
	for bush: Node2D in newcomers:
		var cell: Vector2i = biome.call(&"world_to_cell", bush.position)
		far_enough = far_enough and Vector2(cell - from_cell).length() >= 13.0
		var any_way: bool = false
		for dy: int in [-1, 0, 1]:
			for dx: int in [-1, 0, 1]:
				var beside: Vector2i = cell + Vector2i(dx, dy)
				if not grid.is_point_solid(beside) and not grid.get_id_path(from_cell, beside).is_empty():
					any_way = true
		reachable = reachable and any_way
	check(far_enough and reachable, "all are well away from the player and can be walked to")
	# Night trails: long, broken up, and made to catch the light.
	var long_trails: int = 0
	var broken_trails: int = 0
	var shining: int = 0
	for bush: Node2D in newcomers:
		var trail: Node2D = bush.get(&"trail")
		if not is_instance_valid(trail):
			continue
		var prints: Array = trail.get(&"_prints")
		var widest: float = 0.0
		for k: int in range(1, prints.size()):
			widest = maxf(widest, (prints[k].at as Vector2).distance_to(prints[k - 1].at) / 64.0)
		if (prints[0].at as Vector2).distance_to(bush.position) / 64.0 >= 15.0: long_trails += 1
		if widest >= 5.0: broken_trails += 1
		if trail.get(&"_shine") != null: shining += 1
	check(long_trails >= 2 and broken_trails >= 2 and shining == long_trails, "night animals leave long trails with bare stretches, and their prints catch the light (%d long, %d broken, %d shining)" % [long_trails, broken_trails, shining])
	await wait(1.0)
	check(bushes().size() == 3, "no more come out later the same night")
	# Eyes need light.
	var target: Node2D = newcomers[0]
	check(night.call(&"light_on", target.position + Vector2(0, -30)) == 0.0, "a bush in complete darkness gets no light, so no eyes")
	player.position = biome.call(&"cell_to_world", biome.call(&"nearest_walkable", biome.call(&"world_to_cell", target.position + Vector2(-420, 60))))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	var lit_far: float = night.call(&"light_on", target.position + Vector2(0, -30))
	var far_px: float = (player.position + Vector2(0, -30)).distance_to(target.position + Vector2(0, -30))
	await shot("a2_bush_dark")
	player.position = biome.call(&"cell_to_world", biome.call(&"nearest_walkable", biome.call(&"world_to_cell", target.position + Vector2(-130, 70))))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	var lit_near: float = night.call(&"light_on", target.position + Vector2(0, -30))
	var near_px: float = (player.position + Vector2(0, -30)).distance_to(target.position + Vector2(0, -30))
	check((far_px < 338.0 or lit_far == 0.0) and (near_px > 250.0 or lit_near > 0.15), "out of the lantern's reach there are no eyes; inside it there are (%.0f px: %.2f, %.0f px: %.2f)" % [far_px, lit_far, near_px, lit_near])
	await shot("a3_bush_lit")
	# It comes out like any other.
	target.call(&"reveal")
	await wait(1.2)
	var out: Node = null
	for n: Node in main.get_tree().get_nodes_in_group(&"animal"):
		if (n.get(&"species") as Resource).get(&"nocturnal"): out = n
	check(out != null and (out.get(&"species") as Resource).get(&"id") == a.get(&"id"), "revealed, the night animal steps out")
	await shot("a4_revealed")
	# Morning: the ones not found are gone, and the next night brings more.
	clock.call(&"sleep")
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await wait(1.0)
	var next_day: Array = bushes()
	var left: int = 0
	for bush: Node in next_day:
		if (bush.get(&"species") as Resource).get(&"nocturnal"): left += 1
	check(next_day.size() == 4 and left == 0, "in the morning the night animals are gone")
	clock.set(&"day_seconds", 2000.0)
	await wait(1.0)
	check(bushes().size() == 3, "and the next night the three night animals are out again")
	print("FAILS %d" % fails)
	quit(fails)
