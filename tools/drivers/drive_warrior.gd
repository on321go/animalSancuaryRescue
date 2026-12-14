extends SceneTree
## The Warrior on the attack test's ground (Design Bible: 'The Warrior on the
## test ground'). With the test on and the class a Warrior: the sword, on
## her hip with no straw near and in her hand with some; Charge on the
## arrow's button, Stomp on the trap's, Sweep on a third straight above
## Charge; the waits 5, 8 and 5 seconds. The slash by itself at a straw
## dummy within a cell and a half, about every 0.7 seconds, two to each
## dummy in the arc round the nearest and nothing to one behind her, never
## at the animal. Charge, tapped: at the nearest dummy, stopping three
## quarters of a cell short, three taken and the dummy pushed two cells;
## with nothing in reach three cells the way she faces; at the animal,
## stopping a cell short, the animal blown back two cells for one part.
## Aimed by a held drag: the world slowed, the other buttons away, to the
## first dummy on its line and not one beside it, five cells with nothing
## on it. Stomp: what is within two cells held a second and a half, one
## taken from a dummy and half a part from the animal, which hops off when
## it is let go; it goes off with nothing in reach; held, the button shows
## its reach, let go on it nothing is spent, let go off it she stomps.
## Sweep: every dummy within a cell and a half loses three and is pushed a
## cell, the animal is startled for one part and hops a cell. A power still
## locked stands under its padlock with 5 or 7. Her training's words; her
## tile on the elder's card, the third. Warrior off again: the bow, and no
## sword. The save's keys are unchanged, and the class is saved by name.
## In a bear's visit her buttons are put away (her step in a visit is not
## built). No phase 2: nothing new is saved.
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

var dummies_all: Array[Node2D] = []

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var script_test: Script = load("res://ui/hud/attack_test.gd") as Script
	script_test.set(&"all_powers", true)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	gate = Vector2i(212, 83)  # Island.TRAINING_BASE: the dummies are counted from it
	var keys_before: Array = (state.call(&"to_save") as Dictionary).keys()
	test = hud_card("AttackTest")
	button = test.get(&"button")
	var stomp_button: Control = test.get(&"trap_button")
	var sweep_button: Control = test.get(&"blink_button")
	var call: Control = test.get(&"call_button")
	var visual: Node = player.get(&"visual")
	var view: Vector2 = root.get_visible_rect().size
	check(state.get(&"learned_class") == &"" and (state.get(&"CLASS_POWERS") as Dictionary)[&"warrior"] == [&"charge", &"stomp", &"sweep"] and (state.get(&"POWER_NAMES") as Dictionary)[&"sweep"] == "Sweep", "no class at the start, and the Warrior's three powers are among the classes'")
	check(state.call(&"power_level", &"charge") == 1 and state.call(&"power_level", &"stomp") == 5 and state.call(&"power_level", &"sweep") == 7, "Charge comes with the class, Stomp at level 5, Sweep at level 7")

	# --- The test on, a Warrior -------------------------------------------------
	var here: Vector2 = cell_world(gate + Vector2i(10, 0))
	await stand(here)
	await switch_test()
	dummies_all = dummies()
	var a: Node = attack()
	if dummies_all.size() != 3 or a == null:
		print("FAIL  the test did not come on")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	var near: Node2D = dummies_all[0]
	var walker: Node2D = dummies_all[1]
	var far: Node2D = dummies_all[2]
	var an: Node2D = animal()
	var off: Vector2 = here + Vector2(60.0 * CELL, 0)
	var off2: Vector2 = here + Vector2(64.0 * CELL, 0)
	var off3: Vector2 = here + Vector2(68.0 * CELL, 0)
	var away: Vector2 = here + Vector2(72.0 * CELL, 0)
	check(not a.get(&"warrior") and not visual.get(&"sword"), "Attack on with no class: no sword")
	await set_class(&"warrior")
	var consts: Dictionary = (a.get_script() as Script).get_script_constant_map()
	var waits: Dictionary = consts["WARRIOR_WAITS"]
	var mid: Vector2 = center(button)
	var smid: Vector2 = stomp_button.global_position + stomp_button.size * stomp_button.scale / 2.0
	var wmid: Vector2 = sweep_button.global_position + sweep_button.size * sweep_button.scale / 2.0
	check(a.get(&"warrior") and not a.get(&"mage") and visual.get(&"sword") and not visual.get(&"staff") and button.get(&"power") == &"charge" and stomp_button.get(&"power") == &"stomp" and sweep_button.get(&"power") == &"sweep", "a Warrior: the sword, Charge on the first button, Stomp on the second, Sweep on a third")
	check(sweep_button.is_visible_in_tree() and wmid.distance_to(mid + Vector2(0, -130)) < 1.5 and mid.distance_to(Vector2(view.x - 150.0, view.y - 170.0)) < 1.5 and smid.distance_to(mid + Vector2(-150, 14)) < 1.5 and call.is_visible_in_tree(), "Charge where the arrow's button is, Stomp where the trap's is, Sweep straight above Charge, Call as before")
	check(float(waits[&"charge"]) == 5.0 and float(waits[&"stomp"]) == 5.0 + 3.0 and float(waits[&"sweep"]) == 5.0, "the waits: Charge 5, Stomp 8, Sweep 5")
	check((state.call(&"to_save") as Dictionary).get("learned_class") == "warrior", "the class is saved by its name")

	# --- The sword, worn and in her hand -----------------------------------------
	put(near, off)
	put(walker, off2)
	put(far, off3)
	place_animal(away)
	await calm()
	await wait(0.2)
	check(not visual.get(&"sword_out"), "with no straw near the sword is put away at her hip")
	await shot("w0_worn_side")
	visual.set(&"_view", &"front")
	await shot("w0_worn_front")
	visual.set(&"_view", &"back")
	await shot("w0_worn_back")
	visual.set(&"_view", &"side")
	put(far, here + Vector2(2.5 * CELL, 0))
	await wait(0.2)
	check(visual.get(&"sword_out") and int(a.get(&"slashes")) == 0, "a dummy two and a half cells off: the sword is in her hand, and it is not swung")
	await shot("w1_in_hand")

	# --- The slash -------------------------------------------------------------
	put(far, here + Vector2(1.7 * CELL, 0))
	a.set(&"_auto_wait", 0.0)
	await wait(1.0)
	check(int(a.get(&"slashes")) == 0 and int(far.get(&"life")) == 6, "a dummy 1.7 cells off is out of the sword's reach")
	put(far, here + Vector2(1.2 * CELL, 0))
	put(near, here + Vector2(1.0 * CELL, 0.6 * CELL))
	put(walker, here + Vector2(-1.2 * CELL, 0))
	place_animal(here + Vector2(1.3 * CELL, -0.5 * CELL))
	await calm()
	var autos: int = a.get(&"auto_shots")
	a.set(&"_auto_wait", 0.0)
	await wait(0.12)
	await shot("w2_slash")
	await wait(1.0)
	check(int(a.get(&"slashes")) == 2 and int(a.get(&"auto_shots")) - autos == 2 and arrows() == 0, "the sword swings by itself about every 0.7 seconds, and no arrows (%d in 1.1 s)" % int(a.get(&"slashes")))
	check(int(near.get(&"life")) == 2 and int(far.get(&"life")) == 2 and int(walker.get(&"life")) == 6, "two to each dummy in the arc, each time, and nothing to the one behind her (%d, %d, %d)" % [int(near.get(&"life")), int(far.get(&"life")), int(walker.get(&"life"))])
	check(int(an.get(&"startles")) == 0 and float(an.get(&"nerve")) == 6.0 and an.position == here + Vector2(1.3 * CELL, -0.5 * CELL), "the animal in the arc is left alone by the sword")
	check(far.position == here + Vector2(1.2 * CELL, 0), "a slash does not knock a dummy back")

	# --- Charge ------------------------------------------------------------------
	place_animal(away)
	put(near, off)
	put(walker, off2)
	put(far, here + Vector2(4.0 * CELL, 0))
	await calm()
	await stand(here)
	visual.call(&"face", 1.0)
	await slow_shot("w3_charge", func() -> void: await click(mid), 0.5)
	await until(func() -> bool: return not a.get(&"_charging"), 1.0)
	await wait(0.3)
	check(int(a.get(&"charges")) == 1 and int((a.get(&"taps") as Dictionary).get(&"charge", 0)) == 1 and absf(player.position.x - (here.x + 3.25 * CELL)) < 2.0 and absf(player.position.y - here.y) < 2.0, "a tap on Charge: she rushes at the nearest dummy and stops three quarters of a cell short (%.2f cells)" % ((player.position.x - here.x) / CELL))
	check(int(far.get(&"life")) == 3 and absf(far.position.x - (here.x + 6.0 * CELL)) < 2.0, "the dummy loses three and is pushed two cells (%d left, %.2f cells)" % [int(far.get(&"life")), (far.position.x - here.x) / CELL - 4.0])
	check(not a.call(&"ready_for", &"charge") and a.call(&"ready_for", &"stomp") and a.call(&"ready_for", &"sweep"), "its wait starts and the other two are not spent")
	await click(mid)
	await wait(0.2)
	check(int(a.get(&"charges")) == 1, "a tap during the wait does nothing")
	put(far, off3)
	await calm()
	await stand(here)
	visual.call(&"face", 1.0)
	await click(mid)
	await until(func() -> bool: return not a.get(&"_charging"), 1.0)
	check(int(a.get(&"charges")) == 2 and absf(player.position.x - (here.x + 3.0 * CELL)) < 2.0, "with nothing in reach she goes three cells the way she faces (%.2f)" % ((player.position.x - here.x) / CELL))
	await calm()
	await stand(here)
	place_animal(here + Vector2(4.0 * CELL, 0))
	an.set(&"blows", 0)
	await click(mid)
	await until(func() -> bool: return not a.get(&"_charging"), 1.0)
	check(absf(player.position.x - (here.x + 3.0 * CELL)) < 2.0, "at the animal she stops a whole cell short (%.2f)" % ((player.position.x - here.x) / CELL))
	await wait(0.3)
	await shot("w4_charge_animal")
	await wait(1.0)
	check(int(an.get(&"blows")) == 1 and int(an.get(&"startles")) == 1 and float(an.get(&"nerve")) == 5.0 and absf(an.position.x - (here.x + 6.0 * CELL)) < 2.0, "the animal is blown back two cells and loses one part, no more (%.1f left, %.2f cells)" % [float(an.get(&"nerve")), (an.position.x - here.x) / CELL - 4.0])
	# Aimed.
	place_animal(away)
	put(far, here + Vector2(-3.0 * CELL, 0))
	put(near, here + Vector2(-3.0 * CELL, 1.5 * CELL))
	await calm()
	await stand(here)
	await mouse(mid, true)
	await real(0.3)
	await move(mid + Vector2(-200, 0))
	check(button.get(&"aiming") and Engine.time_scale < 0.2 and not stomp_button.is_visible_in_tree() and not sweep_button.is_visible_in_tree() and not call.is_visible_in_tree(), "held, Charge aims: the world slowed and the other buttons away")
	await shot("w5_charge_aim")
	await mouse(mid + Vector2(-200, 0), false)
	check(Engine.time_scale == 1.0, "let go: the world at its own speed again")
	await until(func() -> bool: return not a.get(&"_charging"), 1.0)
	await wait(0.3)
	check(int((a.get(&"aims") as Dictionary).get(&"charge", 0)) == 1 and absf(player.position.x - (here.x - 2.25 * CELL)) < 2.0 and int(far.get(&"life")) == 3 and absf(far.position.x - (here.x - 5.0 * CELL)) < 2.0, "aimed: to the first dummy on the line, which loses three and is pushed two cells (%.2f, %d left)" % [(player.position.x - here.x) / CELL, int(far.get(&"life"))])
	check(int(near.get(&"life")) == 6 and near.position == here + Vector2(-3.0 * CELL, 1.5 * CELL), "the dummy a cell and a half beside the line is left alone")
	put(far, off3)
	put(near, off)
	await calm()
	await stand(here)
	await aim_and_fire(mid, Vector2(-200, 0))
	await until(func() -> bool: return not a.get(&"_charging"), 1.0)
	check(absf(player.position.x - (here.x - 5.0 * CELL)) < 2.0, "aimed with nothing on the line: five cells (%.2f)" % ((here.x - player.position.x) / CELL))

	# --- Stomp -------------------------------------------------------------------
	await stand(here)
	put(far, here + Vector2(1.5 * CELL, 0))
	put(near, here + Vector2(0, -1.9 * CELL))
	put(walker, here + Vector2(-2.5 * CELL, 0))
	place_animal(here + Vector2(-1.0 * CELL, 1.0 * CELL))
	an.set(&"holds", 0)
	await calm()
	await slow_shot("w6_stomp_raise", func() -> void: await click(smid), 0.6)
	check(int(a.get(&"stomps")) == 1, "a tap on Stomp")
	await wait(0.12)
	await shot("w7_stomp_lands")
	await wait(0.25)
	check(int(far.get(&"holds")) == 1 and int(far.get(&"life")) == 5 and float(far.get(&"stunned")) > 1.0 and int(near.get(&"holds")) == 1 and int(near.get(&"life")) == 5, "the two dummies within two cells lose one each and are held (%.1f s)" % float(far.get(&"stunned")))
	check(int(walker.get(&"holds")) == 0 and int(walker.get(&"life")) == 6, "the one two and a half cells off is not")
	check(int(an.get(&"holds")) == 1 and float(an.get(&"nerve")) == 5.5 and an.call(&"is_held") and an.position == here + Vector2(-1.0 * CELL, 1.0 * CELL), "the animal is held where it stands and loses half a part (%.1f left)" % float(an.get(&"nerve")))
	check(not a.call(&"ready_for", &"stomp") and a.call(&"ready_for", &"sweep"), "Stomp's wait starts, Sweep's does not")
	await wait(1.0)
	check(an.call(&"is_held") and an.position == here + Vector2(-1.0 * CELL, 1.0 * CELL), "a second on it is still held")
	await wait(1.6)
	check(not an.call(&"is_held") and an.position.distance_to(here + Vector2(-1.0 * CELL, 1.0 * CELL)) > 0.4 * CELL and an.position.distance_to(here) > 1.41 * CELL and int(an.get(&"runs")) == 0, "let go, it hops away from her, unhurt (%.2f cells)" % (an.position.distance_to(here + Vector2(-1.0 * CELL, 1.0 * CELL)) / CELL))
	place_animal(away)
	put(far, off3)
	put(near, off)
	put(walker, off2)
	await calm()
	await click(smid)
	await wait(0.4)
	check(int(a.get(&"stomps")) == 2 and not a.call(&"ready_for", &"stomp"), "with nothing in reach it goes off all the same, and is spent")
	await calm()
	put(far, here + Vector2(1.5 * CELL, 0))
	await mouse(smid, true)
	await real(0.3)
	check(stomp_button.get(&"aiming") and Engine.time_scale < 0.2 and not button.is_visible_in_tree(), "held, Stomp shows its reach: the world slowed, the other buttons away")
	await shot("w8_stomp_reach")
	await mouse(smid, false)
	await wait(0.3)
	check(int(a.get(&"stomps")) == 2 and a.call(&"ready_for", &"stomp") and Engine.time_scale == 1.0, "let go on the button: nothing happens and nothing is spent")
	await aim_and_fire(smid, Vector2(-160, -60))
	await wait(0.5)
	check(int(a.get(&"stomps")) == 3 and int((a.get(&"aims") as Dictionary).get(&"stomp", 0)) == 1 and int(far.get(&"life")) == 5, "slid off the button and let go: she stomps")

	# --- Sweep -------------------------------------------------------------------
	put(far, here + Vector2(1.2 * CELL, 0))
	put(near, here + Vector2(-1.0 * CELL, -0.8 * CELL))
	put(walker, here + Vector2(0, -2.0 * CELL))
	place_animal(here + Vector2(0, 1.2 * CELL))
	an.set(&"blows", 0)
	await calm()
	await slow_shot("w9_sweep", func() -> void: await click(wmid), 0.4)
	Engine.time_scale = 0.12
	for i: int in 3:
		await real(0.75)
		await shot("w9_sweep_%d" % (i + 2))
	Engine.time_scale = 1.0
	await wait(0.4)
	check(int(a.get(&"sweeps")) == 1 and int(far.get(&"life")) == 3 and int(near.get(&"life")) == 3 and absf(far.position.x - (here.x + 2.2 * CELL)) < 2.0 and absf(near.position.distance_to(here) - (Vector2(1.0, 0.8).length() + 1.0) * CELL) < 2.0, "a tap on Sweep: both dummies within a cell and a half lose three and are pushed a cell away from her")
	check(int(walker.get(&"life")) == 6 and walker.position == here + Vector2(0, -2.0 * CELL), "the one two cells off is not touched")
	await wait(1.0)
	check(int(an.get(&"startles")) == 1 and float(an.get(&"nerve")) == 5.0 and absf(an.position.y - (here.y + 2.2 * CELL)) < 2.0 and int(an.get(&"blows")) == 0, "the animal is startled for one part and hops a cell away (%.1f left)" % float(an.get(&"nerve")))
	check(not a.call(&"ready_for", &"sweep"), "Sweep's wait starts")
	await calm()
	await mouse(wmid, true)
	await real(0.3)
	await shot("w10_sweep_reach")
	await move(wmid + Vector2(-150, 0))
	await mouse(wmid + Vector2(-150, 0), false)
	await wait(0.5)
	check(int(a.get(&"sweeps")) == 2 and int((a.get(&"aims") as Dictionary).get(&"sweep", 0)) == 1, "held, slid off and let go: she sweeps")

	# --- Locked until their levels -------------------------------------------------
	script_test.set(&"all_powers", false)
	place_animal(away)
	put(far, off3)
	put(near, off)
	put(walker, off2)
	await calm()
	await wait(0.3)
	check(int(button.get(&"locked_level")) == 0 and int(stomp_button.get(&"locked_level")) == 5 and int(sweep_button.get(&"locked_level")) == 7 and state.call(&"next_power_line") == "Stomp at Level 5", "at level 1 Stomp stands locked with 5 and Sweep with 7, and the Journey page's line names Stomp")
	await shot("w11_locked")
	var stomps: int = a.get(&"stomps")
	await click(smid)
	await wait(0.3)
	check(int(a.get(&"stomps")) == stomps, "a tap on a locked Stomp does not stomp")
	script_test.set(&"all_powers", true)
	await wait(0.2)

	# --- Her words, and her card ---------------------------------------------------
	var training: Script = load("res://ui/hud/elder_training.gd") as Script
	var said: Array = []
	for step: Array in training.call(&"session", true, false, false, true):
		said.append(step[1])
	check(said.has("A Warrior! Good. Come into my training ground and I will show you how it is done.") and said.has("Now your sword. It swings by itself when a straw dummy is close. Go and stand right by one.") and said.has("Stand right next to a straw dummy") and said.has("Tap Charge") and said.has("A rush like that makes a big animal back away. You stop short of it, always.") and not said.has("Tap Stomp"), "her training for a Warrior at level 1: the sword, then Charge, and no more")
	check(training.call(&"first_power") == &"charge", "a Warrior's first power is Charge")
	state.set(&"level", 7)
	said.clear()
	for step: Array in training.call(&"session", true, false, false, false):
		said.append(step[1])
	check(said.has("Tap Stomp") and said.has("Tap Sweep") and said.count("Hold, slide off, let go") == 2 and said.count("Hold, aim, let go") == 1 and said.has("Now hold the button to see how far it reaches. Slide off it and let go."), "at level 7 it goes on to Stomp and Sweep, each held to see its reach")
	await set_class(&"hunter")
	said.clear()
	for step: Array in training.call(&"session", true, false, false, true):
		said.append(step[1])
	check(said.has("A Hunter! Good. Come into my training ground and I will show you how it is done.") and said.has("Now your bow. It looses by itself when a straw dummy is near. Go and stand by one.") and said.has("Tap the Whistling arrow") and said.has("A whistle like that startles a big animal and it backs away. It lands beside it, never on it.") and said.count("Hold, aim, let go") == 2, "a Hunter's words are as they were")
	await set_class(&"mage")
	said.clear()
	for step: Array in training.call(&"session", true, false, false, true):
		said.append(step[1])
	check(said.has("A Mage! Good. Come into my training ground and I will show you how it is done.") and said.has("Now your staff. It casts by itself when a straw dummy is near. Go and stand by one.") and said.has("Good. Your staff is for straw, and for evil things. Never for an animal.") and said.has("Last, Ice. Tap its button and it flies to what is nearest.") and said.has("Tap Ice") and said.has("Ice holds a big animal still for a moment. Then it melts, and the animal is fine."), "and a Mage's")
	state.set(&"level", 1)
	check(not visual.get(&"sword") and visual.get(&"staff") and button.get(&"power") == &"ice" and sweep_button.get(&"power") == &"blink", "a Mage: the staff, no sword, and her own three buttons")
	state.set(&"trained", true)
	var card: Control = hud_card("ClassCard")
	card.call(&"open")
	await wait(0.4)
	var tiles: Array = card.get(&"tiles")
	var panel: Rect2 = card.call(&"panel_rect")
	var whole: bool = card.get(&"showing") and tiles.size() == 3 and Rect2(Vector2.ZERO, view).encloses(panel)
	for i: int in tiles.size():
		var tile: Rect2 = Rect2((tiles[i] as Control).global_position, (tiles[i] as Control).size)
		whole = whole and panel.encloses(tile) and (i == 0 or not tile.intersects(Rect2((tiles[i - 1] as Control).global_position, (tiles[i - 1] as Control).size)))
	check(whole and panel.size.x == 1100.0, "her card has three tiles side by side, whole on the screen")
	await shot("w12_card")
	await click(center(tiles[2] as Control))
	await wait(0.4)
	check(state.get(&"learned_class") == &"warrior" and not card.get(&"showing") and state.call(&"class_title") == "Warrior", "a tap on the third tile learns the Warrior's class and puts the card away")
	var session: Control = hud_card("ElderTraining")
	session.call(&"_put_away")
	session.call(&"_finish")
	await wait(0.3)
	card.call(&"open")
	await wait(0.4)
	await shot("w13_card_mine")
	card.call(&"close")
	state.set(&"trained", false)
	await wait(0.3)

	# --- Warrior off ------------------------------------------------------------
	await set_class(&"")
	check(not a.get(&"warrior") and not visual.get(&"sword") and not visual.get(&"sword_out") and button.get(&"power") == &"arrow" and stomp_button.get(&"power") == &"trap" and not sweep_button.is_visible_in_tree(), "no class again: the arrow and the trap are back, the third button and the sword are gone")
	await stand(here)
	put(near, here + Vector2(-3.0 * CELL, 0))
	near.set(&"life", 6)
	a.set(&"_auto_wait", 0.0)
	var slashes: int = a.get(&"slashes")
	autos = a.get(&"auto_shots")
	await wait(0.6)
	check(int(a.get(&"auto_shots")) > autos and int(a.get(&"slashes")) == slashes, "and the bow fires an arrow at three cells, not a slash")
	await switch_test()
	await wait(0.3)
	check(attack() == null and dummies().is_empty() and not button.is_visible_in_tree() and not visual.get(&"sword"), "the test off: nothing of it is left")
	var saved: Dictionary = state.call(&"to_save")
	check(saved.keys() == keys_before, "the save has the same things in it as before")

	# --- A bear's visit: hers wait it out, until their own step ----------------------
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"trained", true)
	await set_class(&"warrior")
	await stand(island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2))))
	state.call(&"call_bear")
	await until(func() -> bool: return not group(&"bear").is_empty(), 4.0)
	await wait(0.4)
	a = attack()
	check(not group(&"bear").is_empty() and a != null and a.get(&"warrior") and a.call(&"visit"), "a bear is out and she is a Warrior")
	check(not button.is_visible_in_tree() and not stomp_button.is_visible_in_tree() and not sweep_button.is_visible_in_tree() and not a.call(&"ready_for", &"charge") and not a.call(&"ready_for", &"stomp") and not a.call(&"ready_for", &"sweep") and not a.call(&"tap_for", &"sweep") and not visual.get(&"sword_out"), "in a visit her three buttons are put away and her powers do nothing, the sword at her hip")
	await shot("w14_visit")
	await set_class(&"hunter")
	check(button.is_visible_in_tree() and button.get(&"power") == &"arrow", "a Hunter's are there in the same visit, as before")
	print("FAILS %d" % fails)
	quit(fails)
