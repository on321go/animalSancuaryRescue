extends SceneTree
## The attack test on the girl (Design Bible: 'The attack test on the girl').
## A debug build's settings have an "Attack" button: off at the start, with
## no dummies, no power button and nothing on the player. On: three dummies
## outside the sanctuary's gate, one walking; the power's button at the lower
## right, clear of the befriending row and the mini-map. The bow fires by
## itself at the nearest dummy within 5 cells, about every 0.9 s, standing or
## walking, and not from farther; six hits fell a dummy, which stands up
## again after three seconds. A tap on the button: 3 off the nearest within 7
## cells and a cell's push, five seconds before the next, nothing spent with
## none in reach. A hold: the world at a tenth (the day clock too), dimmed,
## a dotted line; a drag aims, letting go fires straight and through both
## dummies on the line; back on the button cancels; three seconds run it out
## with nothing spent. A second finger holds and drags it while the first
## holds the joystick; a first finger, which arrives as a touch and as the
## mouse, is one press. Beside a wild animal with no dummy in reach nothing
## fires. A card opening ends an aim. Hidden indoors. A morning puts the
## dummies back. Off: everything gone, time at 1, the save's keys unchanged.
## The stand-in animal (Design Bible: 'The animal dummy and the Whistling
## arrow's harmless form'): one, 17 cells east of the gate, in no group a
## visit or a befriending looks in, with the bear's ring of six. The bow
## never fires at it or lifts for it, and an automatic arrow crossing it
## does nothing to it. A tap takes the nearer of a dummy and the animal; at
## the animal the arrow sticks in the ground half a cell short, one part
## goes and it hops a cell away. A part comes back after 8 quiet seconds,
## counted again from each startle. An aimed arrow startles it once from
## within 1.5 cells of its line, sideways, and goes on through a dummy; not
## from two cells; one aimed straight at it ends in the ground short of it
## and the dummy behind is not reached. Emptied, it runs six cells and
## fades, cannot be tapped at, and walks back three seconds later whole.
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
	gate = (sanc.get(&"origin") as Vector2i) + Vector2i(20, 10)
	var keys_before: Array = (state.call(&"to_save") as Dictionary).keys()
	test = hud_card("AttackTest")
	check(OS.is_debug_build() and test != null, "a debug build has the attack test in its HUD")
	button = test.get(&"button")
	var settings: Control = hud_card("SettingsCard")
	check(find_named(settings, "TestAttack") != null, "the settings have an Attack test button")

	# --- Off at the start ---------------------------------------------------
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(not button.is_visible_in_tree() and dummies().is_empty() and attack() == null, "off at the start: no button, no dummies, nothing on the player")
	await shot("a1_off")

	# --- Switched on --------------------------------------------------------
	await switch_test()
	var ds: Array[Node2D] = dummies()
	check(ds.size() == 3 and attack() != null, "switched on: three dummies and the attack on the player (%d)" % ds.size())
	var near: Node2D = ds[0]
	var walker: Node2D = ds[1]
	var far: Node2D = ds[2]
	check(island.call(&"world_to_cell", near.position) == gate + Vector2i(4, 2) and island.call(&"world_to_cell", far.position) == gate + Vector2i(13, 2), "the near one four cells out from the gate and the far one thirteen")
	check(not (sanc.call(&"contains", near.position) as bool) and not (sanc.call(&"contains", far.position) as bool) and not (sanc.call(&"contains", walker.position) as bool), "all three outside the sanctuary's ground")
	var an: Node2D = animal()
	check(group(&"animal_dummy").size() == 1 and an != null, "and one stand-in animal")
	var an_home: Vector2 = an.position
	check(island.call(&"world_to_cell", an_home) == gate + Vector2i(17, 0) and not (sanc.call(&"contains", an_home) as bool), "seventeen cells east of the gate, outside the sanctuary's ground")
	check(not an.is_in_group(&"bear") and not an.is_in_group(&"animal") and not an.is_in_group(&"practice_dummy") and (an.get_script() as Script).get_global_name() == "AnimalDummy", "it is no bear, wolf, animal in care or straw dummy")
	check(int(an.get(&"ring")) == 6 and is_equal_approx(float(an.get(&"nerve")), 6.0) and an.get(&"life") == null, "a ring of six parts, all there, and nothing to take but nerve")
	# Out of the way of the straw dummies' checks.
	place_animal(an_home + Vector2(60.0 * CELL, 0))
	var x0: float = walker.position.x
	await wait(1.0)
	check(absf(absf(walker.position.x - x0) - 30.0) < 6.0 and near.position == ds[0].position, "one walks, about 30 px a second; the others stand (%.1f)" % absf(walker.position.x - x0))
	var lo: float = walker.position.x
	var hi: float = walker.position.x
	for i: int in 130:
		await wait(0.1)
		lo = minf(lo, walker.position.x)
		hi = maxf(hi, walker.position.x)
	check(absf((hi - lo) - 5.0 * CELL) < 8.0, "it turns at each end of five cells (%.0f px)" % (hi - lo))
	var view: Vector2 = root.get_visible_rect().size
	var face: Rect2 = button.get_global_rect()
	var bar: Control = hud_card("ActionBar")
	var row: Control = bar.get(&"_row")
	var mini: Control = hud_card("MiniMap")
	check(button.is_visible_in_tree() and Rect2(Vector2.ZERO, view).encloses(face) and face.get_center().x > view.x * 0.8 and face.get_center().y > view.y * 0.7, "the power's button at the lower right, whole on the screen (%s)" % str(face))
	check(not face.intersects(row.get_global_rect()) and (mini == null or not face.intersects(mini.call(&"map_rect") as Rect2)), "clear of the befriending row and the mini-map")
	(load("res://ui/home/home_arrange.gd") as Script).set(&"test_insets", Vector2(59, 59))
	await wait(0.2)
	check(absf(button.get_global_rect().end.x - (face.end.x - 59.0)) < 1.0, "a phone's cut-out of 59 moves it in by 59")
	(load("res://ui/home/home_arrange.gd") as Script).set(&"test_insets", Vector2(-1, -1))
	await wait(0.2)

	# --- The automatic attack -----------------------------------------------
	var a: Node = attack()
	await stand_by(far, 6.0)
	a.set(&"auto_shots", 0)
	await wait(2.0)
	check(int(a.get(&"auto_shots")) == 0 and arrows() == 0, "six cells from the nearest dummy the bow stays down")
	a.set(&"_auto_wait", 99.0)
	await stand_by(far, 4.0)
	a.set(&"_auto_wait", 0.0)
	a.set(&"auto_shots", 0)
	await wait(0.15)
	check(int(a.get(&"auto_shots")) == 1 and arrows() == 1, "four cells away it fires by itself")
	check(player.get(&"visual").call(&"is_shooting"), "the bow shows in her hand")
	await shot("b1_auto")
	await wait(0.4)
	check(int(far.get(&"life")) == 5 and int(far.get(&"hits")) == 1 and arrows() == 0, "the arrow lands and takes one of six (%d left)" % int(far.get(&"life")))
	await shot("b2_hit")
	var counted: int = a.get(&"auto_shots")
	while int(a.get(&"auto_shots")) == counted:
		await process_frame
	counted = a.get(&"auto_shots")
	var t0: float = clock.get(&"day_seconds")
	while int(a.get(&"auto_shots")) < counted + 3:
		await process_frame
	var per: float = (float(clock.get(&"day_seconds")) - t0) / 3.0
	check(per > 0.75 and per < 1.0, "an arrow about every 0.9 s (%.2f s each over three)" % per)
	var took: float = await until(func() -> bool: return not far.call(&"is_up"), 4.0)
	check(not (far.call(&"is_up") as bool) and int(far.get(&"hits")) == 6, "the sixth hit knocks it down (%d hits)" % int(far.get(&"hits")))
	await wait(0.4)
	await shot("b3_down")
	var shots_at_fall: int = a.get(&"auto_shots")
	await wait(1.5)
	check(int(a.get(&"auto_shots")) == shots_at_fall, "nothing is fired at a fallen dummy")
	await until(func() -> bool: return far.call(&"is_up"), 3.0)
	check((far.call(&"is_up") as bool) and int(far.get(&"life")) == 6, "three seconds later it stands again, whole")
	# Nearest first.
	mend()
	# The walker holds still for this, or it can walk past the middle between
	# the measuring and the arrow.
	walker.set(&"walk_cells", 0.0)
	await stand(near.position.lerp(walker.position, 0.4))
	var closer: Node2D = near if near.position.distance_to(player.position) < walker.position.distance_to(player.position) else walker
	var other: Node2D = walker if closer == near else near
	closer.set(&"hits", 0)
	other.set(&"hits", 0)
	a.set(&"_auto_wait", 0.0)
	await until(func() -> bool: return int(closer.get(&"hits")) + int(other.get(&"hits")) >= 1, 2.0)
	check(int(closer.get(&"hits")) == 1 and int(other.get(&"hits")) == 0, "between two it picks the nearer (%d, %d; %.0f and %.0f px away)" % [int(closer.get(&"hits")), int(other.get(&"hits")), closer.position.distance_to(player.position), other.position.distance_to(player.position)])
	walker.set(&"walk_cells", 2.5)
	# Walking.
	mend()
	await stand_by(far, -4.5)
	a.set(&"auto_shots", 0)
	a.set(&"_auto_wait", 0.0)
	var from_x: float = player.position.x
	Input.action_press(&"ui_up")
	await wait(1.5)
	Input.action_release(&"ui_up")
	check(player.position.distance_to(Vector2(from_x, player.position.y)) < 1.0 and int(a.get(&"auto_shots")) >= 1, "it fires while she walks (%d arrows)" % int(a.get(&"auto_shots")))
	await wait(0.3)

	# --- The power, tapped --------------------------------------------------
	mend()
	await stand_by(far, 6.5)
	await settle()
	a.set(&"power_shots", 0)
	var far_x: float = far.position.x
	await click(center(button))
	check(int(a.get(&"power_shots")) == 1 and arrows() == 1, "a tap with a dummy 6.5 cells off fires the Whistling arrow")
	check(float(a.call(&"power_ratio")) > 0.9 and not (a.call(&"power_ready") as bool), "and the button starts its five seconds")
	await wait(0.8)
	check(int(far.get(&"life")) == 3, "it takes three of six (%d left)" % int(far.get(&"life")))
	check(absf((far_x - far.position.x) - CELL) < 1.0, "and pushes the dummy back a cell, away from her (%.0f)" % (far_x - far.position.x))
	await shot("c1_tap")
	await click(center(button))
	check(int(a.get(&"power_shots")) == 1, "a second tap before it is ready does nothing")
	await until(func() -> bool: return a.call(&"power_ready"), 6.0)
	check(float(a.get(&"_cooldown")) <= 0.0, "ready again after five seconds")
	await stand_by(far, 8.5)
	await click(center(button))
	check(int(a.get(&"power_shots")) == 1 and (a.call(&"power_ready") as bool), "a tap with nothing within seven cells fires nothing and spends nothing")

	# --- The power, held and aimed -------------------------------------------
	mend()
	near.position = far.position + Vector2(-2.0 * CELL, 0)
	await stand_by(far, 6.0)
	await settle()
	a.set(&"power_shots", 0)
	var mid: Vector2 = center(button)
	var before: Image = await screen()
	await mouse(mid, true)
	await real(0.1)
	check(not button.get(&"aiming") and is_equal_approx(Engine.time_scale, 1.0), "a tenth of a second held: not aiming yet")
	await real(0.25)
	check(button.get(&"aiming") and is_equal_approx(Engine.time_scale, 0.1), "held past 0.2 s: aiming, the world at a tenth of its speed")
	var day0: float = clock.get(&"day_seconds")
	var play0: float = state.get(&"play_seconds")
	var walk0: float = walker.position.x
	await real(1.0)
	var day_went: float = float(clock.get(&"day_seconds")) - day0
	check(day_went > 0.05 and day_went < 0.16, "a second of aiming is a tenth of a second on the day clock (%.3f)" % day_went)
	check(float(state.get(&"play_seconds")) - play0 < 0.16 and absf(walker.position.x - walk0) < 5.0, "and on the play clock, which healing and the visits run on; the walking dummy crawls")
	var dimmed: Image = await screen()
	var spot: Vector2i = Vector2i(300, 300)
	check(dimmed.get_pixelv(spot).get_luminance() < before.get_pixelv(spot).get_luminance() - 0.03, "the world is a little darker")
	check((button.call(&"aim_direction") as Vector2) == Vector2.ZERO, "with the finger still on the button there is no direction yet")
	await shot("d1_hold")
	await move(mid + Vector2(-220, 0))
	var way: Vector2 = button.call(&"aim_direction")
	check(way.distance_to(Vector2.LEFT) < 0.01, "a drag to the left aims left (%s)" % str(way))
	var lined: Image = await screen()
	var along: Vector2 = on_screen((a.call(&"aim_from") as Vector2) + Vector2(-3.0 * CELL, 0))
	var found_line: bool = false
	for dx: int in range(-12, 13):
		for dy: int in range(-4, 5):
			var c: Color = lined.get_pixelv(Vector2i(along) + Vector2i(dx, dy))
			if absf(c.r - 1.0) + absf(c.g - 0.97) + absf(c.b - 0.91) < 0.1:
				found_line = true
	check(found_line, "the dotted line shows along her aim")
	await shot("d2_aim")
	await mouse(mid + Vector2(-220, 0), false)
	check(not button.get(&"aiming") and is_equal_approx(Engine.time_scale, 1.0), "letting go: time runs again")
	check(int(a.get(&"power_shots")) == 1 and arrows() == 1, "and the arrow is loosed")
	await wait(0.25)
	await shot("d3_flight")
	await wait(0.8)
	check(int(far.get(&"life")) == 3 and int(near.get(&"life")) == 3, "straight through both dummies on its line: three off each (%d, %d)" % [int(far.get(&"life")), int(near.get(&"life"))])
	check(arrows() == 0, "and gone at the end of its ten cells")
	# Too far for a tap, in reach of an aimed shot.
	mend()
	await settle()
	near.position = far.position + Vector2(0, -6.0 * CELL)
	await stand_by(far, 9.0)
	await click(mid)
	check(arrows() == 0, "nine cells off, a tap finds nothing")
	await mouse(mid, true)
	await real(0.3)
	await move(mid + Vector2(-200, 0))
	await mouse(mid + Vector2(-200, 0), false)
	await wait(1.0)
	check(int(far.get(&"life")) == 3, "an aimed shot reaches it")
	# Up and to the side: any direction.
	mend()
	await settle()
	near.position = player.position + Vector2(-4.5 * CELL, -4.5 * CELL)
	await mouse(mid, true)
	await real(0.3)
	await move(mid + Vector2(-150, -150))
	await mouse(mid + Vector2(-150, -150), false)
	await wait(0.2)
	await shot("d4_diagonal")
	await wait(0.8)
	check(int(near.get(&"life")) == 3, "aimed up and to the left, it hits a dummy up and to the left")
	# Cancel.
	mend()
	await settle()
	a.set(&"power_shots", 0)
	await mouse(mid, true)
	await real(0.3)
	await move(mid + Vector2(-200, 0))
	await move(mid + Vector2(10, 5))
	await mouse(mid + Vector2(10, 5), false)
	check(int(a.get(&"power_shots")) == 0 and (a.call(&"power_ready") as bool) and is_equal_approx(Engine.time_scale, 1.0), "sliding back onto the button and letting go cancels: nothing fired or spent")
	# Run out.
	await mouse(mid, true)
	await real(0.3)
	await move(mid + Vector2(-200, 0))
	await real(2.5)
	check(button.get(&"aiming"), "2.8 s into an aim it still holds")
	await real(0.5)
	check(not button.get(&"aiming") and is_equal_approx(Engine.time_scale, 1.0), "after three seconds the aim ends and time runs")
	await mouse(mid + Vector2(-200, 0), false)
	check(int(a.get(&"power_shots")) == 0 and (a.call(&"power_ready") as bool), "and letting go then fires nothing and spends nothing")
	# A hold while it is not ready.
	near.position = player.position + Vector2(-3.0 * CELL, 0)
	await click(mid)
	await wait(0.6)
	await mouse(mid, true)
	await real(0.4)
	check(not button.get(&"aiming") and is_equal_approx(Engine.time_scale, 1.0), "a hold before the power is ready does not slow time")
	await mouse(mid, false)
	# A card opening ends an aim.
	mend()
	await settle()
	await mouse(mid, true)
	await real(0.3)
	check(button.get(&"aiming"), "aiming again")
	hud_card("SettingsCard").call(&"open")
	await real(0.2)
	check(not button.get(&"aiming") and is_equal_approx(Engine.time_scale, 1.0) and not button.is_visible_in_tree(), "a card opening ends the aim and time runs")
	await mouse(mid, false)
	hud_card("SettingsCard").call(&"close")
	await wait(0.3)

	# --- The stand-in animal ----------------------------------------------------
	mend()
	await settle()
	var park: Vector2 = an_home + Vector2(0, -30.0 * CELL)
	near.position = park
	far.position = park + Vector2(CELL, 0)
	walker.set(&"walk_cells", 0.0)
	walker.position = park + Vector2(2.0 * CELL, 0)
	walker.set(&"_home", walker.position)
	place_animal(an_home)
	await stand(an_home + Vector2(2.0 * CELL, 0))
	var lit: Image = await screen()
	var pip: Vector2 = on_screen(an.position + (an.call(&"pip_at", 0) as Vector2))
	check(lit.get_pixelv(Vector2i(pip)).is_equal_approx(Color("ff6a3d")), "its ring shows as dots over its head, all lit (%s)" % lit.get_pixelv(Vector2i(pip)).to_html())
	await shot("g1_animal")
	a.set(&"auto_shots", 0)
	a.set(&"power_shots", 0)
	a.set(&"_auto_wait", 0.0)
	await wait(2.0)
	check(int(a.get(&"auto_shots")) == 0 and arrows() == 0 and int(an.get(&"startles")) == 0 and not player.get(&"visual").call(&"is_shooting"), "two cells from it, with no straw dummy in reach, the bow does not fire or lift")
	# An automatic arrow that crosses it.
	near.position = an_home + Vector2(-2.0 * CELL, 0)
	near.set(&"hits", 0)
	a.set(&"_auto_wait", 0.0)
	await until(func() -> bool: return int(near.get(&"hits")) >= 2, 4.0)
	check(int(near.get(&"hits")) >= 2 and int(an.get(&"startles")) == 0 and is_equal_approx(float(an.get(&"nerve")), 6.0) and an.position == an_home, "automatic arrows fly across it to a straw dummy and do nothing to it (%d hits)" % int(near.get(&"hits")))
	near.position = park
	mend()
	await settle()
	# A tap.
	await stand(an_home + Vector2(-4.0 * CELL, 0))
	await settle()
	a.set(&"power_shots", 0)
	await click(mid)
	check(int(a.get(&"power_shots")) == 1 and arrows() == 1 and not (a.call(&"power_ready") as bool), "a tap with the animal four cells off fires the Whistling arrow and starts its five seconds")
	await until(func() -> bool: return arrows() == 0, 2.0)
	await wait(0.05)
	check(int(an.get(&"startles")) == 1 and is_equal_approx(float(an.get(&"nerve")), 5.0), "it lands and one part of the ring goes (%.1f left)" % float(an.get(&"nerve")))
	var in_ground: Array[Node2D] = stuck()
	check(in_ground.size() == 1 and in_ground[0].position.distance_to(an_home + Vector2(-0.5 * CELL, 0)) < 2.0, "the arrow is stuck in the ground half a cell short of it, on her side (%s)" % (str(in_ground[0].position - an_home) if in_ground.size() > 0 else "none"))
	var on_it: int = 0
	var shocked: bool = false
	for c: Node in an.get_children():
		if int(c.get(&"kind")) == 2: on_it += 1
		if int(c.get(&"kind")) == 1: shocked = true
	check(on_it == 0 and shocked, "no arrow in the animal; shock lines over its head")
	check(int(an.get(&"state")) == 1, "it flinches")
	await shot("g2_tapped")
	await wait(1.1)
	check(an.position.distance_to(an_home + Vector2(CELL, 0)) < 1.0 and int(an.get(&"state")) == 0, "and has hopped a cell away from where the arrow landed (%s)" % str(an.position - an_home))
	check(stuck().is_empty(), "the stuck arrow is gone after a second")
	lit = await screen()
	check(lit.get_pixelv(Vector2i(on_screen(an.position + (an.call(&"pip_at", 5) as Vector2)))).is_equal_approx(Color("fff7e8")) and lit.get_pixelv(Vector2i(on_screen(an.position + (an.call(&"pip_at", 4) as Vector2)))).is_equal_approx(Color("ff6a3d")), "the last dot over its head is out, the fifth still lit")
	await shot("g3_hopped")
	# A part comes back after eight quiet seconds, counted from the startle.
	await wait(6.4)
	check(is_equal_approx(float(an.get(&"nerve")), 5.0), "7.6 s after the startle the part is still gone")
	await wait(0.8)
	check(is_equal_approx(float(an.get(&"nerve")), 6.0), "after eight quiet seconds it is back")
	place_animal(an_home)
	an.set(&"nerve", 5.0)
	an.set(&"_quiet", 7.5)
	await settle()
	await click(mid)
	await until(func() -> bool: return arrows() == 0, 2.0)
	await wait(1.0)
	check(is_equal_approx(float(an.get(&"nerve")), 4.0), "a startle starts the wait again: a second after one that came 7.5 s into the quiet, nothing has come back (%.1f)" % float(an.get(&"nerve")))
	# The nearer of a dummy and the animal.
	place_animal(an_home)
	await stand(an_home + Vector2(-5.0 * CELL, 0))
	near.position = player.position + Vector2(0, 3.0 * CELL)
	mend()
	near.set(&"hits", 0)
	a.set(&"_auto_wait", 99.0)
	a.set(&"_cooldown", 0.0)
	await click(mid)
	await wait(0.6)
	check(int(near.get(&"life")) == 3 and int(an.get(&"startles")) == 0, "a dummy three cells off and the animal five: the tap goes to the dummy and takes its three")
	near.position = player.position + Vector2(0, 6.0 * CELL)
	mend()
	a.set(&"_cooldown", 0.0)
	a.set(&"_auto_wait", 99.0)
	await click(mid)
	await wait(0.6)
	check(int(near.get(&"life")) == 6 and int(an.get(&"startles")) == 1, "the dummy six cells off and the animal five: the tap goes to the animal")
	near.position = park
	await wait(1.0)
	# Aimed, passing near: startled once, sideways, and on through a dummy.
	place_animal(an_home)
	mend()
	await stand(an_home + Vector2(5.0 * CELL, 1.2 * CELL))
	near.position = Vector2(an_home.x - 3.0 * CELL, player.position.y + 32.0)
	await settle()
	a.set(&"_auto_wait", 99.0)
	await aim_and_fire(mid, Vector2(-200, 0))
	await wait(0.35)
	await shot("g4_aimed_near")
	await wait(0.9)
	check(int(an.get(&"startles")) == 1 and is_equal_approx(float(an.get(&"nerve")), 5.0), "an aimed arrow passing about a cell from it startles it once (%d)" % int(an.get(&"startles")))
	check(absf(an.position.x - an_home.x) < 1.0 and absf((an_home.y - an.position.y) - CELL) < 1.0, "it hops a cell straight away from the arrow's line (%s)" % str(an.position - an_home))
	check(int(near.get(&"life")) == 3 and stuck().is_empty(), "and the arrow flew on through the straw dummy beyond: three off, nothing stuck in the ground")
	# Aimed, two cells off: nothing.
	place_animal(an_home)
	mend()
	await stand(an_home + Vector2(5.0 * CELL, 2.2 * CELL))
	near.position = park
	await settle()
	a.set(&"_auto_wait", 99.0)
	await aim_and_fire(mid, Vector2(-200, 0))
	await wait(1.0)
	check(int(a.get(&"power_shots")) >= 1 and int(an.get(&"startles")) == 0 and an.position == an_home, "one passing two cells from it does nothing to it")
	# Aimed straight at it: into the ground short of it.
	place_animal(an_home)
	mend()
	await stand(an_home + Vector2(5.0 * CELL, 11.0))
	near.position = Vector2(an_home.x - 3.0 * CELL, player.position.y + 32.0)
	near.set(&"hits", 0)
	await settle()
	a.set(&"_auto_wait", 99.0)
	await aim_and_fire(mid, Vector2(-200, 0))
	await until(func() -> bool: return arrows() == 0, 2.0)
	var flew: Array[Node2D] = stuck()
	check(flew.size() == 1 and absf(flew[0].position.x - (an_home.x + 0.75 * CELL)) < 2.0, "aimed straight at it, the arrow ends in the ground three quarters of a cell short (%s)" % (str(flew[0].position - an_home) if flew.size() > 0 else "none"))
	await shot("g5_aimed_at")
	check(int(an.get(&"startles")) == 1 and is_equal_approx(float(an.get(&"nerve")), 5.0), "the animal is startled, one part")
	await wait(1.1)
	check(int(near.get(&"life")) == 6 and int(near.get(&"hits")) == 0, "the straw dummy behind it is not reached")
	check(absf((an_home.x - an.position.x) - CELL) < 1.5 and absf(an.position.y - an_home.y) < 12.0, "it hopped a cell on along the arrow's way, off where it landed (%s)" % str(an.position - an_home))
	near.position = park
	# Emptied: it runs, and comes back whole.
	place_animal(an_home)
	an.set(&"nerve", 1.0)
	await stand(an_home + Vector2(-4.0 * CELL, 0))
	await settle()
	a.set(&"_auto_wait", 99.0)
	a.set(&"power_shots", 0)
	await click(mid)
	await until(func() -> bool: return int(an.get(&"state")) == 2, 2.0)
	check(int(an.get(&"state")) == 2 and int(an.get(&"runs")) == 1 and not (an.call(&"is_about") as bool), "the last part gone, it turns and runs")
	await wait(0.4)
	await shot("g6_running")
	await until(func() -> bool: return int(an.get(&"state")) == 3, 3.0)
	check(int(an.get(&"state")) == 3 and absf((an.position.x - an_home.x) - 6.0 * CELL) < 2.0 and an.modulate.a < 0.01, "six cells away from her, and faded out (%.0f px)" % (an.position.x - an_home.x))
	a.set(&"_cooldown", 0.0)
	await click(mid)
	check(int(a.get(&"power_shots")) == 1 and (a.call(&"power_ready") as bool), "while it is away a tap finds nothing and spends nothing")
	await wait(2.0)
	check(int(an.get(&"state")) == 3, "two seconds on it is still away")
	await until(func() -> bool: return int(an.get(&"state")) == 4, 2.0)
	check(int(an.get(&"state")) == 4 and is_equal_approx(float(an.get(&"nerve")), 6.0), "three seconds after it went it starts back, its ring whole")
	await until(func() -> bool: return int(an.get(&"state")) == 0, 6.0)
	check(int(an.get(&"state")) == 0 and an.position == an_home and is_equal_approx(an.modulate.a, 1.0) and (an.call(&"is_about") as bool), "and stands where it stood")
	await shot("g7_back")
	place_animal(an_home + Vector2(60.0 * CELL, 0))
	walker.set(&"walk_cells", 2.5)
	a.set(&"_auto_wait", 0.0)

	# --- Two fingers --------------------------------------------------------
	state.call(&"set_helper", &"joystick", true)
	await wait(0.3)
	mend()
	await settle()
	a.set(&"power_shots", 0)
	near.position = player.position + Vector2(-3.0 * CELL, 6.0 * CELL)
	far.position = player.position + Vector2(0, -8.0 * CELL)
	var stick: Control = hud_card("MoveStick")
	var thumb: Vector2 = Vector2(200, view.y - 200)
	# The first finger arrives as a touch and as the mouse: it takes the stick.
	await finger(0, thumb, true)
	await mouse(thumb, true)
	await move(thumb + Vector2(0, 70))
	await wait(0.2)
	check(stick.call(&"is_held") and (stick.get_script() as Script).get(&"push") == Vector2.DOWN, "the first finger holds the joystick, pushed down")
	var y0: float = player.position.y
	await finger(1, mid, true)
	await real(0.3)
	check(button.get(&"aiming") and is_equal_approx(Engine.time_scale, 0.1), "a second finger held on the button aims, with the stick still held")
	await slide(1, mid + Vector2(0, -200))
	check((button.call(&"aim_direction") as Vector2).distance_to(Vector2.UP) < 0.01 and stick.call(&"is_held"), "its drag aims up; the stick is still the first finger's")
	await shot("e1_two_fingers")
	await finger(1, mid + Vector2(0, -200), false)
	check(int(a.get(&"power_shots")) == 1 and is_equal_approx(Engine.time_scale, 1.0), "lifting it fires, and time runs")
	await wait(0.9)
	check(int(far.get(&"life")) == 3 and player.position.y > y0 + 20.0, "the arrow hit the dummy above while she walked on down (%.0f px)" % (player.position.y - y0))
	await mouse(thumb + Vector2(0, 70), false)
	await finger(0, thumb + Vector2(0, 70), false)
	await wait(0.2)
	check(not stick.call(&"is_held"), "the stick is let go")
	# The first finger on the button: a touch and the mouse, one press.
	mend()
	await settle()
	a.set(&"power_shots", 0)
	near.position = player.position + Vector2(-3.0 * CELL, 6.0 * CELL)
	far.position = player.position + Vector2(-6.0 * CELL, 0)
	var e1: InputEventScreenTouch = InputEventScreenTouch.new()
	e1.index = 0
	e1.pressed = true
	e1.position = win(mid)
	Input.parse_input_event(e1)
	await mouse(mid, true)
	var e2: InputEventScreenTouch = InputEventScreenTouch.new()
	e2.index = 0
	e2.pressed = false
	e2.position = win(mid)
	Input.parse_input_event(e2)
	await mouse(mid, false)
	await wait(0.2)
	check(int(a.get(&"power_shots")) == 1 and not button.call(&"is_held"), "a first finger's tap, a touch and a click at once, is one tap (%d)" % int(a.get(&"power_shots")))
	check(player.get(&"_path").size() == 0, "and it did not send her walking")
	state.call(&"set_helper", &"joystick", false)
	await wait(0.8)

	# --- Never an animal ------------------------------------------------------
	mend()
	await settle()
	var wild: Node2D = null
	for b: Node in main.get_tree().get_nodes_in_group(&"hiding_place"):
		if main.is_ancestor_of(b) and not b.is_queued_for_deletion() and not b.call(&"is_found"):
			(b.get(&"species") as Resource).set(&"skittishness", 0)
			b.call(&"reveal")
			break
	await wait(0.6)
	for n: Node in main.get_tree().get_nodes_in_group(&"animal"):
		if n.call(&"is_wild_in_the_open"):
			wild = n
	check(wild != null, "a wild animal is out of its bush")
	if wild:
		wild.set(&"_bolt_timer", 99.0)
		wild.set(&"_held", true)
	if wild:
		var keep_at: Vector2 = wild.position
		await stand(island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", wild.position + Vector2(2.0 * CELL, 0)))))
		var nearest_dummy: float = 1.0e9
		for d: Node2D in dummies():
			nearest_dummy = minf(nearest_dummy, d.position.distance_to(player.position))
		a.set(&"auto_shots", 0)
		a.set(&"power_shots", 0)
		await wait(1.5)
		await click(mid)
		await wait(0.3)
		check(nearest_dummy > 10.0 * CELL and int(a.get(&"auto_shots")) == 0 and int(a.get(&"power_shots")) == 0 and arrows() == 0, "two cells from a wild animal, with no dummy near, nothing fires and a tap does nothing")
		# An aimed arrow straight at it goes by.
		wild.position = player.position + Vector2(-2.0 * CELL, 0)
		await mouse(mid, true)
		await real(0.3)
		await move(mid + Vector2(-200, 0))
		await mouse(mid + Vector2(-200, 0), false)
		await wait(1.0)
		check(int(a.get(&"power_shots")) == 1 and arrows() == 0 and is_instance_valid(wild), "an aimed arrow along its line flies its ten cells and is gone: the animal is not a target")
		wild.position = keep_at

	# --- Indoors, driving, a morning -----------------------------------------
	await stand(cell_world(gate + Vector2i(1, 0)))
	island.call(&"enter_sanctuary", true)
	await wait(0.6)
	check(not button.is_visible_in_tree(), "indoors the button is put away")
	island.call(&"leave_home") if island.has_method(&"leave_home") else null
	await wait(0.6)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	var old_island: Node = island
	root.get_node("Events").emit_signal(&"morning_started", 2)
	await wait(1.5)
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	check(island != old_island and dummies().size() == 3 and attack() != null, "a morning's new island has its three dummies and the attack again (%d)" % dummies().size())
	check(group(&"animal_dummy").size() == 1 and island.call(&"world_to_cell", animal().position) == gate + Vector2i(17, 0) and is_equal_approx(float(animal().get(&"nerve")), 6.0), "and its stand-in animal, in its place and whole")
	await stand(cell_world(gate + Vector2i(1, 0)))
	check(button.is_visible_in_tree(), "and the button is back outdoors")
	await shot("f1_morning")

	# --- Off again -----------------------------------------------------------
	await switch_test()
	await wait(0.3)
	check(dummies().is_empty() and attack() == null and not button.is_visible_in_tree() and arrows() == 0, "switched off: the dummies, the attack and the button are gone")
	check(group(&"animal_dummy").is_empty(), "and the stand-in animal")
	check(is_equal_approx(Engine.time_scale, 1.0), "time runs at its own speed")
	var keys_after: Array = (state.call(&"to_save") as Dictionary).keys()
	check(keys_after == keys_before, "the save has the same things in it as before")
	print("FAILS %d" % fails)
	quit(fails)
