extends SceneTree
## Joey's home furniture, the drawer's eleven kinds, the shop by kind, the
## barn's pieces on sale and lamps that look lit after dark: the 23 pieces
## each with a picture, a name, a price in mushrooms from 2 to 15 and a kind;
## all 41 barn pieces priced; the four new kinds and what moved into them;
## the shop's kind buttons and its pages within a kind; a second hay bale
## bought and stood in the home; the quilt bed slept in; a painting on the
## home's wall and a fridge in the barn; a halo on each lamp that is out,
## dark by day and bright at night, with no light added.
## PHASE=2 checks that what was bought and placed is saved.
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

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t


const BARN: int = 5
const ROOM: int = 4

func lights() -> int:
	var count: int = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is PointLight2D:
			count += 1
		stack.append_array(node.get_children())
	return count

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var clock: Node = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	var home: Node = island.get(&"home_room")
	var furniture: Script = load("res://data/furniture.gd") as Script
	var consts: Dictionary = furniture.get_script_constant_map()
	var regions: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check(state.call(&"furniture_room", &"painting") == 0 and state.call(&"furniture_cell", &"painting") == Vector2i(4, 0) and state.call(&"furniture_room", &"fridge") == BARN, "after a relaunch the painting hangs in the home and the fridge stands in the barn")
		check(state.call(&"furniture_count", &"barn_hay_bales") == 2 and state.call(&"furniture_room", &"barn_hay_bales#2") == 0 and (state.get(&"home_stored") as Array).has(&"toilet"), "the second hay bales are still in the home and the toilet still waits in the drawer")
		check(state.call(&"furniture_room", &"quilt_bed") == ROOM and state.call(&"furniture_room", &"floor_lamp") == 0, "the quilt bed is in the player's room and the floor lamp in the home")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var new_ids: Array[StringName] = [&"washstand", &"toilet", &"bathtub", &"fridge", &"stove", &"lamp_table", &"floor_lamp", &"painting", &"book_ledge", &"hanging_basket", &"farm_chair", &"cosy_armchair", &"loveseat", &"green_sofa", &"dinner_table", &"coffee_table", &"tall_bookcase", &"sun_dresser", &"pink_flowers", &"broad_plant", &"quilt_bed", &"rug_oval", &"rug_green"]
	var whole: bool = true
	var names: Dictionary = {}
	var total: int = 0
	for entry: Dictionary in consts.ITEMS + consts.STARTER + consts.BARN:
		names[entry.name] = names.get(entry.name, 0) + 1
	for id: StringName in new_ids:
		var entry: Dictionary = furniture.call(&"item", id)
		var cost: int = furniture.call(&"price", id)
		total += cost
		whole = whole and not entry.is_empty() and regions.has(entry.piece) and cost >= 2 and cost <= 15 and furniture.call(&"kind_of", id) != &"" and names[entry.name] == 1
		if not whole:
			print("  wrong: ", id)
			break
	check(new_ids.size() == 23 and whole and total == 187, "the 23 new pieces each have a picture, a name no other piece has, a kind and a price from 2 to 15 (187 for one of each)")
	var wide: Array[StringName] = []
	for id: StringName in new_ids:
		var entry: Dictionary = furniture.call(&"item", id)
		if entry.lies == consts.Lies.STANDING and entry.fills == Vector2i(2, 1):
			wide.append(id)
	var wide_names: Array = wide.map(func(id: StringName) -> String: return String(id))
	wide_names.sort()
	check(wide_names == ["bathtub", "coffee_table", "dinner_table", "green_sofa", "loveseat", "quilt_bed", "sun_dresser", "washstand"] and furniture.call(&"item", &"painting").lies == consts.Lies.WALL and furniture.call(&"item", &"book_ledge").lies == consts.Lies.WALL and furniture.call(&"item", &"hanging_basket").lies == consts.Lies.WALL and furniture.call(&"item", &"rug_oval").lies == consts.Lies.FLOOR and furniture.call(&"item", &"rug_green").lies == consts.Lies.FLOOR, "eight of them fill two squares, three hang on the wall and two lie on the floor")
	var barn_total: int = 0
	var barn_priced: bool = true
	for entry: Dictionary in consts.BARN:
		var cost: int = furniture.call(&"price", entry.id)
		barn_priced = barn_priced and cost >= 2 and cost <= 10
		barn_total += cost
	check((consts.BARN as Array).size() == 41 and barn_priced and barn_total == 159 and furniture.call(&"item", &"barn_apples").name == "Apple box" and furniture.call(&"price", &"barn_workbench") == 10, "all 41 barn pieces have a price from 2 to 10 (159 for one of each), and the pack's crate of apples is the Apple box")
	check((consts.KINDS as Array) == [&"seats", &"tables", &"storage", &"plants", &"beds", &"rugs", &"bathroom", &"kitchen", &"lamps", &"wall", &"barn"], "eleven kinds, the barn's last")
	var of_kind: Callable = func(kind: StringName) -> Array:
		var ids: Array = (furniture.call(&"on_sale", kind) as Array).map(func(entry: Dictionary) -> String: return String(entry.id))
		ids.sort()
		return ids
	check(of_kind.call(&"bathroom") == ["bathtub", "toilet", "washstand"] and of_kind.call(&"kitchen") == ["dish_shelf", "fridge", "pantry", "stove"] and of_kind.call(&"lamps") == ["fireplace", "floor_lamp", "lamp_table"] and of_kind.call(&"wall") == ["book_ledge", "hanging_basket", "herbs", "painting"], "bathroom, kitchen, lamps and wall hold the new pieces, with the pantry, the dish shelf, the fireplace and the herbs moved in")
	var sorted_all: int = 0
	for kind: StringName in consts.KINDS:
		sorted_all += (furniture.call(&"on_sale", kind) as Array).size()
	check(sorted_all == 97 and (furniture.call(&"on_sale") as Array).size() == 97 and (furniture.call(&"on_sale", &"barn") as Array).size() == 41, "every one of the 97 pieces on sale is of one kind, 41 of them the barn's")
	# The shop's card: kinds along the top, pages within a kind.
	var store: Control = hud_card("StoreCard")
	var arrange: Node = hud_card("HomeArrange")
	state.set(&"purse", 400)
	store.call(&"open")
	await wait(0.4)
	var chips: Dictionary = store.get(&"_chips")
	var tiles: Dictionary = store.get(&"_tiles")
	var panel: Control = store.get(&"_panel")
	var chips_in: bool = true
	for chip: Control in chips.values():
		chips_in = chips_in and panel.get_global_rect().encloses(chip.get_global_rect())
		for tile: Control in tiles.values():
			chips_in = chips_in and not chip.get_global_rect().intersects(tile.get_global_rect())
	check(chips.size() == 12 and chips_in and store.get(&"kind") == &"" and store.call(&"pages") == 10, "the shop's card has twelve buttons along its top, clear of the tiles, and opens showing everything on ten pages")
	var turn: Array = store.get(&"_turn")
	check((turn[0] as Control).get_global_rect().end.x < panel.get_global_rect().get_center().x - 10 * 13.0 and (turn[1] as Control).get_global_rect().position.x > panel.get_global_rect().get_center().x + 10 * 13.0, "the arrows stand clear of the ten dots")
	await shot("h1_shop_all")
	await click((chips[&"kitchen"] as Control).get_global_rect().get_center())
	await wait(0.3)
	var showing: Array = []
	for id: StringName in tiles:
		if (tiles[id] as Control).visible:
			showing.append(String(id))
	showing.sort()
	check(store.get(&"kind") == &"kitchen" and showing == ["dish_shelf", "fridge", "pantry", "stove"] and store.call(&"pages") == 1 and (turn[0] as BaseButton).disabled and (turn[1] as BaseButton).disabled, "a tap on the kitchen button shows its four pieces on one page, with nowhere to turn to")
	await shot("h2_shop_kitchen")
	await click((tiles[&"fridge"] as Control).get_global_rect().get_center())
	await wait(0.3)
	check(state.get(&"purse") == 388 and state.call(&"furniture_count", &"fridge") == 1 and (state.get(&"home_stored") as Array).has(&"fridge"), "a tap on the fridge buys it for 12, and it waits to be placed")
	await click((chips[&"barn"] as Control).get_global_rect().get_center())
	await wait(0.3)
	check(store.get(&"kind") == &"barn" and store.call(&"pages") == 5 and store.get(&"_page") == 0 and (tiles[&"barn_shelf"] as Control).visible and not (tiles[&"fridge"] as Control).visible, "the barn button shows the barn's pieces from the first of five pages")
	for page: int in 4:
		await click((turn[1] as Control).get_global_rect().get_center())
		await wait(0.15)
	check(store.get(&"_page") == 4 and (tiles[&"barn_bridle"] as Control).visible and (turn[1] as BaseButton).disabled, "four taps on the arrow reach the last page, with the bridle")
	check(state.call(&"furniture_count", &"barn_hay_bales") == 1, "the player has the barn's own hay bales to start with")
	store.call(&"_turn_page", -1)
	await wait(0.2)
	await click((tiles[&"barn_hay_bales"] as Control).get_global_rect().get_center())
	await wait(0.3)
	check(state.get(&"purse") == 382 and state.call(&"furniture_count", &"barn_hay_bales") == 2 and (state.get(&"home_stored") as Array).has(&"barn_hay_bales#2"), "a tap on the hay bales buys a second for 6")
	await shot("h3_shop_barn")
	await click((chips[&""] as Control).get_global_rect().get_center())
	await wait(0.3)
	check(store.get(&"kind") == &"" and store.call(&"pages") == 10 and (tiles[&"flower_pot"] as Control).visible, "the first button shows everything again")
	for id: StringName in new_ids:
		if id != &"fridge":
			state.call(&"buy_furniture", id)
	state.call(&"buy_furniture", &"fireplace")
	check(state.get(&"purse") == 382 - 175 - 15 and (state.get(&"home_stored") as Array).size() == 25, "one of each of the rest and a fireplace bought: 25 pieces wait")
	store.call(&"close")
	# Into the home: the drawer's twelve buttons, and the pieces placed.
	state.set(&"purse", state.get(&"purse") + 30)
	state.call(&"buy_home")
	island.call(&"enter_home", true)
	await wait(1.0)
	arrange.call(&"open")
	await wait(0.4)
	var drawer: Control = arrange.get(&"_tray")
	var scroll: Control = arrange.get(&"_scroll")
	var drawer_chips: Dictionary = arrange.get(&"_chips")
	var rows: Dictionary = {}
	var chips_clear: bool = true
	for chip: Control in drawer_chips.values():
		rows[int(chip.position.y)] = rows.get(int(chip.position.y), 0) + 1
		chips_clear = chips_clear and drawer.get_global_rect().encloses(chip.get_global_rect()) and chip.get_global_rect().end.y < scroll.get_global_rect().position.y
	check(drawer_chips.size() == 12 and rows.size() == 4 and rows.values() == [3, 3, 3, 3] and chips_clear and scroll.size.y > 250.0, "the drawer has twelve buttons in four rows of three, above the pieces, which still have room (%d px)" % int(scroll.size.y))
	await click((drawer_chips[&"bathroom"] as Control).get_global_rect().get_center())
	await wait(0.3)
	var waiting: Array = (arrange.get(&"_tiles") as Dictionary).keys().map(func(id: StringName) -> String: return String(id))
	waiting.sort()
	check(waiting == ["bathtub", "toilet", "washstand"], "the bathroom button shows the bath, the toilet and the washstand waiting")
	await shot("h4_drawer_bathroom")
	# Placed as the hammer would: only where the room offers a place.
	var placed: Dictionary = {}
	var place: Callable = func(id: StringName, cell: Vector2i, room: int) -> bool:
		var ok: bool = (home.call(&"spots_for", id, room) as Array).has(cell)
		if ok:
			state.call(&"move_furniture", id, cell, room)
		return ok
	for id: StringName in [&"bookshelf", &"cupboard", &"drawers", &"table_set", &"armchair", &"plant_a", &"plant_b"]:
		state.call(&"store_furniture", id)
	var all_ok: bool = place.call(&"washstand", Vector2i(0, 0), 0) and place.call(&"bathtub", Vector2i(2, 0), 0) and place.call(&"stove", Vector2i(4, 0), 0) and place.call(&"tall_bookcase", Vector2i(5, 0), 0) and place.call(&"lamp_table", Vector2i(8, 0), 0)
	all_ok = all_ok and place.call(&"floor_lamp", Vector2i(3, 3), 0) and place.call(&"fireplace", Vector2i(5, 3), 0) and place.call(&"cosy_armchair", Vector2i(8, 3), 0) and place.call(&"barn_hay_bales#2", Vector2i(0, 5), 0) and place.call(&"green_sofa", Vector2i(3, 5), 0) and place.call(&"dinner_table", Vector2i(8, 5), 0)
	all_ok = all_ok and place.call(&"painting", Vector2i(4, 0), 0) and place.call(&"book_ledge", Vector2i(9, 0), 0) and place.call(&"hanging_basket", Vector2i(1, 0), 0) and place.call(&"rug_oval", Vector2i(6, 4), 0)
	check(all_ok, "fifteen pieces stand, hang and lie in the home, each where the room offers a place")
	check(not (home.call(&"spots_for", &"painting", 0) as Array).has(Vector2i(7, 0)) and (home.call(&"spots_for", &"painting", 0) as Array).size() == 11, "the painting may hang in any column but over the door")
	var free: int = 0
	var reach: int = 0
	var floor0: Rect2i = (consts.get("X", null) if false else (home.get_script().get_script_constant_map().FLOORS as Array)[0])
	for y: int in range(floor0.position.y, floor0.end.y):
		for x: int in range(floor0.position.x, floor0.end.x):
			if island.call(&"is_walkable", Vector2i(x, y)):
				free += 1
				if Vector2i(x, y) == island.call(&"world_to_cell", player.position) or (island.call(&"find_path", player.position, island.call(&"cell_to_world", Vector2i(x, y))) as PackedVector2Array).size() > 0:
					reach += 1
	check(reach == free and free > 30, "every free square of the home can still be walked to (%d)" % free)
	arrange.call(&"close")
	await wait(0.5)
	await shot("h5_home_day")
	# Lamps: a halo each, dark by day and bright at night, and no light added.
	var halos: Array = home.get(&"_lit")
	var lights_then: int = lights()
	var by_day: float = 0.0
	for halo: Node2D in halos:
		by_day = maxf(by_day, halo.modulate.a)
	check(halos.size() == 3 and by_day == 0.0, "the lamp table, the floor lamp and the fireplace each have a halo, unseen by day")
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 400.0)
	await wait(0.6)
	var by_night: float = 1.0
	for halo: Node2D in halos:
		by_night = minf(by_night, halo.modulate.a)
	check(by_night > 0.95 and lights() == lights_then, "at night each is bright, and there are no more lights than by day (%d)" % lights_then)
	await shot("h6_home_night")
	state.call(&"store_furniture", &"floor_lamp")
	await wait(0.3)
	check((home.get(&"_lit") as Array).size() == 2, "a lamp put away has no halo")
	place.call(&"floor_lamp", Vector2i(3, 3), 0)
	clock.set(&"day_seconds", 60.0)
	await wait(0.4)
	# The quilt bed is a bed: slept in, in the player's room; not in the barn.
	check(furniture.call(&"is_bed", &"quilt_bed") and (home.call(&"spots_for", &"quilt_bed", BARN) as Array).is_empty(), "the quilt bed is a bed, and has no place in the barn")
	check(place.call(&"quilt_bed", Vector2i(3, 4), ROOM) and (home.get(&"_beds") as Dictionary).has(&"quilt_bed") and state.call(&"beds_out", true) == 2, "it stands in the player's room, where it can be slept in beside the room's own bed")
	check(state.call(&"store_furniture", &"bed_s") and not state.call(&"can_store", &"quilt_bed"), "with the room's own bed put away the quilt bed is the last bed there and stays out")
	# A fridge in the barn.
	island.call(&"leave_home")
	await wait(0.6)
	island.call(&"enter_barn")
	await until(func() -> bool: return island.call(&"in_barn"), 8.0)
	await wait(0.6)
	check(place.call(&"fridge", Vector2i(6, 3), BARN) and place.call(&"rug_green", Vector2i(6, 4), BARN), "the fridge stands in the middle of the barn with the green rug before it")
	await wait(0.4)
	await shot("h7_barn_fridge")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
