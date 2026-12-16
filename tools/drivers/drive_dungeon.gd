extends SceneTree
## The dens' boss rooms (Design Bible: 'The dens' boss rooms'; DenRoom,
## DenMouth, DenAnimal.opened, Undead's bone_bear and bone_wolf,
## Island.enter_den, leave_den, in_den, under_roof, go_in_den). The rooms'
## floors out at sea, open and walkable from the way out to the far end,
## what stands on them solid. A quiet den's mouth saying so; a troubled
## den's mouth barred while its three stand outside; the three down opening
## the way without clearing the den; the bear coming out to her, waiting and
## going in; the mouth lit and a tap taking her in; six of the den's undead
## and the Bone Bear inside, none noticing her at the way out, the den's
## own bear beside it, the room's light, the view let past the map's edge;
## a room left partway whole on her return; the Bone Bear's slow heavy blow
## and the Bone Wolf's spring, which a step aside dodges; knocked out
## inside: waking at the sanctuary, the wagon brought, the room empty, the
## way still open; a chase left to run with pals along; the last one down
## clearing the den as before, the bear walking out; a cleared den's mouth
## quiet; the debug way in and out; two mornings on. PHASE=2: after a
## relaunch she is in no room, the cave is still clear and the den's three
## stand outside. It sets phase 2, stands her and calls the last hits.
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

func foot(which: StringName, at: Vector2) -> Vector2:
	return (load("res://scenes/den/den_room.gd") as Script).call(&"foot", which, at)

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
	var floors: Dictionary = rooms.get(&"FLOORS")
	if phase_run == "2":
		await wait(1.5)
		var kept: Dictionary = state.get(&"den_cleared_on")
		check(kept.has(&"bear") and not kept.has(&"wolf"), "after a relaunch: the cave is still clear and the den is not")
		check(not in_den() and inside().is_empty(), "she is in no room and nothing is in one")
		check(undead(&"bear").is_empty() and undead(&"wolf").size() == 3 and not at_home(&"wolf").get(&"opened"), "the den's three stand outside again and its way is shut")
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

	# --- The rooms as places ------------------------------------------------
	for which: StringName in [&"bear", &"wolf"]:
		var cells: Rect2i = floors[which]
		var solid: Array = []
		for thing: Array in (rooms.get(&"THINGS") as Dictionary)[which]:
			solid.append(cells.position + (thing[1] as Vector2i))
		var open: bool = true
		for y: int in range(cells.position.y, cells.end.y):
			for x: int in range(cells.position.x, cells.end.x):
				open = open and bool(island.call(&"is_walkable", Vector2i(x, y))) != solid.has(Vector2i(x, y))
		check(open, "the %s's room: every cell of its floor can be walked on but the %d that things stand on" % [which, solid.size()])
		var shut: bool = true
		for x: int in range(cells.position.x - 1, cells.end.x + 1):
			shut = shut and not island.call(&"is_walkable", Vector2i(x, cells.position.y - 1)) and not island.call(&"is_walkable", Vector2i(x, cells.end.y))
		for y: int in range(cells.position.y, cells.end.y):
			shut = shut and not island.call(&"is_walkable", Vector2i(cells.position.x - 1, y)) and not island.call(&"is_walkable", Vector2i(cells.end.x, y))
		check(shut, "and nothing round it can")
		var way: PackedVector2Array = island.call(&"find_path", room().call(&"entry", which), foot(which, rooms.get(&"BOSS_POST")))
		var reached: bool = true
		for post: Vector2 in rooms.get(&"POSTS"):
			reached = reached and bool(island.call(&"is_walkable", island.call(&"world_to_cell", foot(which, post)))) and (island.call(&"find_path", room().call(&"entry", which), foot(which, post)) as PackedVector2Array).size() > 1
		check(way.size() > 10 and reached, "a way from the way out to the far end, and to each of the six posts")
		check(mouth(which, 0) != null and mouth(which, 1) != null, "a mouth outside and a way out inside")
	check(not in_den() and not island.call(&"under_roof"), "she is in no room at the start")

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

	# --- Troubled: barred by the three outside --------------------------------
	state.call(&"mark_dens")
	await wait(0.6)
	hold_all(&"bear")
	hold_all(&"wolf")
	check(undead(&"bear").size() == 3 and undead(&"wolf").size() == 3 and inside().is_empty(), "marked: three outside each den and none in a room")
	check(not cave.call(&"open") and not cave.call(&"lit") and at_home(&"bear").get(&"state") == 2, "the way is not open, the mouth not lit, the bear inside")
	notes.clear()
	await click(screen(mouth_at(cave)))
	await wait(1.6)
	check(notes.has("!The undead bar the way in") and not in_den(), "a tap: 'The undead bar the way in', and she stays outside (notes %s)" % str(notes))
	await shot("d1_barred")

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
	await wait(0.4)
	await shot("d2_leading")
	var went: float = await until(func() -> bool: return bear.get(&"state") == 2, 8.0)
	check(went > 0.5 and went < 8.0, "it stands a moment, then walks into the mouth (%.1f s)" % (went + 0.4))
	await wait(1.6)
	check(undead(&"bear").is_empty(), "the three outside do not come back")
	check(cave.call(&"open") and cave.call(&"lit"), "the mouth is lit")
	await shot("d3_lit")
	var stood: Vector2 = player.position
	(island.get(&"wagon") as Node2D).position = cell_world(walkable(BEAR + Vector2i(3, 4)))

	# --- A tap takes her in ----------------------------------------------------
	await click(screen(mouth_at(cave)))
	var took: float = await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.5)
	check(took < 5.0 and player.position.distance_to(room().call(&"entry", &"bear")) < CELL, "a tap on the mouth takes her into the cave's room, by the way out (%.1f s)" % took)
	check(not island.call(&"indoors") and island.call(&"under_roof") and not in_den(&"wolf"), "it is a den's room and not indoors")
	var seven: Array = inside()
	var kinds: Dictionary = {}
	var on_ground: bool = true
	var calm: bool = true
	for one: Node2D in seven:
		kinds[one.get(&"kind")] = int(kinds.get(one.get(&"kind"), 0)) + 1
		on_ground = on_ground and island.call(&"is_walkable", island.call(&"world_to_cell", one.position)) and room().call(&"room_at", one.position) == &"bear"
		calm = calm and one.get(&"mind") == 0
	check(seven.size() == 7 and kinds.get(&"skeleton") == 6 and kinds.get(&"bone_bear") == 1, "inside: six skeletons and the Bone Bear (%s)" % str(kinds))
	check(on_ground and calm, "each on the room's floor, and none has noticed her at the way out")
	var boss: Node2D = null
	for one: Node2D in seven:
		if one.get(&"kind") == &"bone_bear":
			boss = one
	check(boss != null and int(boss.get(&"life")) == 14 and boss.is_in_group(&"attack_target") and not boss.is_in_group(&"animal") and not boss.is_in_group(&"bear"), "the Bone Bear has 14, is what an attack looks for and is no animal")
	var friend: Node2D = room().call(&"friend", &"bear")
	check(friend.visible and friend.get_groups().is_empty() and bear.get(&"state") == 2, "the den's own bear waits by the way out, in no group, and is not outside")
	check((main.get(&"_light") as CanvasModulate).color.is_equal_approx(rooms.get(&"LIGHT")), "the room has its own light")
	var camera: Camera2D = player.get(&"camera")
	check(camera.limit_right > 1000000, "the view is let past the map's edge")
	check(map.call(&"den_skull", &"bear"), "the skull is still beside the cave on the mini-map")
	await shot("d4_inside")
	await stand(Vector2i(floors[&"bear"].position) + Vector2i(14, 4))
	hold(seven)
	await wait(0.3)
	await shot("d5_far_end")

	# --- Left partway, whole on her return --------------------------------------
	down([seven[0]])
	await wait(0.3)
	check(inside().size() == 6 and state.call(&"den_troubled", &"bear"), "one down: six left and the den still troubled")
	await stand(Vector2i(floors[&"bear"].position) + Vector2i(1, 1))
	var way_out: Node2D = mouth(&"bear", 1)
	await wait(0.5)
	check(way_out.call(&"lit"), "the way out is lit beside her")
	await click(screen(mouth_at(way_out)))
	took = await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(took < 5.0 and player.position.distance_to(stood) < CELL, "a tap on the way out puts her back where she stood at the mouth (%.0f px off)" % player.position.distance_to(stood))
	check(inside().is_empty() and camera.limit_right < 1000000 and bear.get(&"opened"), "the room is emptied, the view's edges are back, the way is still open")
	island.call(&"enter_den", &"bear")
	await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(inside().size() == 7, "back in: seven again")

	# --- The Bone Bear's blow -----------------------------------------------------
	seven = inside()
	hold(seven)
	for one: Node2D in seven:
		if one.get(&"kind") == &"bone_bear":
			boss = one
	pool().set(&"_mercy", 0.0)
	pool().call(&"fill")
	player.call(&"stop")
	player.position = boss.position + Vector2(-1.3 * CELL, 0)
	await wait(0.2)
	var before: float = pool().get(&"health")
	boss.set(&"stunned", 0.0)
	await until(func() -> bool: return boss.get(&"mind") == 2, 3.0)
	var wound: float = await until(func() -> bool: return int(boss.get(&"swipes")) > 0, 3.0)
	await wait(0.1)
	check(absf(wound - 0.8) < 0.25 and int(boss.get(&"bumps")) == 1 and is_equal_approx(before - float(pool().get(&"health")), 3.0), "the Bone Bear winds up for about 0.8 s (%.1f) and its blow takes 3 (%.0f to %.0f)" % [wound, before, pool().get(&"health")])
	boss.set(&"stunned", 999.0)
	await shot("d6_blow")

	# --- Knocked out inside ---------------------------------------------------------
	notes.clear()
	pool().set(&"_mercy", 0.0)
	pool().call(&"hurt", pool().call(&"top"))
	await wait(0.2)
	check(pool().get(&"out"), "emptied in the room: she is knocked out")
	took = await until(func() -> bool: return not pool().get(&"out") and player.get(&"input_enabled"), 9.0)
	await wait(0.5)
	var wake: Vector2 = (load("res://entities/player/player_health.gd") as Script).call(&"wake_spot", island)
	check(took < 9.0 and player.position.distance_to(wake) < CELL and not in_den(), "she wakes by the pal space, in no room (%.1f s)" % took)
	check(notes.has("You woke at the sanctuary") and is_equal_approx(pool().get(&"health"), float(pool().call(&"top"))), "with the note and the pool full")
	var wagon: Node2D = island.get(&"wagon")
	check(wagon.position.distance_to(wake) < 5.0 * CELL, "the wagon left at the cave is brought home (%.1f cells from her)" % (wagon.position.distance_to(wake) / CELL))
	check(inside().is_empty() and state.call(&"den_troubled", &"bear") and bear.get(&"opened") and undead(&"bear").is_empty(), "the room is emptied, the den still troubled, the way still open and the three outside still gone")
	check(camera.limit_right < 1000000, "the view's edges are back")

	# --- A chase left to run, with pals along ------------------------------------------
	state.call(&"give_test_pal")
	state.call(&"give_test_pal")
	await wait(0.6)
	for pal: Node2D in pals():
		pal.call(&"set_along", true)
	await wait(1.0)
	var along: int = int(state.call(&"pals_along"))
	island.call(&"go_in_den")
	await until(func() -> bool: return in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.5)
	var which_room: StringName = room().call(&"room_at", player.position)
	var with_her: int = 0
	for pal: Node2D in pals():
		if room().call(&"room_at", pal.position) == which_room:
			with_her += 1
	check(along == 2 and with_her == 2, "two pals along come in with her (%d along, %d in the room)" % [along, with_her])
	if attack():
		attack().set(&"_auto_wait", 999.0)
	await stand(Vector2i(floors[which_room].position) + Vector2i(9, 3))
	notes.clear()
	var hits: int = int(pool().get(&"hits"))
	var fell: float = await until(func() -> bool: return pool().get(&"out"), 60.0)
	var landed: int = int(pool().get(&"hits")) - hits
	await shot("d7_fallen")
	took = await until(func() -> bool: return not pool().get(&"out") and player.get(&"input_enabled"), 9.0)
	await wait(0.5)
	print("info  the chase: knocked out after %.1f s and %d swipes that landed; notes %s; pals along after %d" % [fell, landed, str(notes), int(state.call(&"pals_along"))])
	check(fell < 60.0 and landed >= 4, "left standing in the middle of the room she is knocked out by swipes that really land (%d in %.1f s)" % [landed, fell])
	check(took < 9.0 and not in_den() and player.position.distance_to(wake) < CELL and (notes.has("Your pals brought you home") or notes.has("You woke at the sanctuary")), "and wakes at the sanctuary with a note (%s)" % str(notes))
	for pal: Node2D in pals():
		pal.call(&"set_along", false)
	await wait(0.5)

	# --- The last one down clears the den ----------------------------------------------
	await stand(BEAR + Vector2i(0, 3))
	island.call(&"enter_den", &"bear")
	await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	seven = inside()
	hold(seven)
	friend = room().call(&"friend", &"bear")
	notes.clear()
	points = int(state.get(&"points"))
	var tokens: int = int(state.get(&"tokens"))
	down(seven.slice(0, 6))
	await wait(0.4)
	check(inside().size() == 1 and state.call(&"den_troubled", &"bear") and friend.visible, "six down: the den is still troubled and its bear still waits")
	down(inside())
	await wait(0.5)
	check(not state.call(&"den_troubled", &"bear") and int(state.call(&"dens_cleared")) == 1, "the last one down: the den is cleared")
	check(notes.has("The Bear Cave is clear · 1 of 2 · +5 Heart Tokens · +3 points") and int(state.get(&"tokens")) == tokens + 5 and int(state.get(&"points")) == points + 3, "the note, 5 Heart Tokens and 3 points, as before (notes %s)" % str(notes))
	await shot("d8_clear")
	await wait(2.4)
	check(not friend.visible, "the den's own bear has walked out")
	await until(func() -> bool: return player.get(&"input_enabled"), 8.0)
	check(not map.call(&"den_skull", &"bear"), "the cave's skull is gone from the mini-map")
	island.call(&"leave_den")
	await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.6)
	check(not cave.call(&"open") and not cave.call(&"lit") and undead(&"bear").is_empty(), "outside: the mouth is not lit and nothing stands there")
	notes.clear()
	await click(screen(mouth_at(cave)))
	await wait(1.6)
	check(notes.has("The Bear Cave is quiet") and not in_den(), "a tap on the cleared cave's mouth: quiet, and she stays outside (notes %s)" % str(notes))

	# --- The Bone Wolf's spring -----------------------------------------------------------
	await stand(WOLF + Vector2i(0, 3))
	await wait(0.5)
	hold_all(&"wolf")
	down(undead(&"wolf"))
	await wait(0.6)
	var den: Node2D = mouth(&"wolf", 0)
	check(map.call(&"den_skull", &"wolf"), "the den, found and its way open, still has its skull on the mini-map")
	check(at_home(&"wolf").get(&"opened") and den.call(&"open"), "the den's three down: its way is open")
	await wait(0.5)
	await shot("d9_den_mouth")
	island.call(&"enter_den", &"wolf")
	await until(func() -> bool: return in_den(&"wolf") and player.get(&"input_enabled"), 5.0)
	await wait(0.5)
	seven = inside()
	kinds.clear()
	for one: Node2D in seven:
		kinds[one.get(&"kind")] = int(kinds.get(one.get(&"kind"), 0)) + 1
		if one.get(&"kind") == &"bone_wolf":
			boss = one
	check(seven.size() == 7 and kinds.get(&"bandit") == 6 and kinds.get(&"bone_wolf") == 1 and int(boss.get(&"life")) == 8, "the den's room: six bandana skeletons and the Bone Wolf with 8 (%s)" % str(kinds))
	await shot("d10_den_inside")
	hold(seven)
	pool().set(&"_mercy", 0.0)
	pool().call(&"fill")
	player.call(&"stop")
	player.position = boss.position + Vector2(-2.8 * CELL, 0)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.2)
	before = pool().get(&"health")
	var from: Vector2 = boss.position
	boss.set(&"stunned", 0.0)
	await until(func() -> bool: return boss.get(&"mind") == 2, 3.0)
	check(boss.position.distance_to(from) < 0.5 * CELL, "the Bone Wolf winds up from nearly three cells off")
	await until(func() -> bool: return int(boss.get(&"swipes")) > 0, 3.0)
	await wait(0.1)
	check(from.distance_to(boss.position) > 1.2 * CELL and int(boss.get(&"bumps")) == 1 and is_equal_approx(before - float(pool().get(&"health")), 2.0), "it springs at her (%.1f cells) and takes 2 (%.0f to %.0f)" % [from.distance_to(boss.position) / CELL, before, pool().get(&"health")])
	await shot("d11_spring")
	# A step aside as it winds up, and the spring goes past.
	boss.set(&"stunned", 999.0)
	await wait(0.3)
	pool().set(&"_mercy", 0.0)
	boss.position = foot(&"wolf", Vector2(16.0, 4.5))
	player.position = boss.position + Vector2(-2.8 * CELL, 0)
	await wait(0.2)
	before = pool().get(&"health")
	var swipes: int = int(boss.get(&"swipes"))
	boss.set(&"mind", 1)
	boss.set(&"stunned", 0.0)
	await until(func() -> bool: return boss.get(&"mind") == 2, 3.0)
	player.position += Vector2(0, -2.2 * CELL)
	await until(func() -> bool: return int(boss.get(&"swipes")) > swipes, 3.0)
	await wait(0.1)
	check(int(boss.get(&"bumps")) == 1 and is_equal_approx(before, float(pool().get(&"health"))), "a step aside while it winds up: the spring goes past and takes nothing")
	boss.set(&"stunned", 999.0)

	# --- The debug way in and out, and two mornings on -----------------------------------
	island.call(&"go_in_den")
	await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(not in_den() and player.position.distance_to(cell_world(WOLF)) < 6.0 * CELL, "the debug button's way out puts her at the den's mouth")
	await stand(BEAR + Vector2i(0, 3))
	island.call(&"go_in_den")
	await until(func() -> bool: return in_den(&"bear") and player.get(&"input_enabled"), 5.0)
	await wait(0.4)
	check(in_den(&"bear") and inside().is_empty() and not (room().call(&"friend", &"bear") as Node2D).visible, "its way in at the cleared cave: the nearer room, empty")
	await shot("d12_empty")
	island.call(&"go_in_den")
	await until(func() -> bool: return not in_den() and player.get(&"input_enabled"), 5.0)
	(state.get(&"den_cleared_on") as Dictionary)[&"bear"] = int(state.get(&"day")) - 2
	await wait(0.8)
	check(state.call(&"den_troubled", &"bear") and undead(&"bear").size() == 3 and not at_home(&"bear").get(&"opened"), "two mornings on: three outside the cave again and its way shut")
	var save: Dictionary = state.call(&"to_save")
	var odd: Array = []
	for key: String in save:
		if key.contains("room") and key.contains("den") or key.contains("opened") or key.contains("boss"):
			odd.append(key)
	check(odd.is_empty(), "nothing of the rooms is in the save")
	# Left for the relaunch: the cave cleared today, the den not.
	(state.get(&"den_cleared_on") as Dictionary)[&"bear"] = int(state.get(&"day"))
	await wait(0.5)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()
