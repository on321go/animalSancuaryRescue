extends SceneTree
## The elder, who teaches a class (Design Bible: 'The elder, who teaches a
## class' and 'The Mage's powers in a bear's and a wolf's visit'). No elder
## and no class in a new game. In phase 2 she stands outside the sanctuary's
## east gate on a cell of her own with a mark over her, and the Journey
## page's row says where. A tap on her opens the card and holds the player
## still; the Mage's tile learns the class, puts the card away, ticks the
## row with a note, takes her mark away, and gives the player her attack
## and her staff. No power buttons until a bear is out; then Ice, Wind and
## Blink, the staff's bolt put away. Ice holds the bear and takes half a
## part, and it flinches when the ice breaks; Wind blows it back and takes
## one part; Blink leaves it alone; a ring emptied by Ice sends it running
## once the ice breaks, counted and paid. The Hunter's tile changes the
## class with a note. The settings' class button goes round. An older save
## has no class. PHASE=2: the class is saved.
## It sets phase 2, the shovel and the first warnings as given, and stands
## the bear still as if sniffing rather than waiting out its walk.
var phase_run: String = OS.get_environment("PHASE")
var notes: Array[String] = []
var out: String = OS.get_environment("SHOTS")
var fails: int = 0
var main: Node
var state: Node
var clock: Node
var island: Node2D
var sanc: Node2D
var player: Node2D
var test: Control
var button: Control
var gate: Vector2i

const CELL: float = 64.0

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

## Seconds of the game's time.
func wait(s: float) -> void:
	await create_timer(s).timeout

## Seconds by the clock on the wall, whatever the game's speed.
func real(s: float) -> void:
	await create_timer(s, true, false, true).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func win(pos: Vector2) -> Vector2:
	return root.get_final_transform() * pos

func mouse(pos: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = win(pos)
	e.global_position = e.position
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func move(pos: Vector2) -> void:
	var m: InputEventMouseMotion = InputEventMouseMotion.new()
	m.position = win(pos)
	m.global_position = m.position
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(m)
	await process_frame
	await process_frame

func click(pos: Vector2) -> void:
	await mouse(pos, true)
	await mouse(pos, false)

func finger(index: int, pos: Vector2, down: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.pressed = down
	e.position = win(pos)
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func slide(index: int, pos: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.position = win(pos)
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func find_named(node: Node, named: String) -> Node:
	if node.name == named:
		return node
	for c: Node in node.get_children():
		var r: Node = find_named(c, named)
		if r: return r
	return null

func group(name: StringName) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for n: Node in main.get_tree().get_nodes_in_group(name):
		if not n.is_queued_for_deletion():
			found.append(n as Node2D)
	return found

func dummies() -> Array[Node2D]:
	var found: Array[Node2D] = group(&"practice_dummy")
	found.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.position.x < b.position.x)
	return found

func arrows() -> int:
	var n: int = 0
	for c: Node in player.get_parent().get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == "Arrow" and not c.is_queued_for_deletion():
			n += 1
	return n

func animal() -> Node2D:
	var found: Array[Node2D] = group(&"animal_dummy")
	return found[0] if found.size() > 0 else null

## Arrows stuck in the ground (not on a dummy), and where the last one is.
func stuck() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for c: Node in player.get_parent().get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == "OnceFx" and int(c.get(&"kind")) == 2 and not c.is_queued_for_deletion():
			found.append(c as Node2D)
	return found

## Put the stand-in animal at `at`, calm and whole, as if it had always
## stood there.
func place_animal(at: Vector2) -> void:
	var an: Node2D = animal()
	an.position = at
	an.set(&"_home", at)
	an.set(&"state", 0)
	an.set(&"nerve", 6.0)
	an.set(&"_quiet", 0.0)
	an.set(&"startles", 0)
	an.modulate.a = 1.0

func aim_and_fire(mid: Vector2, drag: Vector2) -> void:
	await mouse(mid, true)
	await real(0.3)
	await move(mid + drag)
	await mouse(mid + drag, false)

func attack() -> Node:
	return player.get_node_or_null(^"Attack")

func on_screen(world: Vector2) -> Vector2:
	return (island.get_viewport().get_canvas_transform() * world).round()

func stand(world: Vector2) -> void:
	player.call(&"stop")
	player.position = world
	player.get("camera").call(&"reset_smoothing")
	await wait(0.2)

func cell_world(cell: Vector2i) -> Vector2:
	return island.call(&"cell_to_world", cell)

## Stand `cells` to the right of a dummy, on its own row.
func stand_by(d: Node2D, cells: float) -> void:
	await stand(d.position + Vector2(cells * CELL, 0))

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.1)
		t += 0.1
	return t

func switch_test() -> void:
	var settings: Control = hud_card("SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var flip: BaseButton = find_named(settings, "TestAttack") as BaseButton
	await click(center(flip))
	await wait(0.2)
	settings.call(&"close")
	await wait(0.4)

func settle() -> void:
	# Let arrows land and the power come ready again.
	await until(func() -> bool: return arrows() == 0, 3.0)
	var a: Node = attack()
	if a:
		a.set(&"_cooldown", 0.0)
		a.set(&"_auto_wait", 0.0)

func mend() -> void:
	for d: Node2D in dummies():
		d.set(&"life", 6)
		d.set(&"down", 0.0)


func bear() -> Node2D:
	var all: Array[Node2D] = group(&"bear")
	return all[0] if not all.is_empty() else null

func put(b: Node2D, world: Vector2, nerve: float = -1.0) -> void:
	b.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", world)))
	b.set(&"state", 3)
	b.set(&"eating", &"sniff")
	b.set(&"_wait", 60.0)
	b.set(&"_hold", 0.0)
	b.set(&"_quiet", 0.0)
	b.set(&"nerve", float(b.get(&"ring")) if nerve < 0.0 else nerve)

func elder() -> Node2D:
	var all: Array[Node2D] = group(&"elder")
	return all[0] if not all.is_empty() else null

func rows() -> Array:
	return hud_card("BagCard").call(&"journey_rows")

func yellow(c: Color) -> bool:
	return absf(c.r - 0.965) < 0.08 and absf(c.g - 0.788) < 0.08 and absf(c.b - 0.271) < 0.1

func mark_seen(e: Node2D) -> bool:
	var seen: Image = await screen()
	var top: Vector2 = e.position + Vector2(-10, -97.0 - 34.0)
	for dy: int in [-3, 0, 3]:
		if yellow(seen.get_pixelv(Vector2i(win(on_screen(top + Vector2(0, dy)))))):
			return true
	return false

func tap_elder(card: Control) -> float:
	var e: Node2D = elder()
	await stand(cell_world(gate + Vector2i(1, 0)))
	await click(on_screen(e.position + Vector2(0, -50)))
	return await until(func() -> bool: return card.get(&"showing"), 6.0)

## Her training is passed over (drive_training covers it): any card of hers
## put away, the session ended and the save marked trained.
func pass_training() -> void:
	var training: Control = hud_card("ElderTraining")
	training.call(&"_put_away")
	training.call(&"_finish")
	state.set(&"trained", true)
	await wait(0.2)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	# Every power has its button here, as before the first-power rule (the
	# settings' Powers: all): drive_training covers a class's first power only.
	(load("res://ui/hud/attack_test.gd") as Script).set(&"all_powers", true)
	await wait(1.0)
	if phase_run == "2":
		check(state.get(&"learned_class") == &"mage" and (rows()[2] as Array) == [true, "Learn a class", "Mage"], "after a relaunch the class is still the Mage's and its row is ticked")
		print("FAILS %d" % fails)
		quit()
		return
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	gate = Vector2i(212, 83)  # Island.TRAINING_BASE: the dummies are counted from it
	root.get_node("Events").connect(&"journey_noted", func(text: String) -> void: notes.append(text))
	test = hud_card("AttackTest")
	button = test.get(&"button")
	var wind_button: Control = test.get(&"trap_button")
	var blink_button: Control = test.get(&"blink_button")
	var card: Control = hud_card("ClassCard")
	var visual: Node = player.get(&"visual")
	check(elder() == null and state.get(&"learned_class") == &"" and card != null and not card.get(&"showing") and test != null, "a new game: no elder, no class, the card put away")
	# Her homestead (Design Bible: 'The elder's homestead'): the farmhouse and
	# the fenced training ground are part of the island from the start; the
	# dummies and she herself come with phase 2.
	var grid: AStarGrid2D = island.get(&"grid")
	var consts: Dictionary = (island.get_script() as Script).get_script_constant_map()
	var ground: Rect2i = consts.TRAINING
	var gates: Array = consts.TRAINING_GATES
	var house: Node2D = null
	for thing: Node in (island.get(&"entities") as Node).get_children():
		if thing.get(&"kind") != null and thing.get(&"cell") == Vector2i(213, 76) and thing.get_script() == load("res://entities/props/obstacle.gd") and int(thing.get(&"kind")) == int((load("res://entities/props/obstacle.gd") as Script).get_script_constant_map().Kind.FARMHOUSE):
			house = thing
	var house_solid: bool = true
	for dy: int in [-1, 0]:
		for dx: int in range(-2, 2):
			house_solid = house_solid and grid.is_point_solid(Vector2i(213, 76) + Vector2i(dx, dy))
	check(house != null and house_solid, "the farmhouse stands north of the training ground and its cells are blocked")
	var fenced: bool = true
	var open_inside: bool = true
	for y: int in range(ground.position.y, ground.end.y):
		for x: int in range(ground.position.x, ground.end.x):
			var c: Vector2i = Vector2i(x, y)
			var edge: bool = x == ground.position.x or x == ground.end.x - 1 or y == ground.position.y or y == ground.end.y - 1
			if edge:
				fenced = fenced and grid.is_point_solid(c) != gates.has(c)
			else:
				open_inside = open_inside and not grid.is_point_solid(c)
	check(ground == Rect2i(210, 79, 28, 9) and gates == [Vector2i(210, 83), Vector2i(220, 87)] and fenced and open_inside, "the training ground: a fence on every cell round it but its west and south gates, open ground inside")
	var from_gate: Vector2i = (sanc.get(&"origin") as Vector2i) + Vector2i(21, 10)
	check(grid.get_id_path(from_gate, gate).size() > 0 and grid.get_id_path(from_gate, Vector2i(207, 83)).size() > 0, "a way to walk from the sanctuary's east gate to her yard and into the ground (%d cells)" % grid.get_id_path(from_gate, gate).size())
	check(dummies().is_empty() and group(&"animal_dummy").is_empty() and hud_card("MiniMap").call(&"elder_world") == Vector2.INF, "phase 1: no dummies there and no dot on the mini-map")
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"carrots", 30)
	await wait(0.4)
	var e: Node2D = elder()
	if e == null:
		print("FAIL  no elder in phase 2")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	var cell: Vector2i = island.call(&"world_to_cell", e.position)
	check(cell == Vector2i(208, 82) and grid.is_point_solid(cell) and cell == consts.ELDER_CELL, "phase 2: she stands at her farm, outside the training ground's west gate, on a cell of her own (%s)" % str(cell))
	var where: Array = []
	for d: Node2D in dummies():
		where.append((island.call(&"world_to_cell", d.position) as Vector2i) - gate)
	check(where.size() == 3 and where.has(Vector2i(4, 2)) and where.has(Vector2i(13, 2)) and group(&"animal_dummy").size() == 1 and island.call(&"world_to_cell", animal().position) == gate + Vector2i(17, 0), "three straw dummies and the stand-in animal stand in the ground, test off and no class (%s)" % str(where))
	check(attack() == null and not button.is_visible_in_tree(), "with no class: no attack on her and no buttons there")
	var dot: Vector2 = hud_card("MiniMap").call(&"elder_world")
	check(dot != Vector2.INF and island.call(&"world_to_cell", dot) == cell, "the mini-map marks where she is while there is a class to learn")
	await stand(cell_world(Vector2i(207, 84)))
	await shot("h1_yard")
	await stand(cell_world(Vector2i(213, 79)))
	await shot("h2_house")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(await mark_seen(e), "a mark floats over her (read from the screen)")
	check((rows()[2] as Array) == [false, "Learn a class", "At the elder's farm"], "the Journey page's row says where")
	await shot("e0_elder")

	# --- Her card ---------------------------------------------------------------
	var t: float = await tap_elder(card)
	var tiles: Array = card.get(&"tiles")
	check(card.get(&"showing") and not player.get(&"input_enabled") and tiles.size() == 3 and (tiles[0] as Control).is_visible_in_tree() and (tiles[1] as Control).is_visible_in_tree() and (tiles[2] as Control).is_visible_in_tree(), "a tap on her walks up and opens the card, the player held still (%.1f s)" % t)
	var panel: Rect2 = card.call(&"panel_rect")
	var view: Vector2 = root.get_visible_rect().size
	check(Rect2(Vector2.ZERO, view).encloses(panel) and panel.encloses(Rect2((tiles[0] as Control).global_position, (tiles[0] as Control).size)) and panel.encloses(Rect2((tiles[1] as Control).global_position, (tiles[1] as Control).size)) and panel.encloses(Rect2((tiles[2] as Control).global_position, (tiles[2] as Control).size)), "the card is whole on the screen with all three tiles on it")
	await shot("e1_card")
	await click(center(tiles[1] as Control))
	await wait(0.5)
	check(hud_card("ElderTraining").get(&"showing") and not card.get(&"showing"), "the Mage's tile: her training's first card is up")
	await pass_training()
	var a: Node = attack()
	check(state.get(&"learned_class") == &"mage" and not card.get(&"showing") and player.get(&"input_enabled"), "the Mage's tile: the class learned, the card away, the player free")
	check(a != null and a.get(&"mage") and visual.get(&"staff"), "she carries her attack and her staff")
	check(notes.has("Learn a class · Mage") and (rows()[2] as Array) == [true, "Learn a class", "Mage"], "a note says so and the Journey row is ticked with the class's name (%s)" % str(notes))
	check(((state.call(&"to_save") as Dictionary).get("learned_class") as String) == "mage", "the class is in the save")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(not await mark_seen(e), "her mark is gone")
	check(hud_card("MiniMap").call(&"elder_world") == Vector2.INF, "and the mini-map's dot with it")
	await wait(0.3)
	check(button.is_visible_in_tree() and wind_button.is_visible_in_tree() and blink_button.is_visible_in_tree() and button.get(&"power") == &"ice", "inside the training ground her three buttons show, with no bear out")
	await shot("h3_ground")
	await stand(cell_world(Vector2i(207, 84)))
	await wait(0.3)
	check(not button.is_visible_in_tree() and not wind_button.is_visible_in_tree() and not blink_button.is_visible_in_tree(), "outside its fence, no power buttons with no bear out")
	await stand(cell_world((sanc.get(&"origin") as Vector2i) + Vector2i(21, 10)))
	await wait(0.3)
	check(not button.is_visible_in_tree(), "nor at the sanctuary's gate")
	var bolts_before: int = int(a.get(&"bolt_shots"))
	var autos_before: int = int(a.get(&"auto_shots"))
	await shot("e2_staff")

	# --- A bear's visit as a Mage ------------------------------------------------
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	await stand(yard)
	state.call(&"call_bear")
	await until(func() -> bool: return bear() != null, 4.0)
	var b: Node2D = bear()
	if b == null or a == null:
		print("FAIL  no bear walked out")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	put(b, yard + Vector2(-4.0 * CELL, 0))
	await wait(0.4)
	var ring: float = float(b.get(&"ring"))
	check(button.is_visible_in_tree() and wind_button.is_visible_in_tree() and blink_button.is_visible_in_tree() and button.get(&"power") == &"ice" and wind_button.get(&"power") == &"wind" and blink_button.get(&"power") == &"blink", "with a bear out: Ice, Wind and Blink at the right thumb")
	(load("res://ui/hud/attack_test.gd") as Script).set(&"all_powers", false)
	await wait(0.2)
	check(button.is_visible_in_tree() and (wind_button.get(&"locked_level") as int) == 5 and (blink_button.get(&"locked_level") as int) == 7, "with Powers: mine, Ice is there in a visit and Wind and Blink are locked")
	(load("res://ui/hud/attack_test.gd") as Script).set(&"all_powers", true)
	await wait(0.2)
	await wait(1.6)
	check(int(a.get(&"bolt_shots")) == bolts_before and int(a.get(&"auto_shots")) == autos_before, "the staff's bolt is put away: nothing fired in two seconds four cells from the bear")
	var was: Vector2 = b.position
	await click(center(button))
	await until(func() -> bool: return b.call(&"is_held"), 2.0)
	check(b.call(&"is_held") and absf(float(b.get(&"nerve")) - (ring - 0.5)) < 0.001 and b.position.distance_to(was) < 1.0, "Ice tapped: the bear held in the ice where it stands, half a part gone (%.1f of %d)" % [float(b.get(&"nerve")), int(ring)])
	await wait(1.0)
	await shot("e3_bear_ice")
	check(b.call(&"is_held") and b.position.distance_to(was) < 1.0 and absf(float(b.get(&"nerve")) - (ring - 0.5)) < 0.001, "a second on it is still held, in its place, its ring not filling back")
	await until(func() -> bool: return not b.call(&"is_held"), 3.0)
	await wait(0.4)
	var stepped: float = b.position.distance_to(was)
	check(not b.call(&"is_held") and stepped > 20.0 and stepped < 40.0 and b.call(&"is_about") and not a.call(&"ready_for", &"ice"), "the ice breaks after two and a half seconds and it flinches half a step back (%d px); Ice is waiting" % int(stepped))

	# Wind.
	put(b, yard + Vector2(-3.0 * CELL, 0))
	(a.get(&"_mage_waits") as Dictionary).clear()
	await wait(0.2)
	was = b.position
	await click(wind_button.global_position + wind_button.size * wind_button.scale / 2.0)
	await wait(0.5)
	await shot("e4_bear_wind")
	# Its flinch over, before it has set off for the garden again.
	await until(func() -> bool: return int(b.get(&"state")) != 1, 2.0)
	var blown: float = was.x - b.position.x
	check(int(a.get(&"wind_casts")) == 1 and absf(float(b.get(&"nerve")) - (ring - 1.0)) < 0.001 and blown > CELL * 0.9 and blown <= 3.0 * CELL + 4.0 and b.call(&"is_about"), "Wind tapped: blown back %d px (three cells is 192) and one part gone" % int(blown))

	# Blink.
	put(b, yard + Vector2(-5.0 * CELL, 0))
	(a.get(&"_mage_waits") as Dictionary).clear()
	await stand(yard)
	var stood: Vector2 = player.position
	await click(blink_button.global_position + blink_button.size * blink_button.scale / 2.0)
	await wait(0.4)
	check(int(a.get(&"blinks")) == 1 and player.position.distance_to(stood) > CELL and float(b.get(&"nerve")) == ring, "Blink tapped: she jumps (%d px) and the bear is left alone" % int(player.position.distance_to(stood)))

	# A ring emptied by Ice.
	await stand(yard)
	put(b, yard + Vector2(-4.0 * CELL, 0), 0.5)
	(a.get(&"_mage_waits") as Dictionary).clear()
	var defended: int = state.get(&"attacks_defended")
	var tokens: int = state.get(&"tokens")
	await click(center(button))
	await until(func() -> bool: return b.call(&"is_held"), 2.0)
	check(b.call(&"is_held") and float(b.get(&"nerve")) == 0.0 and state.get(&"bear_about"), "its last half part taken by Ice: empty, and still held in the ice")
	await until(func() -> bool: return not state.get(&"bear_about"), 30.0)
	check(not state.get(&"bear_about") and state.get(&"attacks_defended") == defended + 1 and state.get(&"tokens") == tokens + 3, "the ice breaks and it runs for the woods: counted, and 3 Heart Tokens")
	await wait(0.3)
	check(not button.is_visible_in_tree() and not blink_button.is_visible_in_tree(), "the buttons go away with the bear")

	# --- Changing class ------------------------------------------------------------
	t = await tap_elder(card)
	await shot("e5_change")
	await click(center(tiles[0] as Control))
	await wait(0.5)
	await pass_training()
	check(state.get(&"learned_class") == &"hunter" and not card.get(&"showing") and not visual.get(&"staff") and not a.get(&"mage") and notes.has("Learn a class · now a Hunter") and (rows()[2] as Array) == [true, "Learn a class", "Hunter"], "the Hunter's tile changes the class for nothing: no staff, a note, the row still ticked")
	t = await tap_elder(card)
	await click(center(tiles[0] as Control))
	await wait(0.4)
	check(state.get(&"learned_class") == &"hunter" and not card.get(&"showing"), "a tap on the class she has puts the card away and changes nothing")

	# --- The settings' class button ------------------------------------------------
	var settings: Control = hud_card("SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var flip: BaseButton = find_named(settings, "TestClass") as BaseButton
	var seen_classes: Array = []
	for i: int in 4:
		await click(center(flip))
		await wait(0.2)
		seen_classes.append(state.get(&"learned_class"))
	check(find_named(settings, "TestMage") == null and seen_classes == [&"mage", &"warrior", &"", &"hunter"], "a debug build's class button goes round: Mage, Warrior, none, Hunter (%s)" % str(seen_classes))
	await shot("e6_settings")
	settings.call(&"close")
	await wait(0.3)

	# --- An older save, and this one -------------------------------------------------
	var saved: Dictionary = state.call(&"to_save")
	saved.erase("learned_class")
	state.call(&"load_save", saved)
	check(state.get(&"learned_class") == &"", "a save from before the elder loads with no class")
	await wait(0.3)
	state.set(&"learned_class", &"mage")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()
