extends SceneTree
## Buying celebrations. The home, bought at its card: the player cannot walk,
## confetti falls, the player jumps, townsfolk near by hop, no fireworks by
## day; then the "Welcome home!" banner, which a tap puts away, and the player
## can walk again. Bought after dark there are fireworks too. A room added at
## its card: confetti and a jump, no banner, and the player can walk at once.
## A piece bought in the store: stars round its tile. Bought any other way
## (not at a card) or not bought at all, nothing is celebrated. No phase 2.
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

func spot(kind: int) -> Node2D:
	island = main.get_tree().get_first_node_in_group(&"island")
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "HomeSpot" and n.get(&"kind") == kind:
			return n as Node2D
	return null

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var clock: Node = root.get_node("DayClock")
	var events: Node = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	var town: Node = island.get(&"town")
	var party: Control = hud_card("BuyCelebration")
	check(party != null and party.get(&"last") == &"" and party.call(&"pieces") == 0 and not party.get(&"banner"), "the celebration is there and quiet to begin with")
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (town.get(&"home_door_cell") as Vector2i) + Vector2i(0, 2)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	# Too few: the card's price cannot be pressed, and nothing is celebrated.
	state.set(&"purse", 10)
	events.emit_signal(&"home_sign_opened")
	await wait(0.4)
	var card: Control = hud_card("HomeCard")
	var buy: BaseButton = card.get(&"_buy")
	await click(buy.get_global_rect().get_center())
	await wait(0.3)
	check(card.visible and party.get(&"last") == &"" and party.call(&"pieces") == 0, "with too few mushrooms nothing is bought and nothing is celebrated")
	# Bought at the card, by day.
	state.set(&"purse", 40)
	await wait(0.3)
	await click(buy.get_global_rect().get_center())
	await wait(0.5)
	var visual: Node2D = player.get(&"visual")
	check(state.get(&"home_owned") and not card.visible and party.get(&"last") == &"home", "buying the home at its card starts the home's celebration")
	check(party.call(&"pieces") >= 80, "confetti falls (%d pieces)" % party.call(&"pieces"))
	check(not player.get(&"input_enabled"), "the player cannot walk for the moment")
	check(int(party.get(&"cheered")) >= 2, "townsfolk near by join in (%d)" % party.get(&"cheered"))
	check(not party.get(&"fireworks"), "there are no fireworks by day")
	var highest: float = 0.0
	var folk: Array[Node2D] = []
	for n: Node in (island.get(&"entities") as Node).get_children():
		if (named(n) == "Adopter" or named(n) == "Townsperson") and (n as Node2D).position.distance_to(player.position) < 900.0:
			folk.append(n as Node2D)
	for i: int in 14:
		await wait(0.05)
		highest = minf(highest, visual.position.y)
		if i == 4:
			await shot("c1_home_day")
	check(highest < -15.0, "the player jumps (%.0f)" % highest)
	check(not party.get(&"banner"), "the banner is not up yet")
	await click(player.get_viewport().get_canvas_transform() * (player.position + Vector2(200, 0)))
	await wait(0.4)
	var stood: Vector2 = player.position
	var t: float = 0.0
	while not party.get(&"banner") and t < 4.0:
		await wait(0.1)
		t += 0.1
	check(party.get(&"banner"), "then the banner comes up")
	check(player.position.distance_to(stood) < 2.0, "a tap before it did not walk the player anywhere")
	await wait(0.5)
	await shot("c2_banner")
	check(is_zero_approx(visual.position.y), "the player is back on the ground (%.1f)" % visual.position.y)
	check(folk.size() == int(party.get(&"cheered")), "the same townsfolk were counted (%d)" % folk.size())
	# A tap anywhere puts the banner away.
	await click(Vector2(120, 600))
	await wait(0.3)
	check(not party.get(&"banner") and player.get(&"input_enabled"), "a tap puts the banner away and the player can walk again")
	stood = player.position
	await wait(0.8)
	check(player.position.distance_to(stood) < 2.0, "that tap did not walk the player")
	await wait(4.0)
	check(party.call(&"pieces") == 0, "the confetti is gone a few seconds later")
	var settled: bool = true
	for body: Node2D in folk:
		if body.get_child_count() > 0:
			for c: Node in body.get_children():
				settled = settled and named(c) != "Emote"
	check(settled, "and the townsfolk's hearts have gone")
	await click(player.get_viewport().get_canvas_transform() * (player.position + Vector2(0, 128)))
	await wait(1.5)
	check(player.position.distance_to(stood) > 40.0, "a tap walks the player as before")
	# Bought not at a card: no celebration.
	state.set(&"home_owned", false)
	state.set(&"purse", 40)
	party.set(&"last", &"")
	check(state.call(&"buy_home") and party.get(&"last") == &"" and party.call(&"pieces") == 0, "the home made the player's without the card celebrates nothing")
	# After dark: fireworks as well, and the tick closes the banner.
	state.set(&"home_owned", false)
	state.set(&"purse", 40)
	clock.set(&"day_seconds", float(clock.get(&"NIGHT_AT")) + 70.0)
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (town.get(&"home_door_cell") as Vector2i) + Vector2i(0, 2)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	events.emit_signal(&"home_sign_opened")
	await wait(0.4)
	await click(buy.get_global_rect().get_center())
	await wait(1.3)
	check(party.get(&"last") == &"home" and party.get(&"fireworks") and (party.get(&"_sparks") as Array).size() > 20, "bought after dark there are fireworks (%d sparks)" % (party.get(&"_sparks") as Array).size())
	await shot("c3_home_night")
	await wait(1.6)
	await shot("c4_banner_night")
	var done: Control = party.get(&"_done")
	check(party.get(&"banner") and done.visible, "the banner has a tick")
	await click(done.get_global_rect().get_center())
	await wait(0.3)
	check(not party.get(&"banner") and player.get(&"input_enabled"), "which puts it away too")
	clock.set(&"day_seconds", 60.0)
	await wait(4.5)
	# A room, added at its card inside the home.
	island.call(&"enter_home", true)
	await wait(0.6)
	state.set(&"purse", 100)
	events.emit_signal(&"room_door_opened", 1)
	await wait(0.4)
	var room_card: Control = hud_card("RoomCard")
	await click((room_card.get(&"_buy") as BaseButton).get_global_rect().get_center())
	await wait(0.25)
	check(state.call(&"owns_room", 1) and party.get(&"last") == &"room" and party.call(&"pieces") >= 30, "adding a room at its card pops confetti (%d)" % party.call(&"pieces"))
	check(not party.get(&"banner") and player.get(&"input_enabled"), "with no banner, and the player can walk at once")
	await shot("c5_room")
	highest = 0.0
	for i: int in 8:
		await wait(0.05)
		highest = minf(highest, visual.position.y)
	check(highest < -15.0, "and the player jumps (%.0f)" % highest)
	await wait(3.0)
	check(party.call(&"pieces") == 0 and not party.get(&"banner"), "it is over in a few seconds, still with no banner")
	# Furniture: stars round the tile in the store.
	events.emit_signal(&"store_opened")
	await wait(0.4)
	var store: Control = hud_card("StoreCard")
	var tile: Rect2 = store.call(&"tile_rect", &"flower_pot")
	await click(tile.get_center())
	await wait(0.2)
	var stars: Array = party.get(&"_stars")
	var round_tile: bool = stars.size() >= 8
	for star: Dictionary in stars:
		round_tile = round_tile and tile.grow(12.0).has_point(star.at) and not tile.grow(-12.0).has_point(star.at)
	check(state.call(&"owns_furniture", &"flower_pot") and party.get(&"last") == &"furniture" and round_tile, "buying a piece in the store sparkles round its tile (%d stars)" % stars.size())
	check((party.get(&"_confetti") as Array).is_empty() and not party.get(&"banner") and party.mouse_filter == Control.MOUSE_FILTER_IGNORE, "with no confetti or banner, and the store can still be tapped")
	await shot("c6_furniture")
	await wait(1.2)
	check(party.call(&"pieces") == 0, "the stars are gone in a moment")
	party.set(&"last", &"")
	check(state.call(&"buy_furniture", &"chair") and party.get(&"last") == &"" and party.call(&"pieces") == 0, "a piece bought without the store celebrates nothing")
	print("FAILS %d" % fails)
	quit(fails)
