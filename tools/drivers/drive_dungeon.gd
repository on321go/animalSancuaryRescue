extends SceneTree
## The dens as dungeons (Design Bible: 'The dens as dungeons'; DenRoom,
## DenMouth, DenAnimal.opened, Undead's chain and reach, Island.enter_den,
## leave_den, in_den, under_roof, go_in_den, MiniMap in a den). Each den's
## floor out at sea: six rooms and its hallways two cells wide, every post,
## pile and room reached from the way out, the packs' spacing. Outside: a
## quiet den, a barred one, the three chaining, the three down opening the
## way, the bear leading, a tap taking her in. Inside: the entry room empty
## with the den's own animal, the other rooms dark until she steps in, what
## each holds, the mini-map's plan; the wind-up from farther off and the
## blow's reach; a chain taking one pack of the boss room, and none with
## the debug switch off; mushrooms in a dead end, picked once; undead she
## beat staying down when she walks out; the room she fell in whole again;
## the boss room emptied clearing the den, the rest falling, its own way
## out; the Wolf Den and the Bone Wolf's spring; the debug way round; two
## mornings on. PHASE=2: after a relaunch she is in no den, the cave is
## still clear and the den's three stand outside. It sets phase 2, stands
## her in her places and calls the last hits.
enum { ENTRY, MAIN_A, MAIN_B, DEAD_FREE, DEAD_GUARD, BOSS }
const CELL: float = 64.0
const LABEL: String = "Clear the dens"
const BEAR: Vector2i = Vector2i(114, 42)
const WOLF: Vector2i = Vector2i(28, 116)
var phase_run: String = OS.get_environment("PHASE")
var out: String = OS.get_environment("SHOTS")
var notes: Array[String] = []
var fails: int = 0
var main: Node
var state: Node
var clock: Node
var island: Node2D
var player: Node2D
var map: Control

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

func win(pos: Vector2) -> Vector2:
	return root.get_final_transform() * pos

func mouse(pos: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = win(pos)
	e.global_position = e.position
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func click(pos: Vector2) -> void:
	await mouse(pos, true)
	await mouse(pos, false)

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func find_named(node: Node, named: String) -> Node:
	if node.name == named:
		return node
	for c: Node in node.get_children():
		var r: Node = find_named(c, named)
		if r: return r
	return null

func named(n: Node) -> String:
	var sc: Script = n.get_script()
	return sc.get_global_name() if sc else ""

func refresh() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")

func at_home(which: StringName) -> Node2D:
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "DenAnimal" and n.get(&"which") == which and not n.is_queued_for_deletion():
			return n as Node2D
	return null

func cell_world(cell: Vector2i) -> Vector2:
	return island.call(&"cell_to_world", cell)

func stand(cell: Vector2i) -> void:
	player.call(&"stop")
	player.position = cell_world(cell)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.1)
		t += 0.1
	return t

func rows() -> Array:
	return hud_card("BagCard").call(&"journey_rows")

func undead(which: StringName) -> Array:
	var found: Array = []
	for n: Node in main.get_tree().get_nodes_in_group(&"undead"):
		if n.get(&"den") == which and not n.is_queued_for_deletion():
			found.append(n)
	return found

func attack() -> Node:
	return player.get_node_or_null(^"Attack")

func walkable(cell: Vector2i) -> Vector2i:
	return island.call(&"nearest_walkable", cell)


func screen(world: Vector2) -> Vector2:
	return (island.get_viewport().get_canvas_transform() * world).round()

func room() -> Node2D:
	return island.get(&"den_room")

func in_den(which: StringName = &"") -> bool:
	return island.call(&"in_den", which)

func mouth(which: StringName, kind: int) -> Node2D:
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "DenMouth" and n.get(&"which") == which and n.get(&"kind") == kind:
			return n as Node2D
	return null

func mouth_at(spot: Node2D) -> Vector2:
	return spot.position + (spot.call(&"box") as Rect2).get_center()

func pool() -> Node:
	return player.get_node(^"Health")

func inside() -> Array:
	return room().call(&"undead")

func hold_all(which: StringName) -> void:
	hold(undead(which))

func hold(all: Array) -> void:
	for one: Node2D in all:
		one.set(&"stunned", 999.0)
	if attack():
		attack().set(&"_auto_wait", 999.0)

func down(all: Array) -> void:
	for one: Node2D in all:
		one.call(&"hit", 99, Vector2.ZERO)

func pals() -> Array:
	return main.get_tree().get_nodes_in_group(&"pal")

func foot(which: StringName, at: Vector2, where: int = BOSS) -> Vector2:
	return (load("res://scenes/den/den_room.gd") as Script).call(&"foot", which, at, where)

func floor_of(which: StringName, where: int) -> Rect2i:
	return (load("res://scenes/den/den_room.gd") as Script).call(&"floor_of", which, where)

## Stands her at a place of a room, in cells from its top left.
func stand_in(which: StringName, where: int, at: Vector2) -> void:
	player.call(&"stop")
	player.position = foot(which, at, where)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

func of_room(where: int) -> Array:
	return room().call(&"undead", where)

func minds(all: Array) -> Array:
	var found: Array = []
	for one: Node2D in all:
		found.append(int(one.get(&"mind")))
	return found

func come_in(which: StringName) -> void:
	island.call(&"enter_den", which)
	await until(func() -> bool: return in_den(which) and player.get(&"input_enabled"), 5.0)
	await wait(0.4)

func go_out() -> void:
	island.call(&"leave_den")
	await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.4)

func item_count(item: StringName) -> int:
	return int(state.call(&"count_item", item)) if state.has_method(&"count_item") else int((state.get(&"bag") as Dictionary).get(item, 0))

var part: String = OS.get_environment("PART")

func info(what: String) -> void:
	print("info  " + what)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	root.get_node("Events").connect(&"journey_noted", func(words: String) -> void: notes.append(words))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refresh()
	map = hud_card("MiniMap")
	var rooms: Script = load("res://scenes/den/den_room.gd") as Script
	var mind_of: Script = load("res://entities/combat/undead.gd") as Script
	var floors: Dictionary = rooms.get(&"FLOORS")
	if phase_run == "2":
		await wait(1.5)
		var kept: Dictionary = state.get(&"den_cleared_on")
		check(kept.has(&"bear") and not kept.has(&"wolf"), "after a relaunch: the cave is still clear and the den is not")
		check(not in_den() and inside().is_empty(), "she is in no den and nothing is in one")
		check(undead(&"bear").is_empty() and undead(&"wolf").size() == 3 and not at_home(&"wolf").get(&"opened"), "the den's three stand outside again and its way is shut")
		var dark: bool = true
		for where: int in 6:
			dark = dark and not room().call(&"seen", &"wolf", where) and not room().call(&"seen", &"bear", where)
		check(dark, "and every room of both is dark again")
		print("FAILS %d" % fails)
		quit()
		return
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"storm_warned", true)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	await wait(0.5)
	if part == "extras":
		await _extras()
		print("FAILS %d" % fails)
		quit()
		return
	if part.begins_with("fights"):
		await _fights()
		print("FAILS %d" % fails)
		quit()
		return

	# --- The dens as places ---------------------------------------------------
	var chain_cells: float = mind_of.get(&"CHAIN_CELLS")
	var size: Vector2i = island.get(&"size_cells")
	for which: StringName in [&"bear", &"wolf"]:
		var bounds: Rect2i = floors[which]
		var strips: Array = rooms.call(&"strips", which)
		check(strips.size() == 6 + ((rooms.get(&"HALLS") as Dictionary)[which] as Array).size() and bounds.position.x >= 240 and bounds.position.y >= 126 and bounds.end.x <= size.x and bounds.end.y <= size.y, "the %s: six rooms and its hallways, on the map and in the clear sea (%s)" % [which, bounds])
		var solid: Array = []
		var things: Dictionary = (rooms.get(&"THINGS") as Dictionary)[which]
		for where: int in things:
			for thing: Array in things[where]:
				solid.append(floor_of(which, where).position + (thing[1] as Vector2i))
		var open: bool = true
		var shut: bool = true
		var narrow: bool = false
		for strip: Rect2i in strips:
			narrow = narrow or mini(strip.size.x, strip.size.y) < 2
			open = open and bounds.encloses(strip)
		for y: int in range(bounds.position.y - 1, bounds.end.y + 1):
			for x: int in range(bounds.position.x - 1, bounds.end.x + 1):
				var cell: Vector2i = Vector2i(x, y)
				var floored: bool = false
				for strip: Rect2i in strips:
					floored = floored or strip.has_point(cell)
				if floored:
					open = open and bool(island.call(&"is_walkable", cell)) != solid.has(cell)
				else:
					shut = shut and not island.call(&"is_walkable", cell)
		check(open and not narrow, "every cell of its floor can be walked on but the %d that things stand on, and no strip is under two cells wide" % solid.size())
		check(shut, "and nothing round or between its rooms can")
		var from: Vector2 = room().call(&"entry", which)
		var reached: bool = (island.call(&"find_path", from, foot(which, rooms.get(&"BOSS_POST"))) as PackedVector2Array).size() > 20
		var spaced: bool = true
		var posts_by_room: Dictionary = ((rooms.get(&"PACKS") as Dictionary)[which] as Dictionary).duplicate()
		posts_by_room[BOSS] = rooms.get(&"POSTS")
		var count: int = 0
		for where: int in posts_by_room:
			var posts: Array = posts_by_room[where]
			count += posts.size()
			for i: int in posts.size():
				var at: Vector2 = foot(which, posts[i], where)
				reached = reached and bool(island.call(&"is_walkable", island.call(&"world_to_cell", at))) and (island.call(&"find_path", from, at) as PackedVector2Array).size() > 1
				# Each post has a neighbour of its pack within a chain's reach.
				var nearest: float = 99.0
				for j: int in posts.size():
					if j != i and (where != BOSS or j / 3 == i / 3):
						nearest = minf(nearest, (posts[i] as Vector2).distance_to(posts[j]))
				spaced = spaced and nearest <= 2.5
			# No way in is so near a post that she is seen as she steps in.
		var boss_posts: Array = rooms.get(&"POSTS")
		for i: int in 3:
			for j: int in range(3, 6):
				spaced = spaced and (boss_posts[i] as Vector2).distance_to(boss_posts[j]) >= 4.5 and (boss_posts[i] as Vector2).distance_to(boss_posts[j]) > chain_cells
		check(count == 13 and reached, "thirteen posts and the boss's, each on open floor with a way from the way out")
		check(spaced, "posts of a pack within two and a half cells of another of it, the boss room's two packs out of a chain's reach of each other")
		var piles: Dictionary = (rooms.get(&"CACHES") as Dictionary)[which]
		var piled: bool = piles.size() == 2
		for where: int in piles:
			var at: Vector2 = foot(which, (piles[where] as Array)[0], where)
			piled = piled and floor_of(which, where).grow(-1).has_point(island.call(&"world_to_cell", at)) and (island.call(&"find_path", from, at) as PackedVector2Array).size() > 10
		check(piled, "a pile of mushrooms well inside each dead end, with a way to it")
		check(mouth(which, 0) != null and mouth(which, 1) != null and room().call(&"far_way", which) != null, "a mouth outside, a way out of the entry room and one of the boss room")
	check(not in_den() and not island.call(&"under_roof"), "she is in no den at the start")

	# --- A quiet den ---------------------------------------------------------
	await stand(BEAR + Vector2i(0, 3))
	await wait(0.6)
	check((state.get(&"dens_found") as Array).has(&"bear"), "the cave is found from there")
	var cave: Node2D = mouth(&"bear", 0)
	check(not cave.call(&"open") and not cave.call(&"lit"), "not troubled: the mouth is not open and not lit")
	notes.clear()
	await click(screen(mouth_at(cave)))
	await wait(1.6)
	check(notes.has("The Bear Cave is quiet") and not in_den(), "a tap on it: 'The Bear Cave is quiet', and she stays outside (notes %s)" % str(notes))

	# --- Troubled: barred by the three outside, who chain ------------------------
	state.call(&"mark_dens")
	await wait(0.6)
	hold_all(&"bear")
	hold_all(&"wolf")
	check(undead(&"bear").size() == 3 and undead(&"wolf").size() == 3 and inside().is_empty(), "marked: three outside each den and none in a den")
	check(not cave.call(&"open") and not cave.call(&"lit") and at_home(&"bear").get(&"state") == 2, "the way is not open, the mouth not lit, the bear inside")
	notes.clear()
	await click(screen(mouth_at(cave)))
	await wait(1.6)
	check(notes.has("!The undead bar the way in") and not in_den(), "a tap: 'The undead bar the way in', and she stays outside (notes %s)" % str(notes))
	await shot("d1_barred")
	# From too far off to be noticed, one is hit: the other two come too.
	var three: Array = undead(&"bear")
	await stand(walkable(BEAR + Vector2i(0, 7)))
	for one: Node2D in three:
		one.set(&"mind", 0)
		one.set(&"notice_cells", 0.5)
		one.position = one.get(&"_post")
	check(minds(three) == [0, 0, 0], "the three outside stand at their posts, made too short-sighted to see her (%s)" % str(minds(three)))
	for one: Node2D in three:
		one.set(&"stunned", 0.0)
	(three[0] as Node2D).call(&"hit", 1, Vector2.ZERO)
	await wait(0.15)
	check(int((three[0] as Node2D).get(&"mind")) == 1 and float((three[1] as Node2D).get(&"warned")) > 0.0 and int((three[1] as Node2D).get(&"mind")) == 0 and float((three[1] as Node2D).get(&"alert")) > 0.0, "one is hit and comes; the next is warned, with its '!' up, and has not moved yet")
	await shot("d1b_chain_outside")
	await wait(0.6)
	check(minds(three) == [1, 1, 1] or not minds(three).has(0), "a moment later all three are coming: the three outside chain (%s)" % str(minds(three)))
	hold(three)
	await stand(BEAR + Vector2i(0, 3))

	# --- The three down: the way opens, the bear leads ------------------------
	notes.clear()
	var points: int = int(state.get(&"points"))
	down(undead(&"bear"))
	await wait(0.6)
	var bear: Node2D = at_home(&"bear")
	check(bear.get(&"opened") and notes.has("The way into the Bear Cave is open"), "the last of the three down: the way is open and a note says so (notes %s)" % str(notes))
	check(state.call(&"den_troubled", &"bear") and int(state.call(&"dens_cleared")) == 0 and int(state.get(&"points")) == points and (rows()[4] as Array) == [false, LABEL, "0 of 2"], "the den is not cleared by it: no points, the row still '0 of 2'")
	var came: float = await until(func() -> bool: return bear.get(&"state") == 0, 6.0)
	check(came < 6.0 and bear.visible and player.position.distance_to(bear.position) < 4.0 * CELL, "the bear comes out to her though she is within four cells (%.1f s)" % came)
	var went: float = await until(func() -> bool: return bear.get(&"state") == 2, 8.0)
	check(went > 0.5 and went < 8.0, "it stands a moment, then walks into the mouth (%.1f s)" % went)
	await wait(1.6)
	check(undead(&"bear").is_empty() and cave.call(&"open") and cave.call(&"lit"), "the three outside do not come back, and the mouth is lit")
	var stood: Vector2 = player.position
	(island.get(&"wagon") as Node2D).position = cell_world(walkable(BEAR + Vector2i(3, 4)))

	# --- A tap takes her in: the entry room ---------------------------------------
	await click(screen(mouth_at(cave)))
	var took: float = await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.5)
	check(took < 5.0 and player.position.distance_to(room().call(&"entry", &"bear")) < CELL and int(room().get(&"spot")) == ENTRY, "a tap on the mouth takes her into the cave's entry room, by the way out (%.1f s)" % took)
	check(not island.call(&"indoors") and island.call(&"under_roof") and not in_den(&"wolf"), "it is a den and not indoors")
	check(inside().is_empty(), "the entry room is empty: no undead anywhere yet")
	var friend: Node2D = room().call(&"friend", &"bear")
	check(friend.visible and friend.get_groups().is_empty() and bear.get(&"state") == 2 and int(rooms.call(&"spot_at", &"bear", friend.position)) == ENTRY, "the den's own bear waits in the entry room, in no group, and is not outside")
	var lit_rooms: Array = []
	for where: int in 6:
		if room().call(&"seen", &"bear", where):
			lit_rooms.append(where)
	check(lit_rooms == [ENTRY], "only the entry room is lit: the rest are dark (%s)" % str(lit_rooms))
	var plan: Array = room().call(&"map_strips")
	var drawn: int = 0
	for strip: Array in plan:
		drawn += 1 if strip[1] else 0
	check(plan.size() == 12 and drawn == 2, "the mini-map's plan shows the entry room and the hallway off it (%d of %d strips)" % [drawn, plan.size()])
	var dot: Vector2 = map.call(&"den_dot")
	var plan_area: Rect2 = map.call(&"den_area")
	check(plan_area.has_point(dot) and dot.x < plan_area.position.x + plan_area.size.x * 0.2 and (map.call(&"map_rect") as Rect2).grow(1.0).encloses(plan_area), "her dot is at the left of the plan, which fits in the map's frame")
	check((main.get(&"_light") as CanvasModulate).color.is_equal_approx(rooms.get(&"LIGHT")), "the den has its own light")
	var camera: Camera2D = player.get(&"camera")
	check(camera.limit_right > 1000000, "the view is let past the map's edge")
	check(map.call(&"den_skull", &"bear"), "the cave is still troubled")
	await shot("d4_entry")

	# --- The first main room: dark until she steps in ---------------------------------
	await stand_in(&"bear", ENTRY, Vector2(10.5, 3.0))
	await wait(0.2)
	check(int(room().get(&"spot")) == -1 and inside().is_empty() and not room().call(&"seen", &"bear", MAIN_A), "in the hallway: no room, nothing put out, the room ahead still dark")
	await shot("d5_hallway")
	await stand_in(&"bear", MAIN_A, Vector2(0.5, 3.5))
	hold(inside())
	check(room().call(&"seen", &"bear", MAIN_A) and of_room(MAIN_A).size() == 2 and inside().size() == 2 and minds(inside()) == [0, 0], "a step in: the room is lit and its two skeletons stand at their posts, not having noticed her")
	var zones: bool = true
	for one: Node2D in inside():
		zones = zones and int(one.get(&"zone")) == MAIN_A and one.get(&"kind") == &"skeleton" and int(one.get(&"life")) == 6
	check(zones, "skeletons of 6, each knowing its room")
	await shot("d6_main_a")

	# --- Farther away: the wind-up and the blow -----------------------------------------
	var one_a: Node2D = of_room(MAIN_A)[0]
	pool().set(&"_mercy", 0.0)
	pool().call(&"fill")
	player.call(&"stop")
	player.position = one_a.position + Vector2(-1.3 * CELL, 0)
	await wait(0.2)
	var before: float = pool().get(&"health")
	var from_at: Vector2 = one_a.position
	one_a.set(&"stunned", 0.0)
	one_a.call(&"_notice")
	hold([of_room(MAIN_A)[1]])
	(of_room(MAIN_A)[1] as Node2D).set(&"warned", 0.0)
	var wound: float = await until(func() -> bool: return one_a.get(&"mind") == 2, 2.0)
	check(wound <= 0.2 and one_a.position.distance_to(from_at) < 0.1 * CELL, "a skeleton winds up from a cell and a third off without a step nearer (%.1f s)" % wound)
	player.position = one_a.position + Vector2(-1.9 * CELL, 0)
	wound = await until(func() -> bool: return int(one_a.get(&"swipes")) > 0, 2.0)
	await wait(0.15)
	check(absf(wound - 0.5) < 0.2 and int(one_a.get(&"bumps")) == 1 and is_equal_approx(before - float(pool().get(&"health")), 2.0), "half a second on its blow lands though she has stepped back to nearly two cells, and takes 2 (%.1f s, %.0f to %.0f)" % [wound, before, pool().get(&"health")])
	check(one_a.position.distance_to(from_at) > 0.2 * CELL and one_a.position.distance_to(from_at) < 0.7 * CELL, "with a short step at her (%.2f cells)" % (one_a.position.distance_to(from_at) / CELL))
	await shot("d7_reach")
	# Two cells and a third away as the blow falls: it misses.
	one_a.set(&"stunned", 999.0)
	await wait(1.2)
	pool().set(&"_mercy", 0.0)
	player.call(&"stop")
	player.position = one_a.position + Vector2(-1.3 * CELL, 0)
	await wait(0.2)
	before = pool().get(&"health")
	var swipes: int = int(one_a.get(&"swipes"))
	one_a.set(&"mind", 1)
	one_a.set(&"stunned", 0.0)
	await until(func() -> bool: return one_a.get(&"mind") == 2, 2.0)
	player.position = one_a.position + Vector2(-2.35 * CELL, 0)
	await until(func() -> bool: return int(one_a.get(&"swipes")) > swipes, 2.0)
	await wait(0.1)
	check(int(one_a.get(&"bumps")) == 1 and is_equal_approx(before, float(pool().get(&"health"))), "stepped back past two cells while it winds up: the blow misses")
	one_a.set(&"stunned", 999.0)
	pool().call(&"fill")

	# --- The free dead end: mushrooms, once ------------------------------------------------
	await stand_in(&"bear", DEAD_FREE, Vector2(0.5, 2.5))
	hold(inside())
	var pile: Array = room().call(&"mushrooms")
	check(room().call(&"seen", &"bear", DEAD_FREE) and of_room(DEAD_FREE).is_empty() and pile.size() == 4, "the dead end off the first room: nothing guards it and four mushrooms lie there (%d)" % pile.size())
	await stand_in(&"bear", DEAD_FREE, Vector2(2.5, 3.2))
	await shot("d8_dead_end")
	var had: int = int(state.call(&"mushrooms_owned"))
	await click(screen((pile[0] as Node2D).position + Vector2(0, -8)))
	await wait(1.2)
	check(int(state.call(&"mushrooms_owned")) == had + 1 and (room().call(&"mushrooms") as Array).size() == 3, "a tap picks one into her purse (%d to %d)" % [had, state.call(&"mushrooms_owned")])

	# --- Left partway: what she beat stays down ---------------------------------------------
	down([one_a])
	await wait(0.3)
	check(of_room(MAIN_A).size() == 1 and int(room().call(&"beaten", &"bear", MAIN_A)) == 1, "one of the first room's two beaten")
	await stand_in(&"bear", ENTRY, Vector2(1.5, 1.0))
	var way_out: Node2D = mouth(&"bear", 1)
	await wait(0.5)
	check(way_out.call(&"lit"), "the way out is lit beside her")
	await click(screen(mouth_at(way_out)))
	took = await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(took < 5.0 and player.position.distance_to(stood) < 1.5 * CELL, "a tap on the way out puts her back where she stood at the mouth (%.0f px off)" % player.position.distance_to(stood))
	check(inside().is_empty() and camera.limit_right < 1000000 and bear.get(&"opened"), "the den is emptied, the view's edges are back, the way is still open")
	await come_in(&"bear")
	hold(inside())
	check(of_room(MAIN_A).size() == 1 and inside().size() == 1 and int((inside()[0] as Node2D).get(&"life")) == 6 and int((inside()[0] as Node2D).get(&"mind")) == 0, "back in: the one she beat is still down, the other whole at its post")
	check(room().call(&"seen", &"bear", MAIN_A) and room().call(&"seen", &"bear", DEAD_FREE) and not room().call(&"seen", &"bear", MAIN_B), "the rooms she saw are still lit, the others still dark")
	await stand_in(&"bear", DEAD_FREE, Vector2(2.5, 3.2))
	check((room().call(&"mushrooms") as Array).size() == 3, "and the mushroom she picked has not come back")

	# --- The second main room, and the guarded dead end ---------------------------------------
	await stand_in(&"bear", MAIN_B, Vector2(7.5, 0.3))
	hold(inside())
	check(of_room(MAIN_B).size() == 3 and minds(of_room(MAIN_B)) == [0, 0, 0], "the second main room: a pack of three, none noticing her as she steps in")
	await shot("d9_main_b")
	await stand_in(&"bear", DEAD_GUARD, Vector2(5.5, 4.5))
	hold(inside())
	check(of_room(DEAD_GUARD).size() == 2 and (room().call(&"mushrooms") as Array).size() == 3 + 6, "the guarded dead end: two skeletons and six mushrooms")
	await shot("d10_guarded")

	# --- Knocked out: the room she fell in is whole again ------------------------------------------
	await stand_in(&"bear", MAIN_B, Vector2(6.0, 4.0))
	down(of_room(MAIN_B).slice(0, 2))
	down(of_room(DEAD_GUARD).slice(0, 1))
	await wait(0.3)
	check(of_room(MAIN_B).size() == 1 and of_room(DEAD_GUARD).size() == 1, "two of the second room's three beaten, and one of the dead end's two")
	notes.clear()
	pool().set(&"_mercy", 0.0)
	pool().call(&"hurt", pool().call(&"top"))
	await wait(0.2)
	check(pool().get(&"out"), "emptied in the second room: she is knocked out")
	took = await until(func() -> bool: return not pool().get(&"out") and player.get(&"input_enabled"), 9.0)
	await wait(0.5)
	var wake: Vector2 = (load("res://entities/player/player_health.gd") as Script).call(&"wake_spot", island)
	check(took < 9.0 and player.position.distance_to(wake) < CELL and not in_den(), "she wakes by the pal space, in no den (%.1f s)" % took)
	check(notes.has("You woke at the sanctuary") and is_equal_approx(pool().get(&"health"), float(pool().call(&"top"))), "with the note and the pool full")
	var wagon: Node2D = island.get(&"wagon")
	check(wagon.position.distance_to(wake) < 5.0 * CELL, "the wagon left at the cave is brought home (%.1f cells from her)" % (wagon.position.distance_to(wake) / CELL))
	check(inside().is_empty() and state.call(&"den_troubled", &"bear") and bear.get(&"opened") and undead(&"bear").is_empty(), "the den is emptied and still troubled, the way still open and the three outside still gone")
	await stand(BEAR + Vector2i(0, 3))
	await come_in(&"bear")
	hold(inside())
	check(of_room(MAIN_B).size() == 3 and of_room(MAIN_A).size() == 1 and of_room(DEAD_GUARD).size() == 1, "back in: the room she fell in has its three again; the others are as she left them (%d, %d, %d)" % [of_room(MAIN_B).size(), of_room(MAIN_A).size(), of_room(DEAD_GUARD).size()])

	# --- A chase left to run in the second room, with pals along ------------------------------------
	await go_out()
	state.call(&"give_test_pal")
	state.call(&"give_test_pal")
	await wait(0.6)
	for pal: Node2D in pals():
		pal.call(&"set_along", true)
	await wait(1.0)
	var along: int = int(state.call(&"pals_along"))
	await come_in(&"bear")
	var with_her: int = 0
	for pal: Node2D in pals():
		if room().call(&"room_at", pal.position) == &"bear":
			with_her += 1
	check(along == 2 and with_her == 2, "two pals along come in with her (%d along, %d in the den)" % [along, with_her])
	hold(inside())
	await stand_in(&"bear", MAIN_B, Vector2(8.0, 4.5))
	for one: Node2D in of_room(MAIN_B):
		one.set(&"stunned", 0.0)
	notes.clear()
	var hits: int = int(pool().get(&"hits"))
	var woke: float = await until(func() -> bool: return not minds(of_room(MAIN_B)).has(0), 6.0)
	var fell: float = await until(func() -> bool: return pool().get(&"out"), 60.0)
	var landed: int = int(pool().get(&"hits")) - hits
	await shot("d11_fallen")
	took = await until(func() -> bool: return not pool().get(&"out") and player.get(&"input_enabled"), 9.0)
	await wait(0.5)
	info("the chase: all three coming after %.1f s; knocked out after %.1f s and %d swipes that landed; notes %s; pals along after %d" % [woke, fell, landed, str(notes), int(state.call(&"pals_along"))])
	check(woke < 6.0 and fell < 60.0 and landed >= 4, "left standing by the second room's pack she is come at by all three and knocked out by swipes that really land (%d in %.1f s)" % [landed, fell])
	check(took < 9.0 and not in_den() and player.position.distance_to(wake) < CELL and (notes.has("Your pals brought you home") or notes.has("You woke at the sanctuary")), "and wakes at the sanctuary with a note (%s; %.1f s, %.1f cells from the spot)" % [str(notes), took, player.position.distance_to(wake) / CELL])
	for pal: Node2D in pals():
		pal.call(&"set_along", false)
	await wait(0.5)

	# --- The boss room: a chain takes one pack -------------------------------------------------------
	await stand(BEAR + Vector2i(0, 3))
	await come_in(&"bear")
	hold(inside())
	var far: Node2D = room().call(&"far_way", &"bear")
	await stand_in(&"bear", BOSS, Vector2(1.0, 4.0))
	var seven: Array = of_room(BOSS)
	hold(inside())
	var kinds: Dictionary = {}
	var calm: bool = true
	for one: Node2D in seven:
		kinds[one.get(&"kind")] = int(kinds.get(one.get(&"kind"), 0)) + 1
		calm = calm and one.get(&"mind") == 0
	check(seven.size() == 7 and kinds.get(&"skeleton") == 6 and kinds.get(&"bone_bear") == 1 and calm, "the boss room: six skeletons and the Bone Bear, none noticing her at the hallway's mouth (%s)" % str(kinds))
	var boss: Node2D = null
	var packs: Array = [[], []]
	for one: Node2D in seven:
		if one.get(&"kind") == &"bone_bear":
			boss = one
		else:
			(packs[0 if one.position.x < foot(&"bear", Vector2(12.0, 0)).x else 1] as Array).append(one)
	check(boss != null and int(boss.get(&"life")) == 14 and boss.is_in_group(&"attack_target") and not boss.is_in_group(&"animal") and not boss.is_in_group(&"bear"), "the Bone Bear has 14, is what an attack looks for and is no animal")
	check((packs[0] as Array).size() == 3 and (packs[1] as Array).size() == 3, "the six stand as two packs of three")
	await shot("d12_boss_room")
	check(not far.call(&"usable") and not far.call(&"lit"), "the boss room's own way out is not there while the den is troubled")
	for one: Node2D in seven:
		one.set(&"stunned", 0.0)
	(packs[0][0] as Node2D).call(&"hit", 1, Vector2.ZERO)
	await wait(0.2)
	await shot("d13_chain")
	await wait(1.0)
	check(not minds(packs[0]).has(0) and minds(packs[1]) == [0, 0, 0] and int(boss.get(&"mind")) == 0, "one of the near pack is hit: its pack comes, the far pack and the Bone Bear stay (%s, %s, %d)" % [str(minds(packs[0])), str(minds(packs[1])), boss.get(&"mind")])
	var others: bool = true
	for one: Node2D in of_room(MAIN_A) + of_room(MAIN_B) + of_room(DEAD_GUARD):
		others = others and int(one.get(&"mind")) == 0
	check(others, "and nothing in another room hears it")
	hold(inside())
	# The boss hit: it comes alone.
	boss.set(&"stunned", 0.0)
	boss.call(&"hit", 1, Vector2.ZERO)
	await wait(0.6)
	check(int(boss.get(&"mind")) != 0 and minds(packs[1]) == [0, 0, 0], "the Bone Bear hit comes by itself and warns nobody")
	boss.set(&"stunned", 999.0)
	# With the debug switch off nothing is warned.
	await go_out()
	mind_of.set(&"chain", false)
	await come_in(&"bear")
	hold(inside())
	await stand_in(&"bear", BOSS, Vector2(1.0, 4.0))
	seven = of_room(BOSS)
	var near_pack: Array = []
	for one: Node2D in seven:
		if not one.call(&"is_boss") and one.position.x < foot(&"bear", Vector2(12.0, 0)).x:
			near_pack.append(one)
	(near_pack[0] as Node2D).call(&"hit", 1, Vector2.ZERO)
	await wait(0.8)
	check(int((near_pack[0] as Node2D).get(&"mind")) != 0 and int((near_pack[1] as Node2D).get(&"mind")) == 0 and int((near_pack[2] as Node2D).get(&"mind")) == 0, "with 'Chain: off' the one hit comes alone")
	mind_of.set(&"chain", true)
	hold(inside())

	# --- The Bone Bear's blow, from farther off ------------------------------------------------------
	for one: Node2D in seven:
		if one.get(&"kind") == &"bone_bear":
			boss = one
	pool().set(&"_mercy", 0.0)
	pool().call(&"fill")
	player.call(&"stop")
	player.position = boss.position + Vector2(-1.45 * CELL, 0)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.2)
	before = pool().get(&"health")
	from_at = boss.position
	boss.set(&"mind", 1)
	boss.set(&"stunned", 0.0)
	await until(func() -> bool: return boss.get(&"mind") == 2, 3.0)
	check(boss.position.distance_to(from_at) < 0.1 * CELL, "the Bone Bear winds up from a cell and a half off, as before")
	player.position = boss.position + Vector2(-2.45 * CELL, 0)
	wound = await until(func() -> bool: return int(boss.get(&"swipes")) > 0, 3.0)
	await wait(0.1)
	check(absf(wound - 0.8) < 0.25 and int(boss.get(&"bumps")) == 1 and is_equal_approx(before - float(pool().get(&"health")), 3.0), "for about 0.8 s (%.1f), and its blow reaches her two and a half cells off and takes 3 (%.0f to %.0f)" % [wound, before, pool().get(&"health")])
	boss.set(&"stunned", 999.0)
	await shot("d14_blow")
	pool().call(&"fill")

	# --- The boss room emptied clears the den ----------------------------------------------------------
	friend = room().call(&"friend", &"bear")
	notes.clear()
	points = int(state.get(&"points"))
	var tokens: int = int(state.get(&"tokens"))
	var elsewhere: int = of_room(MAIN_A).size() + of_room(MAIN_B).size() + of_room(DEAD_GUARD).size()
	seven = of_room(BOSS)
	down(seven.slice(0, 6))
	await wait(0.4)
	check(of_room(BOSS).size() == 1 and state.call(&"den_troubled", &"bear") and friend.visible and elsewhere == 5, "six of the boss room's seven down: the den is still troubled, its bear still waits, five stand in other rooms")
	down(of_room(BOSS))
	await wait(0.5)
	check(not state.call(&"den_troubled", &"bear") and int(state.call(&"dens_cleared")) == 1, "the last of the boss room down: the den is cleared")
	check(inside().is_empty(), "and the five left in the other rooms have fallen with them")
	check(notes.has("The Bear Cave is clear · 1 of 2 · +5 Heart Tokens · +3 points") and int(state.get(&"tokens")) == tokens + 5 and int(state.get(&"points")) == points + 3, "the note, 5 Heart Tokens and 3 points, as before (notes %s)" % str(notes))
	await wait(2.4)
	check(not friend.visible, "the den's own bear has walked out")
	await until(func() -> bool: return player.get(&"input_enabled"), 8.0)
	check(not map.call(&"den_skull", &"bear"), "the cave's skull is gone from the mini-map")
	await stand_in(&"bear", BOSS, Vector2(1.5, 1.0))
	await wait(0.5)
	check(far.call(&"usable") and far.call(&"lit"), "the boss room's own way out is there and lit beside her")
	await shot("d15_clear_way_out")
	await click(screen(mouth_at(far)))
	took = await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.6)
	check(took < 5.0 and player.position.distance_to(cell_world(BEAR)) < 6.0 * CELL, "a tap on it puts her straight outside at the cave's mouth")
	check(not cave.call(&"open") and not cave.call(&"lit") and undead(&"bear").is_empty(), "outside: the mouth is not lit and nothing stands there")
	notes.clear()
	await click(screen(mouth_at(cave)))
	await wait(1.6)
	check(notes.has("The Bear Cave is quiet") and not in_den(), "a tap on the cleared cave's mouth: quiet, and she stays outside (notes %s)" % str(notes))

	# --- The Wolf Den, and the Bone Wolf's spring ---------------------------------------------------------
	await stand(WOLF + Vector2i(0, 3))
	await wait(0.5)
	hold_all(&"wolf")
	down(undead(&"wolf"))
	await wait(0.6)
	var den: Node2D = mouth(&"wolf", 0)
	check(map.call(&"den_skull", &"wolf") and at_home(&"wolf").get(&"opened") and den.call(&"open"), "the den's three down: its way is open, its skull still on the mini-map")
	await come_in(&"wolf")
	check(int(room().get(&"spot")) == ENTRY and inside().is_empty() and (room().call(&"friend", &"wolf") as Node2D).visible, "the den's entry room: empty, the wolf waiting")
	await shot("d16_den_entry")
	var den_counts: Array = []
	for step: Array in [[MAIN_A, Vector2(0.5, 3.5)], [DEAD_FREE, Vector2(3.5, 4.5)], [MAIN_B, Vector2(0.5, 3.5)], [DEAD_GUARD, Vector2(9.5, 3.5)], [BOSS, Vector2(1.0, 4.0)]]:
		await stand_in(&"wolf", step[0], step[1])
		hold(inside())
		den_counts.append(of_room(step[0]).size())
		if step[0] == MAIN_A:
			await shot("d17_den_main_a")
	check(den_counts == [2, 0, 3, 2, 7] and (room().call(&"mushrooms") as Array).size() == 10, "its rooms hold two, none, three, two and seven, and its dead ends four and six mushrooms (%s)" % str(den_counts))
	seven = of_room(BOSS)
	kinds.clear()
	for one: Node2D in seven:
		kinds[one.get(&"kind")] = int(kinds.get(one.get(&"kind"), 0)) + 1
		if one.get(&"kind") == &"bone_wolf":
			boss = one
	check(kinds.get(&"bandit") == 6 and kinds.get(&"bone_wolf") == 1 and int(boss.get(&"life")) == 8, "the den's boss room: six bandana skeletons and the Bone Wolf with 8 (%s)" % str(kinds))
	plan = room().call(&"map_strips")
	drawn = 0
	for strip: Array in plan:
		drawn += 1 if strip[1] else 0
	check(plan.size() == 14 and drawn == 14, "with every room seen the mini-map's plan shows all of it")
	await shot("d18_den_boss_room")
	pool().set(&"_mercy", 0.0)
	pool().call(&"fill")
	player.call(&"stop")
	player.position = boss.position + Vector2(-2.8 * CELL, 0)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.2)
	before = pool().get(&"health")
	var from: Vector2 = boss.position
	boss.set(&"mind", 1)
	boss.set(&"stunned", 0.0)
	await until(func() -> bool: return boss.get(&"mind") == 2, 3.0)
	check(boss.position.distance_to(from) < 0.5 * CELL, "the Bone Wolf winds up from nearly three cells off, as before")
	await until(func() -> bool: return int(boss.get(&"swipes")) > 0, 3.0)
	await wait(0.1)
	check(from.distance_to(boss.position) > 1.2 * CELL and int(boss.get(&"bumps")) == 1 and is_equal_approx(before - float(pool().get(&"health")), 2.0), "it springs at her (%.1f cells) and takes 2 (%.0f to %.0f)" % [from.distance_to(boss.position) / CELL, before, pool().get(&"health")])
	# A step aside as it winds up, and the spring goes past.
	boss.set(&"stunned", 999.0)
	await wait(0.3)
	pool().set(&"_mercy", 0.0)
	boss.position = foot(&"wolf", Vector2(16.0, 4.5))
	player.position = boss.position + Vector2(-2.8 * CELL, 0)
	await wait(0.2)
	before = pool().get(&"health")
	swipes = int(boss.get(&"swipes"))
	boss.set(&"mind", 1)
	boss.set(&"stunned", 0.0)
	await until(func() -> bool: return boss.get(&"mind") == 2, 3.0)
	player.position += Vector2(0, -2.2 * CELL)
	await until(func() -> bool: return int(boss.get(&"swipes")) > swipes, 3.0)
	await wait(0.1)
	check(int(boss.get(&"bumps")) == 1 and is_equal_approx(before, float(pool().get(&"health"))), "a step aside while it winds up: the spring goes past and takes nothing")
	boss.set(&"stunned", 999.0)

	# --- The debug way round, and two mornings on -----------------------------------
	await go_out()
	await stand(BEAR + Vector2i(0, 3))
	island.call(&"go_in_den")
	await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(int(room().get(&"spot")) == ENTRY and inside().is_empty() and not (room().call(&"friend", &"bear") as Node2D).visible, "the debug button at the cleared cave: into its entry room, empty")
	island.call(&"go_in_den")
	await until(func() -> bool: return player.get(&"input_enabled"), 5.0)
	await wait(0.6)
	check(in_den(&"bear") and int(room().get(&"spot")) == BOSS, "again: on to its boss room")
	await shot("d19_cleared_boss_room")
	island.call(&"go_in_den")
	await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(not in_den() and player.position.distance_to(cell_world(BEAR)) < 6.0 * CELL, "and again: out at the cave's mouth")
	(state.get(&"den_cleared_on") as Dictionary)[&"bear"] = int(state.get(&"day")) - 2
	await wait(0.8)
	check(state.call(&"den_troubled", &"bear") and undead(&"bear").size() == 3 and not at_home(&"bear").get(&"opened"), "two mornings on: three outside the cave again and its way shut")
	var save: Dictionary = state.call(&"to_save")
	var odd: Array = []
	for key: String in save:
		if key.contains("room") and key.contains("den") or key.contains("opened") or key.contains("boss") or key.contains("chain") or key.contains("seen"):
			odd.append(key)
	check(odd.is_empty(), "nothing of the dens' insides is in the save")
	# Left for the relaunch: the cave cleared today, the den not.
	(state.get(&"den_cleared_on") as Dictionary)[&"bear"] = int(state.get(&"day"))
	await wait(0.5)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()


## Not checks of the rules: fights left to run by themselves in the cave's
## first main room and its boss room, her standing where she is put with
## only her automatic attack. PART=fights1 (a Hunter, a Mage) and fights2
## (a Warrior, and a Warrior in the boss room).
func _fights() -> void:
	state.call(&"mark_dens")
	state.call(&"find_den", &"bear")
	await wait(0.6)
	for run: Array in ([[&"hunter", 3, MAIN_A], [&"mage", 3, MAIN_A]] if part == "fights1" else [[&"warrior", 3, MAIN_A], [&"warrior", 5, BOSS]]):
		state.set(&"trained", true)
		state.set(&"learned_class", run[0])
		state.set(&"points", (int(run[1]) - 1) * 10)
		state.set(&"level", run[1])
		await wait(0.4)
		await stand(BEAR + Vector2i(0, 3))
		hold_all(&"bear")
		down(undead(&"bear"))
		await wait(0.8)
		await come_in(&"bear")
		var where: int = run[2]
		await stand_in(&"bear", where, Vector2(4.0, 3.5) if where == MAIN_A else Vector2(4.0, 4.0))
		var holds: int = of_room(where).size()
		if attack():
			attack().set(&"_auto_wait", 0.0)
		pool().call(&"fill")
		var hits: int = int(pool().get(&"hits"))
		var t: float = 0.0
		var most: int = 0
		var quiet: float = 0.0
		while t < 70.0 and quiet < 4.0 and not pool().get(&"out") and not of_room(where).is_empty():
			await wait(0.1)
			t += 0.1
			var coming: int = 0
			for one: Node2D in of_room(where):
				coming += 1 if int(one.get(&"mind")) != 0 else 0
			most = maxi(most, coming)
			quiet = quiet + 0.1 if coming == 0 and t > 3.0 else 0.0
			if absf(t - 3.0) < 0.05:
				await shot("f_%s_%d" % [run[0], where])
		var fell: bool = pool().get(&"out")
		info("%s at level %d (pool %d) in the cave's %s, standing still: %s after %.1f s; %d swipes landed; %d of %d left; most coming at once %d" % [run[0], run[1], pool().call(&"top"), "first main room" if where == MAIN_A else "boss room", "knocked out" if fell else ("room cleared" if of_room(where).is_empty() else ("the rest never noticed her" if quiet >= 4.0 else "still going")), t, int(pool().get(&"hits")) - hits, of_room(where).size(), holds, most])
		check(fell or of_room(where).is_empty() or quiet >= 4.0, "it ends inside 70 seconds: knocked out, cleared, or nothing left coming")
		if fell:
			await until(func() -> bool: return not pool().get(&"out") and player.get(&"input_enabled"), 9.0)
		else:
			await go_out()
		await wait(1.0)
		var party: Control = hud_card("BuyCelebration")
		if party != null and party.get(&"banner"):
			party.call(&"close_banner")
			await wait(0.3)
		# A new day's worth: every room whole again.
		state.set(&"day", int(state.get(&"day")) + 1)
		(state.get(&"den_cleared_on") as Dictionary).erase(&"bear")
		await wait(0.6)


## PART=extras: what the main run leaves out. The mouth tapped from the
## wagon; the den at night; a Hunter's dog coming in with her.
func _extras() -> void:
	var rooms: Script = load("res://scenes/den/den_room.gd") as Script
	state.set(&"trained", true)
	state.set(&"learned_class", &"hunter")
	state.set(&"points", 60)
	state.set(&"level", 7)
	(state.get(&"powers_shown") as Array).append(&"trap")
	(state.get(&"powers_shown") as Array).append(&"dog")
	state.call(&"mark_dens")
	state.call(&"find_den", &"bear")
	await wait(1.0)
	await stand(BEAR + Vector2i(0, 3))
	hold_all(&"bear")
	down(undead(&"bear"))
	await wait(4.5)
	var cave: Node2D = mouth(&"bear", 0)
	var dog: Node2D = main.get_tree().get_first_node_in_group(&"dog")
	check(cave.call(&"open") and dog != null, "a Hunter at level 7 with her dog, the cave's way open")
	# From the wagon the mouth does nothing.
	var wagon: Node2D = island.get(&"wagon")
	wagon.position = player.position + Vector2(CELL, 0)
	await wait(0.2)
	player.call(&"enter_vehicle", wagon)
	await wait(0.6)
	check(player.call(&"is_driving") and not cave.call(&"lit"), "in the wagon beside it the mouth is not lit")
	await click(screen(mouth_at(cave)))
	await wait(1.5)
	check(not in_den() and player.call(&"is_driving"), "and a tap on it from the wagon does not take her in")
	player.call(&"exit_vehicle")
	await wait(0.6)
	await stand(BEAR + Vector2i(0, 3))
	# Night.
	clock.set(&"day_seconds", 900.0)
	await wait(0.6)
	check(clock.call(&"is_night") and cave.call(&"open"), "at night the way is still open")
	await wait(0.6)
	check(cave.call(&"lit"), "and the mouth lit")
	await shot("x1_mouth_night")
	await click(screen(mouth_at(cave)))
	var took: float = await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.6)
	check(took < 5.0 and (main.get(&"_light") as CanvasModulate).color.is_equal_approx(rooms.get(&"LIGHT")), "a tap at night takes her in, and the den's light is the same as by day")
	check(dog != null and room().call(&"room_at", dog.position) == &"bear" and dog.position.distance_to(player.position) < 4.0 * CELL, "her dog has come in with her (%.1f cells from her)" % (dog.position.distance_to(player.position) / CELL))
	await shot("x2_entry_night")
	await stand_in(&"bear", MAIN_A, Vector2(0.5, 3.5))
	hold(inside())
	await wait(1.5)
	check(room().call(&"room_at", dog.position) == &"bear" and dog.position.distance_to(player.position) < 5.0 * CELL, "and keeps with her into the first room (%.1f cells from her)" % (dog.position.distance_to(player.position) / CELL))
	await shot("x3_main_a_night")
	await go_out()
	await wait(1.0)
	check(not in_den() and room().call(&"room_at", dog.position) == &"" and dog.position.distance_to(player.position) < 5.0 * CELL, "out again, the dog is out with her")
