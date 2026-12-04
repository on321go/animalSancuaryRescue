extends SceneTree
## Animal pals, slice 5: the pet and treat buttons on a pal's card, what makes
## a pal happy for the day and how that shows, that a berry is never wasted,
## and that it works on an outing. PHASE=1 ends with three happy pals, saved;
## PHASE=2 loads that, then sleeps a night and finds them their usual selves.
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

## Walk up to a pal and say hello, as a tap on it does, and wait for its card.
func open_card(uid: String) -> void:
	player.call(&"approach", pal_of(uid))
	var t: float = 0.0
	while not card.visible and t < 10.0:
		await wait(0.1)
		t += 0.1
	await wait(0.5)

func happy(uid: String) -> bool:
	return state.call(&"pal_is_happy", rec(uid))

func hearts_on(node: Node) -> int:
	var count: int = 0
	for child: Node in node.get_children():
		var sc: Script = child.get_script()
		if sc and sc.get_global_name() == "Emote":
			count += 1
	return count

## The most hearts over one pal at once during the next `seconds`.
func most_hearts(uid: String, seconds: float) -> int:
	var most: int = 0
	var t: float = 0.0
	while t < seconds:
		await wait(0.05)
		t += 0.05
		most = maxi(most, hearts_on(pal_of(uid)))
	return most

func beside_hand(uid: String) -> bool:
	var d: Vector2 = pal_of(uid).position - player.position
	return absf(d.x) > 40.0 and absf(d.x) < 80.0 and absf(d.y) < 20.0

func pose() -> StringName:
	return (player.get(&"visual") as Node).get(&"_pose")

func bounce(uid: String) -> float:
	return (pal_of(uid).get(&"visual") as Node).get(&"_bounce")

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
	var pet: Control = card.get(&"_pet")
	var treat: Control = card.get(&"_treat")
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
	# A ready animal that is not a pal has neither button.
	events.emit_signal(&"animal_card_requested", uids[0])
	await wait(0.5)
	check(card.visible and not pet.visible and not treat.visible, "an animal in care has no pet or treat button on its card")
	await click(center(ok))
	for uid: String in uids:
		check(state.call(&"keep_as_pal", uid), "kept a pal")
	await wait(7.0)
	state.set(&"berries", 0)
	var day: int = state.get(&"day")
	check(not happy(uids[0]) and not happy(uids[1]) and not happy(uids[2]) and bounce(uids[0]) == 1.0, "a new pal is its usual self")
	# The card.
	await open_card(uids[0])
	var panel: Control = pet.get_parent()
	var rects: Array[Rect2] = [treat.get_global_rect(), pet.get_global_rect(), along.get_global_rect(), ok.get_global_rect()]
	var clear: bool = true
	for i: int in rects.size():
		clear = clear and panel.get_global_rect().encloses(rects[i])
		for j: int in range(i + 1, rects.size()):
			clear = clear and not rects[i].intersects(rects[j])
	var stood: Vector2 = pal_of(uids[0]).position
	await wait(6.0)
	check(pal_of(uids[0]).position == stood and cells_from_player(pal_of(uids[0])) <= 2.0, "while its card is open the pal stays put beside the player")
	check(card.visible and pet.visible and treat.visible and along.visible and clear, "a pal's card has a pet and a treat button beside come-along and the tick, none overlapping, all inside the card")
	await shot("c1_card_usual")
	# No berries: the treat button does nothing.
	await click(center(treat))
	await wait(0.3)
	check(card.visible and not happy(uids[0]) and state.get(&"berries") == 0, "with no berries the treat button does nothing")
	# Pet.
	await click(center(pet))
	await wait(0.25)
	check(not card.visible and happy(uids[0]) and int(rec(uids[0]).pal_happy_day) == day, "petting closes the card and makes the pal happy today")
	check(pose() == &"reach" and pal_of(uids[0]).get(&"_caring") == true, "the player reaches out")
	var burst: int = await most_hearts(uids[0], 0.9)
	await shot("c2_petting")
	check(burst >= 4 and beside_hand(uids[0]), "the pal steps up to the hand and a burst of hearts comes up (%d at once)" % burst)
	await wait(2.0)
	check(pal_of(uids[0]).get(&"_caring") == false and pal_of(uids[0]).get(&"_busy") == false and pose() == &"", "then both are back to normal")
	check(bounce(uids[0]) > 1.0 and bounce(uids[1]) == 1.0, "the happy pal has a bouncier hop, the others the usual one")
	check(not happy(uids[1]) and not happy(uids[2]), "petting one pal does nothing for the others")
	# Pet again: hearts, nothing else.
	await open_card(uids[0])
	await shot("c3_card_happy")
	await click(center(pet))
	burst = await most_hearts(uids[0], 1.0)
	check(not card.visible and burst >= 1 and int(rec(uids[0]).pal_happy_day) == day, "petting it again still gives hearts (%d)" % burst)
	await wait(1.5)
	# Hanging back, a pal is left alone.
	pal_of(uids[2]).set(&"_hanging", true)
	pal_of(uids[2]).call(&"pet")
	check(not happy(uids[2]) and pal_of(uids[2]).call(&"give_treat") == false, "a pal hanging back cannot be petted or fed")
	pal_of(uids[2]).set(&"_hanging", false)
	# Treat.
	state.set(&"berries", 3)
	await open_card(uids[1])
	await click(center(treat))
	await wait(0.3)
	check(not card.visible and happy(uids[1]) and state.get(&"berries") == 2, "a treat takes one berry and makes the pal happy")
	check(pose() == &"offer_berry", "the player holds a berry out")
	await wait(0.6)
	check((pal_of(uids[1]).get(&"visual") as Node).get(&"_animation") == &"eat" and beside_hand(uids[1]) and pose() == &"offer_berry", "the pal steps up to the hand and eats it")
	await shot("c4_treat")
	burst = await most_hearts(uids[1], 1.6)
	await shot("c5_treat_hearts")
	check(burst >= 4, "then a burst of hearts (%d at once)" % burst)
	await wait(2.0)
	check(pose() == &"" and pal_of(uids[1]).get(&"_busy") == false, "and back to normal")
	# Already happy: no berry can be wasted.
	await open_card(uids[1])
	await click(center(treat))
	await wait(0.3)
	check(card.visible and state.get(&"berries") == 2, "a pal that is already happy takes no berry: the treat button does nothing")
	await shot("c6_card_treat_greyed")
	await click(center(ok))
	await wait(0.3)
	# Hearts now and then from the happy ones only.
	var seen: Dictionary = {uids[0]: 0, uids[1]: 0, uids[2]: 0}
	var t: float = 0.0
	while t < 13.0:
		await wait(0.2)
		t += 0.2
		for uid: String in uids:
			seen[uid] = maxi(seen[uid], hearts_on(pal_of(uid)))
	check(seen[uids[0]] >= 1 and seen[uids[1]] >= 1 and seen[uids[2]] == 0, "over 13 seconds the two happy pals each let a heart go and the third does not")
	# On an outing too.
	pal_of(uids[2]).call(&"set_along", true)
	events.emit_signal(&"fast_travel_requested", &"meadow")
	await wait(1.0)
	check(player.position.distance_to(sanc.position) > 3000.0 and cells_from_player(pal_of(uids[2])) <= 2.6, "the third pal has come to the meadow")
	await open_card(uids[2])
	check(card.visible and pet.visible and treat.visible, "its card has both buttons out here too")
	await click(center(treat))
	await wait(0.7)
	check(happy(uids[2]) and state.get(&"berries") == 1 and pose() == &"offer_berry" and beside_hand(uids[2]), "and a treat works on an outing")
	await shot("c7_treat_outing")
	await wait(3.0)
	# Happy, it still follows, with the springier hop.
	player.call(&"move_to", player.position + Vector2(64 * 6, 0))
	await wait(1.2)
	check((pal_of(uids[2]).get(&"visual") as Node).get(&"_animation") == &"hop" and bounce(uids[2]) > 1.0, "happy, it trots after the player with the bouncier hop")
	await wait(3.0)
	check(cells_from_player(pal_of(uids[2])) <= 2.6, "and ends beside the player as before")
	main.call(&"save_game")
	check(true, "saved")

func phase_two() -> void:
	var title: Node = find_script(main, "TitleCard")
	await click(center(title.get(&"_continue")))
	await wait(1.5)
	var day: int = state.get(&"day")
	var berries: int = state.get(&"berries")
	var pals: Array = state.call(&"animals_with_status", &"pal")
	var all_happy: bool = pals.size() == 3
	for record: Dictionary in pals:
		all_happy = all_happy and happy(record.uid) and bounce(record.uid) > 1.0
	check(all_happy and berries == 1, "the save brings back three happy pals and the one berry left")
	var sleep: Control = find_script(main, "SleepCard")
	var go: Control = sleep.get(&"_go")
	events.emit_signal(&"sleep_requested")
	await wait(1.0)
	await click(go.get_global_rect().get_center())
	await wait(1.0)
	await click(go.get_global_rect().get_center())
	await wait(3.5)
	refind()
	pals = state.call(&"animals_with_status", &"pal")
	var usual: bool = pals.size() == 3
	var along: int = 0
	for record: Dictionary in pals:
		usual = usual and not happy(record.uid) and bounce(record.uid) == 1.0 and pal_of(record.uid) != null
		if record.get("pal_along", false):
			along += 1
	check(state.get(&"day") == day + 1 and usual, "next morning all three are their usual selves")
	check(along == 1 and state.get(&"berries") == berries and state.call(&"pal_spots_free") == 0, "nothing else changed overnight: still three pals, the same one along, the same berries")
	var seen: int = 0
	var t: float = 0.0
	while t < 13.0:
		await wait(0.2)
		t += 0.2
		for record: Dictionary in pals:
			seen = maxi(seen, hearts_on(pal_of(record.uid)))
	check(seen == 0, "and no hearts from pals that were not petted today")
	# Skipped a day, then petted: happy again, nothing held against it.
	var uid: String = pals[0].uid
	await open_card(uid)
	await shot("c8_card_next_day")
	await click(center(card.get(&"_pet")))
	await wait(0.3)
	check(happy(uid) and bounce(uid) > 1.0, "a pet the next day makes it happy again")
