extends SceneTree
## The coop and its hens. The plan is sold for 15 Heart Tokens once the farm
## is open. A coop costs 6 wood and 3 feathers, stands on one cell and blocks
## it; two and no more. Each comes with two hens that potter about near it on
## the sanctuary's land, are walked through, and answer a tap with a hop and
## a heart. Each morning every hen lays an egg; a coop holds 6. A tap on the
## coop takes them into the bag, as far as the bag has room. At dusk the hens
## go in and at night the door is shut; the barn's bell leaves them alone.
## The shopkeeper buys every egg in the bag for 2 mushrooms each.
## PHASE=2: the coop, its eggs and the eggs in the bag are saved.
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

func coops() -> Array[Node2D]:
	var found: Array[Node2D] = []
	_coops(main, found)
	return found

func _coops(node: Node, found: Array[Node2D]) -> void:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == "Coop" and not node.get_parent().is_queued_for_deletion():
		found.append(node as Node2D)
	for c: Node in node.get_children():
		_coops(c, found)

func coop_at(cell: Vector2i) -> Node2D:
	for coop: Node2D in coops():
		if coop.get(&"cell") == cell:
			return coop
	return null

func hens() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node in main.get_tree().get_nodes_in_group(&"hen"):
		if not node.is_queued_for_deletion():
			found.append(node as Node2D)
	return found

func eggs_in(cell: Vector2i) -> int:
	return state.call(&"coop_eggs", cell)

func on_screen(node: Node2D, offset: Vector2 = Vector2.ZERO) -> Vector2:
	return node.get_viewport().get_canvas_transform() * (node.global_position + offset)

## Tap a coop and give the player time to walk up to it.
func tap_coop(cell: Vector2i) -> void:
	var coop: Node2D = coop_at(cell)
	await click(on_screen(coop, coop.get(&"pick_offset")))
	await wait(3.0)

func next_morning() -> void:
	state.set(&"day", int(state.get(&"day")) + 1)
	clock.set(&"day_seconds", 0.0)
	events.emit_signal(&"day_ended", state.get(&"day"))
	await wait(0.3)

var clock: Node

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var grid: AStarGrid2D = island.get(&"grid")
	var origin: Vector2i = sanc.get(&"origin")
	var COOP: StringName = state.get(&"COOP")
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		check(state.get(&"eggs") == 3, "the eggs in the bag are as saved (%d)" % state.get(&"eggs"))
		check(state.call(&"built_count", COOP) == 1 and coops().size() == 1, "one coop stands again (%d)" % coops().size())
		await wait(0.3)
		var kept_cell: Vector2i = coops()[0].get(&"cell")
		check(grid.is_point_solid(origin + kept_cell), "it blocks its cell after a relaunch")
		check(hens().size() == 2, "with its two hens (%d)" % hens().size())
		check(eggs_in(kept_cell) == 4, "and the 4 eggs that waited in it (%d)" % eggs_in(kept_cell))
		await click(center(title.get(&"_continue")))
		await wait(0.4)
		await next_morning()
		check(eggs_in(kept_cell) == 6, "the next morning it holds 6")
		player.position = coops()[0].global_position + Vector2(0, 96)
		player.get("camera").call(&"reset_smoothing")
		await wait(0.5)
		await shot("c9_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var party: Control = hud_card("BuyCelebration")
	var shop: Control = find_script(main, "ShopCard")
	var store: Control = hud_card("StoreCard")
	var data: Resource = state.call(&"buildable_by_id", COOP)
	check(data != null and data.get(&"cost_tokens") == 15 and data.get(&"cost_materials") == {&"wood": 6, &"feather": 3} and data.get(&"blocks"), "the coop: a plan for 15 Heart Tokens, 6 wood and 3 feathers to build, and it blocks")
	check(state.get(&"COOPS_MAX") == 2 and state.get(&"COOP_HENS") == 2 and state.get(&"COOP_EGGS_MAX") == 6 and state.get(&"EGG_PRICE") == 2, "two coops, two hens each, 6 eggs held, 2 mushrooms an egg")
	# Before the farm opens.
	state.set(&"tokens", 20)
	check(not state.call(&"plan_on_sale", COOP) and not state.call(&"buy_plan", COOP), "the coop's plan is not sold before the farm opens")
	store.call(&"open")
	await wait(0.2)
	check(not (store.get(&"sell") as Control).visible, "the store shows no 'Sell eggs' tile with no coop and no eggs")
	store.call(&"close")
	# The farm opens with the tenth home.
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	rec(uid).needs_today = []
	rec(uid).status = "ready"
	state.set(&"homes_found", 9)
	state.set(&"points", 9)
	var adopter: String = (state.get(&"requests") as Dictionary).keys()[0]
	state.set(&"celebrated_level", 2)
	state.call(&"adopt", uid, adopter)
	await wait(0.5)
	check(state.call(&"farm_open") and party.get(&"last") == &"" and player.get(&"input_enabled"), "the farm is open (no celebration in the way of this driver)")
	state.set(&"tokens", 14)
	check(state.call(&"plan_on_sale", COOP) and not state.call(&"buy_plan", COOP), "the plan is on sale, and 14 tokens do not buy it")
	state.set(&"tokens", 19)
	shop.call(&"open")
	await wait(0.2)
	check((shop.get(&"_shelf") as Array).has(COOP), "the coop is on the shop's shelf")
	var panel: Control = shop.get(&"_panel")
	check(panel.get_global_rect().end.y <= 720.0 and panel.get_global_rect().position.y >= 0.0, "ten rows are still on the screen")
	await shot("c1_shop")
	await click(center((shop.get(&"_buttons") as Dictionary)[COOP]))
	await wait(0.3)
	check(state.call(&"owns_plan", COOP) and state.get(&"tokens") == 4, "a tap on its price buys the plan for 15")
	shop.call(&"close")
	check((state.call(&"owned_buildables") as Array).has(COOP), "and the coop is in the build tray")
	# Building.
	var spots: Array[Vector2i] = []
	for y: int in range(13, 0, -1):
		for x: int in range(17, 2, -1):
			if spots.size() < 4 and sanc.call(&"can_build_at", Vector2i(x, y), data) and sanc.call(&"can_build_at", Vector2i(x, y + 1), data) and x % 3 == 1 and y % 3 == 1:
				spots.append(Vector2i(x, y))
	print("spots ", spots)
	check(spots.size() >= 4, "four free cells to try (%d)" % spots.size())
	player.position = sanc.position + (Vector2(spots[0]) + Vector2(1.5, 2.5)) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	check(sanc.call(&"try_build", COOP, spots[0]) == &"poor" and state.call(&"built_count", COOP) == 0, "an empty shed builds no coop")
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	(state.get(&"shed") as Dictionary)[&"feather"] = 10
	check(sanc.call(&"try_build", COOP, spots[0]) == &"ok" and shed(&"wood") == 14 and shed(&"feather") == 7, "a coop costs 6 wood and 3 feathers from the shed")
	await wait(0.3)
	check(grid.is_point_solid(origin + spots[0]) and coop_at(spots[0]) != null, "it stands on its cell and blocks it")
	check(hens().size() == 2 and (coop_at(spots[0]).get(&"hens") as Array).size() == 2, "it comes with two hens (%d)" % hens().size())
	check(eggs_in(spots[0]) == 0 and eggs_in(spots[3]) == 0, "a new coop has no eggs; a bare cell has none")
	check(sanc.call(&"try_build", COOP, spots[1]) == &"ok", "a second coop")
	await wait(0.3)
	check(hens().size() == 4, "four hens with two coops (%d)" % hens().size())
	sanc.call(&"set_build_view", true)
	sanc.call(&"show_spots_for", COOP)
	check(state.call(&"built_count", COOP) == 2 and (sanc.get(&"_open_cells") as Array).is_empty(), "two coops, and no spot glows for a third")
	sanc.call(&"set_build_view", false)
	check(sanc.call(&"try_build", COOP, spots[2]) == &"no" and not state.call(&"build", COOP, spots[2]) and shed(&"wood") == 8, "a third is refused and costs nothing")
	# The hens by day.
	var first: Dictionary = {}
	for hen: Node2D in hens():
		first[hen] = hen.position
	var strayed: int = 0
	var blocked: int = 0
	for i: int in 24:
		await wait(0.5)
		for hen: Node2D in hens():
			var home: Vector2 = hen.get(&"home")
			if absf(hen.position.x - home.x) > 64.0 * 3.0 + 1.0 or absf(hen.position.y - home.y) > 64.0 * 3.0 + 1.0:
				strayed += 1
			var cell: Vector2i = sanc.call(&"cell_at", hen.position)
			if not sanc.call(&"hen_ground", hen.position) and cell != sanc.call(&"cell_at", home + Vector2(0, -30)):
				blocked += 1
	var moved: int = 0
	for hen: Node2D in hens():
		if hen.position.distance_to(first[hen]) > 8.0:
			moved += 1
		check(hen.visible and not hen.get(&"inside"), "a hen is out by day")
		check(not grid.is_point_solid(island.call(&"world_to_cell", hen.position)) or island.call(&"world_to_cell", hen.position) - origin in [spots[0], spots[1]], "and blocks nothing where she stands")
	check(moved >= 2, "hens wander (%d of 4 moved in 12 seconds)" % moved)
	check(strayed == 0, "never further than three cells from the coop (%d)" % strayed)
	check(blocked == 0, "and only over the sanctuary's open ground (%d)" % blocked)
	await shot("c2_hens")
	# A tap on a hen.
	var hen: Node2D = hens()[0]
	var card: Control = hud_card("AnimalCard")
	var taps: Array[int] = [0]
	hen.connect(&"interacted", func(_by: Node) -> void: taps[0] += 1)
	var hearts: bool = false
	await click(on_screen(hen, hen.get(&"pick_offset")))
	for i: int in 60:
		await wait(0.1)
		for child: Node in hen.get_children():
			var sc: Script = child.get_script()
			if sc and sc.get_global_name() == "Emote":
				hearts = true
		if hearts:
			break
	check(taps[0] == 1 and hearts and hen.get(&"_happy") > 0.0, "a tap on a hen gives a hop and a heart")
	await shot("c3_heart")
	check(card == null or not card.visible, "and opens no card")
	await wait(1.5)
	# Eggs.
	await next_morning()
	check(eggs_in(spots[0]) == 2 and eggs_in(spots[1]) == 2, "the next morning each coop holds two eggs")
	await wait(0.5)
	await shot("c4_eggs")
	await tap_coop(spots[0])
	check(state.get(&"eggs") == 2 and eggs_in(spots[0]) == 0 and coop_at(spots[0]).get(&"_pop_text") == "+2", "a tap takes them into the bag, with +2 floating up (%d)" % state.get(&"eggs"))
	check((state.call(&"bag_stacks") as Array).has([&"egg", 2]) and state.call(&"item_count", &"egg") == 2, "they are a stack in the bag")
	await tap_coop(spots[0])
	check(state.get(&"eggs") == 2 and coop_at(spots[0]).get(&"_pop") == 0.0, "a tap on an empty coop takes nothing")
	await next_morning()
	await next_morning()
	check(eggs_in(spots[1]) == 6, "after three mornings a coop holds 6")
	await next_morning()
	check(eggs_in(spots[1]) == 6 and eggs_in(spots[0]) == 6, "and never more")
	player.position = coop_at(spots[0]).global_position + Vector2(96, 110)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	await shot("c5_six")
	# A full bag.
	var slots: int = state.get(&"BAG_SLOTS")
	state.set(&"berries", 0)
	state.set(&"eggs", 0)
	(state.get(&"materials") as Dictionary)[&"wood"] = slots * 10
	await tap_coop(spots[1])
	check(state.get(&"eggs") == 0 and eggs_in(spots[1]) == 6 and coop_at(spots[1]).get(&"_pop_text") == "Bag full", "a full bag takes none, and they wait in the coop")
	(state.get(&"materials") as Dictionary)[&"wood"] = (slots - 1) * 10
	state.set(&"eggs", 8)
	await tap_coop(spots[1])
	check(state.get(&"eggs") == 10 and eggs_in(spots[1]) == 4 and coop_at(spots[1]).get(&"_pop_text") == "+2", "a bag with room for 2 takes 2 and leaves 4 (%d, %d)" % [state.get(&"eggs"), eggs_in(spots[1])])
	await next_morning()
	check(eggs_in(spots[1]) == 6, "the next morning that coop is full again")
	(state.get(&"materials") as Dictionary).erase(&"wood")
	# Moving and taking away.
	check(sanc.call(&"try_move", spots[1], spots[2]) == &"ok" and eggs_in(spots[2]) == 6 and eggs_in(spots[1]) == 0, "a coop moved keeps its eggs")
	await wait(0.4)
	check(hens().size() == 4 and coop_at(spots[2]) != null, "and still has its hens (%d)" % hens().size())
	var near: int = 0
	for one: Node2D in coop_at(spots[2]).get(&"hens"):
		if one.position.distance_to(coop_at(spots[2]).global_position) < 64.0 * 4.5:
			near += 1
	check(near == 2, "who live by it where it stands now")
	sanc.call(&"remove_built", spots[2])
	await wait(0.4)
	check(state.call(&"built_count", COOP) == 1 and shed(&"wood") == 14 and shed(&"feather") == 7 and not grid.is_point_solid(origin + spots[2]), "a coop taken away gives its wood and feathers back and frees its cell")
	check(hens().size() == 2, "and its hens go with it (%d)" % hens().size())
	# The barn's bell.
	sanc.call(&"ring_bell", false)
	await wait(0.5)
	var out_still: bool = true
	for one: Node2D in hens():
		out_still = out_still and one.visible and not one.is_in_group(&"resident")
	check(out_still and not state.get(&"bear_about"), "with no bear about the barn's bell leaves the hens alone")
	sanc.call(&"ring_bell", true)
	# Dusk and night.
	clock.set(&"day_seconds", float(clock.get(&"DUSK_AT")) + 1.0)
	var all_in: bool = false
	for i: int in 40:
		await wait(0.5)
		all_in = true
		for one: Node2D in hens():
			all_in = all_in and one.get(&"inside") and not one.visible
		if all_in:
			break
	check(all_in, "at dusk the hens walk into the coop")
	check(not hens()[0].call(&"is_hit", hens()[0].global_position + (hens()[0].get(&"pick_offset") as Vector2)), "a hen in the coop cannot be tapped")
	check(not coop_at(spots[0]).get(&"_night"), "the door is still open at dusk")
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 61.0)
	player.position = coop_at(spots[0]).global_position + Vector2(96, 110)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	check(coop_at(spots[0]).get(&"_night"), "and shut at night")
	await shot("c6_night")
	await next_morning()
	await wait(0.5)
	var all_out: bool = true
	for one: Node2D in hens():
		all_out = all_out and one.visible and not one.get(&"inside")
	check(all_out and not coop_at(spots[0]).get(&"_night"), "in the morning they are out again and the door is open")
	# Selling.
	state.set(&"eggs", 10)
	state.set(&"purse", 5)
	store.call(&"open")
	await wait(0.3)
	var sell: BaseButton = store.get(&"sell")
	check(sell.visible and not sell.disabled, "the store has a 'Sell eggs' tile")
	check(sell.get_global_rect().intersection((store.get(&"_panel") as Control).get_global_rect()) == sell.get_global_rect(), "inside the card")
	await shot("c7_store")
	await click(center(sell))
	await wait(0.3)
	check(state.get(&"eggs") == 0 and state.get(&"purse") == 25, "one tap sells all ten for 20 mushrooms (%d)" % state.get(&"purse"))
	check(sell.visible and sell.disabled, "with none left the tile is washed out")
	await click(center(sell))
	await wait(0.2)
	check(state.get(&"purse") == 25, "and a tap on it does nothing")
	await shot("c8_sold")
	store.call(&"close")
	check(not state.call(&"can_carry", &"egg") == false and (state.call(&"bag_stacks") as Array).is_empty(), "the bag is empty again")
	# Saves.
	await tap_coop(spots[0])
	check(state.get(&"eggs") == 6, "(six collected for the save)")
	state.set(&"eggs", 3)
	var piece: Dictionary = (state.get(&"placed") as Array)[state.call(&"placed_at", spots[0])]
	piece.eggs = 4
	var kept: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	check(int(kept.eggs) == 3, "the eggs in the bag are in the save")
	var older: Dictionary = kept.duplicate(true)
	older.erase("eggs")
	older.placed = (older.placed as Array).filter(func(p: Dictionary) -> bool: return p.id != "coop")
	older.plans = (older.plans as Array).filter(func(p: String) -> bool: return p != "coop")
	state.call(&"load_save", older)
	check(state.get(&"eggs") == 0 and state.call(&"built_count", COOP) == 0 and not state.call(&"owns_plan", COOP) and state.call(&"plan_on_sale", COOP), "a save whose farm is open and has no coop gets none, and finds the plan on sale")
	state.call(&"load_save", kept)
	check(state.get(&"eggs") == 3 and eggs_in(spots[0]) == 4, "and the game is as it was")
	main.call(&"save_game")
	var saved: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("user://save.json")) as Dictionary).game
	check(int(saved.eggs) == 3, "the save file holds the eggs")
	print("FAILS %d" % fails)
	quit(fails)
