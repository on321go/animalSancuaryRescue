extends SceneTree
## The home's second room: the shop sells it for 60 mushrooms; buying it
## opens a door in the first room's east wall and puts away whatever stood
## in the new doorway; the door lights up from near and leads to the second
## room, whose own door leads back; indoors the view holds still with the
## room in the middle of the screen; a piece from the tray is placed in the
## room the player is in, never on a doorway, and leaves the room whole; the
## lights stay few. PHASE=2 checks the room and what is in it were saved.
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
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check(state.get(&"home_rooms") == 2 and state.call(&"furniture_room", &"chest") == 1 and state.call(&"furniture_cell", &"chest") == Vector2i(6, 3) and not island.call(&"is_walkable", second + Vector2i(6, 3)), "after a relaunch the home has two rooms and the chest is in the second, where it was put")
		check(spot(6) != null and spot(7) != null, "and the doors between the rooms are there")
		print("FAILS %d" % fails)
		quit(fails)
		return
	state.set(&"purse", 59)
	check(not state.call(&"buy_room"), "the room cannot be bought without a home")
	state.set(&"purse", 89)
	state.call(&"buy_home")
	check(state.get(&"purse") == 59 and not state.call(&"buy_room") and state.get(&"home_rooms") == 1 and spot(6) == null, "with 59 mushrooms the room cannot be bought, and there is no door in the side wall")
	island.call(&"enter_home", true)
	await wait(0.6)
	# Something stands where the door will be.
	state.call(&"move_furniture", &"armchair", Vector2i(11, 2))
	await wait(0.2)
	state.set(&"purse", 80)
	var lights_before: int = main.get_tree().get_nodes_in_group(&"glow").size()
	check(state.call(&"buy_room") and state.get(&"purse") == 20 and state.get(&"home_rooms") == 2 and not state.call(&"buy_room"), "with 80 it is bought for 60, once")
	await wait(0.4)
	var east: Node2D = spot(6)
	var west: Node2D = spot(7)
	check(east != null and west != null and (state.get(&"home_stored") as Array).has(&"armchair") and island.call(&"is_walkable", first + Vector2i(11, 2)), "two doors appear, and the armchair that stood in the new doorway is put away")
	check((home.call(&"doorways", 0) as Array) == [Vector2i(7, 0), Vector2i(11, 2)] and (home.call(&"doorways", 1) as Array) == [Vector2i(0, 2)], "the doorways of both rooms are kept clear")
	# The view holds still with the room in the middle.
	var to_screen: Callable = func(world: Vector2) -> Vector2: return island.get_canvas_transform() * world
	var frame0: Rect2 = home.call(&"framed", floors[0])
	var held_at: Vector2 = to_screen.call(frame0.get_center())
	player.position = island.call(&"cell_to_world", first + Vector2i(1, 4))
	await wait(0.4)
	check(held_at.distance_to(Vector2(610, 360)) < 6.0 and (to_screen.call(frame0.get_center()) as Vector2).distance_to(held_at) < 1.0 and Rect2(0, 0, 1280, 720).encloses(Rect2(to_screen.call(frame0.position), frame0.size)), "indoors the whole room is on the screen, a little left of the middle, and stays put when the player walks")
	# Through the east door.
	player.position = island.call(&"cell_to_world", first + Vector2i(5, 2))
	await wait(0.6)
	check(not east.call(&"lit"), "the side door is plain from across the room")
	player.position = island.call(&"cell_to_world", first + Vector2i(10, 2))
	await wait(0.6)
	check(east.call(&"lit"), "and lit from near")
	await shot("o1_side_door")
	await click(to_screen.call(east.position + (east.get(&"pick_offset") as Vector2)))
	var t: float = 0.0
	while home.call(&"current_room") != 1 and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	var frame1: Rect2 = home.call(&"framed", floors[1])
	check(home.call(&"current_room") == 1 and island.call(&"world_to_cell", player.position) == second + Vector2i(0, 2) and island.call(&"in_home"), "a tap on it leads into the second room, just inside its door (%.1f s)" % t)
	check((to_screen.call(frame1.get_center()) as Vector2).distance_to(Vector2(610, 360)) < 6.0, "and the view holds on the second room")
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
	# Place a piece from the tray here.
	state.call(&"buy_furniture", &"chest")
	var hammer: Control = arrange.get(&"_hammer")
	await click(hammer.get_global_rect().get_center())
	await wait(0.3)
	var tiles: Dictionary = arrange.get(&"_tiles")
	check(tiles.has(&"chest") and tiles.has(&"armchair"), "the tray holds the chest just bought and the armchair put away")
	await click((tiles[&"chest"] as Control).get_global_rect().get_center())
	await wait(0.2)
	var spots: Array = home.call(&"spots_for", &"chest")
	check(spots.size() == 71 and not spots.has(Vector2i(0, 2)), "the chest may go on any square of this room but the doorway")
	await click(to_screen.call(home.call(&"_spot_middle", &"chest", Vector2i(6, 3))))
	await wait(0.4)
	check(state.call(&"furniture_room", &"chest") == 1 and state.call(&"furniture_cell", &"chest") == Vector2i(6, 3) and not island.call(&"is_walkable", second + Vector2i(6, 3)) and island.call(&"is_walkable", first + Vector2i(6, 3)), "it is placed in the second room: its square there is filled, and the first room's is not")
	await click((arrange.get(&"_done") as Control).get_global_rect().get_center())
	await wait(0.3)
	await shot("o3_placed")
	# Back through the west door.
	player.position = island.call(&"cell_to_world", second + Vector2i(1, 2))
	await wait(0.6)
	check(west.call(&"lit") and not east.call(&"lit"), "the door back is lit from near, and the first room's is not")
	await click(to_screen.call(west.position + (west.get(&"pick_offset") as Vector2)))
	t = 0.0
	while home.call(&"current_room") != 0 and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(home.call(&"current_room") == 0 and island.call(&"world_to_cell", player.position) == first + Vector2i(11, 2), "a tap on it leads back into the first room, just inside the door (%.1f s)" % t)
	# Out of doors the view follows the player again.
	island.call(&"leave_home")
	await wait(1.2)
	check(not island.call(&"indoors") and (to_screen.call(player.position) as Vector2).distance_to(Vector2(640, 360)) < 80.0 and (player.get(&"camera") as Camera2D).offset == Vector2.ZERO, "out of doors the view follows the player again")
	var lights: int = 0
	for n: Node in main.get_tree().get_nodes_in_group(&"glow"):
		lights += 1
	print("LIGHTS ", lights_before, " ", lights)
	main.call(&"save_game")
	await shot("o4_done")
	print("FAILS %d" % fails)
	quit(fails)
