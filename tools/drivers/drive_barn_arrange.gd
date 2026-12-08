extends SceneTree
## Arranging the barn like the home: the hammer shows there; what stands and
## hangs in the barn is furniture, each piece where it always stood; a piece
## moves to the middle of the floor, turns round and is put away into the
## drawer's barn kind; a wall piece moves along the wall a column at a time
## at its own height, never over the door or the bell; no bed goes in the
## barn; home furniture stands in the barn and a barn piece in the player's
## room; any place offered leaves every free square reachable; the animals
## walk round what stands there. PHASE=2 checks that it is saved.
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

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t

func resident(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if (n.get(&"record") as Dictionary).uid == uid and not n.is_queued_for_deletion():
			return n
	return null

const BARN: int = 5
const ROOM: int = 4

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	var home: Node = island.get(&"home_room")
	var sanc: Node2D = island.get(&"sanctuary")
	var floors: Array = home.get_script().get_script_constant_map().FLOORS
	var corner: Vector2i = (floors[BARN] as Rect2i).position
	var arrange: Node = hud_card("HomeArrange")
	var barn_items: Array = (load("res://data/furniture.gd") as Script).get_script_constant_map().BARN
	if phase == "2":
		for c: Node in main.get_node("HUD").get_children():
			if named(c) == "TitleCard":
				c.queue_free()
		check(state.call(&"furniture_cell", &"barn_crate_big") == Vector2i(6, 3) and state.call(&"furniture_room", &"barn_crate_big") == BARN and (state.get(&"home_flipped") as Array).has(&"barn_crate_big"), "after a relaunch the barrel is still in the middle of the barn, turned")
		check(state.call(&"furniture_cell", &"barn_shovel") == Vector2i(2, 0) and state.call(&"furniture_cell", &"barn_horseshoe") == Vector2i(10, 0), "the shovel and the horseshoe hang where they were moved to")
		check((state.get(&"home_stored") as Array).has(&"barn_bucket") and state.call(&"furniture_room", &"barn_stool") == ROOM and state.call(&"furniture_room", &"stool") == BARN, "the bucket is still put away, the milking stool in the player's room and the home's stool in the barn")
		var free_then: Dictionary = home.call(&"barn_free")
		var agree: bool = not free_then.has(Vector2i(6, 3)) and not free_then.has(Vector2i(4, 0))
		for y: int in 6:
			for x: int in 12:
				agree = agree and island.call(&"is_walkable", corner + Vector2i(x, y)) == free_then.has(Vector2i(x, y))
		check(agree, "and the barn's squares agree: filled under the barrel and the stool, and walkable wherever nothing stands")
		island.call(&"enter_barn")
		await until(func() -> bool: return island.call(&"in_barn"), 8.0)
		await wait(0.8)
		await shot("b9_after_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	# Everything in the barn is furniture, where it stood.
	var pieces: Array = state.call(&"home_pieces")
	var all_there: bool = barn_items.size() == 41
	var standing: int = 0
	for entry: Dictionary in barn_items:
		all_there = all_there and pieces.has(entry.id) and state.call(&"furniture_room", entry.id) == BARN and state.call(&"furniture_cell", entry.id) == entry.cell
		if entry.lies == 0:
			standing += 1
	check(all_there and standing == 32, "all 41 of the barn's pieces are furniture in the barn, each on its own square: 32 standing, 9 hanging (%d, %d)" % [barn_items.size(), standing])
	check(not island.call(&"is_walkable", corner + Vector2i(4, 0)) and not island.call(&"is_walkable", corner + Vector2i(11, 4)) and island.call(&"is_walkable", corner + Vector2i(6, 3)), "they fill the squares they filled before")
	var shoe: Rect2 = home.call(&"piece_rect", &"barn_horseshoe", Vector2i(1, 0), BARN)
	var lamp: Rect2 = home.call(&"piece_rect", &"barn_lantern", Vector2i(8, 0), BARN)
	check(absf(shoe.get_center().x - (corner.x + 2.0) * 64.0) < 1.0 and absf(shoe.end.y - (corner.y * 64.0 - 76.0)) < 1.0 and absf(lamp.get_center().x - (corner.x + 8.65) * 64.0) < 1.0, "the horseshoe still hangs between two columns, high up, and the lantern beside the door")
	check((state.get(&"home_stored") as Array).is_empty() and state.call(&"furniture_count", &"barn_hay") == 1 and state.call(&"buy_furniture", &"barn_hay") == false, "none is put away, the player has one of each, and the shop does not sell them")
	island.call(&"enter_barn")
	await until(func() -> bool: return island.call(&"in_barn"), 8.0)
	await wait(0.8)
	var hammer: Control = arrange.get(&"_hammer")
	var done: Control = arrange.get(&"_done")
	var flip: Control = arrange.get(&"_flip")
	var away: Control = arrange.get(&"_away")
	check(hammer.visible and not done.visible, "in the barn the hammer shows")
	var to_screen: Callable = func(world: Vector2) -> Vector2: return island.get_canvas_transform() * world
	var middle: Callable = func(id: StringName) -> Vector2: return to_screen.call((home.call(&"piece_rect", id, state.call(&"furniture_cell", id)) as Rect2).get_center())
	var spot_at: Callable = func(id: StringName, cell: Vector2i) -> Vector2: return to_screen.call(home.call(&"_spot_middle", id, cell))
	await click(hammer.get_global_rect().get_center())
	await wait(0.3)
	check(arrange.get(&"active") and home.get(&"arranging") and done.visible and not player.get(&"input_enabled"), "pressing it starts arranging the barn")
	var chips: Dictionary = arrange.get(&"_chips")
	check(chips.size() == 8 and chips.has(&"barn"), "the drawer has a seventh kind, the barn's")
	await shot("b1_arranging")
	# The barrel to the middle of the floor.
	await click(middle.call(&"barn_crate_big"))
	await wait(0.3)
	var spots: Array = home.call(&"spots_for", &"barn_crate_big")
	check(home.get(&"picked") == &"barn_crate_big" and spots.has(Vector2i(6, 3)) and not spots.has(Vector2i(7, 0)) and not spots.has(Vector2i(0, 2)) and not spots.has(Vector2i(5, 0)), "a tap picks the barrel: it may go to the middle of the floor, not on a doorway or the crate")
	await shot("b2_barrel_picked")
	await click(spot_at.call(&"barn_crate_big", Vector2i(6, 3)))
	await wait(0.4)
	check(state.call(&"furniture_cell", &"barn_crate_big") == Vector2i(6, 3) and not island.call(&"is_walkable", corner + Vector2i(6, 3)) and island.call(&"is_walkable", corner + Vector2i(4, 0)), "a tap on a place puts it there: that square is filled and its old one is free")
	await click(middle.call(&"barn_crate_big"))
	await wait(0.2)
	check(flip.visible and away.visible, "picked again, the turn and put-away buttons show")
	await click(flip.get_global_rect().get_center())
	await wait(0.3)
	check((state.get(&"home_flipped") as Array).has(&"barn_crate_big") and ((home.get(&"_pieces") as Dictionary)[&"barn_crate_big"] as Node2D).scale.x == -1.0, "the turn button turns it round")
	await click(middle.call(&"barn_crate_big"))
	await wait(0.2)
	# The bucket put away: into the drawer, under the barn's kind.
	await click(middle.call(&"barn_bucket"))
	await wait(0.2)
	await click(away.get_global_rect().get_center())
	await wait(0.3)
	check((state.get(&"home_stored") as Array) == [&"barn_bucket"] and island.call(&"is_walkable", corner + Vector2i(0, 3)) and (arrange.get(&"_tiles") as Dictionary).has(&"barn_bucket"), "the put-away button takes the bucket off the floor and into the drawer")
	await click((chips[&"barn"] as Control).get_global_rect().get_center())
	await wait(0.3)
	var in_barn_kind: bool = (arrange.get(&"_tiles") as Dictionary).has(&"barn_bucket")
	await click((chips[&"seats"] as Control).get_global_rect().get_center())
	await wait(0.3)
	check(in_barn_kind and (arrange.get(&"_tiles") as Dictionary).is_empty(), "it shows under the barn's kind and not under seats")
	await click((chips[&""] as Control).get_global_rect().get_center())
	await wait(0.3)
	# Wall pieces: along the wall, at their own height, not over the door or the bell.
	var wall_spots: Array = home.call(&"spots_for", &"barn_shovel")
	check(wall_spots.size() == 10 and not wall_spots.has(Vector2i(7, 0)) and not wall_spots.has(Vector2i(9, 0)), "the shovel may hang in any column but the door's and the bell's (%d)" % wall_spots.size())
	var shovel_was: Rect2 = home.call(&"piece_rect", &"barn_shovel", state.call(&"furniture_cell", &"barn_shovel"))
	await click(middle.call(&"barn_shovel"))
	await wait(0.2)
	check(home.get(&"picked") == &"barn_shovel", "a tap on the shovel picks it")
	await click(spot_at.call(&"barn_shovel", Vector2i(2, 0)))
	await wait(0.3)
	var shovel_now: Rect2 = home.call(&"piece_rect", &"barn_shovel", state.call(&"furniture_cell", &"barn_shovel"))
	check(state.call(&"furniture_cell", &"barn_shovel") == Vector2i(2, 0) and is_equal_approx(shovel_now.position.y, shovel_was.position.y) and is_equal_approx(shovel_now.position.x, shovel_was.position.x - 128.0), "it moves two columns along and hangs as high as before")
	await click(middle.call(&"barn_horseshoe"))
	await wait(0.2)
	await click(spot_at.call(&"barn_horseshoe", Vector2i(10, 0)))
	await wait(0.3)
	shoe = home.call(&"piece_rect", &"barn_horseshoe", state.call(&"furniture_cell", &"barn_horseshoe"))
	check(state.call(&"furniture_cell", &"barn_horseshoe") == Vector2i(10, 0) and absf(shoe.get_center().x - (corner.x + 10.5) * 64.0) < 1.0 and absf(shoe.end.y - (corner.y * 64.0 - 76.0)) < 1.0, "the horseshoe, once moved, hangs in the middle of a column, still high up")
	await shot("b3_moved")
	# No bed in the barn; a rug and home furniture may.
	state.set(&"purse", 200)
	state.call(&"buy_furniture", &"red_bed")
	state.call(&"buy_furniture", &"rug_square")
	state.call(&"buy_furniture", &"stool")
	await wait(0.3)
	check((home.call(&"spots_for", &"red_bed") as Array).is_empty() and not (home.call(&"spots_for", &"rug_square") as Array).is_empty(), "a bed has no place in the barn; a rug has")
	await click(((arrange.get(&"_tiles") as Dictionary)[&"stool"] as Control).get_global_rect().get_center())
	await wait(0.2)
	await click(spot_at.call(&"stool", Vector2i(4, 0)))
	await wait(0.3)
	check(state.call(&"furniture_room", &"stool") == BARN and state.call(&"furniture_cell", &"stool") == Vector2i(4, 0) and not island.call(&"is_walkable", corner + Vector2i(4, 0)), "a stool from the shop is placed in the barn from the drawer")
	check(state.call(&"beds_out", false) == 1 and state.call(&"beds_out", true) == 1, "the beds out in the home and the player's room are counted as before")
	# Wherever any piece may go, every free square can still be reached.
	var whole: bool = true
	var tried: int = 0
	for id: StringName in (state.call(&"home_pieces") as Array):
		if state.call(&"furniture_room", id) != BARN:
			continue
		var offered: Array = home.call(&"spots_for", id)
		offered.shuffle()
		for cell: Vector2i in offered:
			if cell == state.call(&"furniture_cell", id):
				continue
			var was: Variant = (state.get(&"home_layout") as Dictionary).get(id)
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
			whole = whole and free == reach and island.call(&"is_walkable", corner + Vector2i(7, 0)) and island.call(&"is_walkable", corner + Vector2i(0, 2))
			if was == null:
				(state.get(&"home_layout") as Dictionary).erase(id)
			else:
				(state.get(&"home_layout") as Dictionary)[id] = was
			tried += 1
			break
	home.call(&"_refurnish")
	check(whole and tried >= 30, "a place offered for any piece in the barn leaves every free square reachable and both doorways clear (%d pieces tried)" % tried)
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	check(not arrange.get(&"active") and hammer.visible and player.get(&"input_enabled"), "the tick stops it")
	# The animals walk round what stands in the barn.
	var free_now: Dictionary = home.call(&"barn_free")
	var from: Vector2 = Vector2(corner + Vector2i(6, 1)) * 64.0 + Vector2(32, 45)
	var to: Vector2 = Vector2(corner + Vector2i(6, 4)) * 64.0 + Vector2(32, 45)
	var way: PackedVector2Array = home.call(&"barn_way", from, to)
	var clear: bool = way.size() >= 2 and way[way.size() - 1] == to
	var here: Vector2 = from
	for point: Vector2 in way:
		for i: int in 33:
			var at: Vector2 = here.lerp(point, i / 32.0) - Vector2(corner) * 64.0
			clear = clear and free_now.has(Vector2i((at / 64.0).floor()))
		here = point
	check(clear and not free_now.has(Vector2i(6, 3)), "the way from one side of the barrel to the other goes round it (%d turns)" % way.size())
	var straight: PackedVector2Array = home.call(&"barn_way", from, from + Vector2(128, 0))
	check(straight.size() == 1, "with nothing in the way an animal walks straight there")
	var uids: Array[String] = []
	for i: int in 4:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling", "fox"][i]))
		uids.append(uid)
		sanc.call(&"welcome", (state.get(&"animals") as Dictionary)[uid], sanc.position + Vector2(640, 600))
	await wait(3.0)
	sanc.call(&"ring_bell", false)
	await until(func() -> bool:
		var n: int = 0
		for uid: String in uids:
			if resident(uid).call(&"is_inside"):
				n += 1
		return n == 4, 20.0)
	var inside_piece: int = 0
	var moved: int = 0
	var starts: Array[Vector2] = []
	for uid: String in uids:
		starts.append(resident(uid).position)
	for tick: int in 60:
		await wait(0.25)
		for uid: String in uids:
			var at: Vector2 = resident(uid).position - Vector2(corner) * 64.0
			if resident(uid).call(&"is_inside") and not free_now.has(Vector2i((at / 64.0).floor())):
				inside_piece += 1
	for i: int in 4:
		if resident(uids[i]).position.distance_to(starts[i]) > 8.0:
			moved += 1
	check(moved >= 3 and inside_piece == 0, "over fifteen seconds the four in the barn walk about and none is ever on a square a piece fills (%d moved, %d times on one)" % [moved, inside_piece])
	await shot("b4_animals")
	# A piece put down on an animal: it moves off.
	var sitter: Node2D = resident(uids[0])
	var under: Vector2i = Vector2i(((sitter.position - Vector2(corner) * 64.0) / 64.0).floor())
	if (home.call(&"spots_for", &"barn_pumpkin", BARN) as Array).has(under):
		state.call(&"move_furniture", &"barn_pumpkin", under, BARN)
		var t: float = await until(func() -> bool: return Vector2i(((sitter.position - Vector2(corner) * 64.0) / 64.0).floor()) != under, 6.0)
		check(t < 6.0, "an animal moves off a square a piece is put on (%.1f s)" % t)
	# A barn piece in the player's room.
	island.call(&"enter_sanctuary", true)
	await wait(0.8)
	check(home.call(&"current_room") == ROOM and hammer.visible, "in the player's room the hammer shows as before")
	await click(hammer.get_global_rect().get_center())
	await wait(0.3)
	check(state.call(&"store_furniture", &"barn_stool"), "the milking stool is put away from the barn")
	await wait(0.3)
	await click(((arrange.get(&"_tiles") as Dictionary)[&"barn_stool"] as Control).get_global_rect().get_center())
	await wait(0.2)
	await click(spot_at.call(&"barn_stool", Vector2i(3, 3)))
	await wait(0.3)
	check(state.call(&"furniture_room", &"barn_stool") == ROOM and state.call(&"furniture_cell", &"barn_stool") == Vector2i(3, 3), "and placed in the player's room from the drawer")
	await shot("b5_room")
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	island.call(&"enter_barn")
	await until(func() -> bool: return island.call(&"in_barn"), 8.0)
	await wait(0.8)
	await shot("b6_barn_done")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
