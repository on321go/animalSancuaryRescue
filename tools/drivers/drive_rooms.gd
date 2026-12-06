extends SceneTree
## The home's extra rooms: the first room has a shut door in each side wall
## with a price tag; a tap on one opens a card, and the price there adds the
## room and opens the door; the room beyond has a shut door of its own to a
## fourth room, which cannot be added before the room it opens off; the
## doors light up from near and lead between the rooms, each arriving just
## inside the door come through; doorways are always kept clear; indoors
## the view holds still with the room in the middle; a piece from the drawer
## is placed in the room the player is in; the lights stay as they were.
## PHASE=2 checks the rooms and what is in them were saved, and that a save
## from when one room was sold at the shop still has that room.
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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	var home: Node = island.get(&"home_room")
	var floors: Array = home.get_script().get_script_constant_map().FLOORS
	var first: Vector2i = (floors[0] as Rect2i).position
	var second: Vector2i = (floors[1] as Rect2i).position
	var arrange: Node = hud_card("HomeArrange")
	var door_of: Callable = func(from: int, to: int) -> Node2D:
		for n: Node in (main.get_tree().get_first_node_in_group(&"island").get(&"entities") as Node).get_children():
			if named(n) == "HomeSpot" and (n.get(&"kind") == 6 or n.get(&"kind") == 7) and n.get(&"room_from") == from and n.get(&"room_to") == to:
				return n
		return null
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check(state.get(&"home_rooms") == 4 and state.call(&"owns_room", 1) and state.call(&"owns_room", 2) and state.call(&"owns_room", 3) and state.call(&"furniture_room", &"chest") == 1 and state.call(&"furniture_cell", &"chest") == Vector2i(6, 3) and not island.call(&"is_walkable", second + Vector2i(6, 3)), "after a relaunch the home has its four rooms and the chest is in room 1, where it was put")
		check(door_of.call(0, 1) != null and door_of.call(1, 0) != null and door_of.call(0, 2) != null and door_of.call(1, 3) != null and door_of.call(3, 1) != null, "and the doors between the rooms are there")
		# A save from when one room was sold at the shop.
		var old: Dictionary = state.call(&"to_save")
		old.erase("home_extra")
		old["home_rooms"] = 2
		state.call(&"load_save", old)
		check(state.get(&"home_rooms") == 2 and state.call(&"owns_room", 1) and not state.call(&"owns_room", 2), "a save from when the shop sold one room still has that room")
		print("FAILS %d" % fails)
		quit(fails)
		return
	state.set(&"purse", 500)
	check(not state.call(&"buy_room", 1), "a room cannot be added without a home")
	state.call(&"buy_home")
	state.set(&"purse", 59)
	check(not state.call(&"buy_room", 1) and state.get(&"home_rooms") == 1, "with 59 mushrooms a room cannot be added")
	state.set(&"purse", 500)
	check(not state.call(&"buy_room", 3) and state.get(&"purse") == 500, "the fourth room cannot be added before the room it opens off")
	check(state.call(&"room_price", 1) == 60 and state.call(&"room_price", 2) == 60 and state.call(&"room_price", 3) == 90, "the rooms cost 60, 60 and 90")
	island.call(&"enter_home", true)
	await wait(0.6)
	var lights_before: int = main.get_tree().get_nodes_in_group(&"glow").size()
	var east: Node2D = door_of.call(0, 1)
	var west: Node2D = door_of.call(0, 2)
	check(east != null and west != null and door_of.call(1, 3) == null, "the first room has a shut door in each side wall; rooms not there yet have none")
	check((home.call(&"doorways", 0) as Array) == [Vector2i(7, 0), Vector2i(0, 2), Vector2i(11, 2)] and (home.call(&"doorways", 1) as Array) == [Vector2i(0, 2), Vector2i(11, 2)] and (home.call(&"doorways", 2) as Array) == [Vector2i(11, 2)] and (home.call(&"doorways", 3) as Array) == [Vector2i(0, 2)], "every doorway is kept clear, shut or open")
	var spots0: Array = home.call(&"spots_for", &"armchair", 0)
	check(not spots0.has(Vector2i(11, 2)) and not spots0.has(Vector2i(0, 2)) and spots0.has(Vector2i(10, 2)), "the armchair may not stand in either side doorway")
	# The view holds still with the room in the middle.
	var to_screen: Callable = func(world: Vector2) -> Vector2: return island.get_canvas_transform() * world
	var frame0: Rect2 = home.call(&"framed", floors[0])
	var held_at: Vector2 = to_screen.call(frame0.get_center())
	player.position = island.call(&"cell_to_world", first + Vector2i(1, 4))
	await wait(0.4)
	check(held_at.distance_to(Vector2(610, 360)) < 6.0 and (to_screen.call(frame0.get_center()) as Vector2).distance_to(held_at) < 1.0 and Rect2(0, 0, 1280, 720).encloses(Rect2(to_screen.call(frame0.position), frame0.size)), "indoors the whole room is on the screen, a little left of the middle, and stays put when the player walks")
	# The shut east door: lit from near, and a tap opens the card.
	player.position = island.call(&"cell_to_world", first + Vector2i(5, 2))
	await wait(0.6)
	check(not east.call(&"lit"), "the side door is plain from across the room")
	player.position = island.call(&"cell_to_world", first + Vector2i(10, 2))
	await wait(0.6)
	check(east.call(&"lit"), "and lit from near")
	await shot("o1_shut_door")
	await click(to_screen.call(east.position + (east.get(&"pick_offset") as Vector2)))
	var card: Control = hud_card("RoomCard")
	var t: float = 0.0
	while not card.visible and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(card.visible and card.get(&"room") == 1 and home.call(&"current_room") == 0, "a tap on the shut door opens the card for that room, and the player stays (%.1f s)" % t)
	await shot("o1b_card")
	state.set(&"purse", 40)
	await wait(0.3)
	check((card.get(&"_buy") as BaseButton).disabled, "with 40 mushrooms the price cannot be pressed")
	state.set(&"purse", 300)
	await wait(0.3)
	await click((card.get(&"_buy") as Control).get_global_rect().get_center())
	await wait(0.5)
	check(state.call(&"owns_room", 1) and state.get(&"purse") == 240 and not card.visible and state.get(&"home_rooms") == 2, "pressing the price adds the room for 60 and closes the card")
	east = door_of.call(0, 1)
	check(east != null and door_of.call(1, 0) != null and door_of.call(1, 3) != null, "the new room has its door back and a shut door of its own to a fourth room")
	# Through the east door.
	await wait(0.4)
	await click(to_screen.call(east.position + (east.get(&"pick_offset") as Vector2)))
	t = 0.0
	while home.call(&"current_room") != 1 and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	var frame1: Rect2 = home.call(&"framed", floors[1])
	check(home.call(&"current_room") == 1 and island.call(&"world_to_cell", player.position) == second + Vector2i(0, 2) and island.call(&"in_home"), "a tap on the open door leads into the room, just inside its west door (%.1f s)" % t)
	check((to_screen.call(frame1.get_center()) as Vector2).distance_to(Vector2(610, 360)) < 6.0, "and the view holds on that room")
	await shot("o2_second_room")
	# Every square of the empty room can be walked to.
	var free: int = 0
	var reach: int = 0
	for y: int in 6:
		for x: int in 12:
			if island.call(&"is_walkable", second + Vector2i(x, y)):
				free += 1
				if Vector2i(x, y) == Vector2i(0, 2) or (island.call(&"find_path", player.position, island.call(&"cell_to_world", second + Vector2i(x, y))) as PackedVector2Array).size() > 0:
					reach += 1
	check(free == 72 and reach == 72, "the empty room's 72 squares can all be walked to")
	# Place a piece from the drawer here.
	state.call(&"buy_furniture", &"chest")
	var hammer: Control = arrange.get(&"_hammer")
	await click(hammer.get_global_rect().get_center())
	await wait(0.3)
	var tiles: Dictionary = arrange.get(&"_tiles")
	check(tiles.has(&"chest"), "the drawer holds the chest just bought")
	await click((tiles[&"chest"] as Control).get_global_rect().get_center())
	await wait(0.2)
	var spots: Array = home.call(&"spots_for", &"chest")
	check(spots.size() == 70 and not spots.has(Vector2i(0, 2)) and not spots.has(Vector2i(11, 2)), "the chest may go on any square of this room but its two doorways")
	await click(to_screen.call(home.call(&"_spot_middle", &"chest", Vector2i(6, 3))))
	await wait(0.4)
	check(state.call(&"furniture_room", &"chest") == 1 and state.call(&"furniture_cell", &"chest") == Vector2i(6, 3) and not island.call(&"is_walkable", second + Vector2i(6, 3)) and island.call(&"is_walkable", first + Vector2i(6, 3)), "it is placed in this room: its square here is filled, and the first room's is not")
	await click((arrange.get(&"_done") as Control).get_global_rect().get_center())
	await wait(0.3)
	await shot("o3_placed")
	# The fourth room, off this one; then back west twice to the third.
	check(state.call(&"buy_room", 3) and state.get(&"purse") == 138, "the fourth room is added for 90 (and the chest cost 12)")
	island.call(&"go_home_room", 3, 0)
	await wait(1.2)
	check(home.call(&"current_room") == 3 and island.call(&"world_to_cell", player.position) == (floors[3] as Rect2i).position + Vector2i(0, 2), "its door leads into the fourth room")
	var back: Node2D = door_of.call(3, 1)
	await click(to_screen.call(back.position + (back.get(&"pick_offset") as Vector2)))
	t = 0.0
	while home.call(&"current_room") != 1 and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(home.call(&"current_room") == 1 and island.call(&"world_to_cell", player.position) == second + Vector2i(11, 2), "and the door back arrives just inside the east door come through (%.1f s)" % t)
	var west1: Node2D = door_of.call(1, 0)
	player.position = island.call(&"cell_to_world", second + Vector2i(1, 2))
	await wait(0.6)
	check(west1.call(&"lit") and not (door_of.call(0, 1) as Node2D).call(&"lit"), "the door back to the first room is lit from near, and the first room's own is not")
	await click(to_screen.call(west1.position + (west1.get(&"pick_offset") as Vector2)))
	t = 0.0
	while home.call(&"current_room") != 0 and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(home.call(&"current_room") == 0 and island.call(&"world_to_cell", player.position) == first + Vector2i(11, 2), "a tap on it leads back into the first room, just inside its east door (%.1f s)" % t)
	check(state.call(&"buy_room", 2) and state.get(&"purse") == 78 and state.get(&"home_rooms") == 4, "the west room is added for 60: four rooms in all")
	await wait(0.4)
	west = door_of.call(0, 2)
	player.position = island.call(&"cell_to_world", first + Vector2i(1, 2))
	await wait(0.6)
	await click(to_screen.call(west.position + (west.get(&"pick_offset") as Vector2)))
	t = 0.0
	while home.call(&"current_room") != 2 and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(home.call(&"current_room") == 2 and island.call(&"world_to_cell", player.position) == (floors[2] as Rect2i).position + Vector2i(11, 2) and (to_screen.call((home.call(&"framed", floors[2]) as Rect2).get_center()) as Vector2).distance_to(Vector2(610, 360)) < 6.0, "the west door leads into the west room, just inside its east door, with the view held on it (%.1f s)" % t)
	await shot("o4_west_room")
	check(main.get_tree().get_nodes_in_group(&"glow").size() == lights_before, "four rooms add no lights: the one lamp is in the room the player is in")
	# Out of doors the view follows the player again.
	island.call(&"leave_home")
	await wait(1.2)
	check(not island.call(&"indoors") and (to_screen.call(player.position) as Vector2).distance_to(Vector2(640, 360)) < 80.0 and (player.get(&"camera") as Camera2D).offset == Vector2.ZERO, "out of doors the view follows the player again")
	main.call(&"save_game")
	await shot("o5_done")
	print("FAILS %d" % fails)
	quit(fails)
