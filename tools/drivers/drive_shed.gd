extends SceneTree
# Rendered-run driver for the supply shed. Not part of the game.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0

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

func click(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var e: InputEventMouseButton = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)
		await process_frame
		await process_frame

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var card: Control = find_script(main, "ShedCard")
	var title: Node = find_script(main, "TitleCard")
	if phase == "2":
		check(title != null, "relaunch shows the title card (a save was found)")
		var shed2: Dictionary = state.get(&"shed")
		check(shed2.get(&"wood", 0) == 13 and shed2.get(&"stone", 0) == 4 and shed2.get(&"feather", 0) == 3, "shed contents survive a relaunch: %s" % shed2)
		check(state.call(&"item_count", &"berry") == 2, "berries still in the bag after relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var shed: Node2D = find_script(main, "SupplyShed")
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	check(shed != null and card != null, "shed and card exist")
	for i: int in 12: state.call(&"add_item", &"wood")
	for i: int in 4: state.call(&"add_item", &"stone")
	for i: int in 3: state.call(&"add_item", &"feather")
	for i: int in 2: state.call(&"add_item", &"berry")
	check(state.call(&"slots_used") == 5, "bag starts with 5 slots used")
	# Walk near the shed first so it is on screen.
	player.position = shed.global_position + Vector2(-200, 150)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	await shot("1_shed_in_world")
	var screen: Vector2 = shed.get_viewport().get_canvas_transform() * (shed.global_position + Vector2(0, -44))
	print("shed on screen at ", screen, " player dist ", player.position.distance_to(shed.global_position))
	await click(screen)
	var t: float = 0.0
	while not card.visible and t < 12.0:
		await wait(0.1); t += 0.1
	check(card.visible, "tap on the shed walks over and opens the card (%.1fs)" % t)
	check(player.position.distance_to(shed.global_position) < 110.0, "player is next to the shed: %.0f px" % player.position.distance_to(shed.global_position))
	var held: Dictionary = state.get(&"shed")
	check(held.get(&"wood", 0) == 12 and held.get(&"stone", 0) == 4 and held.get(&"feather", 0) == 3, "materials are in the shed: %s" % held)
	check(state.call(&"slots_used") == 1 and state.call(&"item_count", &"berry") == 2, "only berries left in the bag")
	check(player.get("input_enabled") == false, "player input paused while the card is open")
	await wait(0.3)
	await shot("2_card_with_added")
	# Tap outside the panel closes.
	await click(Vector2(60, 400))
	await wait(0.2)
	check(not card.visible and player.get("input_enabled") == true, "tap outside closes the card and frees the player")
	var before: Vector2 = player.position
	# Second visit with one more wood.
	state.call(&"add_item", &"wood")
	screen = shed.get_viewport().get_canvas_transform() * (shed.global_position + Vector2(0, -44))
	await click(screen)
	t = 0.0
	while not card.visible and t < 6.0:
		await wait(0.1); t += 0.1
	check(card.visible and (state.get(&"shed") as Dictionary).get(&"wood", 0) == 13, "second visit adds to the pile (wood 13)")
	await wait(0.2)
	await shot("3_card_second_visit")
	# Close with the back button.
	var panel: Control = card.get_child(1)
	await click(panel.global_position + Vector2(14 + 44, 10 + 44))
	await wait(0.2)
	check(not card.visible, "back button closes the card")
	# Third visit, empty-handed.
	await click(shed.get_viewport().get_canvas_transform() * (shed.global_position + Vector2(0, -44)))
	t = 0.0
	while not card.visible and t < 6.0:
		await wait(0.1); t += 0.1
	check(card.visible, "an empty-handed visit still shows the card")
	await wait(0.2)
	await shot("4_card_nothing_added")
	await click(Vector2(60, 400))
	await wait(0.2)
	# The shed blocks its cell; walking elsewhere still works.
	await click(Vector2(200, 560))
	await wait(1.5)
	check(player.position.distance_to(before) > 40.0, "player walks again after closing")
	main.call(&"save_game")
	await shot("5_after")
	print("FAILS %d" % fails)
	quit(fails)
