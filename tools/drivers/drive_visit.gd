extends SceneTree
## The Hunter's powers in a bear's and a wolf's visit (Design Bible: 'The
## Hunter's powers in a bear's and a wolf's visit'). A debug build's settings
## have a 'Class' button, none at the start and not saved. With no class
## nothing changes: no attack on the player, no power buttons in a visit.
## With Hunter learned she carries her attack, and while a bear or a wolf is
## out the arrow's and the trap's buttons show at the right thumb, clear of
## the action bar's row, with no second Call and no dummies. The Whistling
## arrow, tapped, lands beside the bear on her side: half a part, half a
## flinch, a wait of two seconds; aimed, it startles a bear near its line and
## drops short of one on it. The shock trap holds it for a second and a half
## and takes two parts; held, it does not move, and a bang still counts; one
## thrown ahead waits for it; with the ring emptied it is held and then runs,
## counted and paid as a bear turned away. The bow looses nothing in a visit,
## straw dummies or not. A wolf the same, scared off and not fed. With the
## test on and no class the powers leave a real bear alone. Nothing new is
## saved.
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
var bar: Control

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


const CREAM: Color = Color("fff7e8")
const ORANGE: Color = Color("ff6a3d")

func near_colour(a: Color, b: Color, by: float = 0.12) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < by

func bear() -> Node2D:
	var all: Array[Node2D] = group(&"bear")
	return all[0] if not all.is_empty() else null

## Put the bear or wolf at `world`, standing still and whole, sniffing about
## for a long time, so that what moves it is what is being checked.
func put(b: Node2D, world: Vector2, nerve: float = -1.0) -> void:
	b.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", world)))
	b.set(&"state", 3)
	b.set(&"eating", &"sniff")
	b.set(&"_wait", 60.0)
	b.set(&"_hold", 0.0)
	b.set(&"_quiet", 0.0)
	b.set(&"nerve", float(b.get(&"ring")) if nerve < 0.0 else nerve)

func traps() -> Array[Node2D]:
	return group(&"shock_trap")

## The ring's dots read from the screen: [whole, partly gone, empty].
func dots(b: Node2D) -> Array[int]:
	var seen: Image = await screen()
	var found: Array[int] = [0, 0, 0]
	for i: int in int(b.get(&"ring")):
		var at: Vector2i = Vector2i(win(on_screen(b.position + (b.call(&"pip_at", i) as Vector2))))
		if not Rect2i(6, 0, seen.get_width() - 12, seen.get_height()).has_point(at):
			return []
		var mid: Color = seen.get_pixelv(at)
		var edge: Color = seen.get_pixelv(at + Vector2i(5, 0))
		if near_colour(mid, ORANGE) and near_colour(edge, CREAM):
			found[1] += 1
		elif near_colour(mid, ORANGE):
			found[0] += 1
		elif near_colour(mid, CREAM):
			found[2] += 1
		else:
			print("dot %d reads %s %s" % [i, mid.to_html(), edge.to_html()])
			return []
	return found

## The settings' class button, tapped `taps` times: none, Hunter, Mage, Warrior, round.
func switch_class(taps: int = 1) -> void:
	var settings: Control = hud_card("SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var flip: BaseButton = find_named(settings, "TestClass") as BaseButton
	for i: int in taps:
		await click(center(flip))
		await wait(0.2)
	if out != "" and state.get(&"learned_class") == &"hunter" and not FileAccess.file_exists(out + "/v0_settings.png"):
		await shot("v0_settings")
	settings.call(&"close")
	await wait(0.4)

func quiet() -> void:
	await until(func() -> bool: return arrows() == 0, 3.0)
	var a: Node = attack()
	if a:
		a.set(&"_cooldown", 0.0)
		a.set(&"_trap_cooldown", 0.0)
	for t: Node2D in traps():
		t.call(&"fizzle")
	await wait(0.1)

func give_up(why: String) -> void:
	print("FAIL  " + why)
	print("FAILS %d" % (fails + 1))
	quit(1)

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
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	gate = Vector2i(212, 83)  # Island.TRAINING_BASE: the dummies are counted from it
	bar = hud_card("ActionBar")
	test = hud_card("AttackTest")
	button = test.get(&"button")
	var trap_button: Control = test.get(&"trap_button")
	var test_call: Control = test.get(&"call_button")
	var bang: BaseButton = bar.get(&"bang_button")
	var row: Control = bar.get(&"_bear_row")
	var view: Vector2 = root.get_visible_rect().size
	var keys_before: Array = (state.call(&"to_save") as Dictionary).keys()
	# Phase 2, past the first warnings, with the shovel.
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
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	var settings: Control = hud_card("SettingsCard")

	# --- No class -------------------------------------------------------------
	check(OS.is_debug_build() and find_named(settings, "TestClass") != null and state.get(&"learned_class") == &"", "a debug build's settings have the class button, and a game starts with no class")
	await stand(yard)
	state.call(&"call_bear")
	await until(func() -> bool: return bear() != null, 4.0)
	var b: Node2D = bear()
	if b == null:
		give_up("no bear walked out")
		return
	put(b, yard + Vector2(-4.0 * CELL, 0))
	await wait(0.4)
	check(row.visible and attack() == null and not button.is_visible_in_tree() and not trap_button.is_visible_in_tree(), "with no class a bear's visit has its row and no power buttons, and no attack on the player")

	# --- Hunter learned ---------------------------------------------------------
	await switch_class()
	put(b, yard + Vector2(-4.0 * CELL, 0))
	await wait(0.3)
	var a: Node = attack()
	check(state.get(&"learned_class") == &"hunter" and a != null, "a tap on it: Hunter learned, and she carries her attack")
	if a == null:
		give_up("no attack on the player")
		return
	var consts: Dictionary = (a.get_script() as Script).get_script_constant_map()
	var mid: Vector2 = center(button)
	var tmid: Vector2 = trap_button.global_position + trap_button.size * trap_button.scale / 2.0
	check(button.is_visible_in_tree() and trap_button.is_visible_in_tree() and mid.distance_to(Vector2(view.x - 150.0, view.y - 170.0)) < 1.5 and tmid.distance_to(mid + Vector2(-150, 14)) < 1.5, "with a bear out both power buttons show where they are on the test ground (%s, %s)" % [str(mid), str(tmid)])
	var row_right: float = row.global_position.x + row.size.x
	var gap: float = (tmid.x - 54.0) - row_right
	check(row.visible and gap >= 60.0 and not test_call.is_visible_in_tree(), "the bear row is still there, %d px left of the trap's button at %d wide, and there is no second Call" % [int(gap), int(view.x)])
	check(group(&"practice_dummy").size() == 3 and group(&"animal_dummy").size() == 1, "the test is off: the only dummies are the three at the elder's training ground")
	await shot("v1_buttons")

	# The Whistling arrow, tapped, from six cells: out of a bang's reach.
	put(b, yard + Vector2(-6.0 * CELL, 0))
	await stand(yard)
	await quiet()
	var was: Vector2 = b.position
	var defended: int = state.get(&"attacks_defended")
	check(not b.call(&"in_reach", player.position), "six cells from the bear a bang would not carry")
	await click(mid)
	var t0: float = float(state.get(&"play_seconds"))
	check(arrows() == 1 and int(a.get(&"power_shots")) == 1, "a tap on the arrow's button looses one")
	await until(func() -> bool: return arrows() == 0, 2.0)
	var sticks: Array[Node2D] = stuck()
	check(sticks.size() == 1 and absf(sticks[0].position.x - (was.x + 32.0)) < 3.0 and absf(sticks[0].position.y - was.y) < 3.0, "it lands in the ground half a cell from the bear, on her side")
	check(is_equal_approx(float(b.get(&"nerve")), 5.5) and b.get(&"state") == 1, "half a part of its ring goes and it flinches (%.2f)" % float(b.get(&"nerve")))
	await wait(0.15)
	var d: Array[int] = await dots(b)
	check(d == [5, 1, 0], "on the screen: five dots whole and one partly gone (%s)" % str(d))
	await shot("v2_arrow")
	var flinch: float = await until(func() -> bool: return b.get(&"state") != 1, 2.0)
	check(absf((was.x - b.position.x) - 32.0) < 6.0 and flinch < 0.6, "half a flinch: half a cell back, away from her, stopped about half a second (%d px, %.1f s more)" % [int(was.x - b.position.x), flinch])
	check(not b.get(&"turned_away") and b.call(&"is_about") and b.get(&"life") == null, "it is not hurt: it has nothing that could be")
	check(not a.call(&"ready_for", &"arrow"), "the arrow is on its wait")
	var ready: float = await until(func() -> bool: return a.call(&"ready_for", &"arrow"), 4.0)
	var waited: float = float(state.get(&"play_seconds")) - t0
	check(absf(waited - 2.0) < 0.35, "ready again two seconds after the shot in a visit (%.2f s)" % waited)

	# The bow, beside a bear.
	put(b, yard + Vector2(-3.0 * CELL, 0))
	await quiet()
	var autos: int = a.get(&"auto_shots")
	await wait(2.5)
	check(int(a.get(&"auto_shots")) == autos and arrows() == 0 and is_equal_approx(float(b.get(&"nerve")), 6.0), "three cells from the bear for two and a half seconds: the bow looses nothing")

	# Aimed: near its line, then straight at it.
	# A place a row off her line with open ground beyond it, to flinch into.
	var yard_cell: Vector2i = island.call(&"world_to_cell", yard)
	var side: int = 0
	var off_cell: Vector2i
	for k: int in [5, 4, 6, 7, 3]:
		for sgn: int in [1, -1]:
			if side == 0 and island.call(&"is_walkable", yard_cell + Vector2i(-k, sgn)) and island.call(&"is_walkable", yard_cell + Vector2i(-k, sgn * 2)):
				side = sgn
				off_cell = yard_cell + Vector2i(-k, sgn)
	check(side != 0, "there is open ground a row off her line")
	put(b, island.call(&"cell_to_world", off_cell))
	await quiet()
	was = b.position
	a.call(&"fire_aimed", Vector2.LEFT)
	await until(func() -> bool: return arrows() == 0, 2.0)
	check(is_equal_approx(float(b.get(&"nerve")), 5.5) and stuck().is_empty(), "aimed a cell beside it: the arrow flies on and the bear is startled once, half a part (%.2f)" % float(b.get(&"nerve")))
	await wait(0.7)
	check((b.position.y - was.y) * side > 20.0 and absf(b.position.x - was.x) < 12.0, "and it flinches square away from the line (%s)" % str(b.position - was))
	put(b, yard + Vector2(-5.0 * CELL, 0))
	await quiet()
	was = b.position
	a.call(&"fire_aimed", (b.call(&"body") as Vector2) - (a.call(&"aim_from") as Vector2))
	await until(func() -> bool: return arrows() == 0, 2.0)
	sticks = stuck()
	check(sticks.size() == 1 and sticks[0].position.x > was.x + 30.0 and is_equal_approx(float(b.get(&"nerve")), 5.5), "aimed straight at it: the arrow drops into the ground short of it, half a part (%s)" % (str(sticks[0].position.x - was.x) if sticks.size() == 1 else "none"))

	# The shock trap, tapped from four cells.
	put(b, yard + Vector2(-4.0 * CELL, 0))
	await quiet()
	await wait(1.1)
	was = b.position
	await click(tmid)
	check(traps().size() == 1 and int(a.get(&"trap_throws")) == 1, "a tap on the trap's button throws one")
	await until(func() -> bool: return b.call(&"is_held"), 1.5)
	var held_at: float = float(state.get(&"play_seconds"))
	check(b.call(&"is_held") and is_equal_approx(float(b.get(&"nerve")), 4.0) and traps().is_empty(), "it goes off beside the bear: held, and two parts go at once (%.2f)" % float(b.get(&"nerve")))
	await wait(0.3)
	await shot("v3_held")
	# A bang while it is held still counts, and it stays where it is.
	await stand(yard + Vector2(-1.0 * CELL, 0))
	await click(center(bang))
	await wait(0.4)
	check(b.call(&"is_held") and is_equal_approx(float(b.get(&"nerve")), 3.0) and b.position.distance_to(was) < 1.0, "held, a bang still takes its part and the bear has not moved (%.2f)" % float(b.get(&"nerve")))
	await until(func() -> bool: return not b.call(&"is_held"), 3.0)
	var held: float = float(state.get(&"play_seconds")) - held_at
	await wait(0.8)
	check(held > 1.2 and held < 2.0 and b.position.x < was.x - 40.0 and b.call(&"is_about"), "after about a second and a half it flinches away (%.1f s, %d px)" % [held, int(was.x - b.position.x)])
	check(float(a.call(&"ratio_for", &"trap")) > 0.3 and not a.call(&"ready_for", &"trap"), "the trap is on its own six-second wait")

	# Held while eating: it does not go on eating, or leave.
	put(b, yard + Vector2(-4.0 * CELL, 0))
	b.set(&"_wait", 0.5)
	await quiet()
	a.call(&"_throw", b.position + Vector2(32, 0))
	await wait(1.2)
	check(b.call(&"is_held") and b.call(&"is_about") and b.get(&"state") != 5, "a bear half a second from finishing its sniff is held instead, and does not walk off")

	# One thrown ahead lies armed until the bear walks within a cell.
	put(b, yard + Vector2(-7.0 * CELL, 0))
	await stand(yard)
	await quiet()
	a.call(&"throw_trap_aimed", Vector2.LEFT)
	await wait(0.6)
	var lying: Array[Node2D] = traps()
	check(lying.size() == 1 and lying[0].call(&"is_armed") and absf(lying[0].position.x - (yard.x - 4.0 * CELL)) < 3.0 and not b.call(&"is_held"), "thrown four cells ahead it lies armed, three cells from the bear")
	if lying.size() == 1:
		var at: Vector2 = lying[0].position
		b.set(&"state", 0)
		b.set(&"_path", PackedVector2Array([at + Vector2(CELL, 0)]))
		b.set(&"_path_index", 0)
		await until(func() -> bool: return b.call(&"is_held"), 6.0)
		check(b.call(&"is_held") and traps().is_empty() and absf(b.position.distance_to(at) - CELL) < 8.0 and is_equal_approx(float(b.get(&"nerve")), 4.0), "the bear walks up and sets it off a cell away: held, two parts (%d px, %.2f)" % [int(b.position.distance_to(at)), float(b.get(&"nerve"))])

	# The ring emptied by a trap: held first, then running; counted and paid.
	put(b, yard + Vector2(-4.0 * CELL, 0), 2.0)
	await quiet()
	var tokens: int = state.get(&"tokens")
	was = b.position
	a.call(&"_throw", b.position + Vector2(32, 0))
	await until(func() -> bool: return b.call(&"is_held"), 1.5)
	await wait(0.5)
	check(b.call(&"is_held") and float(b.get(&"nerve")) == 0.0 and not b.call(&"is_about") and b.get(&"state") != 4 and b.position.distance_to(was) < 1.0, "with two parts left: the ring is empty and it is still held where it stood")
	await wait(1.3)
	check(is_instance_valid(b) and b.get(&"state") == 4 and b.get(&"turned_away"), "then it runs for the woods")
	await until(func() -> bool: return not state.get(&"bear_about"), 25.0)
	check(not state.get(&"bear_about") and state.get(&"attacks_defended") == defended + 1 and state.get(&"tokens") == tokens + 3, "a bear turned away by a power counts as an attack defended and pays 3 Heart Tokens")
	await wait(0.3)
	check(not button.is_visible_in_tree() and not trap_button.is_visible_in_tree() and attack() != null, "with the bear gone the power buttons are put away; she still carries her attack")

	# --- A wolf -----------------------------------------------------------------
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
	await stand(yard)
	state.call(&"call_wolf")
	await wait(0.5)
	await quiet()
	check(state.get(&"wolf_about") and bear() == null and row.visible and button.is_visible_in_tree() and trap_button.is_visible_in_tree(), "from the howl the power buttons show with the row")
	var shots: int = a.get(&"power_shots")
	await click(mid)
	check(int(a.get(&"power_shots")) == shots and a.call(&"ready_for", &"arrow"), "with the wolf not yet out a tap on the arrow finds nothing and spends nothing")
	state.set(&"wolf_howled", float(state.get(&"play_seconds")) - 30.0)
	await until(func() -> bool: return bear() != null, 4.0)
	var w: Node2D = bear()
	if w == null:
		give_up("no wolf walked out")
		return
	put(w, yard + Vector2(-6.0 * CELL, 0))
	await quiet()
	was = w.position
	check(w.get(&"ring") == 4, "the wolf's ring has four parts")
	await click(mid)
	await until(func() -> bool: return arrows() == 0, 2.0)
	check(is_equal_approx(float(w.get(&"nerve")), 3.5), "the arrow takes half a part of the wolf's ring (%.2f)" % float(w.get(&"nerve")))
	await wait(0.7)
	check(absf((was.x - w.position.x) - 64.0) < 8.0, "half of the wolf's two-cell flinch: one cell (%d px)" % int(was.x - w.position.x))
	put(w, yard + Vector2(-4.0 * CELL, 0))
	await quiet()
	autos = a.get(&"auto_shots")
	was = w.position
	await click(tmid)
	await until(func() -> bool: return w.call(&"is_held"), 1.5)
	await wait(1.0)
	check(w.call(&"is_held") and is_equal_approx(float(w.get(&"nerve")), 2.0) and w.position.distance_to(was) < 1.0, "the trap holds the wolf and takes two parts, half its ring (%.2f)" % float(w.get(&"nerve")))
	await shot("v4_wolf")
	await wait(1.6)
	check(not w.call(&"is_held") and w.call(&"is_about") and w.position.x < was.x - 60.0 and int(a.get(&"auto_shots")) == autos, "then it flinches away; the bow has loosed nothing at it")
	put(w, yard + Vector2(-5.0 * CELL, 0), 0.5)
	await quiet()
	tokens = state.get(&"tokens")
	await click(mid)
	await until(func() -> bool: return arrows() == 0, 2.0)
	check(w.get(&"state") == 4 and w.get(&"turned_away") and not w.get(&"fed"), "its last half part taken by an arrow: it runs, scared off and not fed")
	await until(func() -> bool: return not state.get(&"wolf_about"), 25.0)
	check(not state.get(&"wolf_about") and state.get(&"attacks_defended") == 1 and state.get(&"tokens") == tokens + 3, "a wolf turned away by a power counts and pays 3 Heart Tokens")

	# --- The test on and no class: a real bear is left alone -----------------------
	await switch_class(3)
	check(state.get(&"learned_class") == &"" and attack() == null, "the class button three times more, past Mage and Warrior: none, and the attack is off her")
	await switch_test()
	a = attack()
	var ds: Array[Node2D] = dummies()
	check(ds.size() == 3 and a != null and group(&"animal_dummy").size() == 1, "the attack test on: its dummies and its stand-in stand")
	state.set(&"bear_due", -1.0)
	await stand(yard)
	state.call(&"call_bear")
	await until(func() -> bool: return bear() != null, 4.0)
	b = bear()
	if b == null or a == null:
		give_up("no second bear walked out")
		return
	put(b, yard + Vector2(-4.0 * CELL, 0))
	await quiet()
	await wait(0.3)
	check(button.is_visible_in_tree() and not test_call.is_visible_in_tree() and row.visible, "with a bear out the test's own Call is put away: the row has it")
	var far_enough: bool = true
	for dm: Node2D in ds:
		if dm.position.distance_to(player.position) < 8.0 * CELL or (group(&"animal_dummy")[0] as Node2D).position.distance_to(player.position) < 8.0 * CELL:
			far_enough = false
	if far_enough:
		shots = a.get(&"power_shots")
		await click(mid)
		await wait(0.3)
		check(int(a.get(&"power_shots")) == shots and is_equal_approx(float(b.get(&"nerve")), float(b.get(&"ring"))), "with no class a tap on the arrow four cells from the bear finds nothing")
	else:
		print("note  the yard is within eight cells of the test ground: the tap with no class was not made")
	a.call(&"_throw", b.position + Vector2(32, 0))
	await wait(1.0)
	check(not b.call(&"is_held") and is_equal_approx(float(b.get(&"nerve")), float(b.get(&"ring"))) and traps().size() == 1, "a trap thrown beside it lies there: the bear is not held and loses nothing")
	a.call(&"fire_aimed", (b.call(&"body") as Vector2) - (a.call(&"aim_from") as Vector2))
	await until(func() -> bool: return arrows() == 0, 2.0)
	check(is_equal_approx(float(b.get(&"nerve")), float(b.get(&"ring"))), "an arrow aimed at it goes by and takes nothing")
	# The bow beside a straw dummy while the bear is about, and after.
	await quiet()
	mend()
	put(b, yard + Vector2(-4.0 * CELL, 0))
	await stand_by(ds[0], 3.0)
	a.set(&"_auto_wait", 0.0)
	autos = a.get(&"auto_shots")
	await wait(2.5)
	check(int(a.get(&"auto_shots")) == autos and state.get(&"bear_about") and bear() != null, "three cells from a straw dummy with a bear about: the bow is put away")
	b.call(&"_go_home", true)
	await until(func() -> bool: return not state.get(&"bear_about"), 25.0)
	autos = a.get(&"auto_shots")
	await wait(2.5)
	check(int(a.get(&"auto_shots")) >= autos + 2, "the bear gone, the bow fires at the dummy again (%d)" % (int(a.get(&"auto_shots")) - autos))
	await switch_test()
	await wait(0.3)
	check(attack() == null and dummies().size() == 3 and not button.is_visible_in_tree(), "the test off and no class: nothing of it is left but the training ground's dummies")
	# Nothing new is saved.
	var saved: Dictionary = state.call(&"to_save")
	check(saved.keys() == keys_before and saved.get("learned_class") == "", "the save has the same things in it as before, the class among them")
	print("FAILS %d" % fails)
	quit(fails)
