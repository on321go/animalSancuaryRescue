extends SceneTree
## The elder's training and her words (Design Bible: 'The training and her
## words (step B)'). Learning the Hunter's class with no pals starts the
## session: her opening card, then the automatic attack and the Whistling
## arrow (a tap, then an aim), each with its prompt, Call left out; the
## prompt is put away outside her fence and her mark comes back; the shock
## trap's button is locked. Then what she has to tell, the dens marked on the
## mini-map and the Journey row, and the save marked trained. 'Train again'
## with a pal has the Call part. A bear about makes the session wait. A
## change of class runs the new class's attack and power. The settings'
## Powers button shows every power. A save with a class and no training
## gets her offer: 'Not now' still tells the story and marks the map.
## PHASE=2: trained and the dens' mark are saved.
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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	training = hud_card("ElderTraining")
	if phase_run == "2":
		check(state.get(&"learned_class") == &"mage" and state.get(&"trained") == true and state.get(&"dens_marked") == true, "after a relaunch: the class, trained and the dens' mark are all still there")
		check((rows()[3] as Array) == [false, "Find the Wolf Den and Bear Cave", "0 of 2"], "and the Journey row counts none found")
		check((hud_card("MiniMap").call(&"den_ring", &"wolf") as Vector3) != Vector3.INF and not training.get(&"begun"), "the rings are on the map and no session has begun")
		print("FAILS %d" % fails)
		quit()
		return
	refresh()
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	gate = Vector2i(212, 83)
	root.get_node("Events").connect(&"journey_noted", func(text: String) -> void: notes.append(text))
	test = hud_card("AttackTest")
	button = test.get(&"button")
	var second: Control = test.get(&"trap_button")
	var blink: Control = test.get(&"blink_button")
	var call: Control = test.get(&"call_button")
	var class_card: Control = hud_card("ClassCard")
	var map: Control = hud_card("MiniMap")
	var again: Control = class_card.get(&"again")
	check(training != null and not training.get(&"showing") and state.get(&"trained") == false and state.get(&"dens_marked") == false, "a new game: no training, nothing marked")
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"storm_warned", true)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	state.set(&"carrots", 30)
	await wait(0.5)
	var e: Node2D = elder()
	check((map.call(&"den_ring", &"wolf") as Vector3) == Vector3.INF and (rows()[3] as Array) == [false, "Find the Wolf Den and Bear Cave", "0 of 2"], "before her training: no rings on the map and the row counts none found")

	# --- The Hunter, with no pals ------------------------------------------------
	var t: float = await tap_elder(class_card)
	check(class_card.get(&"showing") and not again.visible, "her card opens as before, with no 'Train again' yet")
	await shot("t0_card")
	var tiles: Array = class_card.get(&"tiles")
	await click(center(tiles[0] as Control))
	check(state.get(&"learned_class") == &"hunter" and training.get(&"begun") and not state.get(&"trained"), "the Hunter's tile learns the class and the session begins")
	check(await card("A Hunter! Good."), "her opening card is up at the bottom and holds the player still")
	await shot("t1_opening")
	var panel: Rect2 = training.call(&"panel_rect")
	check(panel.position.y > 720.0 * 0.6 and panel.end.y <= 720.0, "the card is at the bottom of the screen (%s)" % str(panel))
	await tap_on()
	check(await card("Now your bow. It looses by itself"), "with no pals the Call cards are left out: the bow comes next")
	await tap_on()
	await wait(0.3)
	check(prompt() == "Go into the training ground" and player.get(&"input_enabled") and not await mark_seen(e), "the card is put away, she may walk, and the prompt sends her in; no mark over the elder")
	await stand(cell_world(Vector2i(212, 80)))
	await wait(0.3)
	check(prompt() == "Stand near a straw dummy" and (attack().get(&"auto_shots") as int) == 0, "inside the fence, away from the dummies: the prompt for the automatic attack")
	check(button.is_visible_in_tree() and button.get(&"power") == &"arrow" and second.is_visible_in_tree() and (second.get(&"locked_level") as int) == 5 and blink.is_visible_in_tree() and (blink.get(&"locked_level") as int) == 7, "the Whistling arrow's button is there, the shock trap's is locked until level 5 and the dog's until 7")
	await shot("t2_prompt")
	await stand(cell_world(Vector2i(207, 84)))
	await wait(0.4)
	check(prompt() == "" and training.get(&"waiting") and await mark_seen(e), "outside the fence the prompt is put away and her mark is back")
	await stand(cell_world(Vector2i(212, 80)))
	await wait(0.3)
	check(prompt() == "Stand near a straw dummy", "back inside it goes on where it was")
	var ds: Array[Node2D] = dummies()
	await stand_by(ds[0], -2.0)
	t = await until(card_up, 8.0)
	check(await card("Good. Your bow is for straw") and (attack().get(&"auto_shots") as int) >= 3, "three arrows at a dummy and her next card comes (%d shots, %.1f s)" % [attack().get(&"auto_shots"), t])
	await tap_on()
	check(await card("Last, your Whistling arrow."), "then the power's card")
	await tap_on()
	await wait(0.3)
	check(prompt() == "Tap the Whistling arrow", "and its prompt")
	await settle()
	await click(center(button))
	check(await card("Now hold the button, drag to aim"), "a tap that fires brings the aiming card")
	await tap_on()
	await wait(0.3)
	check(prompt() == "Hold, aim, let go", "and its prompt")
	await settle()
	await aim_and_fire(center(button), Vector2(-220, -120))
	check(await card("A whistle like that startles"), "an aimed arrow let go away from everything still counts")
	await shot("t3_power_done")
	await tap_on()
	check(await card("When you have a pal of your own"), "with no pals she says Call will wait")
	await tap_on()
	check(await card("Now listen. There have been strange attacks"), "what she has to tell, 1")
	await tap_on()
	check(await card("Your powers are never to hurt an animal."), "2")
	await tap_on()
	check(await card("But if you meet something evil") and not state.get(&"dens_marked"), "3, and nothing marked yet")
	await tap_on()
	check(await card("Something is not right out west. I have marked your map: bears in Kind Woods, wolves by the lagoon.") and state.get(&"dens_marked") and notes.has("Find the Wolf Den and Bear Cave · Marked on your map"), "4: the dens are marked as she says so, with a note (%s)" % str(notes))
	await shot("t4_marked")
	await tap_on()
	check(await card("More powers will come as you grow.") and not state.get(&"trained"), "her last card")
	await tap_on()
	await wait(0.4)
	check(state.get(&"trained") and not training.get(&"begun") and not training.get(&"showing") and prompt() == "" and player.get(&"input_enabled"), "the session is over and the save is marked trained")
	check((rows()[3] as Array) == [false, "Find the Wolf Den and Bear Cave", "0 of 2"], "the Journey row counts none found")
	var wolf_ring: Vector3 = map.call(&"den_ring", &"wolf")
	var bear_ring: Vector3 = map.call(&"den_ring", &"bear")
	var wolf_at: Vector2 = map.call(&"marker_at", cell_world(Vector2i(34, 112)))
	var bear_at: Vector2 = map.call(&"marker_at", cell_world(Vector2i(106, 36)))
	check(Vector2(wolf_ring.x, wolf_ring.y).distance_to(wolf_at) < 0.01 and Vector2(bear_ring.x, bear_ring.y).distance_to(bear_at) < 0.01 and absf(wolf_ring.z - 14.0 * 244.0 / 346.0) < 0.01 and absf(bear_ring.z - wolf_ring.z) < 0.01, "two rings on the mini-map: round 34, 112 and 106, 36, 14 cells wide (%.1f px)" % wolf_ring.z)
	check(island.call(&"section_at", Vector2i(34, 112)) == 2 and island.call(&"section_at", Vector2i(106, 36)) == 1, "the wolf's middle is in Duck Pond and the bear's in Kind Woods")
	check(map.call(&"elder_world") == Vector2.INF and not await mark_seen(e), "her dot and her mark are gone")
	await shot("t5_map")

	# --- Train again, with a pal: the Call part ---------------------------------
	state.call(&"give_test_pal")
	await wait(0.6)
	t = await tap_elder(class_card)
	check(class_card.get(&"showing") and again.visible, "her card has 'Train again' now")
	await shot("t6_again")
	await click(center(again))
	check(not class_card.get(&"showing") and await card("First, your pals."), "'Train again' with a pal: no opening, the Call card first")
	await tap_on()
	var an: Node2D = animal()
	await stand(an.position + Vector2(-4.0 * CELL, 0))
	await wait(0.4)
	check(prompt() == "Walk up to the pretend animal and press Call" and call.is_visible_in_tree() and not call.get(&"disabled"), "its prompt, and Call can be pressed with the pal at home")
	var noises: int = (load("res://entities/animal/pal.gd") as Script).get(&"noises")
	await click(center(call))
	t = await until(card_up, 14.0)
	check(await card("See them run in and make a racket?") and int((load("res://entities/animal/pal.gd") as Script).get(&"noises")) > noises, "the pal's noise at the stand-in brings her next card (%.1f s)" % t)
	await tap_on()
	check(await card("Now your bow."), "then the bow")
	await tap_on()
	await stand(cell_world(Vector2i(212, 80)))
	await wait(0.3)
	check(prompt() == "Stand near a straw dummy", "its prompt")
	# A bear about: the session waits.
	state.set(&"bear_about", true)
	await wait(0.3)
	check(prompt() == "" and training.get(&"waiting"), "while a bear is about the prompt is put away and the session waits")
	state.set(&"bear_about", false)
	await wait(0.3)
	check(prompt() == "Stand near a straw dummy" and state.get(&"trained"), "and goes on after; nothing about 'Train again' changes the save")

	# --- A change of class: the Mage's attack and power -------------------------
	t = await tap_elder(class_card)
	check(class_card.get(&"showing"), "with a session running a tap on her opens her card")
	await click(center(tiles[1] as Control))
	check(state.get(&"learned_class") == &"mage" and await card("Now your staff. It casts by itself"), "the Mage's tile: her staff's card comes first, no opening and no Call")
	await tap_on()
	await mend()
	ds = dummies()
	await stand_by(ds[0], -2.0)
	t = await until(card_up, 10.0)
	check(await card("Good. Your staff is for straw"), "three bolts (%.1f s)" % t)
	check(button.get(&"power") == &"ice", "the first button is Ice")
	await tap_on()
	check(await card("Last, Ice."), "Ice's card")
	await tap_on()
	await wait(0.3)
	check(prompt() == "Tap Ice" and button.is_visible_in_tree() and (second.get(&"locked_level") as int) == 5 and (blink.get(&"locked_level") as int) == 7, "its prompt; Wind and Blink are locked until levels 5 and 7")
	await shot("t7_mage")
	await click(center(button))
	check(await card("Now hold the button"), "a tapped Ice")
	await tap_on()
	await wait(0.3)
	(attack().get(&"_mage_waits") as Dictionary)[&"ice"] = 0.0
	await aim_and_fire(center(button), Vector2(-220, -120))
	check(await card("Ice holds a big animal still for a moment."), "an aimed Ice")
	await tap_on()
	await wait(0.4)
	check(not training.get(&"begun") and not training.get(&"showing") and state.get(&"trained") and player.get(&"input_enabled"), "and that is all: no story the second time")

	# --- The settings' Powers button ---------------------------------------------
	var settings: Control = hud_card("SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var flip: BaseButton = find_named(settings, "TestPowers") as BaseButton
	check(flip != null, "a debug build's settings have the Powers button")
	await click(center(flip))
	await shot("t8_settings")
	settings.call(&"close")
	await wait(0.4)
	check(second.is_visible_in_tree() and second.get(&"power") == &"wind" and blink.is_visible_in_tree(), "Powers: all shows Wind and Blink")
	await shot("t9_all")
	settings.call(&"open")
	await wait(0.3)
	await click(center(flip))
	settings.call(&"close")
	await wait(0.4)
	check((second.get(&"locked_level") as int) == 5 and (blink.get(&"locked_level") as int) == 7, "Powers: mine locks them again")

	# --- A save with a class and no training --------------------------------------
	var saved: Dictionary = state.call(&"to_save")
	check(saved.get("trained") == true and saved.get("dens_marked") == true, "both are in the save")
	saved.erase("trained")
	saved.erase("dens_marked")
	state.call(&"load_save", saved)
	await wait(0.6)
	refresh()
	e = elder()
	check(state.get(&"learned_class") == &"mage" and not state.get(&"trained") and not state.get(&"dens_marked"), "a save from before the training keeps its class and is not trained")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(map.call(&"elder_world") != Vector2.INF and await mark_seen(e), "her mark and her dot are back")
	await click(on_screen(e.position + Vector2(0, -50)))
	await until(func() -> bool: return training.get(&"offering"), 6.0)
	check(training.get(&"offering") and not class_card.get(&"showing") and not player.get(&"input_enabled"), "a tap on her brings her offer, not the class card")
	await shot("t10_offer")
	await click(center(training.get(&"skip_button") as Control))
	check(await card("Now listen."), "'Not now': the story all the same")
	await tap_on()
	await tap_on()
	await tap_on()
	check(await card("Something is not right out west. I have marked your map: bears in Kind Woods, wolves by the lagoon.") and state.get(&"dens_marked"), "and the dens marked")
	await tap_on()
	await wait(0.4)
	check(state.get(&"trained") and not training.get(&"begun") and not training.get(&"showing"), "then it is over, with no practice, and the save is trained")
	# The same save again, and 'Train' this time.
	state.call(&"load_save", saved)
	await wait(0.6)
	refresh()
	e = elder()
	await stand(cell_world(gate + Vector2i(1, 0)))
	await click(on_screen(e.position + Vector2(0, -50)))
	await until(func() -> bool: return training.get(&"offering"), 6.0)
	await click(center(training.get(&"train_button") as Control))
	check(await card("A Mage! Good.") and training.get(&"begun"), "'Train': the whole session from her opening card")
	await tap_on()
	check(await card("First, your pals.") or await card("Now your staff."), "and on")
	await tap_on()
	state.set(&"trained", true)
	state.set(&"dens_marked", true)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()
