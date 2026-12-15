extends SceneTree
## The Hunter's dog, her third power at level 7 (Design Bible: 'The Hunter's
## dog, as decided'). The dog among the Hunter's powers with its name and
## level, its four pictures, the elder's words. On the test ground with the
## test on: the dog at her side and calm, its button the third, in Blink's
## place; tapped, it runs in from her side, turns angry and barks, and the
## stand-in animal loses one part and is pushed two cells away from the dog;
## the wait is 8 seconds; aimed, the dotted line runs from her as her other
## powers' do, the dog runs out along it at the first animal on it and barks
## it on that way, and with nothing on the line nothing is sent; with nothing in reach nothing is
## sent or spent; with no animal in reach a straw dummy loses three and is
## pushed two cells. It trots after her, turns up beside her after a jump,
## hangs about for a pat. With 'Powers: mine': no dog and a padlock with 7
## at level 1, the dog at level 7 with the elder owing her words; a Mage who
## was shown the dog has it waiting at the sanctuary, and one who was not
## has none. In a bear's and a wolf's visit: the three buttons, a bark
## taking one part and pushing it two cells, never onto a coop; it adds up
## with a bang; the last part sends it running, counted and paid. No phase
## 2: nothing new is saved. PART=1 runs the test ground only and PART=2 the
## rest, for a machine that allows only short runs.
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


func set_class(which: StringName) -> void:
	state.set(&"learned_class", which)
	await wait(0.4)

## Every wait over, the slash kept quiet, the dummies whole and standing.
func calm() -> void:
	var a: Node = attack()
	await until(func() -> bool: return not a.get(&"_charging") and float(a.get(&"_stomp_in")) < 0.0, 2.0)
	(a.get(&"_mage_waits") as Dictionary).clear()
	a.set(&"_auto_wait", 99.0)
	for d: Node2D in dummies_all:
		d.set(&"life", 6)
		d.set(&"down", 0.0)
		d.set(&"stunned", 0.0)
		d.set(&"_knock", 1.0)
		d.set(&"walk_cells", 0.0)

## A dummy stood at `at`, as if it had always been there.
func put(d: Node2D, at: Vector2) -> void:
	d.set(&"_knock", 1.0)
	d.position = at
	d.set(&"_home", at)

## A picture with the game slowed, `after` seconds by the wall's clock after `what`.
func slow_shot(name: String, what: Callable, after: float) -> void:
	Engine.time_scale = 0.12
	await what.call()
	await real(after)
	await shot(name)
	Engine.time_scale = 1.0

## The bear or the wolf that is out, or null.
func bear() -> Node2D:
	var all: Array[Node2D] = group(&"bear")
	return all[0] if not all.is_empty() else null

## Put the bear or wolf at `world`, standing still and whole (or with
## `nerve` left), sniffing about for a long time, so that what moves it is
## what is being checked.
func stand_animal(b: Node2D, world: Vector2, nerve: float = -1.0) -> void:
	b.position = world
	b.set(&"state", 3)
	b.set(&"eating", &"sniff")
	b.set(&"_wait", 60.0)
	b.set(&"_hold", 0.0)
	b.set(&"_run_next", false)
	b.set(&"_quiet", 0.0)
	b.set(&"nerve", float(b.get(&"ring")) if nerve < 0.0 else nerve)

## Her moves over and every wait gone, with no straw to mend.
func rest() -> void:
	var a: Node = attack()
	await until(func() -> bool: return not a.get(&"_charging") and float(a.get(&"_stomp_in")) < 0.0, 2.0)
	(a.get(&"_mage_waits") as Dictionary).clear()
	await wait(0.1)

func dog() -> Node2D:
	var all: Array[Node2D] = group(&"dog")
	return all[0] if not all.is_empty() else null

## The dog's wait over and the dog hers again.
func fresh() -> void:
	var a: Node = attack()
	var d: Node2D = dog()
	if d:
		await until(func() -> bool: return int(d.get(&"sent")) == 0, 8.0)
	(a.get(&"_mage_waits") as Dictionary).clear()
	a.set(&"_auto_wait", 99.0)
	a.set(&"_cooldown", 0.0)
	await wait(0.1)

var dummies_all: Array[Node2D] = []

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var script_test: Script = load("res://ui/hud/attack_test.gd") as Script
	var training: Script = load("res://ui/hud/elder_training.gd") as Script
	script_test.set(&"all_powers", true)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	gate = Vector2i(212, 83)
	var keys_before: Array = (state.call(&"to_save") as Dictionary).keys()
	test = hud_card("AttackTest")
	button = test.get(&"button")
	var trap_button: Control = test.get(&"trap_button")
	var dog_button: Control = test.get(&"blink_button")
	var view: Vector2 = root.get_visible_rect().size
	check((state.get(&"CLASS_POWERS") as Dictionary)[&"hunter"] == [&"arrow", &"trap", &"dog"] and (state.get(&"POWER_NAMES") as Dictionary)[&"dog"] == "Your dog" and state.call(&"power_level", &"dog") == 7, "the dog is the Hunter's third power, 'Your dog', at level 7")
	check(state.call(&"powers_held", &"hunter", 6) == 2 and state.call(&"powers_held", &"hunter", 7) == 3, "a Hunter holds two powers at level 6 and three at level 7")
	var all_there: bool = true
	for named: String in ["dog", "dog_angry", "dog_back", "dog_angry_back"]:
		all_there = all_there and ResourceLoader.exists("res://art/animals/pixel/%s.png" % named)
	check(all_there, "its four pictures are there: calm and angry, front and back")
	var words: Dictionary = training.get_script_constant_map()["POWER_WORDS"]
	check(words[&"dog"] == "A dog has come to stay at your side. Tap its button and it runs at a big animal and barks it back. It never bites.", "the elder's words for the dog")
	var shown_steps: Array = training.call(&"power_steps", &"dog", true, true)
	check(shown_steps.size() == 4 and shown_steps[0][1] == "You have grown. " + String(words[&"dog"]) and shown_steps[1][1] == "Tap your dog" and shown_steps[2][1] == "Now hold the button, drag towards the animal, and let go. Your dog runs that way." and shown_steps[3][1] == "Hold, drag towards it, let go", "her steps for it: her words, 'Tap your dog', then the hold and the drag")
	check(dog() == null, "a new game has no dog")

	var here: Vector2 = cell_world(gate + Vector2i(10, 0))
	var a: Node = null
	var d: Node2D = null
	var dmid: Vector2
	var was: Vector2
	# PART=1 is the test ground only, PART=2 the levels and the visits: each
	# fits a short run. With neither, all of it.
	var part: int = int(OS.get_environment("PART")) if OS.has_environment("PART") else 0
	if part != 2:
		# --- The test on: the Hunter's ground ----------------------------------------
		here = cell_world(gate + Vector2i(10, 0))
		await stand(here)
		await switch_test()
		dummies_all = dummies()
		a = attack()
		if dummies_all.size() != 3 or a == null:
			print("FAIL  the test did not come on")
			print("FAILS %d" % (fails + 1))
			quit(1)
			return
		var an: Node2D = animal()
		var off: Vector2 = here + Vector2(60.0 * CELL, 0)
		a.set(&"_auto_wait", 99.0)
		await wait(0.5)
		d = dog()
		check(d != null and int(d.get(&"mode")) == 0 and d.position.distance_to(player.position) < 3.0 * CELL, "with the test on the dog is at her side")
		if d == null:
			print("FAILS %d" % (fails + 1))
			quit(1)
			return
		var mid: Vector2 = center(button)
		dmid = dog_button.global_position + dog_button.size * dog_button.scale / 2.0
		check(button.get(&"power") == &"arrow" and trap_button.get(&"power") == &"trap" and dog_button.get(&"power") == &"dog" and dog_button.is_visible_in_tree() and (dog_button.get(&"locked_level") as int) == 0, "the arrow, the trap, and the dog on a third button")
		check(dmid.distance_to(mid + Vector2(0, -130)) < 1.5, "the dog's button is straight above the arrow's, where Blink's is")
		check((d.call(&"picture") as Texture2D).resource_path.ends_with("dog.png") and not d.call(&"is_angry"), "at her side it has its calm picture")
		# Out of everything's way.
		for i: int in 3:
			put(dummies_all[i], off + Vector2(i * 3.0 * CELL, 0))
		place_animal(here + Vector2(4.0 * CELL, 0))
		await wait(0.4)
		await fresh()
		await shot("d1_at_her_side")
		check(a.call(&"ready_for", &"dog") and a.call(&"dog_target") == an, "the dog is ready, and the animal four cells off is what it would be sent at")
		# Tapped.
		was = an.position
		var barks: int = (load("res://entities/animal/dog.gd") as Script).get(&"barks")
		Engine.time_scale = 0.12
		await click(dmid)
		await real(0.2)
		check(int(d.get(&"sent")) == 1 and d.call(&"is_angry") and (d.call(&"picture") as Texture2D).resource_path.ends_with("dog_angry.png"), "tapped, the dog runs in with its angry picture")
		check(not a.call(&"ready_for", &"dog") and is_equal_approx(float(a.call(&"ratio_for", &"dog")), 1.0) or float(a.call(&"ratio_for", &"dog")) > 0.95, "and its wait has begun")
		await until(func() -> bool: return int(d.get(&"sent")) == 2, 3.0)
		check(int(d.get(&"sent")) == 2 and absf(d.position.x - (was.x - 1.35 * CELL)) < 12.0 and absf(d.position.y - was.y) < 12.0, "it stops a cell and a third short of the animal, on her side (%.2f cells)" % ((was.x - d.position.x) / CELL))
		await real(0.25)
		await shot("d2_bark")
		Engine.time_scale = 1.0
		await until(func() -> bool: return int(d.get(&"sent")) == 0, 2.0)
		await wait(1.0)
		check(is_equal_approx(float(an.get(&"nerve")), 5.0), "its bark takes one part from the animal (%.2f)" % float(an.get(&"nerve")))
		check(absf((an.position.x - was.x) - 2.0 * CELL) < 10.0 and absf(an.position.y - was.y) < 6.0, "and the animal is pushed two cells away from the dog (%d, %d px)" % [int(an.position.x - was.x), int(an.position.y - was.y)])
		check((load("res://entities/animal/dog.gd") as Script).get(&"barks") == barks + 1 and int(a.get(&"dog_sends")) == 1 and int((a.get(&"taps") as Dictionary).get(&"dog", 0)) == 1, "one bark, one send, one tap counted")
		await until(func() -> bool: return d.position.distance_to(player.position) < 2.5 * CELL, 4.0)
		check(d.position.distance_to(player.position) < 2.5 * CELL and not d.call(&"is_angry"), "then it trots back to her side, calm again")
		var left: float = float((a.get(&"_mage_waits") as Dictionary).get(&"dog", 0.0))
		check(left > 2.0 and left < 8.0 and not a.call(&"ready_for", &"dog") and is_equal_approx(float(a.get_script().get_script_constant_map()["DOG_WAIT"]), 8.0), "its wait is 8 seconds (%.1f left)" % left)
		var sends: int = a.get(&"dog_sends")
		await click(dmid)
		await wait(0.2)
		check(int(a.get(&"dog_sends")) == sends and int(d.get(&"sent")) == 0, "a tap during the wait sends nothing")
		# Aimed: a line from her, the way the dog is sent.
		place_animal(here + Vector2(4.0 * CELL, 0))
		put(dummies_all[1], here + Vector2(2.0 * CELL, 2.5 * CELL))
		await fresh()
		was = an.position
		check(a.call(&"dog_on_line", Vector2.RIGHT) == an and a.call(&"dog_on_line", Vector2.UP) == null and a.call(&"dog_on_line", Vector2.LEFT) == null, "on a line to the right the animal is met, and not the straw two and a half cells off it; up and to the left nothing is")
		await mouse(dmid, true)
		await real(0.3)
		check(dog_button.get(&"aiming") and is_equal_approx(Engine.time_scale, 0.1) and not button.is_visible_in_tree() and not trap_button.is_visible_in_tree(), "held, the dog's button aims: the world at a tenth and the other buttons put away")
		await move(dmid + Vector2(0, -150))
		await shot("d3_aim")
		var line_from: Vector2 = on_screen(player.position) + Vector2(0, -36.0 - 18.0 * 3)
		var seen: Image = await screen()
		var dots: int = 0
		for dy: int in range(-6, 7):
			for dx: int in range(-6, 7):
				if seen.get_pixelv(Vector2i(win(line_from)) + Vector2i(dx, dy)).is_equal_approx(Color("fff7e8")):
					dots += 1
		check(dots > 0, "the dotted line starts from her, up the screen with the drag, though the animal is to her right")
		await mouse(dmid + Vector2(0, -150), false)
		await wait(0.2)
		check(int(d.get(&"sent")) == 0 and a.call(&"ready_for", &"dog") and int((a.get(&"aims") as Dictionary).get(&"dog", 0)) == 0, "let go with nothing on the line: nothing is sent and nothing is spent")
		await aim_and_fire(dmid, Vector2(150, 0))
		check(int(d.get(&"sent")) == 1 and int((a.get(&"aims") as Dictionary).get(&"dog", 0)) == 1, "let go with the drag towards the animal, the dog is sent")
		await until(func() -> bool: return int(d.get(&"sent")) == 2, 4.0)
		check(int(d.get(&"sent")) == 2 and absf(d.position.x - (was.x - 1.35 * CELL)) < 14.0 and absf(d.position.y - was.y) < 14.0, "it runs out along the line and stops short of the animal, on her side (%d, %d px)" % [int(d.position.x - was.x), int(d.position.y - was.y)])
		await until(func() -> bool: return int(d.get(&"sent")) == 0, 2.0)
		await wait(1.0)
		check(is_equal_approx(float(an.get(&"nerve")), 5.0) and absf((an.position.x - was.x) - 2.0 * CELL) < 10.0 and absf(an.position.y - was.y) < 8.0, "and barks it two cells on along the line (%d, %d px)" % [int(an.position.x - was.x), int(an.position.y - was.y)])
		put(dummies_all[1], off + Vector2(3.0 * CELL, 0))
		# Nothing in reach.
		place_animal(off + Vector2(0, 8.0 * CELL))
		await fresh()
		sends = a.get(&"dog_sends")
		await click(dmid)
		await wait(0.3)
		check(int(a.get(&"dog_sends")) == sends and a.call(&"ready_for", &"dog") and a.call(&"dog_target") == null, "with nothing within 8 cells nothing is sent and nothing is spent")
		# A straw dummy, with no animal in reach.
		var near: Node2D = dummies_all[0]
		put(near, here + Vector2(3.0 * CELL, 0))
		near.set(&"life", 6)
		await fresh()
		was = near.position
		check(a.call(&"dog_target") == near, "with no animal in reach the nearest straw dummy is what it is sent at")
		await click(dmid)
		await until(func() -> bool: return int(d.get(&"sent")) == 0, 4.0)
		await wait(0.5)
		check(int(near.get(&"life")) == 3 and absf((near.position.x - was.x) - 2.0 * CELL) < 10.0, "the dummy loses 3 and is pushed two cells (%d left, %d px)" % [int(near.get(&"life")), int(near.position.x - was.x)])
		# An animal comes before straw, even if the straw is nearer.
		put(near, here + Vector2(2.0 * CELL, 0))
		place_animal(here + Vector2(0, 5.0 * CELL))
		await fresh()
		check(a.call(&"dog_target") == an, "an animal in reach comes before a straw dummy that is nearer")
		put(near, off)
		place_animal(off + Vector2(0, 8.0 * CELL))
		# It trots after her, and turns up beside her after a jump.
		player.call(&"move_to", here + Vector2(-5.0 * CELL, 0))
		await wait(0.6)
		check(d.get(&"_moving"), "she walks off and the dog trots after her")
		await wait(2.4)
		check(d.position.distance_to(player.position) < 2.5 * CELL, "and is at her side again when she stops (%.1f cells)" % (d.position.distance_to(player.position) / CELL))
		await stand(cell_world(island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2))))
		await wait(0.3)
		check(d.position.distance_to(player.position) < 2.5 * CELL, "after a jump to the sanctuary it turns up beside her (%.1f cells)" % (d.position.distance_to(player.position) / CELL))
		await stand(here)
		await wait(0.4)
		# A pat.
		var hearts: int = d.get_child_count()
		d.call(&"interact", player)
		await wait(0.2)
		check(d.get_child_count() == hearts + 1 and float(d.get(&"_petted")) > 0.0, "a tap pets it: a heart")
		await wait(1.0)
		check((state.get(&"pals") as Callable).call().size() == 0 if false else (state.call(&"pals") as Array).is_empty() and state.call(&"pal_spots_free") == 3, "the dog is not a pal: none kept, three spots free")
		var player_script: Node = player
		check((player_script.call(&"pals_to_call") as Array).is_empty() and not player_script.call(&"can_call"), "and Call does not send it: with no pals there is nobody to call")

	# --- 'Powers: mine': the level decides ------------------------------------------
	if part == 1:
		print("FAILS %d" % fails)
		quit(fails)
		return
	script_test.set(&"all_powers", false)
	if part != 2:
		await switch_test()
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"trained", true)
	await set_class(&"hunter")
	await stand(here)
	await wait(0.4)
	a = attack()
	check(dog() == null and dog_button.is_visible_in_tree() and (dog_button.get(&"locked_level") as int) == 7 and (trap_button.get(&"locked_level") as int) == 5, "a Hunter at level 1 has no dog, and its button stands under a padlock with 7")
	await shot("d4_padlock")
	var class_card: Control = hud_card("ClassCard")
	class_card.call(&"open")
	await wait(0.5)
	check(class_card.get(&"showing"), "her card opens")
	await shot("d4a_card_level_7")
	class_card.call(&"close")
	await wait(0.4)
	check(state.call(&"next_power_line") == "Shock trap at Level 5", "the next power named is the Shock trap")
	var party: Control = hud_card("BuyCelebration")
	state.call(&"add_points", 50)
	await until(func() -> bool: return party.get(&"banner"), 4.0)
	party.call(&"close_banner")
	await wait(0.5)
	check(state.get(&"level") == 6 and dog() == null and state.call(&"next_power_line") == "Your dog at Level 7", "at level 6: no dog yet, and 'Your dog at Level 7'")
	state.call(&"add_points", 10)
	await until(func() -> bool: return party.get(&"banner"), 4.0)
	check(state.get(&"level") == 7 and party.get(&"title") == "Level 7!" and party.get(&"new_power") == &"dog" and (party.get(&"lines") as Array)[0] == "New power: Your dog" and (party.get(&"lines") as Array)[1] == "The elder will show you", "level 7's banner: 'New power: Your dog', 'The elder will show you' (%s)" % str(party.get(&"lines")))
	await shot("d4b_banner")
	party.call(&"close_banner")
	await wait(0.5)
	d = dog()
	check(d != null and int(d.get(&"mode")) == 0 and (dog_button.get(&"locked_level") as int) == 0 and d.position.distance_to(player.position) < 3.0 * CELL, "at level 7 the dog is at her side and its button is open")
	check((state.call(&"powers_to_show") as Array).has(&"dog") and training.call(&"owes_power"), "and the elder has it to show")
	check(state.call(&"power_between", 6, 7) == &"dog", "level 7 names the dog as its new power")
	# Another class: the dog waits at the sanctuary only once she has met it.
	await set_class(&"mage")
	check(dog() == null, "a Mage who was never shown the dog has none")
	state.call(&"mark_powers_shown", [&"trap", &"dog"] as Array[StringName])
	await wait(0.4)
	d = dog()
	var home_cell: Vector2i = (sanc.get(&"origin") as Vector2i) + (sanc.get(&"pal_rect") as Rect2i).end
	check(d != null and int(d.get(&"mode")) == 1 and island.call(&"world_to_cell", d.position).distance_to(home_cell) < 3.0 if d != null else false, "once shown, a Mage's dog waits at the sanctuary by the pal space")
	a = attack()
	check(dog_button.get(&"power") == &"blink" and not a.call(&"ready_for", &"dog") if d != null else false, "and cannot be sent: her third button is Blink")
	await set_class(&"warrior")
	d = dog()
	check(d != null and int(d.get(&"mode")) == 1, "the same for a Warrior")
	await set_class(&"hunter")
	await wait(0.5)
	d = dog()
	check(d != null and int(d.get(&"mode")) == 0, "a Hunter again: the dog is hers to send")
	await until(func() -> bool: return d.position.distance_to(player.position) < 3.0 * CELL, 3.0)
	check(d.position.distance_to(player.position) < 3.0 * CELL, "and it is at her side again")
	# Her card.
	class_card.call(&"open")
	await wait(0.5)
	await shot("d5_class_card")
	class_card.call(&"close")
	await wait(0.4)

	# --- A bear's visit ---------------------------------------------------------------
	state.set(&"attacks_defended", 0)
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	await stand(yard)
	state.call(&"call_bear")
	await until(func() -> bool: return bear() != null, 4.0)
	await wait(0.5)
	a = attack()
	d = dog()
	var b: Node2D = bear()
	if b == null or a == null or d == null:
		print("FAIL  no bear walked out, or no dog")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	dmid = dog_button.global_position + dog_button.size * dog_button.scale / 2.0
	check(a.call(&"visit") and b.get(&"ring") == 6 and button.is_visible_in_tree() and trap_button.is_visible_in_tree() and dog_button.is_visible_in_tree() and dog_button.get(&"power") == &"dog", "a bear is out, its ring six parts, and the Hunter's three buttons show")
	stand_animal(b, yard + Vector2(-5.0 * CELL, 0))
	await fresh()
	check(a.call(&"dog_target") == b, "the bear five cells off is what the dog would be sent at")
	was = b.position
	Engine.time_scale = 0.12
	await click(dmid)
	await until(func() -> bool: return int(d.get(&"sent")) == 2, 3.0)
	check(int(d.get(&"sent")) == 2 and absf(d.position.x - (was.x + 2.1 * CELL)) < 14.0, "the dog stops 2.1 cells short of the bear, on her side (%.2f cells)" % ((d.position.x - was.x) / CELL))
	await real(0.25)
	await shot("d6_bear_bark")
	Engine.time_scale = 1.0
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 2.0)
	check(is_equal_approx(float(b.get(&"nerve")), 5.0), "its bark takes one part from the bear (%.2f)" % float(b.get(&"nerve")))
	await wait(0.9)
	check(absf((was.x - b.position.x) - 2.0 * CELL) < 8.0, "and the bear is pushed two cells away from the dog (%d px)" % int(was.x - b.position.x))
	check(b.get(&"state") != 4 and b.call(&"is_about"), "the bear takes no other notice of the dog: it is still about")
	# It adds up with a bang.
	stand_animal(b, yard + Vector2(-4.0 * CELL, 0), 5.0)
	await fresh()
	player.set(&"_cooldowns", {})
	player.call(&"bang")
	await wait(0.2)
	await click(dmid)
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 4.0)
	check(is_equal_approx(float(b.get(&"nerve")), 3.0), "a bang and a bark take two parts between them (%.2f)" % float(b.get(&"nerve")))
	# Aimed: along a line from her.
	await wait(1.2)
	stand_animal(b, yard + Vector2(-4.0 * CELL, 0), 5.0)
	await fresh()
	was = b.position
	await aim_and_fire(dmid, Vector2(0, -150))
	await wait(0.2)
	check(int(d.get(&"sent")) == 0 and a.call(&"ready_for", &"dog"), "aimed up the screen with the bear to her left: nothing is sent or spent")
	await aim_and_fire(dmid, Vector2(-150, 30))
	await until(func() -> bool: return int(d.get(&"sent")) == 2, 4.0)
	check(int(d.get(&"sent")) == 2 and d.position.x > was.x + 1.5 * CELL, "aimed roughly at the bear, the dog runs out from her and stops on her side of it (%d, %d px)" % [int(d.position.x - was.x), int(d.position.y - was.y)])
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 2.0)
	await wait(1.1)
	check(is_equal_approx(float(b.get(&"nerve")), 4.0) and was.x - b.position.x > 1.5 * CELL, "and the bear is barked on along the line, away from her (%d, %d px)" % [int(b.position.x - was.x), int(b.position.y - was.y)])
	# The last part.
	stand_animal(b, yard + Vector2(-4.0 * CELL, 0), 1.0)
	await fresh()
	var tokens: int = state.get(&"tokens")
	await click(dmid)
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 4.0)
	check(b.get(&"state") == 4 and b.get(&"turned_away"), "its last part taken by a bark: the bear runs for the woods")
	await until(func() -> bool: return not state.get(&"bear_about"), 30.0)
	check(not state.get(&"bear_about") and state.get(&"attacks_defended") == 1 and state.get(&"tokens") == tokens + 3, "a bear barked away counts and pays 3 Heart Tokens")
	await until(func() -> bool: return d.position.distance_to(player.position) < 3.0 * CELL, 4.0)
	check(d.position.distance_to(player.position) < 3.0 * CELL and not d.call(&"is_angry"), "and the dog is back at her side, calm")

	# --- A wolf, and a coop -----------------------------------------------------------
	var COOP: StringName = state.get(&"COOP")
	(state.get(&"plans") as Array).append(COOP)
	(state.get(&"shed") as Dictionary)[&"wood"] = 40
	(state.get(&"shed") as Dictionary)[&"feather"] = 20
	var data_coop: Resource = state.call(&"buildable_by_id", COOP)
	var spot: Vector2i = Vector2i(-1, -1)
	for y: int in range(13, 0, -1):
		for x: int in range(17, 2, -1):
			if spot.x < 0 and sanc.call(&"can_build_at", Vector2i(x, y), data_coop) and sanc.call(&"can_build_at", Vector2i(x, y + 1), data_coop) and x % 3 == 1 and y % 3 == 1:
				spot = Vector2i(x, y)
	check(sanc.call(&"try_build", COOP, spot) == &"ok", "a coop is built")
	state.set(&"attacks_defended", 0)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_warned", true)
	await stand(yard)
	state.call(&"call_wolf")
	await wait(0.5)
	state.set(&"wolf_howled", float(state.get(&"play_seconds")) - 30.0)
	await until(func() -> bool: return bear() != null, 4.0)
	var w: Node2D = bear()
	if w == null:
		print("FAIL  no wolf walked out")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	d = dog()
	check(w.get(&"ring") == 4 and dog_button.is_visible_in_tree(), "a wolf is out, its ring four parts, and the dog's button shows")
	stand_animal(w, yard + Vector2(-4.0 * CELL, 0))
	await fresh()
	was = w.position
	Engine.time_scale = 0.12
	await click(dmid)
	await until(func() -> bool: return int(d.get(&"sent")) == 2, 3.0)
	check(int(d.get(&"sent")) == 2 and absf(d.position.x - (was.x + 1.6 * CELL)) < 14.0, "the dog stops 1.6 cells short of the wolf (%.2f cells)" % ((d.position.x - was.x) / CELL))
	await real(0.25)
	await shot("d7_wolf_bark")
	Engine.time_scale = 1.0
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 2.0)
	await wait(0.9)
	check(is_equal_approx(float(w.get(&"nerve")), 3.0) and absf((was.x - w.position.x) - 2.0 * CELL) < 8.0, "its bark takes one part and pushes the wolf two cells (%.2f, %d px)" % [float(w.get(&"nerve")), int(was.x - w.position.x)])
	# Aimed at a wolf: along a line from her, as at a bear.
	stand_animal(w, yard + Vector2(-4.0 * CELL, 0), 3.0)
	await fresh()
	was = w.position
	await aim_and_fire(dmid, Vector2(-150, 30))
	await until(func() -> bool: return int(d.get(&"sent")) == 2, 4.0)
	check(int(d.get(&"sent")) == 2 and d.position.x > was.x + 1.0 * CELL, "aimed roughly at the wolf, the dog runs out from her and stops on her side of it (%d, %d px)" % [int(d.position.x - was.x), int(d.position.y - was.y)])
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 2.0)
	await wait(1.1)
	check(is_equal_approx(float(w.get(&"nerve")), 2.0) and was.x - w.position.x > 1.5 * CELL, "and the wolf is barked on along the line, away from her (%.2f, %d, %d px)" % [float(w.get(&"nerve")), int(w.position.x - was.x), int(w.position.y - was.y)])
	# Barked towards the coop: never onto it.
	var coop_at: Vector2 = island.call(&"cell_to_world", (sanc.get(&"origin") as Vector2i) + spot)
	stand_animal(w, coop_at + Vector2(CELL, 0))
	await stand(coop_at + Vector2(5.0 * CELL, 0))
	await wait(0.6)
	await fresh()
	was = w.position
	await click(dmid)
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 4.0)
	await wait(1.1)
	check(is_equal_approx(float(w.get(&"nerve")), 3.0) and island.call(&"is_walkable", island.call(&"world_to_cell", w.position)) and w.position.x >= coop_at.x + CELL * 0.5 - 0.5, "barked towards the coop it loses its part and is not pushed onto it (%d px)" % int(was.x - w.position.x))
	await shot("d8_wolf_coop")
	stand_animal(w, yard + Vector2(-4.0 * CELL, 0), 1.0)
	await stand(yard)
	await wait(0.6)
	await fresh()
	tokens = state.get(&"tokens")
	await click(dmid)
	await until(func() -> bool: return int(d.get(&"sent")) == 0, 4.0)
	check(not w.call(&"is_about") and not w.get(&"fed"), "its last part taken by a bark: the wolf runs, scared and not fed")
	await until(func() -> bool: return not state.get(&"wolf_about"), 30.0)
	check(not state.get(&"wolf_about") and state.get(&"attacks_defended") == 1 and state.get(&"tokens") == tokens + 3, "a wolf barked away counts and pays 3 Heart Tokens")
	await wait(0.5)
	check(not dog_button.is_visible_in_tree() and dog() != null, "the visit over, the buttons are put away and the dog stays at her side")
	# Nothing new is saved.
	var saved: Dictionary = state.call(&"to_save")
	check(saved.keys() == keys_before and (saved["powers_shown"] as Array).has("dog"), "the save has the same things in it as before, and 'dog' among the powers shown")
	# An older save, from before the dog, loaded at level 7.
	var older: Dictionary = saved.duplicate(true)
	older["learned_class"] = "hunter"
	older["points"] = 60
	older["level"] = 7
	older["celebrated_level"] = 7
	older["powers_shown"] = (saved["powers_shown"] as Array).filter(func(power: String) -> bool: return power != "dog")
	state.call(&"load_save", older)
	await wait(1.0)
	var back: Node2D = dog()
	check(state.get(&"level") == 7 and state.call(&"has_power", &"dog") and not (state.get(&"powers_shown") as Array).has(&"dog"), "an older save loaded at level 7 has the dog as a power, not yet shown by the elder")
	check(back != null and int(back.get(&"mode")) == 0, "and the dog is at her side")
	state.call(&"load_save", saved)
	await wait(0.5)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
