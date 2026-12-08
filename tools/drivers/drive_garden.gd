extends SceneTree
## Garden beds and the carrot stock. Before the farm opens: carrots are
## endless, with no count, and the bed's plan is not sold. As the farm opens:
## a stock of 30, the count on the carrot button, the plan in the shop for 5
## Heart Tokens. A bed costs 2 wood, stands on one cell and blocks it; six
## and no more. A tap plants an empty bed; it is ready the next morning; a
## tap then adds 5 to the stock and the bed is planted again. The stock holds
## 60 at most (a full one leaves the bed ready) and never falls below 3. A
## bed moved keeps its crop. An older save whose farm is open gets 30.
## PHASE=2: the stock, the beds and what grows in them are saved.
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

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func beds() -> Array[Node2D]:
	var found: Array[Node2D] = []
	_beds(main, found)
	return found

func _beds(node: Node, found: Array[Node2D]) -> void:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == "GardenBed" and not node.get_parent().is_queued_for_deletion():
		found.append(node as Node2D)
	for c: Node in node.get_children():
		_beds(c, found)

func bed_at(cell: Vector2i) -> Node2D:
	for bed: Node2D in beds():
		if bed.get(&"cell") == cell:
			return bed
	return null

func bed_state(cell: Vector2i) -> StringName:
	return state.call(&"bed_state", cell)

## Tap a bed and give the player time to walk up to it.
func tap_bed(cell: Vector2i) -> void:
	var bed: Node2D = bed_at(cell)
	await click(bed.get_viewport().get_canvas_transform() * (bed.global_position + (bed.get(&"pick_offset") as Vector2)))
	await wait(3.0)

func treat_button() -> Control:
	for b: Control in (find_script(main, "ActionBar").get(&"_buttons") as Array):
		if b.get(&"action") == 1:
			return b
	return null

func next_morning() -> void:
	state.set(&"day", int(state.get(&"day")) + 1)
	events.emit_signal(&"day_ended", state.get(&"day"))
	await wait(0.3)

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
	var grid: AStarGrid2D = island.get(&"grid")
	var origin: Vector2i = sanc.get(&"origin")
	var BED: StringName = state.get(&"GARDEN_BED")
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		check(state.get(&"carrots") == 3, "the stock is as it was saved (%d)" % state.get(&"carrots"))
		check(state.call(&"garden_beds") == 5 and beds().size() == 5, "five beds stand again (%d)" % beds().size())
		var states: Dictionary = {}
		for bed: Node2D in beds():
			states[bed_state(bed.get(&"cell"))] = states.get(bed_state(bed.get(&"cell")), 0) + 1
			check(grid.is_point_solid(origin + (bed.get(&"cell") as Vector2i)), "a bed blocks its cell after a relaunch")
		check(states.get(&"planted", 0) == 2 and states.get(&"empty", 0) == 3, "two planted and three empty, as saved: %s" % str(states))
		await click(center(title.get(&"_continue")))
		await wait(0.4)
		await next_morning()
		check(states.get(&"planted", 0) == 2 and bed_state(saved_cell()) == &"ready", "a planted bed from the save is ready the next morning")
		await shot("g9_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var party: Control = hud_card("BuyCelebration")
	var shop: Control = find_script(main, "ShopCard")
	var data: Resource = state.call(&"buildable_by_id", BED)
	check(data != null and data.get(&"cost_tokens") == 5 and data.get(&"cost_materials") == {&"wood": 2} and data.get(&"blocks"), "the garden bed: a plan for 5 Heart Tokens, 2 wood to build, and it blocks")
	# Before the farm opens.
	check(state.get(&"carrots") == -1 and not state.call(&"farm_open"), "a new game has endless carrots and no farm")
	state.call(&"use_carrot")
	check(state.get(&"carrots") == -1, "a carrot used while they are endless counts nothing")
	state.set(&"tokens", 4)
	check(not state.call(&"plan_on_sale", BED) and not state.call(&"buy_plan", BED), "the bed's plan is not sold before the farm opens")
	shop.call(&"open")
	await wait(0.2)
	check(not (shop.get(&"_shelf") as Array).has(BED), "and is not on the shop's shelf")
	var rows_before: int = (shop.get(&"_shelf") as Array).size()
	shop.call(&"close")
	var home: Vector2 = player.position
	player.position = home + Vector2(-64 * 30, 0)
	await wait(0.3)
	check(treat_button().get(&"count") == -1, "the carrot button shows no count")
	player.position = home
	await wait(0.2)
	# The farm opens with the tenth home.
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	rec(uid).needs_today = []
	rec(uid).status = "ready"
	state.set(&"homes_found", 9)
	var adopter: String = (state.get(&"requests") as Dictionary).keys()[0]
	# The level's celebration is drive_reached's business: mark it as had.
	state.set(&"celebrated_level", 1)
	state.call(&"adopt", uid, adopter)
	check(state.call(&"farm_open") and state.get(&"carrots") == 30, "as the farm opens the stock is 30 (%d)" % state.get(&"carrots"))
	await wait(0.5)
	check(party.get(&"last") == &"" and player.get(&"input_enabled"), "(no celebration in the way of this driver)")
	state.set(&"tokens", 4)
	check(state.call(&"plan_on_sale", BED) and not state.call(&"buy_plan", BED), "the plan is on sale, and 4 tokens do not buy it")
	state.set(&"tokens", 9)
	shop.call(&"open")
	await wait(0.2)
	check((shop.get(&"_shelf") as Array).has(BED) and (shop.get(&"_shelf") as Array).size() == rows_before + 2, "the shop's shelf has two more rows: the garden bed and the coop")
	await shot("g1_shop")
	await click(center((shop.get(&"_buttons") as Dictionary)[BED]))
	await wait(0.3)
	check(state.call(&"owns_plan", BED) and state.get(&"tokens") == 4, "a tap on its price buys the plan for 5")
	shop.call(&"close")
	check((state.call(&"owned_buildables") as Array).has(BED), "and the bed is in the build tray")
	# Building.
	var spots: Array[Vector2i] = []
	for y: int in range(14, 0, -1):
		for x: int in range(19, 0, -1):
			if spots.size() < 8 and sanc.call(&"can_build_at", Vector2i(x, y), data) and x % 2 == 1 and y % 2 == 1:
				spots.append(Vector2i(x, y))
	print("spots ", spots)
	check(spots.size() >= 8, "eight free cells to try (%d)" % spots.size())
	player.position = sanc.position + (Vector2(spots[2]) + Vector2(0.5, 1.5)) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	check(sanc.call(&"try_build", BED, spots[0]) == &"poor" and state.call(&"garden_beds") == 0, "no wood in the shed builds no bed")
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	check(sanc.call(&"try_build", BED, spots[0]) == &"ok" and shed(&"wood") == 18, "a bed costs 2 wood from the shed")
	check(grid.is_point_solid(origin + spots[0]) and bed_at(spots[0]) != null, "it stands on its cell and blocks it")
	check(bed_state(spots[0]) == &"empty" and bed_state(spots[7]) == &"", "a new bed is empty; a bare cell is no bed")
	for i: int in range(1, 6):
		sanc.call(&"try_build", BED, spots[i])
	sanc.call(&"set_build_view", true)
	sanc.call(&"show_spots_for", BED)
	check(state.call(&"garden_beds") == 6 and (sanc.get(&"_open_cells") as Array).is_empty(), "six beds, and no spot glows for a seventh")
	sanc.call(&"show_spots_for", &"lantern")
	check(not (sanc.get(&"_open_cells") as Array).is_empty(), "spots still glow for other things")
	sanc.call(&"set_build_view", false)
	check(sanc.call(&"try_build", BED, spots[6]) == &"no" and not state.call(&"build", BED, spots[6]) and shed(&"wood") == 8, "a seventh is refused and costs nothing")
	await wait(0.6)
	await shot("g2_six_empty")
	# Planting.
	await tap_bed(spots[0])
	check(bed_state(spots[0]) == &"planted" and state.get(&"carrots") == 30, "a tap plants an empty bed, for nothing")
	await tap_bed(spots[1])
	check(bed_state(spots[1]) == &"planted", "and a second")
	await tap_bed(spots[0])
	check(bed_state(spots[0]) == &"planted" and state.get(&"carrots") == 30, "a tap on a growing bed changes nothing")
	await shot("g3_planted")
	check(not state.call(&"harvest_bed", spots[0]) and not state.call(&"plant_bed", spots[0]), "a growing bed is neither harvested nor planted again")
	# Moving keeps the crop.
	check(sanc.call(&"try_move", spots[1], spots[6]) == &"ok" and bed_state(spots[6]) == &"planted" and bed_state(spots[1]) == &"" and bed_at(spots[6]) != null, "a planted bed moved is still planted")
	check(sanc.call(&"try_move", spots[6], spots[1]) == &"ok", "and moved back")
	# The next morning.
	await next_morning()
	check(bed_state(spots[0]) == &"ready" and bed_state(spots[1]) == &"ready" and bed_state(spots[2]) == &"empty", "the next morning both are ready; an unplanted one is still empty")
	await wait(0.5)
	await shot("g4_ready")
	await tap_bed(spots[0])
	check(state.get(&"carrots") == 35 and bed_state(spots[0]) == &"planted", "a tap harvests 5 into the stock and the bed is planted again (%d)" % state.get(&"carrots"))
	check(bed_at(spots[0]).get(&"_pop_text") == "+5", "with +5 floating up")
	# Full.
	state.set(&"carrots", 58)
	await tap_bed(spots[1])
	check(state.get(&"carrots") == 58 and bed_state(spots[1]) == &"ready" and bed_at(spots[1]).get(&"_pop_text") == "Full", "a stock that cannot hold 5 more leaves the bed ready")
	await shot("g5_full")
	state.set(&"carrots", 55)
	await tap_bed(spots[1])
	check(state.get(&"carrots") == 60 and bed_state(spots[1]) == &"planted", "55 and 5 is 60, the most it holds")
	# Taking a bed away.
	sanc.call(&"remove_built", spots[5])
	check(state.call(&"garden_beds") == 5 and shed(&"wood") == 10 and bed_at(spots[5]) == null and not grid.is_point_solid(origin + spots[5]), "a bed taken away gives its wood back and frees its cell")
	# The floor, with the real button.
	state.set(&"carrots", 4)
	player.position = home + Vector2(-64 * 30, 0)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	var button: Control = treat_button()
	check(button.get(&"count") == 4 and not button.get(&"low"), "out in the wild the carrot button shows 4")
	await click(center(button))
	await wait(0.4)
	check(state.get(&"carrots") == 3 and button.get(&"count") == 3 and button.get(&"low"), "a carrot put down leaves 3, shown in amber")
	await shot("g6_floor")
	await wait(10.5)
	check(player.call(&"can_use", 1), "the carrot can still be used at 3")
	await click(center(button))
	await wait(0.4)
	check(state.get(&"carrots") == 3, "and using it leaves 3")
	# Older saves.
	var kept: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	check(int(kept.carrots) == 3, "the stock is in the save")
	var older: Dictionary = kept.duplicate(true)
	older.erase("carrots")
	state.call(&"load_save", older)
	check(state.get(&"carrots") == 30, "a save whose farm is open and has no stock gets 30")
	older.level = 0
	older.homes_found = 3
	state.call(&"load_save", older)
	check(state.get(&"carrots") == -1, "a save whose farm is not open keeps endless carrots")
	state.call(&"load_save", kept)
	check(state.get(&"carrots") == 3 and bed_state(spots[0]) == &"planted" and bed_state(spots[2]) == &"empty", "and the game is as it was")
	main.call(&"save_game")
	var saved: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("user://save.json")) as Dictionary).game
	check(int(saved.carrots) == 3, "the save file holds the stock")
	print("FAILS %d" % fails)
	quit(fails)

func saved_cell() -> Vector2i:
	for piece: Dictionary in state.get(&"placed"):
		if piece.id == "garden_bed" and piece.has("planted"):
			return Vector2i(int(piece.x), int(piece.y))
	return Vector2i(-99, -99)
