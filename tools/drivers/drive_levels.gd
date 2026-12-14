extends SceneTree
## Powers by level and the level points (Design Bible: 'Powers by level and
## the level points (step C)'). A level every 10 points; a save from before
## points has its homes found and two for each attack defended. A Hunter at
## level 4: the shock trap's button locked under its padlock, a tap on it
## only a note. A bear scared off is two points and its note says so; level
## 5 has its banner with 'New power: Shock trap', the button is unlocked,
## the elder's mark is back and her offer shows the power with a tap and an
## aim to try; then her card is the class card again. Level 7's banner
## names a Hunter's dog (drive_dog has the dog itself). A change to the Mage at level 7 has all three, and
## 'Not now' still has her words on Wind and Blink. A Mage at level 4 has
## two locked buttons. 'Powers: all' unlocks; the settings' '+5 points'.
## PHASE=2: the points and the powers shown are saved.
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


var training: Control

func words() -> String:
	var steps: Array = training.get(&"steps")
	var at: int = training.get(&"at")
	return String((steps[at] as Array)[1]) if at < steps.size() else ""

func card_up() -> bool:
	return training.get(&"showing") and not training.get(&"offering")

## Wait for her next card and say whether it begins with `begins`.
func card(begins: String, longest: float = 4.0) -> bool:
	await until(card_up, longest)
	var ok: bool = card_up() and words().begins_with(begins) and not player.get(&"input_enabled")
	if not ok:
		print("      card: up=%s words='%s' wanted '%s'" % [str(card_up()), words(), begins])
	return ok

func tap_on() -> void:
	var panel: Rect2 = training.call(&"panel_rect")
	await click(panel.position + panel.size / 2.0)
	await wait(0.15)

func prompt() -> String:
	return String(training.get(&"prompt"))

func refresh() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")


func mid(c: Control) -> Vector2:
	return c.global_position + c.size * c.scale / 2.0

func celebration() -> Control:
	return hud_card("BuyCelebration")

func kinds(steps: Array, kind: int) -> int:
	var n: int = 0
	for step: Array in steps:
		if int(step[0]) == kind:
			n += 1
	return n

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	training = hud_card("ElderTraining")
	if phase_run == "2":
		check(state.get(&"points") == 35 and state.get(&"level") == 4, "after a relaunch: 35 points and level 4 (%d, %d)" % [state.get(&"points"), state.get(&"level")])
		check((state.get(&"powers_shown") as Array) == [&"trap", &"wind", &"blink"], "and the powers she has shown (%s)" % str(state.get(&"powers_shown")))
		print("FAILS %d" % fails)
		quit()
		return
	refresh()
	gate = Vector2i(212, 83)
	root.get_node("Events").connect(&"journey_noted", func(text: String) -> void: notes.append(text))
	test = hud_card("AttackTest")
	button = test.get(&"button")
	var second: Control = test.get(&"trap_button")
	var blink: Control = test.get(&"blink_button")
	var class_card: Control = hud_card("ClassCard")
	var bag: Control = hud_card("BagCard")
	var party: Control = celebration()
	var test_script: Script = load("res://ui/hud/attack_test.gd") as Script

	# --- Points and levels --------------------------------------------------------
	check(state.get(&"points") == 0 and state.get(&"level") == 1, "a new game: no points, level 1")
	check(state.call(&"level_for", 9) == 1 and state.call(&"level_for", 10) == 2 and state.call(&"level_for", 20) == 3 and state.call(&"level_for", 40) == 5 and state.call(&"level_for", 69) == 7, "a level every 10 points")
	state.set(&"points", 7)
	check(state.call(&"points_line") == "3 points to Level 2" and state.call(&"next_power_line") == "", "7 points: '3 points to Level 2', and no power named with no class")
	state.set(&"points", 9)
	check(state.call(&"points_line") == "1 point to Level 2", "9 points: '1 point to Level 2'")
	check(state.call(&"powers_held", &"hunter", 4) == 1 and state.call(&"powers_held", &"hunter", 5) == 2 and state.call(&"powers_held", &"hunter", 7) == 3 and state.call(&"powers_held", &"mage", 6) == 2 and state.call(&"powers_held", &"mage", 7) == 3 and state.call(&"powers_held", &"", 9) == 0, "powers held: one, two at level 5, three at 7, for the Hunter (her dog) as for the Mage")
	check(state.call(&"power_level", &"arrow") == 1 and state.call(&"power_level", &"trap") == 5 and state.call(&"power_level", &"wind") == 5 and state.call(&"power_level", &"blink") == 7, "the level each power comes at")

	# A save from before points.
	var old: Dictionary = state.call(&"to_save")
	old.erase("points")
	old["homes_found"] = 23
	old["attacks_defended"] = 3
	old["celebrated_level"] = 3
	state.call(&"load_save", old)
	await wait(0.6)
	refresh()
	check(state.get(&"points") == 29 and state.get(&"level") == 3 and state.call(&"celebration_owed") == &"", "a save from before points: 23 homes and 3 attacks are 29 points, level 3, nothing owed")
	old["attacks_defended"] = 9
	state.call(&"load_save", old)
	await wait(0.6)
	refresh()
	check(state.get(&"points") == 41 and state.get(&"level") == 5 and state.call(&"celebration_owed") == &"level", "one that passes a level is owed its celebration (%d points)" % state.get(&"points"))

	# --- A Hunter at level 4 ------------------------------------------------------
	state.set(&"homes_found", 34)
	state.set(&"points", 38)
	state.set(&"attacks_defended", 2)
	state.set(&"level", 4)
	state.set(&"celebrated_level", 4)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"storm_warned", true)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	state.set(&"carrots", 30)
	state.set(&"learned_class", &"hunter")
	state.set(&"trained", true)
	state.set(&"dens_marked", true)
	await wait(0.6)
	var e: Node2D = elder()
	await stand(cell_world(Vector2i(214, 83)))
	await wait(0.4)
	check(button.is_visible_in_tree() and second.is_visible_in_tree() and (second.get(&"locked_level") as int) == 5 and blink.is_visible_in_tree() and blink.get(&"power") == &"dog" and (blink.get(&"locked_level") as int) == 7, "at her ground: the arrow's button, the shock trap's locked until 5, the dog's until 7")
	check(not test_script.call(&"has_power", &"trap") and test_script.call(&"has_power", &"arrow"), "she has the arrow and not the trap")
	await shot("l1_locked_hunter")
	var seen: Image = await screen()
	var badge: Color = seen.get_pixelv(Vector2i(win(mid(second) + Vector2(40, -47) * second.scale.x)))
	check(badge.r < 0.5 and badge.g < 0.45, "the level's badge is drawn at the button's corner (%s)" % str(badge))
	notes.clear()
	await click(mid(second))
	await wait(0.3)
	check(notes == ["!Shock trap · Level 5"] and int((attack().get(&"taps") as Dictionary).get(&"trap", 0)) == 0 and group(&"shock_trap").is_empty(), "a tap on it only says 'Shock trap · Level 5' (%s)" % str(notes))
	await click(mid(second))
	await wait(0.2)
	check(notes.size() == 1, "a second tap at once does not say it again")
	check(state.call(&"points_line") == "2 points to Level 5" and state.call(&"next_power_line") == "Shock trap at Level 5", "the Journey page's lines: '2 points to Level 5', 'Shock trap at Level 5'")
	check(state.call(&"result_line") == "+1 point · 1 to Level 5", "an adoption's result reads '+1 point · 1 to Level 5' (%s)" % state.call(&"result_line"))
	bag.call(&"open")
	bag.call(&"show_page", &"journey")
	await wait(0.4)
	await shot("l2_journey")
	bag.call(&"close")
	await wait(0.3)
	await tap_elder(class_card)
	check(class_card.get(&"showing"), "nothing new to show: her card is the class card")
	await shot("l3_class_card_4")
	class_card.call(&"close")
	await wait(0.3)

	# --- Level 5: a bear scared off ------------------------------------------------
	await stand(cell_world(Vector2i(214, 83)))
	notes.clear()
	state.call(&"_turned_away", "The bear ran off")
	check(state.get(&"points") == 40 and state.get(&"level") == 5 and state.get(&"attacks_defended") == 3, "a bear scared off is two points: 40, level 5")
	check(notes.size() == 1 and notes[0] == "The bear ran off · +3 Heart Tokens · +2 points", "and its note says so (%s)" % str(notes))
	await until(func() -> bool: return party.get(&"banner"), 4.0)
	check(party.get(&"banner") and party.get(&"last") == &"level" and party.get(&"title") == "Level 5!" and (party.get(&"lines") as Array) == ["New power: Shock trap", "The elder will show you"] and party.get(&"new_power") == &"trap", "the banner: 'Level 5!', 'New power: Shock trap', 'The elder will show you' (%s)" % str(party.get(&"lines")))
	await shot("l4_level5")
	party.call(&"close_banner")
	await wait(0.5)
	check((second.get(&"locked_level") as int) == 0 and second.is_visible_in_tree() and test_script.call(&"has_power", &"trap"), "the shock trap's button is unlocked at once")
	check(state.call(&"next_power_line") == "Your dog at Level 7", "the next named for a Hunter is her dog, at level 7")
	check((load("res://ui/hud/elder_training.gd") as Script).call(&"owes_power"), "the elder has a power to show")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(await mark_seen(e), "her mark is back")
	await click(on_screen(e.position + Vector2(0, -50)))
	await until(func() -> bool: return training.get(&"offering"), 6.0)
	check(training.get(&"offering") and not class_card.get(&"showing"), "a tap on her brings her offer of it, not the class card")
	await shot("l5_offer")
	await click(center(training.get(&"train_button") as Control))
	check(await card("You have grown. Throw your Shock trap"), "'Train': her words on the Shock trap")
	await shot("l6_words")
	await tap_on()
	await stand(cell_world(Vector2i(214, 83)))
	await wait(0.4)
	check(prompt() == "Tap the Shock trap", "inside her fence: the prompt to tap it (%s)" % prompt())
	await click(mid(second))
	check(await card("Now hold the button"), "a tap throws it, and she goes on")
	await tap_on()
	await wait(0.3)
	check(prompt() == "Hold, aim, let go", "the prompt to aim")
	await settle()
	attack().set(&"_trap_cooldown", 0.0)
	await aim_and_fire(mid(second), Vector2(160, 0))
	check(await card("Good. Come back and practise any time."), "an aimed one, and her last card")
	await tap_on()
	await wait(0.5)
	check((state.get(&"powers_shown") as Array) == [&"trap"] and not training.get(&"begun") and not (load("res://ui/hud/elder_training.gd") as Script).call(&"owes_power"), "the power is shown and the session over")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(not await mark_seen(e), "her mark is gone")
	await tap_elder(class_card)
	check(class_card.get(&"showing"), "and her card is the class card again")
	await shot("l7_class_card_5")
	class_card.call(&"close")
	await wait(0.3)
	var again: Array = (load("res://ui/hud/elder_training.gd") as Script).call(&"session", true, true, false, false)
	check(kinds(again, 3) == 2 and kinds(again, 4) == 2, "'Train again' has a tap and an aim for the arrow and for the trap")

	# --- Level 7 for a Hunter -------------------------------------------------------
	state.call(&"add_points", 20)
	await until(func() -> bool: return party.get(&"banner"), 4.0)
	check(state.get(&"level") == 7 and party.get(&"title") == "Level 7!" and party.get(&"new_power") == &"dog" and (party.get(&"lines") as Array) == ["New power: Your dog", "The elder will show you"], "level 7's banner for a Hunter names her dog (%s)" % str(party.get(&"lines")))
	party.call(&"close_banner")
	await wait(0.5)
	check(state.call(&"powers_held") == 3 and (load("res://ui/hud/elder_training.gd") as Script).call(&"owes_power"), "three powers now, and the elder has the dog to show")

	# --- A change to the Mage at level 7 --------------------------------------------
	state.set(&"learned_class", &"mage")
	await stand(cell_world(Vector2i(214, 83)))
	await wait(0.5)
	check(button.get(&"power") == &"ice" and second.get(&"power") == &"wind" and (second.get(&"locked_level") as int) == 0 and blink.is_visible_in_tree() and (blink.get(&"locked_level") as int) == 0, "a Mage at level 7 has Ice, Wind and Blink at once")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(await mark_seen(e), "her mark is back: Wind and Blink are not shown")
	await click(on_screen(e.position + Vector2(0, -50)))
	await until(func() -> bool: return training.get(&"offering"), 6.0)
	await click(center(training.get(&"skip_button") as Control))
	check(await card("You have grown. Wind blows"), "'Not now': her words on Wind all the same")
	await tap_on()
	check(await card("Blink takes you"), "and on Blink")
	await tap_on()
	await wait(0.5)
	check((state.get(&"powers_shown") as Array) == [&"trap", &"wind", &"blink"] and not training.get(&"begun") and prompt() == "", "both are shown, with nothing to try")

	# --- A Mage at level 4 ------------------------------------------------------------
	state.set(&"points", 30)
	state.set(&"level", 4)
	state.set(&"celebrated_level", 7)
	await stand(cell_world(Vector2i(214, 83)))
	await wait(0.5)
	check(second.is_visible_in_tree() and (second.get(&"locked_level") as int) == 5 and blink.is_visible_in_tree() and (blink.get(&"locked_level") as int) == 7, "a Mage at level 4: Wind locked until 5 and Blink until 7")
	check(state.call(&"next_power_line") == "Wind at Level 5", "'Wind at Level 5'")
	await shot("l8_locked_mage")
	notes.clear()
	await click(mid(blink))
	await wait(0.3)
	check(notes == ["!Blink · Level 7"], "a tap on Blink says 'Blink · Level 7' (%s)" % str(notes))
	test_script.set(&"all_powers", true)
	await wait(0.3)
	check((second.get(&"locked_level") as int) == 0 and (blink.get(&"locked_level") as int) == 0, "'Powers: all' unlocks them whatever the level")
	test_script.set(&"all_powers", false)
	await wait(0.3)

	# --- The settings' '+5 points' ------------------------------------------------------
	var settings: Control = hud_card("SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	await shot("l9_settings")
	var more: BaseButton = find_named(settings, "TestPoints") as BaseButton
	check(more != null and more.is_visible_in_tree(), "the settings have a '+5 points' button")
	await click(center(more))
	await wait(0.5)
	check(state.get(&"points") == 35 and state.get(&"level") == 4 and not settings.visible and not party.get(&"banner"), "a tap gives five: 35 points, level 4 still, no banner")
	var saved: Dictionary = state.call(&"to_save")
	check(saved.get("points") == 35 and (saved.get("powers_shown") as Array) == ["trap", "wind", "blink"], "the points and the powers shown are in the save")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()
