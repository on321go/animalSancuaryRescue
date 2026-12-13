extends SceneTree
## The shop in Morgan Town: the hall's door leads into a room of its own
## where black hides all but the room; the shopkeeper behind the counter is
## tapped across it and opens the store; it sells with no home in town too;
## with a home a tap on a tile takes its price from the purse and the piece
## waits at home to be placed; with all ten put out in their first places
## every free square of the home can still be reached; the door leads back out. Mushrooms go into the purse and
## the purse shows on the screen. PHASE=2 checks the purse and the furniture
## were saved, and that an older save's mushrooms move into the purse.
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
	var furniture_script: Script = load("res://data/furniture.gd")
	# The shop's first twenty-five pieces, from the packs: what this driver buys.
	# (Joey's home furniture follows them in ITEMS: see drive_newhome.)
	var items: Array = (furniture_script.get_script_constant_map().ITEMS as Array).slice(0, 25)
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check((state.get(&"furniture") as Array).size() == 26 and (state.get(&"furniture") as Array).has(&"chair#2") and state.get(&"purse") == 4, "after a relaunch the twenty-six pieces (two chairs) and the 4 mushrooms left are still there")
		var room2: Node = island.get(&"home_room")
		island.call(&"enter_home", true)
		await wait(0.6)
		await shot("t7_home_after_relaunch")
		check(not island.call(&"is_walkable", (room2.get_script().get_script_constant_map().FLOOR as Rect2i).position + Vector2i(7, 5)), "and the sofa stands in the home again")
		# A save from before the purse: mushrooms in the bag and the shed.
		var old: Dictionary = state.call(&"to_save")
		old.erase("purse")
		old["materials"] = {"mushroom": 5, "wood": 2}
		old["shed"] = {"mushroom": 9}
		state.call(&"load_save", old)
		check(state.get(&"purse") == 14 and not (state.get(&"materials") as Dictionary).has(&"mushroom") and not (state.get(&"shed") as Dictionary).has(&"mushroom") and state.call(&"item_count", &"wood") == 2, "an older save's 5 and 9 mushrooms become 14 in the purse, and the wood stays in the bag")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var town: Node = island.get(&"town")
	var shop: Node = island.get(&"shop_room")
	var home: Node = island.get(&"home_room")
	var counter: Node = find_script(main, "TokenCounter")
	check(items.size() == 25 and state.get(&"purse") == 0 and (state.get(&"furniture") as Array).is_empty(), "the shop's first twenty-five pieces are there; the game starts with none and an empty purse")
	var dearest: int = 0
	var total: int = 0
	for entry: Dictionary in items:
		var cost: int = furniture_script.call(&"price", entry.id)
		dearest = maxi(dearest, cost)
		total += cost
	check(dearest == 15 and total == 180 and furniture_script.call(&"price", &"room_2") == 15 and furniture_script.call(&"price", &"sofa", &"nowhere") == -1, "prices are kept by town: 180 mushrooms for all twenty-five in Morgan Town, none dearer than 15, a room for 15, and no price in a town without a shop")
	# A picked mushroom goes into the purse.
	state.call(&"add_item", &"mushroom")
	check(state.get(&"purse") == 1 and (state.call(&"bag_stacks") as Array).is_empty(), "a picked mushroom goes into the purse, not the bag")
	# In through the hall's door.
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (town.get(&"shop_cell") as Vector2i) + Vector2i(0, 2)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	var curtain: CanvasItem = home.get(&"_curtain")
	check(not curtain.visible, "out of doors there is no curtain")
	await shot("t1_hall")
	var door: Node2D = spot(4)
	await click(door.get_viewport().get_canvas_transform() * (door.position + (door.get(&"pick_offset") as Vector2)))
	var t: float = 0.0
	while not island.call(&"in_shop") and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(island.call(&"in_shop") and island.call(&"world_to_cell", player.position) == shop.call(&"entry_cell"), "tapping the hall's door leads into the shop, just inside its door (%.1f s)" % t)
	check(curtain.visible and not island.call(&"actions_allowed_at", player.position), "indoors the curtain is up and the wild-animal actions are off")
	await shot("t2_shop")
	# The whole floor that is free can be walked to.
	var floor_rect: Rect2i = shop.get_script().get_script_constant_map().FLOOR
	var free: int = 0
	var reach: int = 0
	for y: int in range(floor_rect.position.y, floor_rect.end.y):
		for x: int in range(floor_rect.position.x, floor_rect.end.x):
			if island.call(&"is_walkable", Vector2i(x, y)):
				free += 1
				if (island.call(&"find_path", player.position, island.call(&"cell_to_world", Vector2i(x, y))) as PackedVector2Array).size() > 0 or Vector2i(x, y) == island.call(&"world_to_cell", player.position):
					reach += 1
	check(free >= 36 and reach == free, "%d of the shop's 72 squares are floor to walk on, all reachable" % free)
	# The shopkeeper, across the counter.
	var keeper: Node2D = find_script(main, "Shopkeeper")
	var card: Control = hud_card("StoreCard")
	await click(keeper.get_viewport().get_canvas_transform() * (keeper.position + (keeper.get(&"pick_offset") as Vector2)))
	t = 0.0
	while not card.visible and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(card.visible and player.position.distance_to(keeper.position) < 110.0, "tapping the shopkeeper walks up to the counter and opens the store (%.1f s)" % t)
	var tiles: Dictionary = card.get(&"_tiles")
	var panel: Control = card.get(&"_panel")
	var inside: bool = Rect2(Vector2.ZERO, Vector2(1280, 720)).encloses(panel.get_global_rect())
	for tile: Control in tiles.values():
		inside = inside and panel.get_global_rect().encloses(tile.get_global_rect())
	var showing: int = 0
	for tile: Control in tiles.values():
		if tile.visible: showing += 1
	check(tiles.size() == 97 and showing == 10 and card.call(&"pages") == 10 and inside and tiles.has(&"bed") and tiles.has(&"plant_a") and not tiles.has(&"plant_b"), "the store has ninety-seven tiles, showing all on ten pages of ten (its forty-eight, the eight the home starts with and the barn's forty-one), all inside the card, and the card fits the screen")
	state.set(&"purse", 100)
	await wait(0.3)
	var pressable: int = 0
	for tile: BaseButton in tiles.values():
		if not tile.disabled: pressable += 1
	check(pressable == 97 and state.get(&"purse") == 100, "with no home in town every tile can still be pressed: there is the room at the sanctuary to furnish")
	await shot("t3_store_no_home")
	state.call(&"buy_home")
	await wait(0.3)
	pressable = 0
	for tile: BaseButton in tiles.values():
		if not tile.disabled: pressable += 1
	check(state.get(&"purse") == 70 and pressable == 97, "with a home and 70 mushrooms every tile can be pressed")
	card.call(&"_turn_page", 1)
	await wait(0.3)
	check((tiles[&"vase"] as Control).visible and not (tiles[&"chair"] as Control).visible, "the arrow turns to the second page")
	await shot("t3b_page2")
	card.call(&"_turn_page", -1)
	await wait(0.3)
	await click((tiles[&"chair"] as Control).get_global_rect().get_center())
	await wait(0.4)
	check(state.call(&"owns_furniture", &"chair") and state.get(&"purse") == 66 and not (tiles[&"chair"] as BaseButton).disabled and state.call(&"furniture_count", &"chair") == 1 and card.visible, "a tap on the chair buys it for 4 and the store stays open, the chair still for sale and counted once")
	check((state.get(&"home_stored") as Array) == [&"chair"] and not (state.call(&"home_pieces") as Array).has(&"chair"), "the chair waits at home to be placed: it is not out in the room yet")
	await click((tiles[&"chair"] as Control).get_global_rect().get_center())
	await wait(0.3)
	check(state.get(&"purse") == 62 and state.call(&"furniture_count", &"chair") == 2 and (state.get(&"home_stored") as Array) == [&"chair", &"chair#2"], "a second tap buys a second chair for 4 more, and both wait at home")
	await shot("t3c_two_chairs")
	state.set(&"purse", 9)
	await wait(0.3)
	check((tiles[&"sofa"] as BaseButton).disabled and not (tiles[&"herbs"] as BaseButton).disabled and not state.call(&"buy_furniture", &"sofa") and state.get(&"purse") == 9, "with 9 mushrooms the sofa cannot be bought and the herbs can")
	await shot("t4_store")
	card.call(&"close")
	await wait(0.3)
	check((counter.get(&"_mushrooms") as int) == 9, "the purse on the screen shows 9")
	# Everything else, then home to see it.
	state.set(&"purse", 180)
	for entry: Dictionary in items:
		if entry.id != &"chair":
			state.call(&"buy_furniture", entry.id)
	check((state.get(&"furniture") as Array).size() == 26 and state.get(&"purse") == 4 and (state.get(&"home_stored") as Array).size() == 26, "one of each of the other twenty-four bought for 176 (4 left of 180), all waiting to be placed with the two chairs")
	# Put each out in its first place, as a player might.
	for entry: Dictionary in items:
		if entry.has("cell"):
			state.call(&"move_furniture", entry.id, entry.cell)
	var out_spot: Node2D = spot(5)
	await click(out_spot.get_viewport().get_canvas_transform() * (out_spot.position + Vector2(0, -44)))
	t = 0.0
	while island.call(&"indoors") and t < 8.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(not island.call(&"indoors") and not curtain.visible and player.position.distance_to(door.position) < 220.0, "the shop's door leads back out by the hall (%.1f s)" % t)
	island.call(&"enter_home", true)
	await wait(0.8)
	await shot("t5_home_furnished")
	var home_floor: Rect2i = home.get_script().get_script_constant_map().FLOOR
	free = 0
	reach = 0
	for y: int in range(home_floor.position.y, home_floor.end.y):
		for x: int in range(home_floor.position.x, home_floor.end.x):
			if island.call(&"is_walkable", Vector2i(x, y)):
				free += 1
				if (island.call(&"find_path", player.position, island.call(&"cell_to_world", Vector2i(x, y))) as PackedVector2Array).size() > 0 or Vector2i(x, y) == island.call(&"world_to_cell", player.position):
					reach += 1
	check(free == 48 and reach == free and island.call(&"is_walkable", home.call(&"entry_cell")), "with the first ten pieces out in their first places, 48 of the home's 72 squares are still floor, all reachable, and the doorway is clear")
	check(island.call(&"in_home") and not island.call(&"in_shop") and curtain.visible, "in the home the game knows it is the home and not the shop")
	# The other fifteen wait in the drawer down the right: all of them, or one kind.
	var arrange: Node = hud_card("HomeArrange")
	arrange.call(&"open")
	await wait(0.4)
	var drawer: Control = arrange.get(&"_tray")
	var scroll: ScrollContainer = arrange.get(&"_scroll")
	var grid: Control = arrange.get(&"_grid")
	var room_on_screen: Rect2 = island.get_canvas_transform() * (home.call(&"framed", home_floor) as Rect2)
	check(drawer.visible and (arrange.get(&"_tiles") as Dictionary).size() == 16 and (arrange.get(&"_chips") as Dictionary).size() == 12, "the drawer shows the sixteen pieces put away (the second chair with them), under twelve buttons: all, and eleven kinds")
	check(Rect2(0, 0, 1280, 720).encloses(drawer.get_global_rect()) and not drawer.get_global_rect().intersects(room_on_screen) and drawer.get_global_rect().end.y < 604.0 and drawer.get_global_rect().position.y > 86.0, "it is on the screen, beside the room and clear of the gear and the bag")
	check(grid.size.y > scroll.size.y + 100.0, "fifteen do not fit at once: the drawer scrolls (%d of %d)" % [int(scroll.size.y), int(grid.size.y)])
	await shot("t5b_drawer")
	await click(((arrange.get(&"_chips") as Dictionary)[&"seats"] as Control).get_global_rect().get_center())
	await wait(0.3)
	var seats: Array = (arrange.get(&"_tiles") as Dictionary).keys().map(func(id: StringName) -> String: return String(id))
	seats.sort()
	check(arrange.get(&"kind") == &"seats" and seats == ["bench", "chair#2", "side_chair", "stool"], "a tap on the seats button shows only the seats put away")
	await click(((arrange.get(&"_tiles") as Dictionary)[&"bench"] as Control).get_global_rect().get_center())
	await wait(0.2)
	check(home.get(&"picked") == &"bench", "and a tap on one there picks it")
	# The drawer folds for a piece picked from it: its tab brings it back.
	await wait(0.3)
	check(arrange.get(&"folded") and not drawer.visible, "the drawer folds out of the way of the piece picked")
	await click((arrange.get(&"_tab") as Control).get_global_rect().get_center())
	await wait(0.4)
	check(drawer.visible and home.get(&"picked") == &"bench", "its tab brings it back, the piece still picked")
	await click(((arrange.get(&"_chips") as Dictionary)[&""] as Control).get_global_rect().get_center())
	await wait(0.3)
	check((arrange.get(&"_tiles") as Dictionary).size() == 16, "the first button shows everything again")
	arrange.call(&"close")
	await wait(0.3)
	main.call(&"save_game")
	await shot("t6_done")
	print("FAILS %d" % fails)
	quit(fails)
