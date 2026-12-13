extends SceneTree
## The drawer of pieces down the right, and folding it. While the furniture
## is moved about the drawer stands at the screen's right edge with the room
## held to the left of it; a tab on its inner edge folds it away and brings
## it back, with the count of pieces waiting on the tab while folded; it
## folds by itself when a piece is picked from it and comes back when that
## piece is placed or let go; a fold by the tab stays until the tab is
## pressed again. On a phone with a cut-out (the safe area's insets, given
## to the game here by hand) the drawer, its tab and the room keep inside
## the safe area on both sides. The same in the room at the sanctuary and in
## the barn. The mini-map steps aside while the drawer is out. Stopping puts
## the room back where it was.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0
var main: Node
var state: Node
var island: Node2D
var room: Node2D
var arrange: Control
var tray: Control
var tab: Control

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

func click(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * pos
		e.global_position = e.position
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

## The room the player is in, on the screen.
func room_seen() -> Rect2:
	var floors: Array = room.get(&"FLOORS")
	return island.get_canvas_transform() * (room.call(&"framed", floors[room.call(&"current_room")]) as Rect2)

func picked() -> StringName:
	return room.get(&"picked")

func stored() -> int:
	return (state.get(&"home_stored") as Array).size()

func first_tile() -> Control:
	return (arrange.get(&"_grid") as Control).get_child(0) as Control

## Reds of the count's disc in a box on the screen.
func reds(box: Rect2) -> int:
	var seen: Image = await screen()
	var n: int = 0
	for y: int in range(int(box.position.y), int(box.end.y)):
		for x: int in range(int(box.position.x), int(box.end.x)):
			var c: Color = seen.get_pixel(clampi(x, 0, seen.get_width() - 1), clampi(y, 0, seen.get_height() - 1))
			if c.r > 0.8 and c.g < 0.5 and c.b < 0.45:
				n += 1
	return n

## Out, by the tab, and everything where it belongs for these insets.
func check_out(where: String, inset: Vector2) -> void:
	var w: float = arrange.size.x
	var seen: Rect2 = room_seen()
	check(tray.visible and absf(tray.global_position.x + tray.size.x - (w - inset.y - 8.0)) <= 1.0 and tray.global_position.x > w / 2.0, "%s: the drawer stands at the right, 8 from the edge it may use (its right side at %.0f of %.0f)" % [where, tray.global_position.x + tray.size.x, w])
	check(tab.visible and absf(tab.global_position.x + tab.size.x - 2.0 - tray.global_position.x) <= 1.0 and tab.global_position.y > tray.global_position.y and tab.global_position.y + tab.size.y < tray.global_position.y + tray.size.y, "%s: its tab is on its inner edge" % where)
	var fits: bool = seen.size.x <= tab.global_position.x - 6.0 - inset.x - 6.0 + 0.5
	if fits:
		check(seen.end.x <= tab.global_position.x - 5.0 and seen.position.x >= inset.x + 5.0, "%s: the room is held to the left of it, clear of the tab and of the left edge (%.0f to %.0f, the tab from %.0f)" % [where, seen.position.x, seen.end.x, tab.global_position.x])
	else:
		check(absf(seen.position.x - inset.x - 6.0) <= 1.5, "%s: the room is wider than the space left (%.0f): it is held as far left as it may go (%.0f), and the drawer covers %.0f of it until folded" % [where, seen.size.x, seen.position.x, seen.end.x - tray.global_position.x])
	var buttons_top: float = (arrange.get(&"_done") as Control).global_position.y
	check(tray.global_position.y + tray.size.y <= buttons_top and tray.global_position.y >= 0.0, "%s: it ends above the round buttons in the corner" % where)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	room = island.get(&"home_room")
	state.set(&"purse", 900)
	state.call(&"buy_home")
	for id: StringName in [&"sofa", &"sofa", &"chair", &"low_shelf"]:
		state.call(&"buy_furniture", id)
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "HomeArrange": arrange = c
	tray = arrange.get(&"_tray")
	tab = arrange.get(&"_tab")
	island.call(&"enter_home", true)
	await wait(1.0)
	var waiting: int = stored()
	check(waiting >= 3, "the town home, with %d pieces waiting" % waiting)
	var before: Rect2 = room_seen()
	check(not tray.visible and not tab.visible, "before the hammer: no drawer and no tab")
	arrange.call(&"open")
	await wait(0.6)
	await shot("d1_out")
	await check_out("the town home", Vector2.ZERO)
	var map: Control = null
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "MiniMap": map = c
	check(map.modulate.a == 0.0, "the mini-map, where the drawer stands, is not drawn while the drawer is out")
	check(room_seen().position.y == before.position.y, "the room has only moved sideways")
	# The tab folds it away and brings it back.
	var held: Rect2 = room_seen()
	await click(center(tab))
	await wait(0.5)
	await shot("d2_folded")
	check(arrange.get(&"folded") and not tray.visible and absf(tab.global_position.x + tab.size.x - 2.0 - arrange.size.x) <= 1.0, "a press on the tab folds it away: only the tab is left, at the screen's edge")
	check(map.modulate.a == 1.0, "folded, the mini-map shows again")
	var badge: int = await reds(Rect2(tab.global_position, Vector2(tab.size.x, 40)))
	check(badge > 150, "folded, the tab wears a red count (%d red pixels)" % badge)
	check(room_seen() == held, "the room stays where it was held, so nothing moves under a finger")
	await click(center(tab))
	await wait(0.5)
	check(not arrange.get(&"folded") and tray.visible and absf(tray.global_position.x - float(arrange.call(&"drawer_left"))) <= 1.0, "a second press brings it back")
	badge = await reds(Rect2(tab.global_position, Vector2(tab.size.x, 40)))
	check(badge == 0, "out, the tab has no count")
	# Picking a piece from it folds it by itself; placing it brings it back.
	await click(center(first_tile()))
	await wait(0.5)
	var piece: StringName = picked()
	check(piece != &"" and arrange.get(&"folded") and not tray.visible, "a piece picked from the drawer (%s): it folds by itself" % piece)
	await shot("d3_picked")
	var spots: Array = room.call(&"spots_for", piece, room.call(&"current_room"))
	var spot: Vector2 = island.get_canvas_transform() * (room.call(&"_spot_middle", piece, spots[spots.size() / 2]) as Vector2)
	await click(spot)
	await wait(0.5)
	check(stored() == waiting - 1 and picked() == &"" and not arrange.get(&"folded") and tray.visible, "placed on a green spot: it is out in the room and the drawer comes back")
	await shot("d4_placed")
	# Let go without placing: the drawer comes back too.
	await click(center(first_tile()))
	await wait(0.4)
	piece = picked()
	var seen: Rect2 = room_seen()
	check(piece != &"" and arrange.get(&"folded"), "another picked: folded again")
	# A tap on the same piece's own frame is not there for one in the drawer: a tap on the wall's frame lets go.
	room.call(&"pick", &"")
	await wait(0.4)
	check(stored() == waiting - 1 and not arrange.get(&"folded") and tray.visible, "let go without placing: nothing placed, and the drawer comes back")
	# A fold by the tab is the player's: picking and placing a piece on the floor leaves it folded.
	await click(center(tab))
	await wait(0.4)
	var on_floor: StringName = &""
	for id: StringName in state.call(&"home_pieces"):
		if not (state.get(&"home_stored") as Array).has(id) and int(room.call(&"_room_of", id)) == int(room.call(&"current_room")):
			on_floor = id
			break
	room.call(&"pick", on_floor)
	await wait(0.3)
	check(arrange.get(&"folded") and picked() == on_floor, "folded by the tab, then a piece on the floor picked (%s): it stays folded" % on_floor)
	room.call(&"pick", &"")
	await wait(0.3)
	check(arrange.get(&"folded") and not tray.visible, "and stays folded when that piece is let go")
	# Where the drawer stood, a tap now reaches the floor's pieces or nothing: no drawer is in the way.
	check(seen.size.x > 0.0 and not tray.visible, "folded, the drawer takes no taps")
	arrange.call(&"close")
	await wait(0.6)
	check(not tray.visible and not tab.visible and room_seen().position.is_equal_approx(before.position), "the tick stops: no drawer, no tab, the room back where it was")
	check(map.modulate.a == 1.0, "and the mini-map is there")
	arrange.call(&"open")
	await wait(0.5)
	check(not arrange.get(&"folded") and tray.visible, "started again: the drawer is out")
	# A phone with a cut-out: 59 in from each side.
	arrange.get_script().set(&"test_insets", Vector2(59, 59))
	await wait(0.6)
	await shot("d5_cutout")
	await check_out("with 59 kept clear at each side", Vector2(59, 59))
	await click(center(tab))
	await wait(0.5)
	check(arrange.get(&"folded") and absf(tab.global_position.x + tab.size.x - 2.0 - (arrange.size.x - 59.0)) <= 1.0, "folded there, the tab stays inside the safe area (its right side at %.0f)" % (tab.global_position.x + tab.size.x - 2.0))
	await shot("d6_cutout_folded")
	arrange.get_script().set(&"test_insets", Vector2(-1, -1))
	arrange.call(&"close")
	await wait(0.4)
	# The room at the sanctuary, and the barn.
	island.call(&"leave_home")
	await wait(0.8)
	island.call(&"enter_sanctuary", true)
	await wait(1.0)
	arrange.call(&"open")
	await wait(0.6)
	await check_out("the room at the sanctuary", Vector2.ZERO)
	await shot("d7_sanctuary_room")
	arrange.call(&"close")
	await wait(0.4)
	island.call(&"enter_barn")
	await wait(1.0)
	check(island.call(&"in_barn"), "in the barn")
	arrange.call(&"open")
	await wait(0.6)
	await check_out("the barn", Vector2.ZERO)
	await shot("d8_barn")
	await click(center(tab))
	await wait(0.5)
	await shot("d9_barn_folded")
	print("FAILS %d" % fails)
	quit(fails)
