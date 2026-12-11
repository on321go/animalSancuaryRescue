extends SceneTree
## Chicks. Three hatch together at a coop on its second morning, with
## nothing to tap; each follows one of the coop's first two hens, never far
## from her, is walked through, and answers a tap with a hop and a heart. At
## dusk they are in the coop with her, in the morning out again. Seven
## mornings after hatching they are hens: five to the coop, no more chicks,
## five eggs a morning and 10 held. A coop moved keeps its count; one taken
## away and built again starts over. An older save's coop starts its count
## on loading. Read from the screen: a chick's yellow near its hen.
## PHASE=2: how far along each coop is, its chicks and grown hens are saved.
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


func chicks() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node in main.get_tree().get_nodes_in_group(&"chick"):
		if not node.is_queued_for_deletion():
			found.append(node as Node2D)
	return found

func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

## How many pixels of a chick's down show round a place on the screen.
func down(seen: Image, at: Vector2, reach: float = 30.0) -> int:
	var count: int = 0
	for y: int in range(int(at.y - reach), int(at.y + reach)):
		for x: int in range(int(at.x - reach), int(at.x + reach)):
			if x < 0 or y < 0 or x >= seen.get_width() or y >= seen.get_height():
				continue
			var c: Color = seen.get_pixel(x, y)
			if c.r > 0.9 and c.g > 0.75 and c.g < 0.92 and c.b > 0.2 and c.b < 0.4:
				count += 1
	return count

func mornings(n: int) -> void:
	for i: int in n:
		await next_morning()

func chicks_at(cell: Vector2i) -> int:
	return state.call(&"coop_chicks", cell)

func hens_at(cell: Vector2i) -> int:
	return state.call(&"coop_hens", cell)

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
	var COOP: StringName = state.get(&"COOP")
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		await wait(0.3)
		var young: Vector2i
		var old: Vector2i
		for coop: Node2D in coops():
			if hens_at(coop.get(&"cell")) == 5:
				old = coop.get(&"cell")
			else:
				young = coop.get(&"cell")
		check(coops().size() == 2 and hens_at(old) == 5 and chicks_at(old) == 0, "the coop whose chicks were grown has its five hens again")
		check(hens_at(young) == 2 and chicks_at(young) == 3 and state.call(&"coop_age", young) == 4, "the other is on its fourth morning with three chicks")
		check(hens().size() == 7 and chicks().size() == 3, "seven hens and three chicks walk about (%d, %d)" % [hens().size(), chicks().size()])
		check(eggs_in(old) == 5, "and the five eggs that waited are there (%d)" % eggs_in(old))
		await click(center(title.get(&"_continue")))
		await mornings(5)
		check(hens_at(young) == 5 and chicks().is_empty() and hens().size() == 10, "five mornings on its chicks are hens too: ten hens, no chicks")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var data: Resource = state.call(&"buildable_by_id", COOP)
	check(state.get(&"COOP_CHICKS") == 3 and state.get(&"CHICK_HATCH") == 2 and state.get(&"CHICK_GROWS") == 7, "three chicks, hatched on the second morning, grown seven mornings later")
	(state.get(&"plans") as Array).append(COOP)
	(state.get(&"shed") as Dictionary)[&"wood"] = 40
	(state.get(&"shed") as Dictionary)[&"feather"] = 20
	var spots: Array[Vector2i] = []
	for y: int in range(13, 0, -1):
		for x: int in range(17, 2, -1):
			if spots.size() < 4 and sanc.call(&"can_build_at", Vector2i(x, y), data) and sanc.call(&"can_build_at", Vector2i(x, y + 1), data) and x % 3 == 1 and y % 3 == 1:
				spots.append(Vector2i(x, y))
	print("spots ", spots)
	player.position = sanc.position + (Vector2(spots[0]) + Vector2(1.5, 2.5)) * 64.0
	player.get("camera").call(&"reset_smoothing")
	var A: Vector2i = spots[0]
	check(sanc.call(&"try_build", COOP, A) == &"ok", "a coop is built")
	await wait(0.4)
	check(state.call(&"coop_age", A) == 0 and chicks_at(A) == 0 and hens_at(A) == 2 and chicks().is_empty() and hens().size() == 2, "a new coop has two hens and no chicks")
	check(state.call(&"coop_age", spots[3]) == -1 and chicks_at(spots[3]) == 0 and hens_at(spots[3]) == 0, "a bare cell has neither")
	await next_morning()
	check(chicks_at(A) == 0 and chicks().is_empty() and eggs_in(A) == 2, "the first morning: two eggs, no chicks yet")
	var before: Image = await screen()
	await next_morning()
	await wait(0.4)
	var coop: Node2D = coop_at(A)
	check(chicks_at(A) == 3 and chicks().size() == 3 and (coop.get(&"chicks") as Array).size() == 3, "the second morning three chicks have hatched, with nothing tapped (%d)" % chicks().size())
	check(hens_at(A) == 2 and hens().size() == 2 and eggs_in(A) == 4, "the hens are still two, and no egg was taken for them (%d eggs)" % eggs_in(A))
	var first_two: Array = (coop.get(&"hens") as Array).slice(0, 2)
	var led: bool = true
	for chick: Node2D in chicks():
		led = led and first_two.has(chick.get(&"leader")) and chick.visible and not chick.get(&"inside")
	check(led, "each follows one of the coop's two hens, out by day")
	# Following: wherever the hens go, the chicks are near.
	var near: bool = true
	var far: float = 0.0
	var moved: float = 0.0
	var starts: Array[Vector2] = []
	var behind: bool = false
	for chick: Node2D in chicks():
		starts.append(chick.position)
	for i: int in 30:
		await wait(0.5)
		for chick: Node2D in chicks():
			far = maxf(far, chick.position.distance_to((chick.get(&"leader") as Node2D).position))
			behind = behind or coop.call(&"hides", chick.position, 0.0, 0.0)
		for one: Node2D in hens():
			behind = behind or coop.call(&"hides", one.position, 0.0, 0.0)
	for i: int in chicks().size():
		moved = maxf(moved, chicks()[i].position.distance_to(starts[i]))
	check(not behind, "and no hen or chick is ever behind the coop's picture")
	check(far < 120.0 and moved > 10.0, "over fifteen seconds no chick is ever far from its hen, and they move about (%.0f at most, moved %.0f)" % [far, moved])
	# On the screen.
	for one: Node2D in hens():
		one.set_process(false)
	for chick: Node2D in chicks():
		chick.call(&"_stop")
		chick.set_process(false)
	# A hen or the player standing in front of a chick hides it, as they
	# should: they are out of the picture while it is read. The coop never
	# hides one (the hens keep out from behind it), so it stays.
	for one: Node2D in hens():
		one.visible = false
	player.visible = false
	await wait(0.2)
	var seen: Image = await screen()
	for one: Node2D in hens():
		one.visible = true
	player.visible = true
	var drawn: bool = true
	for chick: Node2D in chicks():
		drawn = drawn and down(seen, on_screen(chick, Vector2(0, -8)), 14.0) > 20 and down(before, on_screen(chick, Vector2(0, -8)), 14.0) < 5
	check(drawn, "on the screen: yellow down where each chick stands, and none there the morning before")
	chicks()[0].visible = false
	await wait(0.2)
	var hidden: Image = await screen()
	check(down(hidden, on_screen(chicks()[0], Vector2(0, -8)), 14.0) < down(seen, on_screen(chicks()[0], Vector2(0, -8)), 14.0), "and less of it with that chick hidden")
	chicks()[0].visible = true
	await shot("h1_chicks")
	# A tap.
	var pet: Node2D = chicks()[0]
	check(pet.call(&"is_hit", pet.global_position + (pet.get(&"pick_offset") as Vector2)), "a chick can be tapped")
	var cards_before: bool = (hud_card("AnimalCard") as Control).visible
	await click(on_screen(pet, pet.get(&"pick_offset")))
	await wait(2.5)
	var heart: bool = false
	for child: Node in pet.get_children():
		heart = heart or (child.get_script() as Script).get_global_name() == "Emote"
	check(heart or pet.get(&"_happy") > 0.0, "a tap gives a hop and a heart")
	check((hud_card("AnimalCard") as Control).visible == cards_before, "and opens no card")
	for one: Node2D in hens():
		one.set_process(true)
	for chick: Node2D in chicks():
		chick.set_process(true)
	# Dusk and morning.
	clock.set(&"day_seconds", float(clock.get(&"DUSK_AT")) + 1.0)
	var all_in: bool = false
	for i: int in 40:
		await wait(0.5)
		all_in = true
		for one: Node2D in hens() + chicks():
			all_in = all_in and one.get(&"inside") and not one.visible
		if all_in:
			break
	check(all_in, "at dusk the chicks are in the coop with the hens")
	check(not pet.call(&"is_hit", pet.global_position + (pet.get(&"pick_offset") as Vector2)), "a chick in the coop cannot be tapped")
	await next_morning()
	await wait(1.0)
	var all_out: bool = true
	for one: Node2D in hens() + chicks():
		all_out = all_out and not one.get(&"inside") and one.visible
	check(all_out and chicks().size() == 3, "the next morning they are all out again, still three")
	# Moving keeps the count.
	check(sanc.call(&"try_move", A, spots[2]) == &"ok", "the coop is moved")
	await wait(0.4)
	check(state.call(&"coop_age", spots[2]) == 3 and chicks().size() == 3 and hens().size() == 2, "a coop moved keeps its chicks and its count")
	check(sanc.call(&"try_move", spots[2], A) == &"ok", "and moved back")
	await wait(0.4)
	# Growing up.
	state.call(&"collect_eggs", A)
	state.set(&"eggs", 0)
	await mornings(5)
	check(state.call(&"coop_age", A) == 8 and chicks_at(A) == 3 and chicks().size() == 3 and hens_at(A) == 2, "on the sixth morning after hatching they are still chicks")
	check(eggs_in(A) == 6 and state.call(&"coop_eggs_max", A) == 6, "and the coop still holds 6 eggs")
	state.call(&"collect_eggs", A)
	state.set(&"eggs", 0)
	await next_morning()
	await wait(0.4)
	check(chicks_at(A) == 0 and chicks().is_empty() and hens_at(A) == 5 and hens().size() == 5, "seven mornings after hatching they are hens: five hens and no chicks (%d, %d)" % [hens().size(), chicks().size()])
	check(eggs_in(A) == 5, "and they lay that morning: five eggs (%d)" % eggs_in(A))
	await next_morning()
	await next_morning()
	check(eggs_in(A) == 10 and state.call(&"coop_eggs_max", A) == 10, "the coop now holds 10 and no more (%d)" % eggs_in(A))
	await mornings(10)
	check(chicks_at(A) == 0 and hens_at(A) == 5 and hens().size() == 5, "no more chicks hatch, however long")
	await wait(1.5)
	await shot("h2_five_hens")
	# Taken away and built again.
	sanc.call(&"remove_built", A)
	await wait(0.4)
	check(state.call(&"built_count", COOP) == 0 and hens().is_empty() and chicks().is_empty(), "the coop is taken away, and its hens go with it")
	check(sanc.call(&"try_build", COOP, A) == &"ok", "built again")
	await wait(0.4)
	check(hens_at(A) == 2 and state.call(&"coop_age", A) == 0 and hens().size() == 2, "it starts over with two hens")
	# An older save.
	await mornings(3)
	check(chicks_at(A) == 3, "(three mornings on: chicks)")
	var kept: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	var older: Dictionary = kept.duplicate(true)
	for piece: Dictionary in older.placed:
		piece.erase("brood")
	state.call(&"load_save", older)
	check(state.call(&"coop_age", A) == 0 and chicks_at(A) == 0 and hens_at(A) == 2, "an older save's coop starts its count on loading: two hens, no chicks")
	state.set(&"day", int(state.get(&"day")) + 2)
	check(chicks_at(A) == 3, "and has chicks two mornings later")
	state.call(&"load_save", kept)
	check(state.call(&"coop_age", A) == 3 and chicks_at(A) == 3, "and the game is as it was")
	# What phase 2 finds: one coop with grown hens and 5 eggs, one on its fourth morning.
	for piece: Dictionary in state.get(&"placed"):
		if piece.id == "coop":
			piece.brood = int(state.get(&"day")) - 9
			piece.laid = int(state.get(&"day")) - 1
			piece.eggs = 0
	check(sanc.call(&"try_build", COOP, spots[1]) == &"ok", "(a second coop)")
	await mornings(4)
	for piece: Dictionary in state.get(&"placed"):
		if piece.id == "coop" and int(piece.x) == A.x and int(piece.y) == A.y:
			piece.laid = int(state.get(&"day")) - 1
			piece.eggs = 0
	check(hens_at(A) == 5 and eggs_in(A) == 5 and chicks_at(spots[1]) == 3 and state.call(&"coop_age", spots[1]) == 4, "(left for the relaunch: five hens and 5 eggs at one, three chicks at the other)")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
