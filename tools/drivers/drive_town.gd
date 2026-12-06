extends SceneTree
## Morgan Town as redrawn, with its eight townsfolk: fifteen lots, five across and three down; a home
## standing on twelve of them, the cottage for sale, the shop's hall and the
## square with its well and notice board; every house's cells solid, every
## front gate reachable from the town sign's arrival; the shop opening from
## its door; and the pictures in the sheet. No phase 2.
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
	var town: Node = island.get(&"town")
	var streets: Rect2i = island.get_script().get_script_constant_map().TOWN_STREETS
	var square: Rect2i = island.get_script().get_script_constant_map().TOWN_SQUARE
	var size: Vector2i = town.get(&"house_size")
	var lots: Array[Vector2i] = []
	for cell: Vector2i in town.get(&"house_cells"):
		if streets.has_point(cell):
			lots.append(cell)
	lots.append_array(town.get(&"empty_lots"))
	var homes: int = lots.size()
	lots.append(town.get(&"for_sale_lot"))
	lots.append(town.get(&"shop_lot"))
	# Eight townsfolk: each has a home (on the grid, or the lighthouse), stands
	# at its gate, and is wishing for something on the first morning.
	var ids: Array = state.get(&"ADOPTER_IDS")
	var houses: Array = town.get(&"house_cells")
	var people: Dictionary = {}
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "Adopter":
			people[String(n.get(&"data").id)] = n
	var settled: bool = ids.size() == 8 and houses.size() == 8 and people.size() == 8
	var wishing: int = 0
	var wild: Dictionary = {}
	for i: int in ids.size():
		settled = settled and people.has(ids[i]) and island.call(&"world_to_cell", (people[ids[i]] as Node2D).position) == (houses[i] as Vector2i) + Vector2i(size.x / 2, size.y + (town.get(&"yard_rows") as int))
		if (state.get(&"requests") as Dictionary).has(ids[i]):
			wishing += 1
		for wish: String in state.call(&"adopter_by_id", ids[i]).wish_pool:
			if wish.begins_with("species:"):
				wild[wish.trim_prefix("species:")] = true
	check(settled, "eight townsfolk, each standing at the gate of their own home")
	check(wishing == 8, "all eight are wishing for something on the first morning")
	check(wild.size() == 6, "between them they can wish for all six kinds of animal (%s)" % ", ".join(wild.keys()))
	check(homes == 12 and lots.size() == 14, "twelve homes, a cottage for sale and the shop: %d lots with a building" % lots.size())
	# Every lot is on the grid, no two share a place, and with the square they fill it.
	var places: Dictionary = {}
	var on_grid: bool = true
	for cell: Vector2i in lots:
		var at: Vector2i = cell - streets.position - Vector2i.ONE
		on_grid = on_grid and at.x % 6 == 0 and at.y % 8 == 0 and at.x / 6 < 5 and at.y / 8 < 3
		places[at] = true
	places[square.position - streets.position - Vector2i.ONE] = true
	check(on_grid and places.size() == 15, "they and the square fill a grid five across and three down")
	var arrival: Vector2 = island.call(&"cell_to_world", Vector2i(255, 92))
	var solid: bool = true
	var reached: int = 0
	for cell: Vector2i in lots:
		for dy: int in size.y:
			for dx: int in size.x:
				solid = solid and not island.call(&"is_walkable", cell + Vector2i(dx, dy))
		# The street in front of the gate.
		var gate: Vector2i = island.call(&"nearest_walkable", cell + Vector2i(size.x / 2 - 1, size.y + (town.get(&"yard_rows") as int)))
		var way: PackedVector2Array = island.call(&"find_path", arrival, island.call(&"cell_to_world", gate))
		if way.size() > 1 or gate == Vector2i(255, 92):
			reached += 1
	check(solid, "no house can be walked through")
	check(reached == lots.size(), "the street in front of every lot can be walked to from where the town sign sets you down (%d of %d)" % [reached, lots.size()])
	# Streets: every lot has street along its foot, and the square is cobbled.
	var cobbled: bool = true
	for y: int in range(square.position.y, square.end.y):
		for x: int in range(square.position.x, square.end.x):
			cobbled = cobbled and island.call(&"terrain_at", Vector2i(x, y)) == 5
	check(cobbled, "the square is cobbled")
	check(not island.call(&"is_walkable", town.get(&"well_cell")) and not island.call(&"is_walkable", town.get(&"board_cell")) and square.has_point(town.get(&"well_cell")) and square.has_point(town.get(&"board_cell")), "the well and the notice board stand in the square")
	# The shop opens from the board at the hall's door, and a tap on the hall finds it.
	var shop: Node2D = null
	var board: Node2D = null
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "PlanShop": shop = n
		if named(n) == "NoticeBoard" and streets.has_point(island.call(&"world_to_cell", (n as Node2D).position)): board = n
	var hall_middle: Vector2 = Vector2(((town.get(&"shop_lot") as Vector2i).x + size.x / 2.0) * 64.0, ((town.get(&"shop_lot") as Vector2i).y + size.y / 2.0) * 64.0)
	var hall_door: Node2D = null
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == 4: hall_door = n
	check(shop != null and board != null and hall_door != null and island.call(&"world_to_cell", hall_door.position) == town.get(&"shop_cell") and not Rect2(hall_middle - Vector2(128, 128), Vector2(256, 256)).has_point(shop.position), "the hall has a door to tap, and the plan board is no longer out in the square")
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (town.get(&"shop_cell") as Vector2i) + Vector2i(0, 2)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	check(hall_door.call(&"lit"), "the hall's door lights up when the player is near")
	await click(hall_door.get_viewport().get_canvas_transform() * (hall_door.position + (hall_door.get(&"pick_offset") as Vector2)))
	var t: float = 0.0
	while not island.call(&"in_shop") and t < 6.0:
		await wait(0.2)
		t += 0.2
	await wait(0.8)
	check(island.call(&"in_shop") and not island.call(&"in_home") and island.call(&"indoors"), "tapping the hall's door leads into the shop (%.1f s)" % t)
	island.call(&"leave_shop")
	await wait(1.2)
	check(not island.call(&"indoors") and streets.has_point(island.call(&"world_to_cell", player.position)), "and its door leads back out to the square")
	var pieces: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	var looks: Dictionary = town.get_script().get_script_constant_map().HOME_LOOK
	var pictured: bool = pieces.has(&"hall") and pieces.has(&"well") and pieces.has(&"picket")
	var kinds: Dictionary = {}
	for cell: Vector2i in lots:
		if cell != town.get(&"shop_lot"):
			pictured = pictured and looks.has(cell) and pieces.has(looks[cell])
			kinds[looks.get(cell)] = true
	check(pictured and kinds.size() >= 8, "every home has a picture in the sheet, in %d different looks" % kinds.size())
	check((pieces[&"cottage_0"] as Rect2).end.y < 4096.0 and (load("res://art/world/pixel/things.png") as Texture2D).get_height() <= 4096, "the sheet of pictures is no taller than 4096")
	# Life in the town: greenery and odds and ends, lamps, lit windows, and an animal hiding.
	var green: Array[Node] = island.get_tree().get_nodes_in_group(&"town_green")
	var trees: int = 0
	var all_blocked: bool = true
	for n: Node in green:
		if String(n.get_meta(&"piece")).begins_with("tree_") or String(n.get_meta(&"piece")).begins_with("apple_tree"): trees += 1
		all_blocked = all_blocked and not island.call(&"is_walkable", island.call(&"world_to_cell", (n as Node2D).position - Vector2(0, 19)))
	check(green.size() >= 34 and trees == 14 and all_blocked and (town.get(&"tree_spots") as Array).size() == trees and (town.get(&"flower_cells") as Array).size() >= 5, "%d trees, bushes and odds and ends stand in the yards, the square and by the shop (%d of them trees), each on a square of its own" % [green.size(), trees])
	var lamps: Array = town.get_script().get_script_constant_map().LAMP_CELLS
	var lamps_ok: bool = lamps.size() == 8
	for cell: Vector2i in lamps:
		lamps_ok = lamps_ok and not island.call(&"is_walkable", cell) and island.call(&"is_walkable", cell + Vector2i(1, 1))
	check(lamps_ok and island.get_tree().get_nodes_in_group(&"glow").size() <= 11, "eight street lamps stand at the crossings, each leaving the crossing open, and the town has no more lamps that count as lights than before")
	var hiding: Array[Node] = island.get_tree().get_nodes_in_group(&"town_hiding")
	var corners: Array = town.get(&"hiding_cells")
	var hidden_ok: bool = hiding.size() >= 1 and hiding.size() <= 2
	for n: Node in hiding:
		var at: Vector2i = island.call(&"world_to_cell", (n as Node2D).position - Vector2(0, 19))
		hidden_ok = hidden_ok and corners.has(at) and streets.has_point(at) and (island.call(&"find_path", island.call(&"cell_to_world", island.call(&"nearest_walkable", at + Vector2i(0, 1))), island.call(&"cell_to_world", Vector2i(260, 100))) as PackedVector2Array).size() > 0
	check(hidden_ok and island.get_tree().get_nodes_in_group(&"hiding_place").size() == 4, "one or two of the morning's four animals hide in town, in a yard corner that can be walked to (%d)" % hiding.size())
	check(island.call(&"actions_allowed_at", island.call(&"cell_to_world", Vector2i(260, 92))) and not island.call(&"actions_allowed_at", (island.get(&"sanctuary") as Node2D).position + Vector2(300, 300)), "wild animals can be befriended in town, and still not at the sanctuary")
	# Green round the town, and animals that bolt in town hiding in town.
	var town_bushes: int = 0
	var yard_bushes: int = 0
	var round_town: int = 0
	var on_way: int = 0
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) != "Obstacle" or not island.call(&"in_morgan_town", (n as Node2D).position):
			continue
		var at: Vector2i = n.get(&"cell")
		if streets.has_point(at):
			if n.call(&"is_hiding_place"): yard_bushes += 1
		else:
			round_town += 1
			if island.call(&"_beside_a_way", at): on_way += 1
		if n.call(&"is_hiding_place"): town_bushes += 1
	check(round_town >= 120 and on_way == 0 and yard_bushes >= 8 and town_bushes >= 60, "%d trees and bushes grow on the town's grass round the streets, none against a road; %d bushes to hide in in town, %d of them in the yards and the square" % [round_town, town_bushes, yard_bushes])
	var stays: bool = true
	var tried: int = 0
	var far: float = 0.0
	for edge: Vector2i in [Vector2i(254, 80), Vector2i(254, 96), Vector2i(283, 80), Vector2i(283, 96), Vector2i(260, 76), Vector2i(278, 76), Vector2i(262, 100), Vector2i(276, 100), Vector2i(268, 88)]:
		for from_inside: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
			var from: Vector2 = island.call(&"cell_to_world", edge)
			var bush: Node2D = island.call(&"hiding_bush", from, island.call(&"cell_to_world", edge + from_inside))
			tried += 1
			stays = stays and bush != null and island.call(&"in_morgan_town", bush.position)
			if bush: far = maxf(far, bush.position.distance_to(from) / 64.0)
	check(stays and far <= 12.0, "an animal bolting from any edge of town, or the square, whichever way the player comes, hides in a bush in town (%d tries, the furthest %.1f squares off)" % [tried, far])
	var wild_bush: Node2D = island.call(&"hiding_bush", island.call(&"cell_to_world", Vector2i(200, 80)), island.call(&"cell_to_world", Vector2i(203, 80)))
	check(wild_bush != null and not island.call(&"in_morgan_town", wild_bush.position), "out of town an animal still hides in the wild")
	var reach_ok: bool = true
	for way_in: Vector2i in [Vector2i(240, 91), Vector2i(260, 110), Vector2i(290, 91), Vector2i(266, 72)]:
		reach_ok = reach_ok and (island.call(&"find_path", island.call(&"cell_to_world", island.call(&"nearest_walkable", way_in)), island.call(&"cell_to_world", Vector2i(260, 100))) as PackedVector2Array).size() > 0
	check(reach_ok, "the roads into town from the west, south, east and north are still open")
	# At night a home's windows are lit: bright on the screen, though the night dims all else.
	var clock: Node = root.get_node("DayClock")
	var was: float = clock.get(&"day_seconds")
	var baker_home: Vector2i = (town.get(&"house_cells") as Array)[0]
	player.position = island.call(&"cell_to_world", baker_home + Vector2i(2, 7))
	player.get("camera").call(&"reset_smoothing")
	clock.set(&"day_seconds", 960.0)
	await wait(1.0)
	await RenderingServer.frame_post_draw
	var picture: Image = root.get_texture().get_image()
	var home_foot: Vector2 = island.get_canvas_transform() * Vector2((baker_home.x + 2) * 64.0, (baker_home.y + 4) * 64.0)
	var brightest: float = 0.0
	var dimmest: float = 1.0
	for y: int in range(int(home_foot.y) - 250, int(home_foot.y), 2):
		for x: int in range(int(home_foot.x) - 128, int(home_foot.x) + 128, 2):
			if x >= 0 and y >= 0 and x < picture.get_width() and y < picture.get_height():
				var seen: Color = picture.get_pixel(x, y)
				brightest = maxf(brightest, minf(seen.r, seen.g))
				dimmest = minf(dimmest, seen.r)
	check(brightest > 0.85 and dimmest < 0.3, "at night the baker's windows shine (%.2f) on a dark house (%.2f)" % [brightest, dimmest])
	await shot("w4_town_night")
	clock.set(&"day_seconds", was)
	await wait(0.4)
	# The townsfolk are pictures now: one each, a little taller than the girl.
	var adopter_script: Script = load("res://entities/town/adopter.gd")
	var drawn: int = 0
	var heights: Array[int] = []
	for id: String in (state.get(&"ADOPTER_IDS") as Array):
		var art: Texture2D = adopter_script.call(&"picture", StringName(id))
		if art:
			drawn += 1
			heights.append(art.get_height())
	check(drawn == 8 and heights.min() >= 90 and heights.max() <= 112, "all eight townsfolk have a picture, 90 to 112 pixels tall (%s)" % str(heights))
	var strollers: Array[Node] = island.get_tree().get_nodes_in_group(&"townsperson")
	var placed: bool = strollers.size() == 2   # the cook at the well, and the elder who keeps the shop
	var in_square: int = 0
	for n: Node in strollers:
		var at: Vector2i = island.call(&"world_to_cell", (n as Node2D).position)
		placed = placed and adopter_script.call(&"picture", n.get(&"id")) != null
		if square.has_point(at) and not island.call(&"is_walkable", at): in_square += 1
	check(placed and in_square == 1, "two more townsfolk have pictures: the cook stands in the square on a cell of her own, the elder keeps the shop")
	for place: Array in [["t1_west", Vector2i(258, 83)], ["t2_square", Vector2i(266, 91)], ["t3_south", Vector2i(270, 99)]]:
		player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", place[1]))
		player.get("camera").call(&"reset_smoothing")
		await wait(0.8)
		await shot(place[0])
	print("FAILS %d" % fails)
	quit(fails)
