extends SceneTree
## The barn at the sanctuary: a room that is always there, joined to the
## player's room by a door, entered from outside at the barn's doors, with
## nothing to arrange in it. The bell by its doors calls every animal in
## care inside, where they walk about, are cared for by a tap and keep their
## beds; one in the wagon stays in the wagon; a newcomer stays out; they are
## still inside after a night; the bell in the barn sends them back to their
## beds. PHASE=2 checks that who is in the barn is saved.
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

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		if named(c) == cls:
			return c as Control
	return null

func spot(kind: int) -> Node2D:
	island = main.get_tree().get_first_node_in_group(&"island")
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == kind:
			return n as Node2D
	return null


func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func resident(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if (n.get(&"record") as Dictionary).uid == uid and not n.is_queued_for_deletion():
			return n
	return null

func inside(uids: Array) -> int:
	var count: int = 0
	for uid: String in uids:
		var r: Node2D = resident(uid)
		if r and r.call(&"is_inside") and floor_px.has_point(r.position):
			count += 1
	return count

func screen(node: Node2D, at: Vector2) -> Vector2:
	return node.get_viewport().get_canvas_transform() * at

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t

func door_between(from: int) -> Node2D:
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and (n.get(&"kind") == 6 or n.get(&"kind") == 7) and n.get(&"room_from") == from and (n.get(&"room_to") == 4 or n.get(&"room_to") == 5):
			return n as Node2D
	return null

func way_out(of_room: int) -> Node2D:
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == 2 and room.call(&"room_at", (n as Node2D).position + Vector2(0, 40)) == of_room:
			return n as Node2D
	return null

var room: Node
var sanc: Node2D
var floor_px: Rect2
var corner: Vector2i

func find_all() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	room = island.get(&"home_room")
	sanc = island.get(&"sanctuary")
	var floors: Array = room.get_script().get_script_constant_map().FLOORS
	corner = (floors[5] as Rect2i).position
	floor_px = Rect2(Vector2(corner) * 64.0, Vector2((floors[5] as Rect2i).size) * 64.0)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	find_all()
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		await wait(0.5)
		var kept: Array = []
		var out_of_it: Array = []
		for uid: String in (state.get(&"animals") as Dictionary):
			if rec(uid).status != "healing" and rec(uid).status != "ready":
				continue
			if rec(uid).get("barn", false):
				kept.append(uid)
			else:
				out_of_it.append(uid)
		check(kept.size() == 4 and inside(kept) == 4, "after a relaunch the four animals that were in the barn are in the barn (%d of %d)" % [inside(kept), kept.size()])
		check(out_of_it.size() == 1 and inside(out_of_it) == 0 and not floor_px.has_point(resident(out_of_it[0]).position), "and the one that was outside is outside")
		island.call(&"enter_barn")
		await wait(1.2)
		await shot("n9_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	# The barn is there from the start, and is not one of the home's rooms.
	check(state.call(&"owns_room", 5) and state.get(&"home_rooms") == 1 and not state.call(&"buy_room", 5), "the barn is always there, costs nothing and is not one of the home's rooms")
	var ways: Array = room.call(&"doorways", 5)
	check(ways.has(Vector2i(7, 0)) and ways.has(Vector2i(0, 2)) and (room.call(&"doorways", 4) as Array).has(Vector2i(11, 2)), "its doorways are its front door and the door to the player's room, whose east wall has one too")
	var free: int = 0
	var reached: Dictionary = {corner + Vector2i(7, 0): true}
	var queue: Array[Vector2i] = [corner + Vector2i(7, 0)]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = at + step
			if Rect2i(corner, Vector2i(12, 6)).has_point(next) and island.call(&"is_walkable", next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	for y: int in 6:
		for x: int in 12:
			if island.call(&"is_walkable", corner + Vector2i(x, y)):
				free += 1
	check(free == reached.size() and free >= 55 and not island.call(&"is_walkable", corner + Vector2i(1, 0)) and not island.call(&"is_walkable", corner + Vector2i(10, 5)) and island.call(&"is_walkable", corner + Vector2i(0, 2)), "what stands in the barn is in the way, and every free square is reached from its door (%d free)" % free)
	# Five animals in care; one of them will sit in the wagon.
	var uids: Array[String] = []
	for i: int in 5:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling", "fox", "owl"][i]))
		uids.append(uid)
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(640, 600))
	await wait(3.5)
	rec(uids[4]).status = "ready"
	resident(uids[4]).call(&"toggle_ride")
	await until(func() -> bool: return resident(uids[4]).call(&"is_riding"), 8.0)
	check(resident(uids[4]).call(&"is_riding"), "one ready animal is sitting in the wagon")
	var beds: Array = []
	var targets: Array = []
	for uid: String in uids:
		beds.append(state.call(&"bed_of", rec(uid)))
		targets.append(rec(uid).care_target)
	var four: Array = uids.slice(0, 4)
	# The barn's doors and the bell by them.
	var doors: Node2D = spot(9)
	var bell: Node2D = sanc.get(&"bell")
	check(doors != null and bell != null and not bell.get(&"indoors"), "the barn's doors and a bell beside them are there to tap")
	player.position = doors.position + Vector2(-20, 60)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	check(doors.call(&"lit") and bell.get(&"_near") > 0.5, "near them the doors light up and the bell glints")
	await shot("n1_doors")
	await click(screen(bell, bell.position + Vector2(0, -75)))
	var t: float = await until(func() -> bool: return bell.call(&"ringing"), 6.0)
	check(bell.call(&"ringing") and bell.get(&"last_called") == 4, "a tap rings the bell and calls the four that are about (%.1f s, %d)" % [t, bell.get(&"last_called")])
	check(rec(uids[0]).get("barn", false) and not rec(uids[4]).get("barn", false), "the one in the wagon is not called")
	await shot("n2_rung")
	t = await until(func() -> bool: return inside(four) == 4, 20.0)
	check(inside(four) == 4 and resident(uids[4]).call(&"is_riding"), "all four go in at the barn's doors and are inside (%.1f s); the rider stays in the wagon" % t)
	var same: bool = true
	for i: int in 5:
		same = same and state.call(&"bed_of", rec(uids[i])) == beds[i] and rec(uids[i]).care_target == targets[i]
	check(same, "each keeps its bed outside and heals by it as before")
	# In at the barn's doors.
	var before: Vector2 = player.position
	await click(screen(doors, doors.position + Vector2(-5, -50)))
	t = await until(func() -> bool: return island.call(&"in_barn"), 8.0)
	await wait(0.8)
	check(island.call(&"in_barn") and room.call(&"current_room") == 5 and island.call(&"world_to_cell", player.position) == corner + Vector2i(7, 0), "a tap on the barn's doors leads into the barn, just inside its door (%.1f s)" % t)
	var arrange: Control = hud_card("HomeArrange")
	arrange.call(&"open")
	check(not (arrange.get(&"_hammer") as Control).visible and not arrange.get(&"active"), "there is no hammer in the barn and nothing is arranged there")
	check(not island.call(&"actions_allowed_at", player.position) and (room.get(&"_curtain") as Node2D).visible, "indoors the curtain is up and the wild-animal actions are off")
	await shot("n3_barn")
	# They walk about.
	var was: Array[Vector2] = []
	for uid: String in four:
		was.append(resident(uid).position)
	await wait(7.0)
	var moved: int = 0
	for i: int in 4:
		if resident(four[i]).position.distance_to(was[i]) > 8.0:
			moved += 1
	check(moved >= 3 and inside(four) == 4, "in the barn they walk about, whether well enough to play outside or not (%d of 4 moved)" % moved)
	# Care by a tap, as outside.
	var hungry: Node2D = resident(uids[0])
	rec(uids[0]).needs_today = ["hungry"]
	rec(uids[0]).next_need_at = 1.0e12
	var met: int = rec(uids[0]).met_today
	hungry.call(&"refresh")
	await until(func() -> bool: return not hungry.get(&"_busy"), 4.0)
	await click(screen(hungry, hungry.position + Vector2(0, -20)))
	t = await until(func() -> bool: return rec(uids[0]).met_today == met + 1, 10.0)
	check(rec(uids[0]).met_today == met + 1 and (rec(uids[0]).needs_today as Array).is_empty() and island.call(&"in_barn"), "a hungry animal in the barn is tapped and fed there (%.1f s)" % t)
	await shot("n4_fed")
	# Its card has no bed to choose from in here, and it cannot run to the wagon.
	var card: Control = find_script(main, "AnimalCard")
	rec(uids[1]).needs_today = []
	rec(uids[1]).next_need_at = 1.0e12
	rec(uids[1]).status = "ready"
	root.get_node("Events").emit_signal(&"animal_card_requested", uids[1])
	await wait(0.5)
	check(card.visible and not (card.get(&"_bed") as Control).visible and not resident(uids[1]).call(&"can_hop_in") and resident(uids[1]).call(&"can_become_pal"), "in the barn a ready animal's card offers no bed to choose and no ride, but it can be kept as a pal")
	await shot("n5_card")
	card.call(&"_close")
	await wait(0.3)
	rec(uids[1]).status = "healing"
	# The door between the barn and the player's room, both ways.
	var west: Node2D = door_between(5)
	check(west != null, "the barn's west wall has a door")
	await click(screen(west, west.position + Vector2(-6, -40)))
	t = await until(func() -> bool: return room.call(&"current_room") == 4, 8.0)
	await wait(0.8)
	check(island.call(&"in_home") and not island.call(&"in_barn") and room.call(&"current_room") == 4 and (arrange.get(&"_hammer") as Control).visible, "it leads into the player's room, where the hammer shows (%.1f s)" % t)
	await shot("n6_room")
	var east: Node2D = door_between(4)
	await click(screen(east, east.position + Vector2(6, -40)))
	t = await until(func() -> bool: return island.call(&"in_barn"), 8.0)
	await wait(0.8)
	check(island.call(&"in_barn") and island.call(&"world_to_cell", player.position) == corner + Vector2i(0, 2), "and the door in that room's east wall leads back into the barn (%.1f s)" % t)
	# Out by the barn's door: back where the player stood.
	var out_door: Node2D = way_out(5)
	await click(screen(out_door, out_door.position + Vector2(0, -40)))
	t = await until(func() -> bool: return not island.call(&"indoors"), 8.0)
	await wait(0.6)
	check(not island.call(&"indoors") and player.position.distance_to(before) < 200.0, "the barn's door inside leads back out to the barn's doors (%.1f s)" % t)
	# In by the house door, out by the barn's: outside the barn, not the house.
	player.position = island.call(&"cell_to_world", sanc.get(&"door_cell") as Vector2i)
	island.call(&"enter_sanctuary", true)
	await wait(0.3)
	island.call(&"go_home_room", 5, 0)
	await wait(1.0)
	island.call(&"leave_home")
	await until(func() -> bool: return not island.call(&"indoors"), 8.0)
	await wait(0.6)
	check(Vector2(island.call(&"world_to_cell", player.position) - (sanc.get(&"barn_cell") as Vector2i)).length() < 1.5, "in at the house door and out at the barn's puts the player in front of the barn")
	# A newcomer stays outside until the bell is rung again.
	var late: String = state.call(&"add_rescued", state.call(&"species_by_id", "hedgehog"))
	sanc.call(&"welcome", rec(late), sanc.position + Vector2(640, 600))
	await wait(3.0)
	check(not resident(late).call(&"is_inside") and not rec(late).get("barn", false) and inside(four) == 4, "an animal rescued while the others are in the barn goes to its bed outside")
	# A night: they are still in the barn in the morning.
	var sleep_card: Control = hud_card("SleepCard")
	var day_before: int = state.get(&"day")
	var old_island: Node = island
	root.get_node("Events").emit_signal(&"sleep_requested")
	await wait(0.4)
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(0.6)
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(2.5)
	find_all()
	check(state.get(&"day") == day_before + 1 and island != old_island, "a night passes and the island is made anew")
	check(inside(four) == 4 and not resident(late).call(&"is_inside"), "in the morning the four are still in the barn and the newcomer is still outside (%d)" % inside(four))
	same = true
	for i: int in 4:
		same = same and state.call(&"bed_of", rec(uids[i])) == beds[i]
	check(same, "and each still has the bed it had")
	# The bell in the barn sends them back to their beds.
	island.call(&"enter_barn")
	await until(func() -> bool: return island.call(&"in_barn"), 8.0)
	await wait(0.8)
	var bell_in: Node2D = room.get(&"bell")
	check(bell_in != null and bell_in.get(&"indoors"), "a bell hangs in the barn")
	await shot("n7_morning")
	await click(screen(bell_in, bell_in.position + Vector2(0, -75)))
	t = await until(func() -> bool: return bell_in.call(&"ringing"), 6.0)
	check(bell_in.call(&"ringing") and bell_in.get(&"last_called") == 4 and not rec(uids[0]).get("barn", false), "a tap rings it and sends the four out (%.1f s, %d)" % [t, bell_in.get(&"last_called")])
	t = await until(func() -> bool:
		var home: int = 0
		for uid: String in four:
			var r: Node2D = resident(uid)
			if not r.call(&"is_inside") and not r.get(&"_busy") and sanc.call(&"contains", r.position):
				home += 1
		return home == 4, 20.0)
	var at_bed: int = 0
	for uid: String in four:
		if resident(uid).position.distance_to(resident(uid).get(&"_home")) < 200.0:
			at_bed += 1
	check(inside(four) == 0 and at_bed == 4, "they leave by the barn's doors and are back by their beds (%.1f s, %d of 4)" % [t, at_bed])
	island.call(&"leave_home")
	await until(func() -> bool: return not island.call(&"indoors"), 8.0)
	await wait(0.6)
	await shot("n8_back")
	# One kept as a pal while in the barn comes out to the pal space.
	sanc.call(&"ring_bell", false)
	await until(func() -> bool: return inside(uids) == 5 and resident(late).call(&"is_inside"), 20.0)
	check(inside(four + [late]) == 5, "rung again, the bell calls the newcomer in with the rest")
	rec(late).status = "ready"
	check(state.call(&"keep_as_pal", late), "the newcomer is kept as a pal while in the barn")
	await wait(4.0)
	var pal: Node2D = null
	for n: Node in main.get_tree().get_nodes_in_group(&"pal"):
		if (n.get(&"record") as Dictionary).uid == late:
			pal = n as Node2D
	check(pal != null and sanc.call(&"contains", pal.position) and resident(late) == null and not rec(late).has("barn"), "it comes out to the pal space, and is no longer one of the barn's")
	# For the save: four in the barn and one outside. (The rider of the day
	# before came home in the night and was called in with the rest.)
	check(inside(uids) == 5, "all five in care are in the barn")
	rec(uids[3]).erase("barn")
	await until(func() -> bool: return not resident(uids[3]).call(&"is_inside") and not resident(uids[3]).get(&"_busy"), 15.0)
	check(inside(uids) == 4 and sanc.call(&"contains", resident(uids[3]).position), "one goes back out by itself when its record says so")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
