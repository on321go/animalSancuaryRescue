extends SceneTree
## More than one of a piece: a piece is bought again and again up to twenty,
## counting what the home started with; each copy has its own id, place,
## turn and room; copies waiting share one tile in the drawer; the pieces
## the home starts with are for sale (the house plant once, counted twice);
## any bed opens the bedtime card and the last bed out cannot be put away.
## PHASE=2 checks the copies, their places and the beds were saved, and that
## a save from before copies still loads.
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
	var corner: Vector2i = (home.get_script().get_script_constant_map().FLOOR as Rect2i).position
	var arrange: Node = hud_card("HomeArrange")
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check(state.call(&"furniture_count", &"stool") == 20 and state.call(&"furniture_count", &"plant_a") == 4 and state.call(&"furniture_count", &"bed") == 3, "after a relaunch there are still 20 stools, 4 house plants and 3 beds, with the sanctuary's")
		check(state.call(&"furniture_cell", &"stool#2") == Vector2i(6, 2) and (state.get(&"home_flipped") as Array).has(&"stool#2") and not (state.get(&"home_stored") as Array).has(&"stool#2") and (state.get(&"home_stored") as Array).has(&"stool#3"), "the second stool is where it was put and still turned, the third still waiting")
		check(state.call(&"beds_out") == 1 and (state.get(&"home_stored") as Array).has(&"bed") and state.call(&"furniture_cell", &"bed#2") == Vector2i(6, 5), "the first bed is still put away and the second where it was placed")
		island.call(&"enter_home", true)
		await wait(0.6)
		check(beds().size() == 1, "and there is one place to sleep")
		await shot("c6_after_relaunch")
		# A save from before copies: plain ids only.
		var old: Dictionary = state.call(&"to_save")
		old["furniture"] = ["chair", "red_bed"]
		old["home_stored"] = ["chair"]
		old["home_layout"] = {"red_bed": [6, 5]}
		old["home_flipped"] = []
		old["home_room_of"] = {}
		state.call(&"load_save", old)
		check(state.call(&"furniture_count", &"chair") == 1 and state.call(&"furniture_count", &"red_bed") == 1 and state.call(&"beds_out") == 2 and state.call(&"furniture_count", &"plant_a") == 3, "an older save loads as it was: one chair waiting, the guest bed out, two house plants and the sanctuary's")
		check(state.call(&"can_store", &"bed") and state.call(&"buy_furniture", &"chair") == (state.get(&"purse") >= 4), "and in it the bed may now be put away, since the guest bed is out")
		print("FAILS %d" % fails)
		quit(fails)
		return
	state.set(&"purse", 500)
	state.call(&"buy_home")
	# Twenty of a piece and no more.
	var bought: int = 0
	for i: int in 25:
		if state.call(&"buy_furniture", &"stool"):
			bought += 1
	check(bought == 20 and state.call(&"furniture_count", &"stool") == 20 and state.get(&"purse") == 430 and not state.call(&"buy_furniture", &"stool"), "twenty stools can be bought for 2 each and not a twenty-first")
	var owned: Array = state.get(&"furniture")
	check(owned.has(&"stool") and owned.has(&"stool#2") and owned.has(&"stool#20") and not owned.has(&"stool#21") and state.call(&"owns_furniture", &"stool"), "each copy has its own id: stool, stool#2 ... stool#20")
	# The pieces the home starts with.
	check(state.call(&"furniture_count", &"plant_a") == 3 and state.call(&"furniture_count", &"plant_b") == 3 and state.call(&"furniture_count", &"bed") == 2 and state.call(&"furniture_count", &"table_set") == 1, "a new home counts two house plants and one of each other starter piece, and the sanctuary's bed and plant with them")
	check(state.call(&"buy_furniture", &"plant_a") and state.get(&"purse") == 427 and owned.has(&"plant_a#2") and state.call(&"furniture_count", &"plant_a") == 4 and not state.call(&"buy_furniture", &"plant_b"), "one more house plant costs 3; the shop sells it as one piece")
	var cost: Dictionary = {&"armchair": 6, &"drawers": 6, &"bookshelf": 8, &"cupboard": 8, &"rug": 10, &"table_set": 12}
	var right: bool = true
	for id: StringName in cost:
		var before: int = state.get(&"purse")
		right = right and state.call(&"buy_furniture", id) and before - (state.get(&"purse") as int) == cost[id] and owned.has(StringName("%s#2" % id))
	check(right and state.get(&"purse") == 377, "the armchair, drawers, bookshelf, cupboard, red rug and table and chairs cost 6, 6, 8, 8, 10 and 12")
	check(state.call(&"buy_furniture", &"bed") and state.get(&"purse") == 367 and owned.has(&"bed#2"), "a second bed costs 10")
	# The store shows the counts and stops selling at twenty.
	var store: Control = hud_card("StoreCard")
	store.call(&"open")
	await wait(0.4)
	var tiles: Dictionary = store.get(&"_tiles")
	store.call(&"_turn_page", 1)
	await wait(0.3)
	check((tiles[&"stool"] as BaseButton).disabled and not (tiles[&"vase"] as BaseButton).disabled, "with twenty stools the stool's tile no longer sells; the vase's does")
	await shot("c1_store_counts")
	for turn: int in 4:
		store.call(&"_turn_page", 1)
	await wait(0.3)
	check((tiles[&"bed"] as Control).visible and not (tiles[&"bed"] as BaseButton).disabled and (tiles[&"table_set"] as Control).visible, "the starter pieces follow the shop's own, on the sixth page")
	await shot("c2_store_starters")
	store.call(&"close")
	await wait(0.2)
	# At home: copies share a tile in the drawer.
	island.call(&"enter_home", true)
	await wait(0.6)
	var to_screen: Callable = func(world: Vector2) -> Vector2: return island.get_canvas_transform() * world
	var middle: Callable = func(id: StringName) -> Vector2: return to_screen.call((home.call(&"piece_rect", id, state.call(&"furniture_cell", id)) as Rect2).get_center())
	var spot_at: Callable = func(id: StringName, cell: Vector2i) -> Vector2: return to_screen.call(home.call(&"_spot_middle", id, cell))
	var hammer: Control = arrange.get(&"_hammer")
	var done: Control = arrange.get(&"_done")
	var away: Control = arrange.get(&"_away")
	var flip: Control = arrange.get(&"_flip")
	await click(hammer.get_global_rect().get_center())
	await wait(0.4)
	var drawer: Dictionary = arrange.get(&"_tiles")
	check(drawer.size() == 9 and drawer.has(&"stool") and not drawer.has(&"stool#2") and arrange.call(&"waiting", &"stool") == 20 and arrange.call(&"waiting", &"bed#2") == 1, "the drawer has nine tiles for the twenty-eight pieces waiting: the twenty stools share one")
	await shot("c3_drawer")
	# Place the first stool; the tile is then the second.
	await click((drawer[&"stool"] as Control).get_global_rect().get_center())
	await wait(0.2)
	await click(spot_at.call(&"stool", Vector2i(6, 1)))
	await wait(0.4)
	drawer = arrange.get(&"_tiles")
	check(state.call(&"furniture_cell", &"stool") == Vector2i(6, 1) and drawer.has(&"stool#2") and arrange.call(&"waiting", &"stool") == 19, "one stool is placed and nineteen still wait under one tile")
	await click((drawer[&"stool#2"] as Control).get_global_rect().get_center())
	await wait(0.2)
	await click(spot_at.call(&"stool#2", Vector2i(6, 2)))
	await wait(0.4)
	check(state.call(&"furniture_cell", &"stool#2") == Vector2i(6, 2) and state.call(&"furniture_cell", &"stool") == Vector2i(6, 1) and not island.call(&"is_walkable", corner + Vector2i(6, 1)) and not island.call(&"is_walkable", corner + Vector2i(6, 2)), "a second stool stands beside the first, each on its own square")
	# Turn one copy only.
	await click(middle.call(&"stool#2"))
	await wait(0.2)
	await click(flip.get_global_rect().get_center())
	await wait(0.3)
	check((state.get(&"home_flipped") as Array).has(&"stool#2") and not (state.get(&"home_flipped") as Array).has(&"stool"), "turning one stool does not turn the other")
	await click(middle.call(&"stool#2"))
	await wait(0.2)
	# Beds: one out, so it stays; two out, either may go but not both.
	check(state.call(&"beds_out") == 1 and not state.call(&"can_store", &"bed") and beds().size() == 1, "with one bed out it cannot be put away")
	# (Its tile is further down the drawer than the screen shows.)
	home.call(&"pick", &"bed#2")
	await wait(0.2)
	await click(spot_at.call(&"bed#2", Vector2i(6, 5)))
	await wait(0.4)
	check(state.call(&"beds_out") == 2 and state.call(&"furniture_cell", &"bed#2") == Vector2i(6, 5) and beds().size() == 2, "the second bed is placed, and there are two places to sleep")
	await click(middle.call(&"bed"))
	await wait(0.2)
	check(home.get(&"picked") == &"bed" and away.visible, "with two beds out the first can be put away")
	await shot("c4_two_beds")
	await click(away.get_global_rect().get_center())
	await wait(0.4)
	check((state.get(&"home_stored") as Array).has(&"bed") and state.call(&"beds_out") == 1 and beds().size() == 1 and not state.call(&"store_furniture", &"bed#2"), "it goes into the drawer, and the bed left standing cannot follow it")
	await click(middle.call(&"bed#2"))
	await wait(0.2)
	check(home.get(&"picked") == &"bed#2" and flip.visible and not away.visible, "the last bed shows no put-away button")
	await click(middle.call(&"bed#2"))
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	# Sleeping in the bought bed.
	var bed_spot: Node2D = beds()[0]
	await click(to_screen.call(bed_spot.position + (bed_spot.get(&"pick_offset") as Vector2)))
	var sleep_card: Control = hud_card("SleepCard")
	var t: float = 0.0
	while not sleep_card.visible and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(sleep_card.visible and state.get(&"wake_in_home"), "tapping the bought bed opens the bedtime card (%.1f s)" % t)
	await shot("c5_bedtime")
	sleep_card.call(&"close") if sleep_card.has_method(&"close") else sleep_card.set(&"visible", false)
	player.set(&"input_enabled", true)
	state.set(&"wake_in_home", false)
	# The guest bed and the big bed are beds too.
	state.call(&"buy_furniture", &"red_bed")
	state.call(&"buy_furniture", &"big_bed")
	state.call(&"move_furniture", &"big_bed", Vector2i(1, 5))
	await wait(0.4)
	check(beds().size() == 2 and state.call(&"can_store", &"bed#2"), "a big bed put out is a second place to sleep")
	state.call(&"store_furniture", &"big_bed")
	await wait(0.3)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)


func beds() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for n: Node in (island.get(&"entities") as Node).get_children():
		# The beds of the home: the room at the sanctuary has one of its own.
		if named(n) == "HomeSpot" and n.get(&"kind") == 3 and not n.is_queued_for_deletion() and island.get(&"home_room").call(&"room_at", (n as Node2D).position) != 4:
			found.append(n as Node2D)
	return found
