extends SceneTree
## The wagon cart: one cart plan on sale at a time, built from the tray
## straight onto the wagon, three then five more seats, riders seated along
## it, pals keeping clear of it, and all eight shown on an adopter's card.
## PHASE=1 ends with the big cart built, saved; PHASE=2 loads that.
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
var wagon: Node2D

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	build = find_script(main, "BuildMode")
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	if phase == "2":
		await phase_two()
	else:
		await phase_one()
	print("FAILS %d" % fails)
	quit(fails)

func open_build() -> void:
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	await click(center(build.get(&"_hammer")))
	await wait(0.3)

func phase_one() -> void:
	var shop: Control = find_script(main, "ShopCard")
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
	check(wagon.call(&"seats") == 3 and state.get(&"cart") == 0, "to begin with there is no cart and three seats")
	# The shop: the small cart is on sale, the big one not yet.
	events.emit_signal(&"shop_opened")
	await wait(0.4)
	var buttons: Dictionary = shop.get(&"_buttons")
	var panel: Control = shop.get(&"_panel")
	check(shop.visible and buttons.has(&"cart_small") and not buttons.has(&"cart_big"), "the shop sells the small cart's plan and not yet the big one's")
	check(screen.encloses(panel.get_global_rect()) and panel.get_global_rect().encloses((buttons[&"cart_small"] as Control).get_global_rect()), "with the cart's row the shop still fits the screen (%s)" % panel.get_global_rect())
	await shot("k1_shop_small")
	await click(center(buttons[&"cart_small"]))
	check(not state.call(&"owns_plan", &"cart_small"), "with no tokens the plan is not bought")
	state.set(&"tokens", 45)
	await wait(0.1)
	check(not state.call(&"buy_plan", &"cart_big") and state.get(&"tokens") == 45, "the big cart's plan cannot be bought before the small one's")
	await click(center(buttons[&"cart_small"]))
	await wait(0.2)
	check(state.call(&"owns_plan", &"cart_small") and state.get(&"tokens") == 25, "the small cart's plan costs 20 Heart Tokens")
	check((shop.get(&"_buttons") as Dictionary).has(&"cart_small"), "its row stays, ticked, while the shop is open")
	await shot("k2_shop_bought")
	shop.call(&"close")
	events.emit_signal(&"shop_opened")
	await wait(0.4)
	buttons = shop.get(&"_buttons")
	check(buttons.has(&"cart_big") and not buttons.has(&"cart_small") and screen.encloses(panel.get_global_rect()), "opened again, the shop offers the big cart in its place")
	await shot("k3_shop_big")
	await click(center(buttons[&"cart_big"]))
	await wait(0.2)
	check(state.call(&"owns_plan", &"cart_big") and state.get(&"tokens") == 5, "the big cart's plan costs 20 more")
	shop.call(&"close")
	await wait(0.2)
	# Build mode: only the next cart is in the tray, and a tap builds it.
	await open_build()
	check(item_button(&"cart_small") != null and item_button(&"cart_big") == null and build.get(&"_item") == &"", "the tray has the small cart, not the big one, and it is not picked for placing")
	await click(center(item_button(&"cart_small")))
	await wait(0.2)
	check(state.get(&"cart") == 0 and wagon.call(&"seats") == 3, "with an empty shed a tap builds nothing")
	(state.get(&"shed") as Dictionary)[&"wood"] = 14
	(state.get(&"shed") as Dictionary)[&"stone"] = 8
	await wait(0.2)
	await click(center(item_button(&"cart_small")))
	await wait(0.4)
	check(state.get(&"cart") == 1 and shed(&"wood") == 6 and shed(&"stone") == 4, "a tap builds the small cart for 8 wood and 4 stone")
	check(wagon.call(&"seats") == 6, "the wagon now seats six")
	check(item_button(&"cart_small") == null and item_button(&"cart_big") != null and (state.get(&"placed") as Array).size() == 6, "the tray now has the big cart; nothing was placed on the ground")
	await shot("k4_small_cart")
	await click(center(item_button(&"cart_big")))
	await wait(0.4)
	check(state.get(&"cart") == 2 and shed(&"wood") == 0 and shed(&"stone") == 0, "the upgrade costs 6 wood and 4 stone")
	check(wagon.call(&"seats") == 8 and item_button(&"cart_big") == null and item_button(&"cart_small") == null, "the wagon now seats eight and no cart is left in the tray")
	await shot("k5_big_cart")
	await click(center(build.get(&"_done")))
	await wait(0.3)
	# Pals keep clear of the cart beside the stopped wagon.
	var pal_uids: Array[String] = []
	for id: String in ["bunny", "kitten", "fox"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		check(state.call(&"keep_as_pal", uid), "kept a pal")
		pal_uids.append(uid)
	await wait(7.0)
	for uid: String in pal_uids:
		pal_of(uid).call(&"set_along", true)
	player.call(&"enter_vehicle", wagon)
	await wait(0.5)
	var from: Vector2 = wagon.position
	player.call(&"move_to", wagon.position + Vector2(64 * 14, 0))
	await wait(5.0)
	var box: Rect2 = wagon.call(&"cart_box")
	var cart_area: Rect2 = Rect2(box.position.x - 8.0, -44.0, box.size.x + 16.0, 56.0)
	var clear: bool = true
	var apart: bool = true
	for i: int in 3:
		var off: Vector2 = pal_of(pal_uids[i]).position - wagon.position
		clear = clear and not cart_area.has_point(off) and off.length() / 64.0 <= 3.2 and on_ground(pal_of(pal_uids[i]))
		for j: int in range(i + 1, 3):
			apart = apart and pal_of(pal_uids[i]).position.distance_to(pal_of(pal_uids[j]).position) > 40.0
	check(wagon.position.distance_to(from) > 300.0 and clear and apart, "after a drive the three pals stand by the wagon, clear of the cart, each in its own place")
	check(wagon.get(&"facing") == 1.0 and box.end.x < 0.0, "driving right the wagon faces right and the cart trails on its left")
	await shot("k6_pals_and_cart")
	player.call(&"move_to", from)
	await wait(5.0)
	# Driving back left it turns round: the cart trails, and the pals' places mirror.
	box = wagon.call(&"cart_box")
	cart_area = Rect2(box.position.x - 8.0, -44.0, box.size.x + 16.0, 56.0)
	clear = true
	apart = true
	for i: int in 3:
		var off: Vector2 = pal_of(pal_uids[i]).position - wagon.position
		clear = clear and not cart_area.has_point(off) and off.length() / 64.0 <= 3.2 and on_ground(pal_of(pal_uids[i]))
		for j: int in range(i + 1, 3):
			apart = apart and pal_of(pal_uids[i]).position.distance_to(pal_of(pal_uids[j]).position) > 40.0
	check(wagon.get(&"facing") == -1.0 and box.position.x > 0.0, "driving left the wagon faces left and the cart trails on its right")
	check(wagon.position.distance_to(from) < 80.0 and clear and apart, "after the drive back the three pals stand by the wagon, clear of the cart, each in its own place")
	var below: Vector2 = pal_of(pal_uids[0]).position - wagon.position
	check(below.x > 0.0 and below.y > 40.0, "the pal that runs below the cart is on the cart's side (%.0f, %.0f)" % [below.x, below.y])
	await shot("k6b_facing_left")
	player.call(&"exit_vehicle")
	await wait(0.5)
	for uid: String in pal_uids:
		pal_of(uid).call(&"set_along", false)
	await wait(1.0)
	# Eight ready animals ride: three in the wagon, five in the cart.
	var uids: Array[String] = []
	var kinds: Array[String] = ["bunny", "kitten", "duckling", "fox", "hedgehog", "owl", "bunny", "kitten"]
	for id: String in kinds:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), wagon.position + Vector2(0, 120))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(6.0)
	var residents: Array[Node2D] = []
	for uid: String in uids:
		for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
			if (n.get(&"record") as Dictionary).uid == uid:
				residents.append(n)
	check(residents.size() == 8, "eight ready animals at home")
	for r: Node2D in residents:
		r.call(&"toggle_ride")
		await wait(0.25)
	await wait(5.0)
	box = wagon.call(&"cart_box")
	var riding: int = 0
	var in_cab: int = 0
	var in_cart: int = 0
	var xs: Array[float] = []
	for r: Node2D in residents:
		if r.call(&"is_riding") and r.get_parent() == wagon:
			riding += 1
			xs.append(r.position.x)
			if absf(r.position.x) >= 20.0 and absf(r.position.x) <= 70.0:
				in_cab += 1
			elif r.position.x >= box.position.x + 8.0 and r.position.x <= box.end.x - 8.0:
				in_cart += 1
	xs.sort()
	var spaced: bool = true
	for i: int in range(1, xs.size()):
		spaced = spaced and xs[i] - xs[i - 1] >= 14.0
	check(riding == 8 and (state.get(&"travelling") as Array).size() == 8, "all eight get in (%d)" % riding)
	check(in_cab == 3 and in_cart == 5 and spaced, "three sit in the wagon and five along the cart, each in its own seat (%d and %d)" % [in_cab, in_cart])
	check(not wagon.call(&"has_free_seat"), "and then it is full")
	var seated: Array = wagon.get(&"_seats")
	check(wagon.get(&"facing") == -1.0 and (seated[0] as Node2D).position.x < (seated[2] as Node2D).position.x - 30.0 and (seated[7] as Node2D).position.x > box.get_center().x, "facing left, the first seat is at the front and the last at the back of the cart")
	await shot("k7_eight_riding")
	# One gets out at home and its seat can be taken again.
	residents[5].call(&"toggle_ride")
	await wait(3.0)
	# It has to be back at its bed before it can be asked again.
	var back: float = 0.0
	while residents[5].get(&"_busy") and back < 4.0:
		await wait(0.2)
		back += 0.2
	check(wagon.call(&"has_free_seat") and (state.get(&"travelling") as Array).size() == 7, "one gets out at home and frees its seat")
	residents[5].call(&"toggle_ride")
	await wait(4.0)
	check(not wagon.call(&"has_free_seat") and residents[5].get_parent() == wagon, "and takes it again")
	# They ride along when the wagon drives.
	player.call(&"enter_vehicle", wagon)
	await wait(0.4)
	var seat_was: Vector2 = residents[7].position
	player.call(&"move_to", wagon.position + Vector2(64 * 10, 0))
	await wait(3.0)
	check(residents[7].get_parent() == wagon and residents[7].position.is_equal_approx(Vector2(-seat_was.x, seat_was.y)) and wagon.position.distance_to(from) > 200.0, "the cart's riders ride along when the wagon drives, in the same seats mirrored once it turns right")
	check(wagon.get(&"facing") == 1.0 and (seated[0] as Node2D).position.x > (seated[2] as Node2D).position.x + 30.0 and (seated[7] as Node2D).position.x < -100.0 and (wagon.call(&"cart_box") as Rect2).end.x < 0.0, "and the wagon faces right again with the cart behind")
	await shot("k8_driving")
	# Straight up or down it keeps the way it last faced.
	var before_up: Vector2 = wagon.position
	player.call(&"move_to", wagon.position + Vector2(0, 64 * 3))
	await wait(1.5)
	var went: float = wagon.position.distance_to(before_up)
	player.call(&"move_to", before_up)
	await wait(1.5)
	check(wagon.get(&"facing") == 1.0 and went > 60.0, "driving straight down and back up it keeps facing right (went %.0f)" % went)
	player.call(&"move_to", wagon.position + Vector2(-64 * 3, 0))
	await wait(1.5)
	check(wagon.get(&"facing") == -1.0 and residents[7].position.is_equal_approx(seat_was), "a short drive left turns it round and the riders are back in their left-facing seats")
	await shot("k8b_driving_left")
	player.call(&"exit_vehicle")
	await wait(0.4)
	# An adopter's card shows all eight, and the eighth can be chosen.
	var card: Control = find_script(main, "RequestCard")
	events.emit_signal(&"adopter_visited", &"baker")
	await wait(0.5)
	var tiles: Array = card.get(&"_tiles")
	var card_panel: Control = card.get(&"_panel")
	var inside: bool = tiles.size() == 8
	for i: int in tiles.size():
		var rect: Rect2 = (tiles[i] as Control).get_global_rect()
		inside = inside and card_panel.get_global_rect().encloses(rect)
		if i > 0:
			inside = inside and not rect.intersects((tiles[i - 1] as Control).get_global_rect())
	check(card.visible and inside, "an adopter's card shows all eight riders, side by side inside the card (%d)" % tiles.size())
	await shot("k9_eight_on_card")
	var last_uid: String = (card.get(&"_animal_uids") as Array)[7]
	await click((tiles[7] as Control).get_global_rect().get_center())
	await wait(0.5)
	await click(Vector2(40, 700))
	await wait(0.3)
	check(rec(last_uid).status == "adopted" and (state.get(&"travelling") as Array).size() == 7, "tapping the eighth and closing the card gives it its home")
	main.call(&"save_game")
	check(true, "saved")

func phase_two() -> void:
	var title: Node = find_script(main, "TitleCard")
	await click(center(title.get(&"_continue")))
	await wait(1.5)
	refind()
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	check(state.get(&"cart") == 2 and wagon.call(&"seats") == 8, "the save brings the big cart back: eight seats")
	check(state.call(&"owns_plan", &"cart_small") and state.call(&"owns_plan", &"cart_big") and (state.call(&"owned_buildables") as Array).find(&"cart_big") < 0, "both plans are owned and neither cart is in the tray")
	await shot("k10_loaded")
	events.emit_signal(&"shop_opened")
	await wait(0.4)
	var shop: Control = find_script(main, "ShopCard")
	var buttons: Dictionary = shop.get(&"_buttons")
	check(buttons.has(&"cart_big") and (buttons[&"cart_big"] as BaseButton).disabled and not buttons.has(&"cart_small"), "the shop shows the big cart as owned")
	await shot("k11_shop_owned")
