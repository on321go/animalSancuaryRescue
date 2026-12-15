extends SceneTree
## The player's pool of health (Design Bible: 'The health pool';
## PlayerHealth, GameState.health_for, Undead's "swipe"). 10 at level 1 and
## two more a level; a level grows and fills it. The bar shows near an undead
## or below full. A skeleton's swipe takes 2 and a bandana skeleton's 1,
## with the knock-back and three quarters of a second's wait on her powers;
## nothing lands in the 0.6 s after. It comes back at 2 a second after six
## seconds unhit. Emptied: she falls, cannot move, the undead hold still,
## and she wakes by the pal space, full, on the same day with nothing lost;
## the crumbled stay gone and the others mend. Who brings her: nobody, pals
## from home, pals along (who stay along), the Hunter's dog. A pal
## frightened in the middle of its own charge. A level's banner reads
## 'Health'. The settings' Health button. PART=fight1, fight2: fights left
## to run by themselves, measured.
var part: String = OS.get_environment("PART")
const CELL: float = 64.0
const LABEL: String = "Clear the dens"
var phase_run: String = OS.get_environment("PHASE")
var out: String = OS.get_environment("SHOTS")
var notes: Array[String] = []
var fails: int = 0
var main: Node
var state: Node
var clock: Node
var island: Node2D
var player: Node2D
var map: Control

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

func click(pos: Vector2) -> void:
	await mouse(pos, true)
	await mouse(pos, false)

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

func named(n: Node) -> String:
	var sc: Script = n.get_script()
	return sc.get_global_name() if sc else ""

func refresh() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	player = main.get_tree().get_first_node_in_group(&"player")

func at_home(which: StringName) -> Node2D:
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "DenAnimal" and n.get(&"which") == which and not n.is_queued_for_deletion():
			return n as Node2D
	return null

func cell_world(cell: Vector2i) -> Vector2:
	return island.call(&"cell_to_world", cell)

func stand(cell: Vector2i) -> void:
	player.call(&"stop")
	player.position = cell_world(cell)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.1)
		t += 0.1
	return t

func rows() -> Array:
	return hud_card("BagCard").call(&"journey_rows")

func undead(which: StringName) -> Array:
	var found: Array = []
	for n: Node in main.get_tree().get_nodes_in_group(&"undead"):
		if n.get(&"den") == which and not n.is_queued_for_deletion():
			found.append(n)
	return found

func attack() -> Node:
	return player.get_node_or_null(^"Attack")

func walkable(cell: Vector2i) -> Vector2i:
	return island.call(&"nearest_walkable", cell)

## Every undead at a den held where it is, whole, and the bow kept quiet.
func hold_all(which: StringName) -> void:
	for one: Node2D in undead(which):
		one.set(&"stunned", 999.0)
		one.set(&"life", one.get(&"max_life"))
	if attack():
		attack().set(&"_auto_wait", 999.0)

## The left end of the nearest run of nine cells, with the rows above and
## below it, that can all be walked on: open ground to measure on.
func open_row(round_cell: Vector2i) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_off: float = 1e9
	for dy: int in range(-12, 13):
		for dx: int in range(-16, 9):
			var left: Vector2i = round_cell + Vector2i(dx, dy)
			var open: bool = true
			for y: int in range(-1, 2):
				for x: int in range(0, 9):
					open = open and island.call(&"is_walkable", left + Vector2i(x, y))
			var off: float = Vector2(dx + 4, dy).length()
			if open and off < best_off:
				best = left
				best_off = off
	return best

var ground: Vector2i

## `one` stood on the open ground, and her `cells` to the left of it.
func beside(one: Node2D, cells: float) -> void:
	one.position = cell_world(ground + Vector2i(5, 0))
	player.call(&"stop")
	player.position = one.position + Vector2(-cells * CELL, 0.0)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.2)

func learn(which: StringName) -> void:
	state.set(&"trained", true)
	state.set(&"learned_class", which)
	await wait(0.4)

func pool() -> Node:
	return player.get_node_or_null(^"Health")

func level(n: int) -> void:
	state.set(&"points", (n - 1) * 10)
	state.set(&"level", n)
	state.set(&"celebrated_level", n)
	await wait(0.2)

## A den's three stood up again, whole.
func fresh(which: StringName) -> void:
	var on: Dictionary = state.get(&"den_cleared_on")
	on[which] = int(state.get(&"day"))
	await wait(0.3)
	on.erase(which)
	await wait(0.4)

func awake(longest: float = 9.0) -> float:
	return await until(func() -> bool: return not pool().get(&"out") and player.get(&"input_enabled") == true, longest)

func pals() -> Array:
	return main.get_tree().get_nodes_in_group(&"pal")

func info(words: String) -> void:
	print("info  " + words)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	root.get_node("Events").connect(&"journey_noted", func(words: String) -> void: notes.append(words))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refresh()
	var bear_cell: Vector2i = Vector2i(114, 42)
	var wolf_cell: Vector2i = Vector2i(28, 116)
	var health: Script = load("res://entities/player/player_health.gd") as Script
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"storm_warned", true)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	if part.begins_with("fight"):
		await _fights(bear_cell, wolf_cell)
		print("FAILS %d" % fails)
		quit()
		return

	# --- The pool ----------------------------------------------------------------
	check(state.call(&"health_for", 1) == 10 and state.call(&"health_for", 3) == 14 and state.call(&"health_for", 5) == 18 and state.call(&"health_for", 7) == 22, "the pool is 10 at level 1, 14 at 3, 18 at 5, 22 at 7")
	check(pool() != null and float(pool().get(&"health")) == 10.0 and int(pool().call(&"top")) == 10, "a new game: she has a pool of 10, full, with no class")
	check(not pool().call(&"shown"), "full and far from any undead, no bar")
	var before: Dictionary = state.call(&"to_save")
	state.call(&"mark_dens")
	state.call(&"find_den", &"bear")
	state.call(&"find_den", &"wolf")
	await level(3)
	check(int(pool().call(&"top")) == 14 and float(pool().get(&"health")) == 14.0, "level 3: the pool is 14 and full")
	await wait(0.5)
	var cave: Array = undead(&"bear")
	check(cave.size() == 3, "three skeletons at the cave")
	ground = open_row(bear_cell + Vector2i(0, 3))
	hold_all(&"bear")
	hold_all(&"wolf")
	var one: Node2D = cave[1]
	await beside(one, 1.0)
	await wait(0.4)
	check(pool().call(&"shown") and float(pool().get(&"health")) == 14.0, "beside an undead the bar shows, full")
	await shot("h1_bar_full")

	# --- A swipe -----------------------------------------------------------------
	var her: Vector2 = player.position
	one.call(&"_swipe", player, true)
	await wait(0.05)
	check(float(pool().get(&"health")) == 12.0 and int(pool().get(&"hits")) == 1 and int(one.get(&"bumps")) == 1, "a skeleton's swipe takes 2")
	await shot("h2_hit")
	var other: Node2D = cave[0]
	other.position = player.position + Vector2(CELL, 0.0)
	other.call(&"_swipe", player, true)
	check(float(pool().get(&"health")) == 12.0 and int(other.get(&"bumps")) == 0 and int(other.get(&"swipes")) == 1, "another's swipe in the moment after does not land")
	await wait(0.4)
	var thrown: float = player.position.distance_to(her) / CELL
	check(thrown > 1.7 and thrown < 2.2, "she is still knocked back two cells (%.1f)" % thrown)
	await wait(0.4)
	other.position = player.position + Vector2(CELL, 0.0)
	other.call(&"_swipe", player, true)
	check(float(pool().get(&"health")) == 10.0 and int(other.get(&"bumps")) == 1, "0.8 s on, it lands: 2 more")
	await wait(0.8)
	var bandit: Node2D = undead(&"wolf")[0]
	var bandit_was: Vector2 = bandit.position
	bandit.position = player.position + Vector2(CELL, 0.0)
	bandit.call(&"_swipe", player, true)
	check(float(pool().get(&"health")) == 9.0, "a bandana skeleton's swipe takes 1")
	bandit.position = bandit_was
	await learn(&"warrior")
	await wait(0.8)
	hold_all(&"bear")
	one.position = player.position + Vector2(CELL, 0.0)
	one.call(&"_swipe", player, true)
	var dazed: float = attack().get(&"dazed")
	check(float(pool().get(&"health")) == 7.0 and dazed > 0.5 and dazed <= 0.75 and not attack().call(&"active"), "on a Warrior: 2 taken and her powers wait (%.2f s)" % dazed)
	await wait(0.9)
	check(float(attack().get(&"dazed")) == 0.0 and attack().call(&"active"), "for three quarters of a second")

	# --- Coming back ---------------------------------------------------------------
	await wait(4.0)
	check(float(pool().get(&"health")) == 7.0, "five seconds unhit: nothing back yet")
	await wait(3.0)
	var back: float = pool().get(&"health")
	check(back > 9.0 and back < 12.5, "eight seconds unhit: coming back at about 2 a second (%.1f)" % back)
	await wait(4.0)
	check(float(pool().get(&"health")) == 14.0, "and it stops when full")
	await stand(walkable(bear_cell + Vector2i(0, 16)))
	await wait(0.4)
	check(not pool().call(&"shown"), "full and thirteen cells off: the bar is gone")
	pool().set(&"health", 3.0)
	pool().set(&"_unhit", 0.0)
	await wait(0.3)
	check(pool().call(&"shown"), "below full it shows wherever she is")
	await shot("h3_low")

	# --- Knocked out, with nobody to help ---------------------------------------------
	await beside(one, 1.0)
	(cave[2] as Node2D).call(&"hit", 99, Vector2.ZERO)
	await wait(0.3)
	check(undead(&"bear").size() == 2, "one skeleton crumbled first")
	other.set(&"life", 2)
	other.set(&"stunned", 0.0)
	var day: int = state.get(&"day")
	var seconds: float = clock.get(&"day_seconds")
	var points: int = state.get(&"points")
	var saved: Dictionary = state.call(&"to_save")
	notes.clear()
	pool().set(&"health", 2.0)
	var fell_at: Vector2 = player.position
	one.position = player.position + Vector2(CELL, 0.0)
	one.call(&"_swipe", player, true)
	check(pool().get(&"out") == true and player.get(&"input_enabled") == false and int(pool().get(&"knock_outs")) == 1, "emptied: she is knocked out and cannot move")
	await wait(0.45)
	var visual: Node2D = player.get(&"visual")
	check(absf(visual.rotation - PI / 2.0) < 0.05, "she lies where she fell")
	await shot("h4_out")
	var other_at: Vector2 = other.position
	var swipes: int = int(other.get(&"swipes"))
	one.call(&"_swipe", player, true)
	check(int(pool().get(&"hits")) == 5, "a swipe at her while she is out does nothing")
	await wait(0.4)
	check(other.position == other_at and int(other.get(&"swipes")) == swipes and other.get(&"mind") == 0, "the undead hold still meanwhile")
	var took: float = 0.85 + await awake()
	var spot: Vector2 = health.call(&"wake_spot", island)
	check(player.position.distance_to(spot) < 4.0 and (main.get_tree().get_first_node_in_group(&"dog") == null), "she wakes at the sanctuary, by the pal space (%.1f s after falling)" % took)
	check(float(pool().get(&"health")) == 14.0 and visual.rotation == 0.0 and int(pool().get(&"helpers")) == 0, "full, on her feet, with nobody having helped")
	check(notes == ["You woke at the sanctuary"], "the note: %s" % str(notes))
	var after: Dictionary = state.call(&"to_save")
	check(state.get(&"day") == day and float(clock.get(&"day_seconds")) - seconds < took + 1.5 and state.get(&"points") == points and after["tokens"] == saved["tokens"] and after["purse"] == saved["purse"] and str(after.get("bag", "")) == str(saved.get("bag", "")), "the same day, no time added, the same points, tokens, purse and bag: nothing lost")
	await shot("h5_woke")
	check(undead(&"bear").size() == 2 and state.call(&"den_troubled", &"bear"), "the crumbled skeleton stays gone and the cave is still troubled")
	one.set(&"stunned", 0.0)
	await until(func() -> bool: return other.get(&"mind") == 0 and one.get(&"mind") == 0, 20.0)
	await wait(8.6)
	check(other.get(&"mind") == 0 and other.get(&"life") == 6, "the two still standing go back to their posts and are whole")
	var keys: bool = after.keys() == before.keys()
	check(keys, "nothing new is saved")

	# --- Pals from home ---------------------------------------------------------------
	hold_all(&"bear")
	state.call(&"give_test_pal")
	state.call(&"give_test_pal")
	await wait(1.0)
	check(pals().size() == 2, "two pals at home")
	await beside(one, 1.0)
	notes.clear()
	fell_at = player.position
	pool().call(&"hurt", 99)
	await wait(0.5 + 0.8 + 0.05)
	var close: bool = true
	for pal: Node2D in pals():
		close = close and pal.position.distance_to(player.position) < CELL * 1.3
	check(close and int(pool().get(&"helpers")) == 2, "with none along her two pals from home run up to her")
	await shot("h6_pals_come")
	await wait(0.4)
	var pulled: float = player.position.distance_to(fell_at) / CELL
	check(pulled > 0.2 and pulled < 1.6, "and pull her along (%.1f cells so far)" % pulled)
	await awake()
	var homes: bool = true
	for pal: Node2D in pals():
		homes = homes and pal.get(&"mode") == 0 and pal.position.distance_to(pal.get(&"_home")) < CELL * 2.5 and pal.is_processing()
	check(notes == ["Your pals brought you home"] and homes and state.call(&"pals_along") == 0 and float(pool().get(&"health")) == 14.0, "'Your pals brought you home': she is full, they are at home and not along")

	# --- Pals along ------------------------------------------------------------------
	for pal: Node2D in pals():
		pal.call(&"set_along", true)
	await wait(1.5)
	await beside(one, 1.0)
	await wait(1.5)
	check(state.call(&"pals_along") == 2, "both asked along")
	pool().call(&"hurt", 99)
	await awake()
	await wait(0.6)
	var with_her: bool = true
	for pal: Node2D in pals():
		with_her = with_her and pal.get(&"mode") == 1 and pal.position.distance_to(player.position) < CELL * 4.0
	check(with_her and state.call(&"pals_along") == 2 and player.position.distance_to(spot) < 4.0, "pals along bring her home, are beside her there and are still along")
	await shot("h7_home_with_pals")

	# --- A pal frightened in the middle of its own charge -------------------------------
	await learn(&"hunter")
	var first: Node2D = pals()[0]
	var second: Node2D = pals()[1]
	second.call(&"set_along", false)
	await beside(one, 5.0)
	await wait(1.0)
	hold_all(&"bear")
	await until(func() -> bool: return player.call(&"can_call"), 14.0)
	player.call(&"call_pals")
	await until(func() -> bool: return first.get(&"charging") == 2, 6.0)
	check(first.get(&"charging") == 2 and first.get(&"mode") == 1, "a pal along, called, is charging")
	var ran: bool = first.call(&"flee_home")
	check(ran and int(first.get(&"frights")) == 1 and first.get(&"charging") == 0 and first.get(&"mode") == 2 and state.call(&"pals_along") == 0, "frightened in the middle of it: the charge ends, it runs home and is no longer along")
	await until(func() -> bool: return second.get(&"charging") == 2 or second.get(&"charging") == 3, 6.0)
	var charging: int = second.get(&"charging")
	ran = second.call(&"flee_home")
	check(ran and second.get(&"charging") == 4 and second.get(&"mode") != 1, "a pal called from home (step %d), frightened: it turns back" % charging)
	await until(func() -> bool: return first.get(&"mode") == 0 and second.get(&"mode") == 0 and second.get(&"charging") == 0, 20.0)
	check(first.get(&"mode") == 0 and second.get(&"mode") == 0 and second.get(&"charging") == 0 and first.position.distance_to(first.get(&"_home")) < CELL * 4.0, "both end up at home")

	# --- The dog -----------------------------------------------------------------------
	await level(7)
	(state.get(&"powers_shown") as Array).append(&"trap")
	(state.get(&"powers_shown") as Array).append(&"dog")
	await wait(1.0)
	var dog: Node2D = main.get_tree().get_first_node_in_group(&"dog")
	check(int(pool().call(&"top")) == 22 and float(pool().get(&"health")) == 22.0 and dog != null and dog.get(&"mode") == 0, "level 7: a pool of 22, full, and a Hunter's dog at her side")
	await beside(one, 1.0)
	await wait(1.0)
	notes.clear()
	pool().call(&"hurt", 99)
	await wait(0.5 + 0.8 + 0.05)
	check(int(pool().get(&"helpers")) == 1 and dog.position.distance_to(player.position) < CELL * 1.3, "with no pal along the dog alone runs up")
	await shot("h8_dog")
	await awake()
	await wait(1.0)
	check(notes == ["Your dog brought you home"] and dog.position.distance_to(player.position) < CELL * 4.0 and dog.is_processing(), "'Your dog brought you home', and it is beside her there")

	# --- A level in a fight ----------------------------------------------------------------
	await level(3)
	await beside(one, 1.0)
	pool().set(&"health", 5.0)
	pool().set(&"_unhit", 0.0)
	state.call(&"add_points", 10)
	await wait(0.2)
	check(int(pool().call(&"top")) == 16 and float(pool().get(&"health")) == 16.0, "a level in a fight: the pool grows to 16 and fills")
	var party: Control = hud_card("BuyCelebration")
	await until(func() -> bool: return party.get(&"banner"), 6.0)
	var lines: Array = party.get(&"lines")
	check(party.get(&"title") == "Level 4!" and lines[0] == "30 points" and lines[1] == "Health 16", "its banner reads 'Level 4!', '30 points', 'Health 16'")
	await shot("h9_banner")
	party.call(&"close_banner")
	await wait(0.5)
	hud_card("BagCard").call(&"open")
	hud_card("BagCard").call(&"show_page", &"journey")
	await wait(0.4)
	await shot("h10_journey")
	hud_card("BagCard").call(&"close")

	# --- The settings' button ---------------------------------------------------------------
	var settings: Control = hud_card("SettingsCard")
	var button: BaseButton = find_named(settings, "TestHealth") as BaseButton
	settings.call(&"open")
	await wait(0.4)
	await shot("h11_settings")
	check(button != null and button.is_visible_in_tree(), "a debug build's settings have a Health button")
	await click(center(button))
	await wait(0.2)
	check(float(pool().get(&"health")) == 11.0 and not settings.visible, "a tap: 'hit' takes 5 and the card closes")
	settings.call(&"open")
	await wait(0.3)
	await click(center(button))
	await wait(0.2)
	check(pool().get(&"out") == true, "the next: 'out' knocks her out")
	await awake()
	pool().set(&"health", 4.0)
	settings.call(&"open")
	await wait(0.3)
	await click(center(button))
	await wait(0.2)
	check(float(pool().get(&"health")) == 16.0, "the next: 'full'")

	# --- The hearts on the HUD, and the gear after the counts ---------------------------------------
	var hearts: Control = hud_card("HealthHearts")
	var gear: Control = null
	for c: Node in main.get_node("HUD").get_children():
		if c.get(&"icon") == &"gear":
			gear = c as Control
	await wait(0.3)
	check(hearts != null and hearts.visible and int(hearts.get(&"shown")) == 16 and int(hearts.get(&"top")) == 16, "eight hearts on the HUD, all filled, for a pool of 16")
	var reach: float = hearts.call(&"reach", 16)
	check(gear != null and gear.position.x > reach and gear.position.x < 520.0 and gear.position.y == 6.0, "the gear is after the hearts and the counts (at %d; the hearts end at %d)" % [gear.position.x, reach])
	await shot("h12_hearts_full")
	pool().set(&"health", 9.0)
	pool().set(&"_unhit", 0.0)
	await wait(0.2)
	check(int(hearts.get(&"shown")) == 9, "at 9 of 16: four hearts and a half")
	await shot("h13_hearts_half")
	await click(center(gear))
	await wait(0.4)
	check(settings.visible, "a tap on the gear where it is now opens the settings")
	var fight: BaseButton = find_named(settings, "TestDummies") as BaseButton
	var straw: Script = load("res://entities/combat/practice_dummy.gd") as Script
	check(fight != null and fight.is_visible_in_tree() and straw.get(&"fights") == false, "a Dummies button, and the straw calm to begin with")
	await shot("h14_settings")
	settings.call(&"close")
	await wait(0.3)

	# --- Straw that fights back ------------------------------------------------------------------
	(load("res://ui/hud/attack_test.gd") as Script).set(&"on", true)
	await stand(walkable(Vector2i(214, 85)))
	await wait(1.0)
	var still: Node2D = null
	for n: Node in main.get_tree().get_nodes_in_group(&"practice_dummy"):
		if float(n.get(&"walk_cells")) == 0.0 and still == null:
			still = n as Node2D
	check(still != null, "straw dummies at the training ground")
	attack().set(&"_auto_wait", 999.0)
	pool().call(&"fill")
	player.call(&"stop")
	player.position = still.position + Vector2(-CELL, 0.0)
	player.get("camera").call(&"reset_smoothing")
	await wait(2.0)
	check(int(still.get(&"blows")) == 0 and float(pool().get(&"health")) == 16.0, "calm straw leaves her alone")
	settings.call(&"open")
	await wait(0.3)
	await click(center(fight))
	check(straw.get(&"fights") == true, "a tap on the button: the straw fights")
	settings.call(&"close")
	attack().set(&"_auto_wait", 999.0)
	await wait(0.35)
	await shot("h15_straw_winds_up")
	her = player.position
	await until(func() -> bool: return int(still.get(&"blows")) >= 1, 2.0)
	await wait(0.3)
	thrown = player.position.distance_to(her) / CELL
	check(int(still.get(&"blows")) == 1 and float(pool().get(&"health")) == 14.0 and int(hearts.get(&"shown")) == 14 and thrown > 1.0, "it winds up and lands a blow: a heart gone on the HUD, and she is knocked back %.1f cells" % thrown)
	await shot("h16_straw_hit")
	await wait(2.5)
	check(int(still.get(&"blows")) == 1, "out of its reach it does nothing more")
	straw.set(&"fights", false)
	(load("res://ui/hud/attack_test.gd") as Script).set(&"on", false)
	await wait(0.3)

	# --- An older save -------------------------------------------------------------------------
	var older: Dictionary = state.call(&"to_save")
	older["points"] = 45
	state.call(&"load_save", older)
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await wait(1.0)
	refresh()
	check(int(pool().call(&"top")) == 18 and float(pool().get(&"health")) == 18.0, "a save at 45 points loads at level 5 with a pool of 18, full")
	print("FAILS %d" % fails)
	quit()


## Fights left to run by themselves: she stands where she is put and her
## automatic attack does what it does; nothing is held, tapped or aimed.
func _fights(bear_cell: Vector2i, wolf_cell: Vector2i) -> void:
	state.call(&"mark_dens")
	state.call(&"find_den", &"bear")
	state.call(&"find_den", &"wolf")
	await wait(0.6)
	var runs: Array = [[&"hunter", 3, &"bear"], [&"warrior", 3, &"bear"], [&"mage", 3, &"bear"]] if part == "fight1" else [[&"", 3, &"bear"], [&"hunter", 3, &"wolf"], [&"hunter", 7, &"bear"]]
	for run: Array in runs:
		var den: StringName = run[2]
		await stand(walkable((bear_cell if den == &"bear" else wolf_cell) + Vector2i(0, 30)))
		state.set(&"trained", run[0] != &"")
		state.set(&"learned_class", run[0])
		await level(run[1])
		await fresh(den)
		var three: Array = undead(den)
		var mid: Node2D = three[1]
		player.call(&"stop")
		player.position = cell_world(walkable((island.call(&"world_to_cell", mid.position) as Vector2i) + Vector2i(-4, 1)))
		player.get("camera").call(&"reset_smoothing")
		pool().call(&"fill")
		var hits: int = pool().get(&"hits")
		var t: float = 0.0
		var low: float = 99.0
		var quiet: float = 0.0
		while t < 50.0 and quiet < 3.0 and not pool().get(&"out") and not undead(den).is_empty():
			await wait(0.1)
			t += 0.1
			low = minf(low, pool().get(&"health"))
			var resting: bool = t > 3.0
			for each: Node2D in undead(den):
				resting = resting and each.get(&"mind") == 0
			quiet = quiet + 0.1 if resting else 0.0
		var fell: bool = pool().get(&"out")
		var left: int = undead(den).size()
		info("%s at level %d (pool %d), standing still against the %s's three: %s after %.1f s; %d swipes landed; lowest %.0f; %d undead left" % [run[0] if run[0] != &"" else &"no class", run[1], pool().call(&"top"), den, "knocked out" if fell else ("den cleared" if left == 0 else ("they gave up, she was pushed too far from the den" if quiet >= 3.0 else "still going")), t, int(pool().get(&"hits")) - hits, low, left])
		check(fell or left == 0 or quiet >= 3.0, "it ends inside 50 seconds: knocked out, cleared, or given up")
		if fell:
			await awake()
		var party: Control = hud_card("BuyCelebration")
		await wait(1.5)
		if party.get(&"banner"):
			party.call(&"close_banner")
			await wait(0.3)
