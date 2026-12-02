extends SceneTree
## Animal pals, slice 1: the "keep as a pal" button on a ready animal's card
## (it asks first, with a tick and a cross), the pal space at the sanctuary and its three spots, and that
## pals are saved. PHASE=1 keeps three pals and saves; PHASE=2 loads that
## save and sleeps a night.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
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

func in_group(group: StringName, uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(group):
		if not n.is_queued_for_deletion() and (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func pal_world_rect() -> Rect2:
	var r: Rect2i = sanc.get(&"pal_rect")
	return Rect2(sanc.position + Vector2(r.position * 64), Vector2(r.size * 64))

func with_status(status: StringName) -> Array:
	return state.call(&"animals_with_status", status)

func open_card(uid: String) -> void:
	events.emit_signal(&"animal_card_requested", uid)
	await wait(0.4)

func look_at_pal_space() -> void:
	player.position = pal_world_rect().get_center() + Vector2(0, -120)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

func start() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()

func refind() -> void:
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	card = find_script(main, "AnimalCard")

func _run() -> void:
	await start()
	if phase == "2":
		await phase_two()
	else:
		await phase_one()
	print("FAILS %d" % fails)
	quit(fails)

func phase_one() -> void:
	var pal: Control = card.get(&"_pal")
	var ride: Control = card.get(&"_ride")
	var ok: Control = card.get(&"_ok")
	var bed: Control = card.get(&"_bed")
	var yes: Control = card.get(&"_yes")
	var no: Control = card.get(&"_no")
	# The pal space: on the sanctuary's own ground, walkable, never built on.
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var r: Rect2i = sanc.get(&"pal_rect")
	var origin: Vector2i = sanc.get(&"origin")
	var good: bool = true
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			var cell: Vector2i = Vector2i(x, y)
			good = good and state.call(&"on_land", cell) and island.call(&"is_walkable", origin + cell) and not sanc.call(&"can_build_at", cell)
			good = good and island.call(&"terrain_at", origin + cell) == 8
	check(good, "the pal space is on sanctuary grass, can be walked on and cannot be built on")
	check(state.get(&"PAL_SPOTS") == 3 and state.call(&"pal_spots_free") == 3, "it starts with three free spots")
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten", "fox", "duckling"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
		rec(uid).needs_today = []
		uids.append(uid)
	await wait(1.5)
	# A healing animal has no pal button.
	await open_card(uids[0])
	check(card.visible and not pal.visible and not ride.visible, "a healing animal's card has no pal button")
	await click(center(ok))
	for uid: String in uids:
		rec(uid).status = "ready"
	# A ready one has both buttons, side by side.
	await open_card(uids[0])
	var rects: Array[Rect2] = [pal.get_global_rect(), ride.get_global_rect(), ok.get_global_rect(), bed.get_global_rect()]
	var apart: bool = true
	for i: int in rects.size():
		for j: int in range(i + 1, rects.size()):
			apart = apart and not rects[i].intersects(rects[j])
	var panel: Control = pal.get_parent()
	check(pal.visible and ride.visible and apart and panel.get_global_rect().encloses(rects[0]), "a ready animal's card has the pal button and the ride button, clear of each other")
	await shot("p1_card_ready")
	# The pal button asks first, and nothing has happened yet.
	await click(center(pal))
	await wait(0.2)
	check(card.get(&"_asking") and yes.visible and no.visible and not ok.visible and not pal.visible and not ride.visible and not bed.visible, "the pal button asks 'Adopt ... yourself?' with only a tick and a cross")
	check(rec(uids[0]).status == "ready" and not yes.get_global_rect().intersects(no.get_global_rect()), "nothing is kept yet")
	await shot("p2_card_asking")
	await click(center(no))
	await wait(0.2)
	check(card.visible and not card.get(&"_asking") and pal.visible and ride.visible and ok.visible and bed.visible and rec(uids[0]).status == "ready" and with_status(&"pal").is_empty(), "the cross goes back to the card and keeps nothing")
	await click(center(ok))
	await wait(0.2)
	await open_card(uids[0])
	check(not card.get(&"_asking") and ok.visible, "opened again, the card is not asking")
	# The tick keeps it.
	var bed_cell: Vector2i = state.call(&"bed_of", rec(uids[0]))
	var care: int = state.call(&"animals_in_care")
	await click(center(pal))
	await wait(0.1)
	await click(center(yes))
	await wait(0.2)
	check(rec(uids[0]).status == "pal" and int(rec(uids[0]).pal_spot) == 0 and not card.visible, "the tick keeps it as a pal on the first spot and closes the card")
	check(bed_cell.x >= 0 and state.call(&"sleeper_at", bed_cell) == "" and state.call(&"animals_in_care") == care - 1, "its bed is free and it no longer counts as in care")
	check(in_group(&"resident", uids[0]) == null and in_group(&"pal", uids[0]) != null, "it is a pal in the world, not a resident")
	await wait(6.5)
	var first: Node2D = in_group(&"pal", uids[0])
	check(pal_world_rect().grow(8).has_point(first.position), "it has hopped over to the pal space (at %s)" % first.position)
	check(not with_status(&"ready").has(rec(uids[0])) and with_status(&"ready").size() == 3, "it is not offered for adoption any more")
	# In the wagon, an animal cannot be kept.
	var rider: Node2D = in_group(&"resident", uids[1])
	check(rider.call(&"can_hop_in"), "the wagon is parked with a seat for the next one")
	rider.call(&"toggle_ride")
	await wait(5.0)
	check(rider.call(&"is_riding"), "the second animal is in the wagon")
	await open_card(uids[1])
	await click(center(pal))
	await wait(0.2)
	check(card.visible and not card.get(&"_asking") and rec(uids[1]).status == "ready" and not state.call(&"keep_as_pal", uids[1]), "aboard the wagon the pal button is greyed and does nothing")
	await shot("p3_card_riding")
	await click(center(ride))
	await wait(5.0)
	check(not rider.call(&"is_riding"), "it gets out again")
	# The second and third fill the space.
	for i: int in [1, 2]:
		await open_card(uids[i])
		await click(center(pal))
		await wait(0.1)
		await click(center(yes))
		await wait(0.2)
		check(rec(uids[i]).status == "pal" and int(rec(uids[i]).pal_spot) == i, "animal %d is kept on spot %d" % [i + 1, i + 1])
	await wait(6.5)
	# Full: the fourth cannot be kept.
	check(state.call(&"pal_spots_free") == 0, "the pal space is full")
	await open_card(uids[3])
	await click(center(pal))
	await wait(0.2)
	check(card.visible and not card.get(&"_asking") and rec(uids[3]).status == "ready" and not state.call(&"keep_as_pal", uids[3]), "with three pals the button is greyed and a fourth stays ready for a home")
	await shot("p4_card_full")
	await click(center(ok))
	await wait(0.2)
	# Tapping a pal says hello and opens a card with nothing to press but OK.
	await look_at_pal_space()
	await shot("p5_pal_space")
	var second: Node2D = in_group(&"pal", uids[1])
	second.call(&"interact", player)
	await wait(1.0)
	check(card.visible and (card.get(&"_who") as Dictionary).uid == uids[1] and not pal.visible and not ride.visible and not bed.visible, "tapping a pal opens its card, with no ride, bed or pal button")
	await shot("p6_card_pal")
	await click(center(ok))
	await wait(0.2)
	main.call(&"save_game")
	check(true, "saved")

func phase_two() -> void:
	# A save was found, so the title card is up: tap "carry on".
	var title: Node = find_script(main, "TitleCard")
	check(title != null, "relaunch found the save")
	await shot("p7_title")
	await click(center(title.get(&"_continue")))
	await wait(0.4)
	var pals: Array = with_status(&"pal")
	check(pals.size() == 3, "the save brings back three pals (%d)" % pals.size())
	var spots: Array[int] = []
	var placed: bool = true
	for record: Dictionary in pals:
		spots.append(int(record.pal_spot))
		var node: Node2D = in_group(&"pal", record.uid)
		placed = placed and node != null and pal_world_rect().grow(8).has_point(node.position) and in_group(&"resident", record.uid) == null
	spots.sort()
	check(spots == [0, 1, 2] and placed, "each is in the pal space on its own spot, and none is a resident")
	check(with_status(&"ready").size() == 1 and main.get_tree().get_nodes_in_group(&"resident").size() == 1, "the fourth animal is still in care, ready for a home")
	check(state.call(&"pal_spots_free") == 0, "the pal space is still full")
	await look_at_pal_space()
	await shot("p7_loaded")
	# A night's sleep: the island is rebuilt and the pals are still there.
	var sleep: Control = find_script(main, "SleepCard")
	var go: Control = sleep.get(&"_go")
	var day: int = state.get(&"day")
	events.emit_signal(&"sleep_requested")
	await wait(1.0)
	check(sleep.get(&"_rows").get_child_count() == 1, "the bedtime card lists only the animal in care, not the pals")
	var old_sanctuary: int = sanc.get_instance_id()
	await click(go.get_global_rect().get_center())
	await wait(1.0)
	await click(go.get_global_rect().get_center())
	await wait(3.0)
	refind()
	check(not sleep.visible and sanc.get_instance_id() != old_sanctuary, "the morning has started and the island was rebuilt")
	var after: int = 0
	for record: Dictionary in with_status(&"pal"):
		if in_group(&"pal", record.uid) != null:
			after += 1
	check(state.get(&"day") == day + 1 and after == 3 and main.get_tree().get_nodes_in_group(&"pal").size() == 3, "after a night's sleep the three pals are in their space")
	await look_at_pal_space()
	await shot("p8_morning")
