extends SceneTree
## The shock trap on the attack test's ground (Design Bible: 'The shock trap,
## in place of the snap trap'). Its button is left of the Whistling arrow's
## and a little lower, the paw's size, clear of both. A tap throws it at the
## nearest straw dummy within five cells: it goes off as it lands, two of six
## go and the dummy is stunned for three seconds, not walking, still hit by
## the arrow. Its wait is its own six seconds; the arrow's is not spent. A
## hold slows the world and puts the other buttons away; the drag throws it
## four cells, where it lies armed until the walking dummy comes within three
## quarters of a cell. At the stand-in animal it is thrown beside it: the
## animal is held still for a second and a half, two parts of its ring go,
## and it then hops two cells away; with two parts left it is held and then
## runs off. Nothing of the animal can be hurt. With nothing in reach a tap
## throws it the way she faces; a third throw takes the oldest away. Indoors
## its button is put away; a morning and switching the test off take the
## traps left out. The save's keys are unchanged.
## No phase 2: nothing new is saved.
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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	gate = Vector2i(212, 83)  # Island.TRAINING_BASE: the dummies are counted from it
	var keys_before: Array = (state.call(&"to_save") as Dictionary).keys()
	test = hud_card("AttackTest")
	check(OS.is_debug_build() and test != null, "a debug build has the attack test in its HUD")
	button = test.get(&"button")
	var settings: Control = hud_card("SettingsCard")
	check(find_named(settings, "TestAttack") != null, "the settings have an Attack test button")

	# --- Switched on --------------------------------------------------------
	await stand(cell_world(gate + Vector2i(1, 0)))
	await switch_test()
	var ds: Array[Node2D] = dummies()
	check(ds.size() == 3 and attack() != null, "switched on: three dummies and the attack on the player (%d)" % ds.size())
	var near: Node2D = ds[0]
	var walker: Node2D = ds[1]
	var far: Node2D = ds[2]
	var an: Node2D = animal()
	var an_home: Vector2 = an.position
	var view: Vector2 = root.get_visible_rect().size
	var call: BaseButton = test.get(&"call_button")
	var a: Node = attack()
	var mid: Vector2 = center(button)

	# --- The shock trap -------------------------------------------------------
	var trap_button: Control = test.get(&"trap_button")
	var tmid: Vector2 = trap_button.global_position + trap_button.size * trap_button.scale / 2.0
	var consts: Dictionary = (a.get_script() as Script).get_script_constant_map()
	check(trap_button.is_visible_in_tree() and tmid.distance_to(mid + Vector2(-150, 14)) < 1.5 and is_equal_approx(trap_button.size.x * trap_button.scale.x, 108.0), "the trap's button is left of the arrow's and a little lower, the paw's size (%s)" % str(tmid - mid))
	check(tmid.distance_to(center(call)) >= 108.0 and tmid.distance_to(mid) >= 116.0 and tmid.y + 54.0 < view.y, "clear of the paw and of the arrow, and on the screen (%.0f, %.0f)" % [tmid.distance_to(center(call)), tmid.distance_to(mid)])
	check(float(consts["TRAP_COOLDOWN"]) == 6.0 and int(consts["TRAPS_OUT"]) == 2 and float(consts["TRAP_CELLS"]) == 4.0, "its own wait of six seconds, two out at once, thrown four cells")
	# Tapped at a straw dummy. The bow is kept quiet so that the counts are the trap's.
	place_animal(an_home + Vector2(60.0 * CELL, 0))
	mend()
	walker.set(&"walk_cells", 0.0)
	near.position = far.position + Vector2(-9.0 * CELL, 0)
	walker.position = far.position + Vector2(-12.0 * CELL, 0)
	await stand_by(far, 4.0)
	await settle()
	a.set(&"_auto_wait", 99.0)
	a.set(&"_trap_cooldown", 0.0)
	a.set(&"power_shots", 0)
	var t_trap: float = float(clock.get(&"day_seconds"))
	await click(tmid)
	check(int(a.get(&"trap_throws")) == 1 and group(&"shock_trap").size() == 1 and not (a.call(&"trap_ready") as bool) and float(a.call(&"ratio_for", &"trap")) > 0.9, "a tap throws the trap and its wait starts")
	check((a.call(&"power_ready") as bool) and int(a.get(&"power_shots")) == 0, "the Whistling arrow is not spent by it: each power has its own wait")
	await until(func() -> bool: return int(far.get(&"stuns")) == 1, 1.5)
	check(int(far.get(&"stuns")) == 1 and int(far.get(&"life")) == 4 and float(far.get(&"stunned")) > 2.0 and group(&"shock_trap").is_empty(), "thrown at a straw dummy it goes off as it lands: two of six taken, stunned, the trap gone (%d left)" % int(far.get(&"life")))
	await wait(0.25)
	await shot("t1_dummy_stunned")
	await click(mid)
	await wait(0.4)
	check(int(a.get(&"power_shots")) == 1 and int(far.get(&"life")) == 1 and float(far.get(&"stunned")) > 0.0, "the arrow still hits it while it is stunned (%d left)" % int(far.get(&"life")))
	await until(func() -> bool: return float(far.get(&"stunned")) <= 0.0, 4.0)
	var stun_for: float = float(clock.get(&"day_seconds")) - t_trap
	check(stun_for > 2.9 and stun_for < 4.2, "the stun ends about three seconds after it lands (%.1f s from the tap)" % stun_for)
	await until(func() -> bool: return a.call(&"trap_ready"), 6.0)
	var trap_wait: float = float(clock.get(&"day_seconds")) - t_trap
	check((a.call(&"trap_ready") as bool) and trap_wait > 5.7 and trap_wait < 6.6, "ready again six seconds after the throw (%.1f s)" % trap_wait)
	# Aimed: the world slows, the other buttons are put away, it lands four
	# cells along the drag and lies armed; the walker walks onto it.
	mend()
	var w_home: Vector2 = far.position + Vector2(-12.0 * CELL, 0)
	walker.position = w_home + Vector2(0.2 * CELL, 0)
	walker.set(&"_home", w_home)
	walker.set(&"_heading", 1.0)
	await stand(w_home + Vector2(5.5 * CELL, 0))
	await mouse(tmid, true)
	await real(0.3)
	check(trap_button.get(&"aiming") and is_equal_approx(Engine.time_scale, 0.1) and not button.is_visible_in_tree() and not call.is_visible_in_tree(), "held, the trap aims: the world slows, and the arrow's button and the paw are put away")
	await move(tmid + Vector2(-200, 0))
	await shot("t2_trap_aim")
	await mouse(tmid + Vector2(-200, 0), false)
	walker.set(&"walk_cells", 2.5)
	var lying: Array[Node2D] = group(&"shock_trap")
	check(is_equal_approx(Engine.time_scale, 1.0) and int(a.get(&"trap_throws")) == 2 and lying.size() == 1 and button.is_visible_in_tree(), "let go, it is thrown and the buttons are back")
	var landed: Vector2 = lying[0].get(&"_to") if lying.size() == 1 else Vector2.ZERO
	check(landed.distance_to(player.position + Vector2(-4.0 * CELL, 0)) < 2.0, "it lands four cells along the drag (%s)" % str(landed - player.position))
	await wait(0.5)
	check(lying.size() == 1 and is_instance_valid(lying[0]) and (lying[0].call(&"is_armed") as bool) and int(walker.get(&"stuns")) == 0, "with nothing near it lies armed")
	await shot("t3_trap_armed")
	await until(func() -> bool: return int(walker.get(&"stuns")) == 1, 5.0)
	var stopped_at: Vector2 = walker.position
	check(int(walker.get(&"stuns")) == 1 and int(walker.get(&"life")) == 4 and group(&"shock_trap").is_empty() and walker.position.distance_to(landed) <= 0.75 * CELL + 2.0, "the walking dummy walks onto it: it goes off within three quarters of a cell (%.0f px)" % walker.position.distance_to(landed))
	await wait(1.5)
	check(walker.position == stopped_at, "and stunned, it does not walk")
	await until(func() -> bool: return float(walker.get(&"stunned")) <= 0.0, 3.0)
	await wait(1.0)
	check(walker.position.distance_to(stopped_at) > 15.0, "when the stun ends it walks on (%.0f px)" % walker.position.distance_to(stopped_at))
	walker.set(&"walk_cells", 0.0)
	# At the animal: beside it, held still and startled, never hurt.
	place_animal(an_home)
	await stand(an_home + Vector2(4.0 * CELL, 0))
	a.set(&"_trap_cooldown", 0.0)
	await click(tmid)
	lying = group(&"shock_trap")
	var beside: Vector2 = lying[0].get(&"_to") if lying.size() == 1 else an.position
	check(beside.distance_to(an.position) > 20.0 and beside.x > an.position.x, "tapped at the animal it is thrown beside it, on her side, not onto it (%.0f px)" % beside.distance_to(an.position))
	await until(func() -> bool: return int(an.get(&"stuns")) == 1, 1.5)
	check(int(an.get(&"stuns")) == 1 and is_equal_approx(float(an.get(&"nerve")), 4.0) and (an.call(&"is_held") as bool) and an.get(&"life") == null and group(&"shock_trap").is_empty(), "it is held still and two parts of its ring go; there is nothing of it to hurt (%.1f left)" % float(an.get(&"nerve")))
	var held_at: Vector2 = an.position
	await wait(0.3)
	await shot("t4_animal_held")
	await wait(0.7)
	check(an.position == held_at and (an.call(&"is_held") as bool), "a second later it is still held where it stood")
	await until(func() -> bool: return not (an.call(&"is_held") as bool), 1.5)
	await wait(1.3)
	check(int(an.get(&"state")) == 0 and held_at.x - an.position.x > 1.5 * CELL and stuck().is_empty(), "then it hops away from the trap, two cells for its two parts (%.0f px)" % (held_at.x - an.position.x))
	# With two parts left the trap empties its ring: it runs when the hold ends.
	place_animal(an_home)
	an.set(&"nerve", 2.0)
	var runs_t: int = an.get(&"runs")
	a.set(&"_trap_cooldown", 0.0)
	await click(tmid)
	await until(func() -> bool: return int(an.get(&"stuns")) == 2, 1.5)
	check(int(an.get(&"runs")) == runs_t + 1 and int(an.get(&"state")) == 1 and (an.call(&"is_held") as bool) and not (an.call(&"is_about") as bool), "its ring emptied, it is held first and cannot be startled again")
	await wait(1.0)
	check(an.position.distance_to(an_home) < 1.0, "still where it stood a second later")
	await until(func() -> bool: return int(an.get(&"state")) >= 2, 1.5)
	check(int(an.get(&"state")) >= 2, "and runs off when the hold ends")
	await until(func() -> bool: return int(an.get(&"state")) == 0, 12.0)
	place_animal(an_home + Vector2(60.0 * CELL, 0))
	# With nothing in reach a tap throws it four cells the way she faces; a
	# third throw takes the oldest away.
	# From the ground's north-west corner, clear of the dummies and of its fence.
	await stand(cell_world(gate + Vector2i(0, -3)))
	player.get(&"visual").call(&"face", 1.0)
	a.set(&"_trap_cooldown", 0.0)
	await click(tmid)
	lying = group(&"shock_trap")
	var first: Node2D = lying[0] if lying.size() == 1 else null
	check(first != null and (first.get(&"_to") as Vector2).distance_to(player.position + Vector2(4.0 * CELL, 0)) < 2.0, "with nothing within five cells a tap throws it four cells the way she faces")
	a.set(&"_trap_cooldown", 0.0)
	await aim_and_fire(tmid, Vector2(0, -200))
	check(group(&"shock_trap").size() == 2, "a second lies out beside the first")
	a.set(&"_trap_cooldown", 0.0)
	await aim_and_fire(tmid, Vector2(-200, 0))
	await process_frame
	check(group(&"shock_trap").size() == 2 and (not is_instance_valid(first) or first.is_queued_for_deletion()), "a third throw takes the oldest away: two out at once (%d)" % group(&"shock_trap").size())
	await wait(0.6)
	await shot("t5_two_traps")
	for t: Node2D in group(&"shock_trap"):
		t.call(&"fizzle")
	await process_frame
	for d: Node2D in dummies():
		d.set(&"stunned", 0.0)

	# --- Indoors, a morning, off ----------------------------------------------
	await stand(cell_world(gate + Vector2i(1, 0)))
	a.set(&"_trap_cooldown", 0.0)
	await aim_and_fire(tmid, Vector2(0, -200))
	await wait(0.5)
	check(group(&"shock_trap").size() == 1, "a trap is left lying by the gate")
	island.call(&"enter_sanctuary", true)
	await wait(0.6)
	check(not trap_button.is_visible_in_tree() and not button.is_visible_in_tree(), "indoors the trap's button is put away with the others")
	island.call(&"leave_home") if island.has_method(&"leave_home") else null
	await wait(0.6)
	root.get_node("Events").emit_signal(&"morning_started", 2)
	await wait(1.5)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(group(&"shock_trap").is_empty() and trap_button.is_visible_in_tree() and dummies().size() == 3, "a morning takes the trap left out; its button is back outdoors")
	await aim_and_fire(tmid, Vector2(0, -200))
	await wait(0.5)
	check(group(&"shock_trap").size() == 1, "one thrown again on the new morning")
	await switch_test()
	await wait(0.3)
	check(group(&"shock_trap").is_empty() and not trap_button.is_visible_in_tree() and attack() == null and dummies().is_empty(), "switched off: the trap, its button and the rest are gone")
	check(is_equal_approx(Engine.time_scale, 1.0), "time runs at its own speed")
	var keys_after: Array = (state.call(&"to_save") as Dictionary).keys()
	check(keys_after == keys_before, "the save has the same things in it as before")
	print("FAILS %d" % fails)
	quit(fails)
