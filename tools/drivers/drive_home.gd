extends SceneTree
## The player's home: the cottage for sale costs 30 picked mushrooms; too few
## buys nothing; buying takes them from the bag and then the shed; the door
## then leads into a room on a screen of its own, where the floor can be
## walked, the furniture cannot, the wild-animal actions are off and the
## mini-map's dot stays at the front door; the door inside leads back out to
## where the player came in; the bed opens the bedtime card and the next
## morning starts in the room. PHASE=2 checks the home is still owned.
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
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check(state.get(&"home_owned"), "after a relaunch the home is still the player's")
		check(not island.call(&"in_home"), "and the game starts outside it")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var town: Node = island.get(&"town")
	var room: Node = island.get(&"home_room")
	var price: int = state.get(&"HOME_PRICE")
	var materials: Dictionary = state.get(&"materials")
	var shed: Dictionary = state.get(&"shed")
	check(price == 30 and not state.get(&"home_owned") and spot(0) != null and spot(1) != null, "a cottage is for sale for 30 mushrooms, with a sign and a door to tap")
	# Too few mushrooms.
	materials[&"mushroom"] = 12
	shed[&"mushroom"] = 10
	check(state.call(&"mushrooms_owned") == 22 and not state.call(&"buy_home") and not state.get(&"home_owned") and materials[&"mushroom"] == 12, "with 22 mushrooms it cannot be bought, and none are taken")
	# The sign opens the card; with too few the price cannot be pressed.
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (town.get(&"home_door_cell") as Vector2i) + Vector2i(0, 2)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	var sign_spot: Node2D = spot(0)
	await click(sign_spot.get_viewport().get_canvas_transform() * (sign_spot.position + Vector2(0, -60)))
	var card: Control = hud_card("HomeCard")
	var t: float = 0.0
	while not card.visible and t < 5.0:
		await wait(0.2)
		t += 0.2
	check(card.visible, "tapping the sign opens the card (%.1f s)" % t)
	await shot("h1_card_short")
	var buy: BaseButton = card.get(&"_buy")
	check(buy.disabled, "the price cannot be pressed with too few mushrooms")
	shed[&"mushroom"] = 25
	await wait(0.3)
	check(not buy.disabled, "with 37 it can")
	await shot("h2_card")
	await click(buy.get_global_rect().get_center())
	await wait(0.4)
	check(state.get(&"home_owned") and not card.visible, "pressing it buys the home and closes the card")
	check(materials.get(&"mushroom", 0) == 0 and shed.get(&"mushroom", 0) == 7, "the 30 came from the bag first and then the shed (7 left)")
	check(not state.call(&"buy_home"), "it cannot be bought twice")
	# In through the door.
	var before: Vector2 = player.position
	var door: Node2D = spot(1)
	# The door lights up only when the player is near it.
	player.position = island.call(&"cell_to_world", Vector2i(263, 99))
	await wait(0.6)
	var lit_far: bool = door.call(&"lit")
	player.position = island.call(&"cell_to_world", Vector2i(258, 98))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	check(not lit_far and door.call(&"lit"), "the cottage door is plain from far off and lit up from near")
	await shot("h4b_door_lit")
	before = player.position
	await click(door.get_viewport().get_canvas_transform() * (door.position + Vector2(-47, -28)))
	t = 0.0
	while not island.call(&"in_home") and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(island.call(&"in_home") and island.call(&"world_to_cell", player.position) == room.call(&"entry_cell"), "tapping the door leads inside, just in front of the door (%.1f s)" % t)
	check(not island.call(&"actions_allowed_at", player.position), "the wild-animal actions are off indoors")
	await shot("h3_inside")
	var floor_rect: Rect2i = room.get_script().get_script_constant_map().FLOOR
	var free: int = 0
	var reach: int = 0
	for y: int in range(floor_rect.position.y, floor_rect.end.y):
		for x: int in range(floor_rect.position.x, floor_rect.end.x):
			if island.call(&"is_walkable", Vector2i(x, y)):
				free += 1
				var way: PackedVector2Array = island.call(&"find_path", player.position, island.call(&"cell_to_world", Vector2i(x, y)))
				if way.size() > 0:
					reach += 1
	check(free >= 50 and free < 72 and reach == free, "%d of the room's 72 squares are floor to walk on, all reachable; the rest is furniture" % free)
	var outside: bool = true
	for cell: Vector2i in [floor_rect.position + Vector2i(-1, 2), floor_rect.position + Vector2i(12, 2), floor_rect.position + Vector2i(4, 6), floor_rect.position + Vector2i(4, -1)]:
		outside = outside and not island.call(&"is_walkable", cell)
	check(outside, "there is no walking out through the walls")
	# Walk across the room by a tap.
	var target: Vector2 = island.call(&"cell_to_world", floor_rect.position + Vector2i(6, 4))
	await click(player.get_viewport().get_canvas_transform() * target)
	await wait(2.5)
	check(player.position.distance_to(target) < 40.0, "a tap on the floor walks there")
	# Out again.
	var out_spot: Node2D = spot(2)
	var out_far: bool = out_spot.call(&"lit")
	player.position = island.call(&"cell_to_world", room.call(&"entry_cell"))
	await wait(0.6)
	check(not out_far and out_spot.call(&"lit") and not door.call(&"lit"), "the door in the room is plain from across the room and lit up from near; the one outside is not lit meanwhile")
	await shot("h5b_exit_lit")
	await click(out_spot.get_viewport().get_canvas_transform() * (out_spot.position + Vector2(0, -44)))
	t = 0.0
	while island.call(&"in_home") and t < 8.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(not island.call(&"in_home") and player.position.distance_to(before) < 200.0, "the door inside leads back out to the front of the cottage (%.1f s)" % t)
	# Bed: the bedtime card, and the next morning starts in the room.
	island.call(&"enter_home", true)
	await wait(0.4)
	var bed: Node2D = spot(3)
	await click(bed.get_viewport().get_canvas_transform() * (bed.position + Vector2(0, -50)))
	var sleep_card: Control = hud_card("SleepCard")
	t = 0.0
	while not sleep_card.visible and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(sleep_card.visible and state.get(&"wake_in_home"), "tapping the bed opens the bedtime card (%.1f s)" % t)
	await shot("h4_bedtime")
	var day_before: int = state.get(&"day")
	# The card's two presses: sleep, then the sun for the new morning.
	var old_island: Node = island
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(0.6)
	await click((sleep_card.get(&"_go") as Control).get_global_rect().get_center())
	await wait(2.5)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	check(state.get(&"day") == day_before + 1 and island != old_island and island.call(&"in_home"), "the next morning the island is made anew and the player starts in the room (day %d)" % state.get(&"day"))
	var wagon: Node2D = main.get_tree().get_first_node_in_group(&"wagon")
	town = island.get(&"town")
	var wagon_cell: Vector2i = island.call(&"world_to_cell", wagon.position)
	check(wagon != null and Vector2(wagon_cell - (town.get(&"home_door_cell") as Vector2i)).length() < 8.0, "and the wagon is waiting at the gate (%s)" % wagon_cell)
	var hiding: int = main.get_tree().get_nodes_in_group(&"hiding_place").size()
	check(hiding >= 3, "wild animals are still hiding out on the island that morning (%d)" % hiding)
	await shot("h5_morning")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
