extends SceneTree
## Moving the furniture about in the player's home: a hammer shows only in
## the home; pressing it stops the player and makes every piece pickable; a
## tap on a piece picks it; a tap on one of the places shown puts it there
## and the squares it fills move with it; a piece cannot go on the doorway,
## on another piece, or where it would shut part of the room off; rugs stay
## on the floor and wall pieces on the wall; the bed is slept in where it
## stands; what is bought waits in a tray and is placed from it; a picked
## piece can be turned round or put away (not the bed); the tick stops.
## PHASE=2 checks the places, the turn and what is put away were saved.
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
		check(state.call(&"furniture_cell", &"armchair") == Vector2i(6, 3) and state.call(&"furniture_cell", &"rug") == Vector2i(2, 4) and state.call(&"furniture_cell", &"herbs") == Vector2i(4, 0) and state.call(&"furniture_cell", &"bed") == Vector2i(0, 3), "after a relaunch the armchair, the rug, the herbs and the bed are where they were put")
		check((state.get(&"home_flipped") as Array) == [&"armchair"] and (state.get(&"home_stored") as Array) == [&"plant_b"] and state.call(&"furniture_cell", &"chair") == Vector2i(10, 5), "and the armchair is still turned, the plant still put away and the chair where it was placed")
		check(not island.call(&"is_walkable", corner + Vector2i(6, 3)) and island.call(&"is_walkable", corner + Vector2i(9, 4)), "and the room's squares agree")
		island.call(&"enter_home", true)
		await wait(0.6)
		await shot("r6_after_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var hammer: Control = arrange.get(&"_hammer")
	var done: Control = arrange.get(&"_done")
	check(not hammer.visible and not done.visible, "out of doors there is no furniture hammer")
	state.set(&"purse", 200)
	state.call(&"buy_home")
	state.call(&"buy_furniture", &"herbs")
	island.call(&"enter_home", true)
	await wait(0.6)
	check(hammer.visible and not done.visible, "in the home the hammer shows")
	var to_screen: Callable = func(world: Vector2) -> Vector2: return island.get_canvas_transform() * world
	var middle: Callable = func(id: StringName) -> Vector2: return to_screen.call((home.call(&"piece_rect", id, state.call(&"furniture_cell", id)) as Rect2).get_center())
	var spot_at: Callable = func(id: StringName, cell: Vector2i) -> Vector2: return to_screen.call(home.call(&"_spot_middle", id, cell))
	await click(hammer.get_global_rect().get_center())
	await wait(0.3)
	check(arrange.get(&"active") and home.get(&"arranging") and done.visible and not hammer.visible and not player.get(&"input_enabled"), "pressing it starts: the tick shows and the player stands still")
	await shot("r1_arranging")
	# What was bought waits in the tray along the top: tap it, then a place.
	var tiles: Dictionary = arrange.get(&"_tiles")
	check((state.get(&"home_stored") as Array) == [&"herbs"] and tiles.size() == 1 and tiles.has(&"herbs") and not (state.call(&"home_pieces") as Array).has(&"herbs"), "the herbs just bought wait in the tray, not on the wall")
	await click((tiles[&"herbs"] as Control).get_global_rect().get_center())
	await wait(0.2)
	check(home.get(&"picked") == &"herbs" and not (arrange.get(&"_flip") as Control).visible and not (arrange.get(&"_away") as Control).visible, "a tap on the tray picks the herbs; there is nothing to turn or put away yet")
	await click(spot_at.call(&"herbs", Vector2i(8, 0)))
	await wait(0.4)
	check(state.call(&"furniture_cell", &"herbs") == Vector2i(8, 0) and (state.get(&"home_stored") as Array).is_empty() and (arrange.get(&"_tiles") as Dictionary).is_empty() and (state.call(&"home_pieces") as Array).has(&"herbs"), "a tap on a place hangs them there and the tray is empty")
	# Pick the armchair and put it in the middle of the room.
	var before: Vector2 = player.position
	await click(middle.call(&"armchair"))
	await wait(0.3)
	check(home.get(&"picked") == &"armchair" and player.position == before, "a tap on the armchair picks it, and the player does not walk")
	var spots: Array = home.call(&"spots_for", &"armchair")
	check(spots.has(Vector2i(6, 3)) and not spots.has(Vector2i(7, 0)) and not spots.has(Vector2i(1, 0)) and not spots.has(Vector2i(3, 4)), "it may go to a free square, not on the doorway, the bookshelf or the table")
	await shot("r2_armchair_picked")
	await click(spot_at.call(&"armchair", Vector2i(6, 3)))
	await wait(0.4)
	check(state.call(&"furniture_cell", &"armchair") == Vector2i(6, 3) and home.get(&"picked") == &"" and not island.call(&"is_walkable", corner + Vector2i(6, 3)) and island.call(&"is_walkable", corner + Vector2i(9, 4)), "a tap on a place puts it there: that square is filled and the old one is free")
	# Turned round, and it stays picked to be turned back.
	await click(middle.call(&"armchair"))
	await wait(0.2)
	var flip: Control = arrange.get(&"_flip")
	var away: Control = arrange.get(&"_away")
	check(flip.visible and away.visible, "with the armchair picked the turn and put-away buttons show")
	await click(flip.get_global_rect().get_center())
	await wait(0.3)
	check((state.get(&"home_flipped") as Array).has(&"armchair") and ((home.get(&"_pieces") as Dictionary)[&"armchair"] as Node2D).scale.x == -1.0 and home.get(&"picked") == &"armchair" and state.call(&"furniture_cell", &"armchair") == Vector2i(6, 3), "the turn button faces it the other way, where it stands, still picked")
	await shot("r2b_flipped")
	await click(middle.call(&"armchair"))
	await wait(0.2)
	check(home.get(&"picked") == &"", "a second tap on the picked piece lets it go")
	# Put away: out of the room, into the tray.
	await click(middle.call(&"plant_b"))
	await wait(0.2)
	await click(away.get_global_rect().get_center())
	await wait(0.3)
	check((state.get(&"home_stored") as Array) == [&"plant_b"] and island.call(&"is_walkable", corner + Vector2i(11, 5)) and (arrange.get(&"_tiles") as Dictionary).has(&"plant_b") and home.get(&"picked") == &"", "the put-away button takes the plant out of the room and into the tray, and its square is free")
	await click(middle.call(&"bed"))
	await wait(0.2)
	check(home.get(&"picked") == &"bed" and flip.visible and not away.visible and not state.call(&"store_furniture", &"bed"), "the bed can be turned but not put away")
	await click(middle.call(&"bed"))
	await wait(0.2)
	# A tap where it may not go moves nothing.
	await click(middle.call(&"armchair"))
	await wait(0.2)
	await click(to_screen.call(island.call(&"cell_to_world", corner + Vector2i(7, 0))))
	await wait(0.3)
	check(state.call(&"furniture_cell", &"armchair") == Vector2i(6, 3), "a tap on the doorway moves nothing")
	# The rug stays on the floor; the herbs on the wall.
	var rug_spots: Array = home.call(&"spots_for", &"rug")
	var floor_px: Rect2 = Rect2(corner * 64, Vector2(12, 6) * 64).grow(2.0)
	var on_floor: bool = not rug_spots.is_empty()
	for cell: Vector2i in rug_spots:
		on_floor = on_floor and floor_px.encloses(home.call(&"piece_rect", &"rug", cell))
	check(on_floor and rug_spots.has(Vector2i(2, 4)), "every place for the rug is wholly on the floor (%d places)" % rug_spots.size())
	await click(middle.call(&"rug"))
	await wait(0.2)
	check(home.get(&"picked") == &"rug", "a tap on the rug picks it")
	await click(spot_at.call(&"rug", Vector2i(2, 4)))
	await wait(0.3)
	check(state.call(&"furniture_cell", &"rug") == Vector2i(2, 4) and island.call(&"is_walkable", corner + Vector2i(2, 4)), "the rug moves and can be walked on")
	var herb_spots: Array = home.call(&"spots_for", &"herbs")
	check(herb_spots.size() == 11 and not herb_spots.has(Vector2i(7, 0)), "the herbs may hang anywhere along the wall but over the door")
	await click(middle.call(&"herbs"))
	await wait(0.2)
	await click(spot_at.call(&"herbs", Vector2i(4, 0)))
	await wait(0.3)
	check(state.call(&"furniture_cell", &"herbs") == Vector2i(4, 0), "and they move along it")
	# The bed, and its spot with it.
	await click(middle.call(&"bed"))
	await wait(0.2)
	await click(spot_at.call(&"bed", Vector2i(0, 3)))
	await wait(0.4)
	var bed_spot: Node2D = spot(3)
	check(state.call(&"furniture_cell", &"bed") == Vector2i(0, 3) and bed_spot.position.distance_to(island.call(&"cell_to_world", corner + Vector2i(0, 3))) < 80.0, "the bed moves and the place to sleep moves with it")
	# Nothing may shut part of the room off: wherever any piece may go, the room stays whole.
	var whole: bool = true
	for id: StringName in (state.call(&"home_pieces") as Array):
		for cell: Vector2i in (home.call(&"spots_for", id) as Array):
			if cell == state.call(&"furniture_cell", id):
				continue
			var was: Vector2i = state.call(&"furniture_cell", id)
			(state.get(&"home_layout") as Dictionary)[id] = cell
			home.call(&"_refurnish")
			var free: int = 0
			var reach: int = 0
			for y: int in 6:
				for x: int in 12:
					if island.call(&"is_walkable", corner + Vector2i(x, y)):
						free += 1
						if Vector2i(x, y) == Vector2i(7, 0) or (island.call(&"find_path", island.call(&"cell_to_world", corner + Vector2i(7, 0)), island.call(&"cell_to_world", corner + Vector2i(x, y))) as PackedVector2Array).size() > 0:
							reach += 1
			whole = whole and free == reach and island.call(&"is_walkable", corner + Vector2i(7, 0))
			(state.get(&"home_layout") as Dictionary)[id] = was
			break   # one place for each piece is enough to try
	home.call(&"_refurnish")
	check(whole, "a place offered for any piece leaves every free square reachable from the door")
	await shot("r3_moved")
	# The tick stops it.
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	check(not arrange.get(&"active") and not home.get(&"arranging") and hammer.visible and player.get(&"input_enabled"), "the tick stops it and the player can walk again")
	# The bed still works where it stands now.
	await click(to_screen.call(bed_spot.position + (bed_spot.get(&"pick_offset") as Vector2)))
	var sleep_card: Control = hud_card("SleepCard")
	var t: float = 0.0
	while not sleep_card.visible and t < 6.0:
		await wait(0.2)
		t += 0.2
	check(sleep_card.visible, "tapping the bed in its new place opens the bedtime card (%.1f s)" % t)
	await shot("r4_bed")
	sleep_card.call(&"close") if sleep_card.has_method(&"close") else sleep_card.set(&"visible", false)
	player.set(&"input_enabled", true)
	state.set(&"wake_in_home", false)
	await wait(0.3)
	# A piece bought later waits in the tray too, and is placed from it.
	state.call(&"buy_furniture", &"chair")
	await wait(0.3)
	check((state.get(&"home_stored") as Array).has(&"chair") and not (state.call(&"home_pieces") as Array).has(&"chair"), "a chair bought later is not out in the room: it waits to be placed")
	await click(hammer.get_global_rect().get_center())
	await wait(0.3)
	await click(((arrange.get(&"_tiles") as Dictionary)[&"chair"] as Control).get_global_rect().get_center())
	await wait(0.2)
	await click(spot_at.call(&"chair", Vector2i(10, 5)))
	await wait(0.3)
	check(state.call(&"furniture_cell", &"chair") == Vector2i(10, 5) and not island.call(&"is_walkable", corner + Vector2i(10, 5)) and (state.get(&"home_stored") as Array) == [&"plant_b"], "it is placed from the tray; only the plant put away is left there")
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	await shot("r5_done")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
