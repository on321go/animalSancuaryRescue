extends SceneTree
## Undo a wrong adoption: choosing an animal on an adopter's card only shows
## the result; the undo button takes it back with nothing changed, and the
## tick or a tap anywhere else closes the card and makes the adoption real.
## PHASE=1 ends with one result still showing; PHASE=2 checks it never happened.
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
var wagon: Node2D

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

func cells_from_player(node: Node2D) -> float:
	return node.position.distance_to(player.position) / 64.0

func on_ground(node: Node2D) -> bool:
	return island.call(&"is_walkable", island.call(&"world_to_cell", node.position))

func refind() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	card = find_script(main, "AnimalCard")

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func item_button(id: StringName) -> Control:
	for b: Control in build.get(&"_items"):
		if (b.get(&"data") as Resource).get(&"id") == id:
			return b
	return null

var build: Control

func count_script(node: Node, cls: String) -> int:
	var sc: Script = node.get_script()
	var n: int = 1 if sc and sc.get_global_name() == cls else 0
	for c: Node in node.get_children():
		n += count_script(c, cls)
	return n

func yard_pets() -> int:
	return count_script(main, "YardPet")

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	var ids: Array = state.get(&"ADOPTER_IDS")
	if phase == "2":
		var left: Array = state.call(&"animals_with_status", &"ready")
		var gone: Array = state.call(&"animals_with_status", &"adopted")
		check(left.size() == 1 and gone.size() == 2, "after a relaunch two are adopted and the one whose result was still showing is not (%d, %d)" % [gone.size(), left.size()])
		var kept: int = int(FileAccess.get_file_as_string(out + "/tokens.txt"))
		check(state.get(&"tokens") == kept, "its tokens were never added (%d)" % kept)
		check((state.get(&"requests") as Dictionary).has(ids[2]), "and that townsperson is still wishing")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var req_card: Control = find_script(main, "RequestCard")
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten", "duckling"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), wagon.position + Vector2(0, 120))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(5.0)
	var residents: Dictionary = {}
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		residents[(n.get(&"record") as Dictionary).uid] = n
	for uid: String in uids:
		(residents[uid] as Node).call(&"toggle_ride")
		await wait(0.3)
	await wait(5.0)
	check((state.get(&"travelling") as Array).size() == 3, "three ready animals ride in the wagon")
	var requests: Dictionary = state.get(&"requests")
	for id: String in ids:
		if not requests.has(id):
			state.call(&"_post_request", id)
	var wishes_before: String = var_to_str(requests[ids[0]].wishes)
	var revealed_before: String = var_to_str(rec(uids[0]).revealed)
	var tokens_before: int = state.get(&"tokens")
	# Give the first animal: the result shows, but nothing has happened yet.
	events.emit_signal(&"adopter_visited", StringName(ids[0]))
	await wait(0.5)
	var tiles: Array = req_card.get(&"_tiles")
	var first_uid: String = (req_card.get(&"_animal_uids") as Array)[0]
	var second_uid: String = (req_card.get(&"_animal_uids") as Array)[1]
	var third_uid: String = (req_card.get(&"_animal_uids") as Array)[2]
	revealed_before = var_to_str(rec(first_uid).revealed)
	await shot("u1_choosing")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.5)
	var undo: Control = req_card.get(&"_undo")
	var keep: Control = req_card.get(&"_keep")
	var back: Control = req_card.get(&"_back")
	var panel: Control = req_card.get(&"_panel")
	check(not (req_card.get(&"_result") as Dictionary).is_empty() and undo.visible and keep.visible and not back.visible, "choosing an animal shows the result with an undo button and a tick, and no back button")
	check(panel.get_global_rect().encloses(undo.get_global_rect()) and panel.get_global_rect().encloses(keep.get_global_rect()), "both buttons are inside the card")
	check(rec(first_uid).status == "ready" and state.get(&"tokens") == tokens_before and requests.has(ids[0]) and (state.get(&"travelling") as Array).size() == 3, "while the result shows, nothing has changed yet")
	await shot("u2_result_with_undo")
	await click(center(undo))
	await wait(0.4)
	tiles = req_card.get(&"_tiles")
	check(req_card.visible and (req_card.get(&"_result") as Dictionary).is_empty() and tiles.size() == 3 and back.visible and not undo.visible, "undo goes back to choosing, with all three animals there")
	check(rec(first_uid).status == "ready" and state.get(&"tokens") == tokens_before and (state.get(&"travelling") as Array).has(first_uid), "the animal is still ready and in the wagon, and no tokens were kept")
	check(var_to_str(requests[ids[0]].wishes) == wishes_before, "the townsperson has the same wishes")
	check(var_to_str(rec(first_uid).revealed) == revealed_before, "its hidden traits are still hidden")
	check((residents[first_uid] as Node).get_parent() == wagon and is_instance_valid(residents[first_uid]), "it never left its seat")
	check(yard_pets() == 0, "no pet turned up in a yard")
	await shot("u3_after_undo")
	# Undo twice more to be sure it can be done over and over.
	for i: int in 2:
		await click((tiles[0] as Control).get_global_rect().get_center())
		await wait(0.3)
		await click(center(undo))
		await wait(0.3)
		tiles = req_card.get(&"_tiles")
	check(rec(first_uid).status == "ready" and state.get(&"tokens") == tokens_before and tiles.size() == 3, "giving and undoing again and again changes nothing")
	# Give the second and press the tick: now it is real.
	await click((tiles[1] as Control).get_global_rect().get_center())
	await wait(0.4)
	var worth: int = int((req_card.get(&"_result") as Dictionary).tokens)
	await click(center(keep))
	await wait(0.5)
	check(not req_card.visible and rec(second_uid).status == "adopted" and rec(second_uid).adopter_id == ids[0], "the tick closes the card and the second animal is adopted")
	check(state.get(&"tokens") == tokens_before + worth and not requests.has(ids[0]) and (state.get(&"travelling") as Array).size() == 2, "its tokens arrive, the wish is gone and its seat is free (+%d)" % worth)
	check(rec(first_uid).status == "ready" and not is_instance_valid(residents[second_uid]) and yard_pets() == 1, "the first animal is still ready; the second has left the wagon for a yard in town")
	check(player.get(&"input_enabled"), "and the player can move again")
	# A tap anywhere else on the result also makes it real, as before.
	events.emit_signal(&"adopter_visited", StringName(ids[1]))
	await wait(0.5)
	tiles = req_card.get(&"_tiles")
	var at: int = (req_card.get(&"_animal_uids") as Array).find(third_uid)
	await click((tiles[at] as Control).get_global_rect().get_center())
	await wait(0.4)
	check(rec(third_uid).status == "ready", "the third is not adopted while its result shows")
	await click(Vector2(40, 700))
	await wait(0.5)
	check(not req_card.visible and rec(third_uid).status == "adopted", "a tap off the card closes it and the third is adopted")
	# Leave a result showing and stop: it must not have happened.
	events.emit_signal(&"adopter_visited", StringName(ids[2]))
	await wait(0.5)
	tiles = req_card.get(&"_tiles")
	check(tiles.size() == 1, "one animal is left to give")
	await click((tiles[0] as Control).get_global_rect().get_center())
	await wait(0.4)
	check(not (req_card.get(&"_result") as Dictionary).is_empty() and rec(first_uid).status == "ready", "its result is showing and it is not adopted")
	main.call(&"save_game")
	var note: FileAccess = FileAccess.open(out + "/tokens.txt", FileAccess.WRITE)
	note.store_string(str(state.get(&"tokens")))
	note.close()
	print("FAILS %d" % fails)
	quit(fails)
