extends SceneTree
## The notice board's animals, and sending one to the wagon from the card.
## The board's card lists every animal that is ready, those waiting in the
## wagon first with a wagon badge (read from the screen); it once showed only
## the wagon's riders as soon as there was one. More than fit: the row
## slides under a finger and a swipe sends nobody. At the sanctuary's board
## with the wagon parked at the sanctuary: a tap on a tile sends that animal
## to the wagon, the card staying open; a tap on a rider sends it back to
## its bed; with every seat taken or spoken for the tile shakes and nobody
## goes; one in the barn comes out first. With a bear about, or from town,
## the tiles are only to look at. A townsperson's card is as it was: the
## wagon's riders, a tap to choose, undo, and a tap where the row was closes
## the result.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var island: Node2D
var sanc: Node2D
var player: Node2D
var wagon: Node2D
var card: Control

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func shot(name: String) -> void:
	(await screen()).save_png(out + "/" + name + ".png")

func press(pos: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = root.get_final_transform() * pos
	e.global_position = e.position
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func click(pos: Vector2) -> void:
	await press(pos, true)
	await press(pos, false)

func drag(from: Vector2, by: Vector2) -> void:
	await press(from, true)
	for i: int in 10:
		var e: InputEventMouseMotion = InputEventMouseMotion.new()
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		e.relative = by / 10.0
		e.position = root.get_final_transform() * (from + by * (i + 1) / 10.0)
		e.global_position = e.position
		Input.parse_input_event(e)
		await process_frame
	await press(from + by, false)

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func resident(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if not n.is_queued_for_deletion() and (n.get(&"record") as Dictionary).uid == uid:
			return n as Node2D
	return null

func riders() -> Array:
	return state.get(&"travelling")

func shown() -> Array:
	return card.get(&"_animal_uids")

func tile(uid: String) -> Control:
	return (card.get(&"_tiles") as Array)[shown().find(uid)]

func middle(uid: String) -> Vector2:
	var t: Control = tile(uid)
	return t.get_global_transform() * (t.size / 2.0)

func open_board() -> void:
	if card.visible:
		card.call(&"_close")
	events.emit_signal(&"board_requested")
	await wait(0.4)

## The badge's blue in a tile's top left corner, on the screen.
func badge(uid: String) -> int:
	var seen: Image = await screen()
	var at: Vector2 = tile(uid).get_global_transform() * Vector2(26, 52)
	var n: int = 0
	for y: int in range(int(at.y) - 18, int(at.y) + 18):
		for x: int in range(int(at.x) - 18, int(at.x) + 18):
			var c: Color = seen.get_pixel(clampi(x, 0, seen.get_width() - 1), clampi(y, 0, seen.get_height() - 1))
			if absf(c.r - 0.36) + absf(c.g - 0.63) + absf(c.b - 0.71) < 0.12:
				n += 1
	return n

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "RequestCard": card = c
	check(sanc.call(&"contains", player.position) and sanc.call(&"contains", wagon.position) and wagon.call(&"is_parked") and wagon.call(&"seats") == 3, "at the sanctuary, with the wagon parked there and three seats")
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten", "duckling", "hedgehog", "fox", "owl", "bunny", "kitten", "duckling", "fox"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), wagon.position + Vector2(0, 120))
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(2.5)
	# Everyone ready, nobody riding.
	await open_board()
	check(card.visible and shown().size() == 10 and card.get(&"_sending"), "the board's card lists all ten ready animals, and they can be sent")
	check(float(card.call(&"_row_slack")) > 100.0 and tile(uids[9]).get_global_rect().position.x > card.size.x / 2.0, "ten do not fit: the row is longer than its window (%.0f to slide)" % card.call(&"_row_slack"))
	check(await badge(uids[0]) == 0, "nobody is in the wagon: no badge")
	await shot("b1_ten")
	# A tap sends one; the card stays open.
	await click(middle(uids[1]))
	check(resident(uids[1]).call(&"is_wagon_bound") and card.visible, "a tap on the second: it is on its way to the wagon and the card stays open")
	var t: float = await until(func() -> bool: return riders().has(uids[1]), 8.0)
	check(riders().has(uids[1]) and resident(uids[1]).call(&"is_riding") and resident(uids[1]).get_parent() == wagon, "it takes a seat (%.1f s)" % t)
	await wait(0.2)
	var blue: int = await badge(uids[1])
	check(blue > 150 and await badge(uids[0]) == 0, "on the screen its tile wears the wagon badge and its neighbour's does not (%d pixels)" % blue)
	await shot("b2_one_sent")
	# Two more fill the wagon; a fourth shakes and stays.
	await click(middle(uids[0]))
	await click(middle(uids[2]))
	await click(middle(uids[3]))
	check(float(card.get(&"_shake_left")) > 0.0 and card.get(&"_shake_uid") == uids[3] and not resident(uids[3]).call(&"is_wagon_bound"), "with two more sent every seat is spoken for: a tap on a fourth shakes its tile and sends nobody")
	await until(func() -> bool: return riders().size() == 3, 8.0)
	await wait(1.0)
	check(riders().size() == 3 and not riders().has(uids[3]) and not wagon.call(&"has_free_seat"), "three ride and the wagon is full")
	await click(middle(uids[3]))
	await wait(1.0)
	check(riders().size() == 3 and not resident(uids[3]).call(&"is_riding"), "full: a tap on a fourth still sends nobody")
	# A tap on a rider sends it back to its bed.
	await click(middle(uids[0]))
	await wait(1.5)
	check(riders().size() == 2 and not riders().has(uids[0]) and not resident(uids[0]).call(&"is_riding") and resident(uids[0]).get_parent() != wagon and card.visible, "a tap on a rider: it gets out and goes back to its bed")
	check(await badge(uids[0]) == 0, "and its badge is gone")
	# One in the barn comes out first.
	sanc.call(&"ring_bell", false)
	t = await until(func() -> bool: return resident(uids[5]).call(&"is_inside"), 15.0)
	check(resident(uids[5]).call(&"is_inside") and not resident(uids[1]).call(&"is_inside"), "the bell: those at home are in the barn, the riders stay in the wagon (%.1f s)" % t)
	await drag(card.get(&"_row").get_global_rect().get_center(), Vector2(-260, 0))
	check(float(card.get(&"_row_offset")) > 200.0 and riders().size() == 2, "a finger dragged along the row slides it (%.0f) and sends nobody" % card.get(&"_row_offset"))
	var bound: int = 0
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if n.call(&"is_wagon_bound"): bound += 1
	check(bound == 0, "nobody was sent by the swipe")
	await shot("b3_slid")
	await click(middle(uids[5]))
	check(resident(uids[5]).call(&"is_wagon_bound"), "a tap on one in the barn: it is on its way")
	t = await until(func() -> bool: return riders().has(uids[5]), 15.0)
	check(riders().has(uids[5]) and not resident(uids[5]).call(&"is_inside") and not rec(uids[5]).has("barn"), "it comes out of the barn and takes the seat (%.1f s)" % t)
	# Sent from the barn, with the wagon gone by the time it is out: back to bed.
	await drag(card.get(&"_row").get_global_rect().get_center(), Vector2(400, 0))
	check(float(card.get(&"_row_offset")) == 0.0, "dragged the other way, the row is back at its start")
	await click(middle(uids[1]))
	await wait(1.5)
	check(riders().size() == 2 and not riders().has(uids[1]), "a rider sent back to its bed leaves a seat free")
	await click(middle(uids[6]))
	check(resident(uids[6]).call(&"is_inside") and resident(uids[6]).call(&"is_wagon_bound"), "another in the barn is sent")
	wagon.set(&"driver", player)
	t = await until(func() -> bool: return not resident(uids[6]).call(&"is_wagon_bound") and not resident(uids[6]).get(&"_busy"), 15.0)
	var bed: Vector2 = resident(uids[6]).get(&"_home")
	check(not riders().has(uids[6]) and not resident(uids[6]).call(&"is_inside") and resident(uids[6]).position.distance_to(bed) < 5.0, "the wagon is taken before it is out: it comes out of the barn and goes to its bed (%.1f s)" % t)
	wagon.set(&"driver", null)
	await click(middle(uids[1]))
	await until(func() -> bool: return riders().has(uids[1]), 8.0)
	check(riders().size() == 3, "the wagon back, the first is sent again: three ride")
	sanc.call(&"ring_bell", true)
	await wait(4.0)
	# Opened again: riders first, everyone still listed.
	await open_board()
	var first: Array = shown().slice(0, 3)
	check(shown().size() == 10 and first.has(uids[1]) and first.has(uids[2]) and first.has(uids[5]), "opened again with three in the wagon: all ten are listed, the three riders first")
	check(await badge(uids[5]) > 150 and await badge(shown()[3]) == 0, "the riders wear the badge and the fourth tile does not")
	await shot("b4_riders_first")
	# A bear about: only to look at.
	state.set(&"bear_about", true)
	await open_board()
	check(shown().size() == 10 and not card.get(&"_sending") and tile(uids[0]).get(&"disabled"), "with a bear about the list is the same, and only to look at")
	state.set(&"bear_about", false)
	# From town: only to look at.
	card.call(&"_close")
	var home: Vector2 = player.position
	player.position = island.call(&"cell_to_world", island.get(&"town").get(&"home_door_cell"))
	await wait(0.3)
	await open_board()
	check(not sanc.call(&"contains", player.position) and shown().size() == 10 and not card.get(&"_sending"), "at the town's board, the wagon left at home: all ten listed, riders first, only to look at")
	await click(middle(uids[0]))
	await wait(0.3)
	check(not resident(uids[0]).call(&"is_wagon_bound") and riders().size() == 3, "a tap there sends nobody")
	card.call(&"_close")
	player.position = home
	await wait(0.3)
	# A townsperson's card is as it was.
	var adopter: String = (state.get(&"requests") as Dictionary).keys()[0]
	events.emit_signal(&"adopter_visited", StringName(adopter))
	await wait(0.4)
	check(card.visible and shown().size() == 3 and shown() == riders() and card.get(&"_choosing") and float(card.call(&"_row_slack")) == 0.0, "a townsperson's card shows the three who came in the wagon, to choose from")
	await shot("b5_adopter")
	var pick: String = shown()[0]
	var where: Vector2 = middle(pick)
	await click(where)
	await wait(0.3)
	check(not (card.get(&"_result") as Dictionary).is_empty() and (card.get(&"_undo") as Control).visible, "a tap chooses: the result, with undo")
	await click((card.get(&"_undo") as Control).get_global_rect().get_center())
	await wait(0.3)
	check((card.get(&"_result") as Dictionary).is_empty() and (card.get(&"_tiles") as Array).size() == 3 and riders().size() == 3, "undo: the three tiles are back and nothing changed")
	await click(middle(pick))
	await wait(0.3)
	check(not (card.get(&"_result") as Dictionary).is_empty(), "chosen again")
	await click(where)
	await wait(0.5)
	check(not card.visible and riders().size() == 2 and not riders().has(pick) and resident(pick) == null, "a tap where the row was closes the card and the adoption is made (card showing %s, %d riders)" % [card.visible, riders().size()])
	print("FAILS %d" % fails)
	quit(fails)
