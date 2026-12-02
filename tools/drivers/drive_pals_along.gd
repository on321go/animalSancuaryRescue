extends SceneTree
## Animal pals, slice 2: the come-along button on a pal's card, pals trotting
## after the player on foot, turning up again after a sign, and being sent
## home. PHASE=1 ends with two pals along and one at home, saved; PHASE=2
## loads that and sleeps a night.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var island: Node2D
var sanc: Node2D
var player: Node2D
var card: Control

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

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func pal_of(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"pal"):
		if not n.is_queued_for_deletion() and (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func pal_world_rect() -> Rect2:
	var r: Rect2i = sanc.get(&"pal_rect")
	return Rect2(sanc.position + Vector2(r.position * 64), Vector2(r.size * 64))

func cells_from_player(node: Node2D) -> float:
	return node.position.distance_to(player.position) / 64.0

func on_ground(node: Node2D) -> bool:
	return island.call(&"is_walkable", island.call(&"world_to_cell", node.position))

func refind() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	card = find_script(main, "AnimalCard")

## Open a pal's card by saying hello, then press its come-along button.
func toggle_along(uid: String) -> void:
	pal_of(uid).call(&"interact", player)
	await wait(1.0)
	await click(center(card.get(&"_along")))
	await wait(0.3)

## Walk the player to a cell and watch the pals on the way: true if every
## pal that is along stayed on ground that can be walked on.
func walk_watching(cell: Vector2i, uids: Array[String], seconds: float) -> bool:
	var good: bool = true
	player.call(&"move_to", island.call(&"cell_to_world", cell))
	var t: float = 0.0
	while t < seconds:
		await wait(0.1)
		t += 0.1
		for uid: String in uids:
			good = good and on_ground(pal_of(uid))
	return good

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	if phase == "2":
		await phase_two()
	else:
		await phase_one()
	print("FAILS %d" % fails)
	quit(fails)

func phase_one() -> void:
	var along: Control = card.get(&"_along")
	var ok: Control = card.get(&"_ok")
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten", "fox"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(0.5)
	for uid: String in uids:
		check(state.call(&"keep_as_pal", uid), "kept a pal")
	await wait(7.0)
	# The card of a pal at home.
	pal_of(uids[0]).call(&"interact", player)
	await wait(1.0)
	var panel: Control = along.get_parent()
	check(card.visible and along.visible and not (card.get(&"_ride") as Control).visible and not (card.get(&"_pal") as Control).visible and not (card.get(&"_bed") as Control).visible, "a pal's card has the come-along button and no ride, pal or bed button")
	check(panel.get_global_rect().encloses(along.get_global_rect()) and not along.get_global_rect().intersects(ok.get_global_rect()), "it sits beside the tick, inside the card")
	await shot("a1_card_home")
	await click(center(along))
	await wait(0.3)
	check(not card.visible and rec(uids[0]).get("pal_along", false) == true and pal_of(uids[0]).get(&"mode") == 1, "pressing it closes the card and the pal is coming along")
	check(state.call(&"pals_along") == 1 and pal_of(uids[1]).get(&"mode") == 0, "the others stay home")
	# It trots after the player and stops when they stop.
	var origin: Vector2i = sanc.get(&"origin")
	var one: Array[String] = [uids[0]]
	var grounded: bool = await walk_watching(origin + Vector2i(4, 9), one, 6.0)
	var first: Node2D = pal_of(uids[0])
	check(not pal_world_rect().has_point(first.position) and cells_from_player(first) <= 2.6, "walking off, the pal follows and ends beside the player (%.1f cells)" % cells_from_player(first))
	check(grounded, "it kept to ground that can be walked on")
	var was: Vector2 = first.position
	await wait(1.0)
	check(first.position.is_equal_approx(was), "it stands still while the player stands still")
	check(pal_world_rect().grow(8).has_point(pal_of(uids[1]).position) and pal_world_rect().grow(8).has_point(pal_of(uids[2]).position), "the two at home are still in the pal space")
	# All three along, each in its own place.
	player.call(&"move_to", pal_world_rect().get_center() + Vector2(0, -90))
	await wait(6.0)
	await toggle_along(uids[1])
	await toggle_along(uids[2])
	check(state.call(&"pals_along") == 3, "all three can come along")
	grounded = await walk_watching(origin + Vector2i(10, 12), uids, 5.0)
	grounded = (await walk_watching(origin + Vector2i(2, 5), uids, 8.0)) and grounded
	await wait(1.0)
	var near: bool = true
	var apart: bool = true
	for i: int in 3:
		near = near and cells_from_player(pal_of(uids[i])) <= 2.6
		for j: int in range(i + 1, 3):
			apart = apart and pal_of(uids[i]).position.distance_to(pal_of(uids[j]).position) > 40.0
	check(near and apart and grounded, "round a corner and over the road, all three end beside the player, each in its own place")
	await shot("a2_three_along")
	# The card of a pal that is along offers the way home.
	pal_of(uids[1]).call(&"interact", player)
	await wait(1.0)
	check(card.visible and along.visible, "a pal that is along still has its card")
	await shot("a3_card_along")
	await click(center(ok))
	await wait(0.3)
	check(rec(uids[1]).pal_along == true, "the tick just closes it")
	# A sign: the pals turn up beside the player at the other end.
	events.emit_signal(&"fast_travel_requested", &"meadow")
	await wait(1.2)
	near = true
	for uid: String in uids:
		near = near and cells_from_player(pal_of(uid)) <= 2.6 and on_ground(pal_of(uid))
	check(player.position.distance_to(sanc.position) > 3000.0 and near, "after a sign to the meadow the three are beside the player again")
	await shot("a4_meadow")
	# Sent home from far away: it trots off and is on its cushion.
	await toggle_along(uids[2])
	await wait(1.5)
	check(rec(uids[2]).pal_along == false and pal_of(uids[2]).get(&"mode") == 0 and pal_world_rect().grow(8).has_point(pal_of(uids[2]).position) and pal_of(uids[2]).modulate.a == 1.0, "sent home from the meadow, the third is back in the pal space")
	check(cells_from_player(pal_of(uids[0])) <= 2.6 and cells_from_player(pal_of(uids[1])) <= 2.6, "the other two stay with the player")
	# Driving: get in, drive, get out; the pals are there.
	var wagon: Node2D = main.get_tree().get_first_node_in_group(&"wagon")
	player.call(&"enter_vehicle", wagon)
	player.call(&"move_to", island.call(&"cell_to_world", Vector2i(100, 84)))
	await wait(5.0)
	check(player.call(&"is_driving") and wagon.position.distance_to(island.call(&"cell_to_world", Vector2i(84, 80))) > 300.0, "the wagon has driven off")
	player.call(&"exit_vehicle")
	await wait(3.0)
	check(cells_from_player(pal_of(uids[0])) <= 2.6 and cells_from_player(pal_of(uids[1])) <= 2.6, "out of the wagon, the two pals are beside the player")
	# Sent home from close by: it walks there.
	events.emit_signal(&"fast_travel_requested", &"home")
	await wait(1.2)
	await toggle_along(uids[1])
	check(pal_of(uids[1]).get(&"mode") == 2, "sent home from the sanctuary road, it sets off on foot")
	await wait(8.0)
	check(pal_of(uids[1]).get(&"mode") == 0 and pal_world_rect().grow(8).has_point(pal_of(uids[1]).position), "and arrives in the pal space")
	await toggle_along(uids[1])
	check(rec(uids[1]).pal_along == true, "and can be asked along again")
	main.call(&"save_game")
	check(true, "saved")

func phase_two() -> void:
	var title: Node = find_script(main, "TitleCard")
	await click(center(title.get(&"_continue")))
	await wait(1.5)
	var along: int = 0
	var beside: int = 0
	var home: int = 0
	for record: Dictionary in state.call(&"animals_with_status", &"pal"):
		var node: Node2D = pal_of(record.uid)
		if record.get("pal_along", false):
			along += 1
			if node.get(&"mode") == 1 and cells_from_player(node) <= 2.6:
				beside += 1
		elif pal_world_rect().grow(8).has_point(node.position):
			home += 1
	check(along == 2 and beside == 2 and home == 1, "the save brings back two pals beside the player and one at home (%d %d %d)" % [along, beside, home])
	await shot("a5_loaded")
	var sleep: Control = find_script(main, "SleepCard")
	var go: Control = sleep.get(&"_go")
	events.emit_signal(&"sleep_requested")
	await wait(1.0)
	await click(go.get_global_rect().get_center())
	await wait(1.0)
	await click(go.get_global_rect().get_center())
	await wait(3.5)
	refind()
	beside = 0
	home = 0
	for record: Dictionary in state.call(&"animals_with_status", &"pal"):
		var node: Node2D = pal_of(record.uid)
		if record.get("pal_along", false) and cells_from_player(node) <= 2.6 and on_ground(node):
			beside += 1
		elif not record.get("pal_along", false) and pal_world_rect().grow(8).has_point(node.position):
			home += 1
	check(not sleep.visible and beside == 2 and home == 1, "after a night's sleep the two are beside the player and the third at home (%d %d)" % [beside, home])
	await shot("a6_morning")
