extends SceneTree
## The undead at the dens (Design Bible: 'Undead targets'). None before the
## elder marks the map. Marked: three skeletons at the Bear Cave (6 each)
## and three in bandanas at the Wolf Den (4 each), on ground that can be
## walked on before each mouth, found by an attack and by Call and not
## counted as straw; the bear and the wolf inside. One notices her on foot
## within six cells and walks at her slower than she walks, winds up, and
## its swipe knocks her back two cells; she is never held or hurt, and it
## gives up when she is far from the den and mends at its post. It holds
## still while a card is up, and is there at night. With no class nothing
## of hers fires. A pal's noise takes one and staggers it; a pal beside a
## swipe runs home and is no longer along. Each class's automatic attack
## and powers take what they take from straw. The last one down clears the
## den: bones, a note, 3 points and 5 Heart Tokens, the Journey row counted,
## the mini-map's skull gone, the animal out again; a level that comes with
## it. Two mornings on the den is troubled again, and clearing it again
## gives one point. The settings' Undead button. An older save with the
## dens marked is told once. PHASE=2: what was cleared is saved.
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

## The three outside are down: into the den, on to its boss room, and its
## seven down too, which is what clears a den now (drive_dungeon checks the
## den itself).
func room_clear(which: StringName) -> void:
	await wait(0.5)
	island.call(&"enter_den", which)
	await until(func() -> bool: return island.call(&"in_den", which) and player.get(&"input_enabled"), 5.0)
	await wait(0.3)
	player.call(&"stop")
	player.position = (island.get(&"den_room") as Node).call(&"boss_entry", which)
	await wait(0.3)
	for one: Node2D in (island.get(&"den_room") as Node).call(&"undead"):
		one.set(&"stunned", 999.0)
		one.call(&"hit", 99, Vector2.ZERO)
	await wait(0.4)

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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	clock = root.get_node("DayClock")
	root.get_node("Events").connect(&"journey_noted", func(words: String) -> void: notes.append(words))
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refresh()
	map = hud_card("MiniMap")
	var bear_cell: Vector2i = Vector2i(114, 42)
	var wolf_cell: Vector2i = Vector2i(28, 116)
	if phase_run == "2":
		await wait(1.5)
		var kept: Dictionary = state.get(&"den_cleared_on")
		check(kept.has(&"bear") and not kept.has(&"wolf") and not state.get(&"dens_trouble_owed"), "after a relaunch: the cave is still cleared, the den is not, and no note is owed")
		check(undead(&"bear").is_empty() and undead(&"wolf").size() == 3, "no undead at the cave, three at the den")
		check((rows()[4] as Array) == [false, LABEL, "1 of 2"], "the Journey row still reads '1 of 2'")
		await wait(3.0)
		check(not notes.has("!Something is at the dens"), "and nothing says so again")
		print("FAILS %d" % fails)
		quit()
		return
	var tests: Script = load("res://ui/hud/attack_test.gd") as Script
	var buttons: Control = hud_card("AttackTest")

	# --- Before the elder marks the map ------------------------------------------
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"storm_warned", true)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	var bear: Node2D = at_home(&"bear")
	var wolf: Node2D = at_home(&"wolf")
	await until(func() -> bool: return bear.get(&"state") == 0 and wolf.get(&"state") == 0, 8.0)
	check(main.get_tree().get_nodes_in_group(&"undead").is_empty() and not state.call(&"den_troubled", &"bear") and bear.get(&"state") == 0 and wolf.get(&"state") == 0, "phase 2 with nothing marked: no undead, no den troubled, the bear and the wolf out")
	check(rows().size() == 5 and (rows()[4] as Array) == [false, LABEL, "0 of 2"], "the Journey page has a fifth row, 'Clear the dens', at '0 of 2'")
	var straw: int = main.get_tree().get_nodes_in_group(&"practice_dummy").size()

	# --- Marked: three at each den -----------------------------------------------
	state.call(&"mark_dens")
	await wait(0.5)
	var cave: Array = undead(&"bear")
	var den: Array = undead(&"wolf")
	check(cave.size() == 3 and den.size() == 3, "the map marked: three undead at the cave and three at the den")
	var right: bool = cave.size() == 3 and den.size() == 3
	for one: Node2D in cave:
		right = right and one.get(&"kind") == &"skeleton" and one.get(&"life") == 6 and one.get(&"max_life") == 6
	for one: Node2D in den:
		right = right and one.get(&"kind") == &"bandit" and one.get(&"life") == 4
	check(right, "skeletons with 6 at the cave, bandana skeletons with 4 at the den")
	var placed: bool = true
	for pair: Array in [[cave, bear_cell], [den, wolf_cell]]:
		for one: Node2D in pair[0]:
			var off: Vector2 = (one.position - cell_world(pair[1])) / CELL
			placed = placed and island.call(&"is_walkable", island.call(&"world_to_cell", one.position)) and off.y >= 1.0 and off.y <= 4.0 and absf(off.x) <= 2.0
	check(placed, "each on ground that can be walked on, one to four cells before its mouth")
	var grouped: bool = true
	for one: Node2D in cave + den:
		grouped = grouped and one.is_in_group(&"attack_target") and one.is_in_group(&"call_target") and not one.is_in_group(&"practice_dummy") and not one.is_in_group(&"bear") and not one.is_in_group(&"animal")
	check(grouped and main.get_tree().get_nodes_in_group(&"practice_dummy").size() == straw and straw == 3, "an attack and Call can find them; they are not straw (still %d straw dummies) and not animals" % straw)
	await until(func() -> bool: return bear.get(&"state") == 2 and wolf.get(&"state") == 2, 8.0)
	check(bear.get(&"state") == 2 and not bear.visible and wolf.get(&"state") == 2 and not wolf.visible, "the bear and the wolf are inside and unseen")
	check(state.call(&"den_troubled", &"bear") and state.call(&"den_troubled", &"wolf") and not map.call(&"den_skull", &"bear"), "both dens are troubled; no skull on the map for a den not yet found")

	ground = open_row(bear_cell + Vector2i(0, 3))
	print("open ground at ", ground)

	# --- What one does, with no class --------------------------------------------
	var one: Node2D = cave[1]
	var post: Vector2 = one.position
	await stand(walkable(bear_cell + Vector2i(0, 11)))
	await wait(1.0)
	check(one.get(&"mind") == 0 and not buttons.get(&"button").visible, "from eight cells off it has not noticed her, and with no class she has no buttons")
	check((state.get(&"dens_found") as Array).is_empty(), "the cave is not found from there")
	player.call(&"stop")
	player.position = cell_world(walkable(island.call(&"world_to_cell", post + Vector2(2.5, 2.5) * CELL)))
	player.get("camera").call(&"reset_smoothing")
	var took: float = await until(func() -> bool: return one.get(&"mind") == 1, 3.0)
	check(one.get(&"mind") == 1, "within six cells it notices her (%.1f s)" % took)
	check((state.get(&"dens_found") as Array).has(&"bear") and notes.has("Found the Bear Cave · 1 of 2 · +2 points") and map.call(&"den_skull", &"bear") and not map.call(&"den_skull", &"wolf"), "being come at finds the cave (%.1f cells from it), and the map shows a skull beside its head" % (player.position.distance_to(cell_world(bear_cell)) / CELL))
	var was: Vector2 = one.position
	await wait(1.0)
	var pace: float = one.position.distance_to(was)
	check(pace > 50.0 and pace < 110.0 and pace < float(player.get(&"speed")) * 0.5, "it walks at her, slower than half her pace (%.0f pixels in a second, hers %.0f)" % [pace, float(player.get(&"speed"))])
	await shot("u1_cave_coming")
	# On open ground, with room behind her, and the other two held.
	(cave[0] as Node2D).set(&"stunned", 999.0)
	(cave[2] as Node2D).set(&"stunned", 999.0)
	one.position = cell_world(ground + Vector2i(5, 0))
	player.call(&"stop")
	player.position = one.position + Vector2(-2.0 * CELL, 0.0)
	took = await until(func() -> bool: return one.get(&"mind") == 2, 8.0)
	check(one.get(&"mind") == 2, "in reach it winds up")
	await shot("u2_wind_up")
	var her: Vector2 = player.position
	await until(func() -> bool: return int(one.get(&"bumps")) >= 1, 2.0)
	await wait(0.4)
	var thrown: float = player.position.distance_to(her) / CELL
	check(int(one.get(&"bumps")) == 1 and thrown > 1.7 and thrown < 2.2 and player.get(&"input_enabled") == true, "its swipe lands: she is knocked back %.1f cells and can still move" % thrown)
	check(attack() == null, "with no class she carries no attack: nothing of hers fires")
	# A card up: they hold still.
	var bag: Control = hud_card("BagCard")
	await wait(1.2)
	bag.call(&"open")
	await wait(0.2)
	was = one.position
	var swipes: int = one.get(&"swipes")
	await wait(1.5)
	check(one.position == was and int(one.get(&"swipes")) == swipes, "with the bag open it holds still")
	bag.call(&"close")
	# Giving up.
	await stand(walkable(bear_cell + Vector2i(0, 14)))
	took = await until(func() -> bool: return one.get(&"mind") == 0, 12.0)
	check(one.get(&"mind") == 0 and one.position.distance_to(post) < CELL, "with her far from the den it gives up and goes back to its post (%.1f s)" % took)
	one.set(&"life", 2)
	one.set(&"_alone", 7.5)
	await wait(1.0)
	check(one.get(&"life") == 6, "and left alone it is whole again")
	# Night.
	var day_at: float = clock.get(&"day_seconds")
	clock.set(&"day_seconds", 900.0)
	await wait(0.5)
	var lit: bool = false
	for child: Node in one.get_children():
		lit = lit or named(child) == "Glow"
	check(clock.call(&"is_night") and undead(&"bear").size() == 3 and lit, "at night they are still there, each with a glow")
	player.call(&"stop")
	player.position = cell_world(walkable(island.call(&"world_to_cell", post + Vector2(3.5, 3.5) * CELL)))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	await shot("u3_night")
	clock.set(&"day_seconds", day_at)

	# --- Call and a pal -----------------------------------------------------------
	await stand(walkable(bear_cell + Vector2i(0, 12)))
	await until(func() -> bool: return one.get(&"mind") == 0, 10.0)
	state.call(&"give_test_pal")
	await wait(0.5)
	hold_all(&"bear")
	check(player.call(&"call_target") != null and (player.call(&"call_target") as Node).is_in_group(&"undead") and player.call(&"can_call"), "Call finds an undead within its reach")
	var target: Node2D = player.call(&"call_target")
	player.call(&"call_pals")
	took = await until(func() -> bool: return int(target.get(&"life")) < 6, 10.0)
	check(target.get(&"life") == 5 and float(target.get(&"stunned")) > 0.0, "a pal's noise takes one from it (%.1f s)" % took)
	var pal: Node2D = main.get_tree().get_first_node_in_group(&"pal")
	await until(func() -> bool: return pal.get(&"charging") == 0, 12.0)
	await wait(0.3)
	pal.call(&"set_along", true)
	await wait(0.3)
	pal.position = target.position + Vector2(-0.8 * CELL, 0.0)
	var bumped: int = target.get(&"bumps")
	check(state.call(&"pals_along") == 1 and pal.get(&"mode") == 1, "the pal is along")
	target.call(&"_swipe", player, true)
	await wait(0.2)
	check(int(pal.get(&"frights")) == 1 and pal.get(&"mode") == 2 and state.call(&"pals_along") == 0 and int(target.get(&"bumps")) == bumped, "a pal beside a swipe runs home and is no longer along; she, far off, is not touched")

	# --- The Hunter ----------------------------------------------------------------
	tests.set(&"all_powers", true)
	await learn(&"hunter")
	hold_all(&"bear")
	one = cave[0]
	await beside(one, 4.0)
	check(attack() != null and buttons.get(&"button").visible and buttons.get(&"call_button").visible, "a Hunter near undead has her buttons and Call")
	await shot("u4_hunter_buttons")
	attack().set(&"_auto_wait", 0.0)
	await until(func() -> bool: return int(one.get(&"life")) < 6, 3.0)
	attack().set(&"_auto_wait", 999.0)
	await wait(0.6)
	check(one.get(&"life") == 5, "the bow looses by itself at it: 1")
	hold_all(&"bear")
	was = one.position
	attack().call(&"tap_for", &"arrow")
	await until(func() -> bool: return int(one.get(&"life")) < 6, 3.0)
	await wait(0.4)
	check(one.get(&"life") == 3 and absf(one.position.distance_to(was) - CELL) < 4.0, "the Whistling arrow: 3, and pushed a cell")
	hold_all(&"bear")
	await beside(one, 3.0)
	var stuns: int = one.get(&"stuns")
	attack().call(&"tap_for", &"trap")
	await until(func() -> bool: return int(one.get(&"stuns")) > stuns, 4.0)
	check(int(one.get(&"stuns")) == stuns + 1 and int(one.get(&"life")) < 6, "the shock trap stuns it and takes %d" % (6 - int(one.get(&"life"))))
	hold_all(&"bear")
	was = one.position
	attack().call(&"_dog_barks", one.position + Vector2(-CELL, 0), one)
	await wait(0.4)
	check(one.get(&"life") == 3 and one.position.distance_to(was) > CELL * 1.5, "the dog's bark: 3, and pushed two cells")

	# --- The Mage ------------------------------------------------------------------
	await learn(&"mage")
	hold_all(&"bear")
	one = cave[0]
	await beside(one, 4.0)
	attack().set(&"_auto_wait", 0.0)
	await until(func() -> bool: return int(one.get(&"life")) < 6, 4.0)
	attack().set(&"_auto_wait", 999.0)
	await wait(0.8)
	check(one.get(&"life") == 5, "the staff's bolt by itself: 1")
	hold_all(&"bear")
	attack().call(&"tap_for", &"ice")
	await until(func() -> bool: return int(one.get(&"life")) < 6, 3.0)
	check(one.get(&"life") == 5 and float(one.get(&"frozen")) > 3.0, "Ice: 1, and frozen")
	await shot("u5_frozen")
	hold_all(&"bear")
	was = one.position
	attack().call(&"tap_for", &"wind")
	await until(func() -> bool: return int(one.get(&"life")) < 6, 4.0)
	await wait(0.5)
	check(one.get(&"life") == 5 and one.position.distance_to(was) > CELL * 1.5, "Wind: 1, and blown back %.1f cells" % (one.position.distance_to(was) / CELL))

	# --- The Warrior ---------------------------------------------------------------
	await learn(&"warrior")
	hold_all(&"bear")
	await beside(one, 1.2)
	attack().set(&"_auto_wait", 0.0)
	await until(func() -> bool: return int(one.get(&"life")) < 6, 3.0)
	attack().set(&"_auto_wait", 999.0)
	check(one.get(&"life") == 4, "the sword's slash by itself: 2")
	hold_all(&"bear")
	await beside(one, 3.5)
	was = one.position
	attack().call(&"tap_for", &"charge")
	await until(func() -> bool: return int(one.get(&"life")) < 6, 3.0)
	await wait(0.4)
	check(one.get(&"life") == 3 and one.position.distance_to(was) > CELL * 1.5, "Charge: 3, and pushed two cells")
	hold_all(&"bear")
	await beside(one, 1.5)
	var holds: int = one.get(&"holds")
	attack().call(&"tap_for", &"stomp")
	await until(func() -> bool: return int(one.get(&"holds")) > holds, 3.0)
	check(one.get(&"life") == 5 and int(one.get(&"holds")) == holds + 1, "Stomp: 1, and held")
	await wait(0.6)
	hold_all(&"bear")
	await beside(one, 1.0)
	for i: int in cave.size():
		(cave[i] as Node2D).position = one.position + Vector2(0.0, (i - 1) * 0.9 * CELL)
	attack().call(&"tap_for", &"sweep")
	await wait(0.6)
	var swept: bool = true
	for each: Node2D in cave:
		swept = swept and each.get(&"life") == 3
	check(swept, "Sweep: 3 to each of the three round her")
	# A swipe on a Warrior: her powers wait, and a Charge is lost.
	(cave[0] as Node2D).call(&"_swipe", player, true)
	check(float(attack().get(&"dazed")) > 0.5 and not attack().call(&"ready_for", &"sweep") and not attack().call(&"active"), "a swipe that lands makes her powers wait")
	await wait(1.8)
	check(float(attack().get(&"dazed")) == 0.0 and attack().call(&"active"), "for three quarters of a second")

	# --- The cave cleared, and a level with it ----------------------------------------
	await learn(&"hunter")
	hold_all(&"bear")
	await beside(one, 6.5)
	notes.clear()
	state.set(&"points", 9)
	state.set(&"level", 1)
	var tokens: int = state.get(&"tokens")
	(cave[1] as Node2D).call(&"hit", 6, Vector2.ZERO)
	(cave[2] as Node2D).call(&"hit", 6, Vector2.ZERO)
	await wait(0.3)
	check(undead(&"bear").size() == 1 and state.call(&"den_troubled", &"bear") and state.get(&"points") == 9, "two crumble: one left, the den still troubled, and no points for a skeleton")
	one.set(&"life", 1)
	await beside(one, 4.0)
	attack().set(&"_auto_wait", 0.0)
	await until(func() -> bool: return undead(&"bear").is_empty(), 4.0)
	await wait(0.4)
	var piles: int = 0
	for n: Node in (island.get(&"entities") as Node).get_children():
		if n.is_in_group(&"bones"):
			piles += 1
	check(undead(&"bear").is_empty() and piles == 3, "the last falls to her bow: three piles of bones (%d)" % piles)
	await shot("u6_bones")
	check(state.call(&"den_troubled", &"bear") and state.get(&"points") == 9 and bear.get(&"opened") and notes.has("The way into the Bear Cave is open"), "the three outside down: the way in is open and the den is not yet clear")
	attack().set(&"_auto_wait", 999.0)
	await room_clear(&"bear")
	check(notes.has("The Bear Cave is clear · 1 of 2 · +5 Heart Tokens · +3 points") and state.get(&"points") == 12 and state.get(&"tokens") == tokens + 5, "the cave is clear: its note, 3 points and 5 Heart Tokens")
	check(not state.call(&"den_troubled", &"bear") and state.call(&"dens_cleared") == 1 and (rows()[4] as Array) == [false, LABEL, "1 of 2"] and not map.call(&"den_skull", &"bear"), "the row reads '1 of 2' and the cave's skull is gone from the map")
	check(state.get(&"level") == 2, "the 3 points brought Level 2")
	var party: Node = hud_card("BuyCelebration")
	took = await until(func() -> bool: return party.get(&"banner"), 6.0)
	check(party.get(&"banner") and party.get(&"title") == "Level 2!", "its banner comes up (%.1f s)" % took)
	await shot("u7_level")
	check(player.get(&"input_enabled") == false, "while the banner is up she cannot move, and the undead hold still for it")
	party.call(&"close_banner")
	await wait(0.5)
	check(player.get(&"input_enabled") == true and not party.get(&"banner"), "and with it put away she can move")
	await stand(walkable(bear_cell + Vector2i(0, 12)))
	await until(func() -> bool: return bear.get(&"state") == 0, 10.0)
	check(bear.get(&"state") == 0 and bear.visible, "with her away the bear comes out again")
	await wait(6.5)
	piles = 0
	for n: Node in (island.get(&"entities") as Node).get_children():
		if n.is_in_group(&"bones") and not n.is_queued_for_deletion():
			piles += 1
	check(piles == 0, "and the bones have faded")

	# --- The den -----------------------------------------------------------------------
	one = den[0]
	player.call(&"stop")
	player.position = one.position + Vector2(-4.0 * CELL, 0.0)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	await shot("u8_den")
	check((state.get(&"dens_found") as Array).has(&"wolf") and map.call(&"den_skull", &"wolf"), "the den found, with its skull")
	hold_all(&"wolf")
	attack().set(&"_auto_wait", 0.0)
	await until(func() -> bool: return int(one.get(&"life")) < 4, 3.0)
	check(int(one.get(&"life")) == 3, "a bandana skeleton takes the bow's 1 of its 4")
	notes.clear()
	for each: Node2D in den:
		each.call(&"hit", 4, Vector2.ZERO)
	await wait(0.4)
	attack().set(&"_auto_wait", 999.0)
	await room_clear(&"wolf")
	check(notes.has("The Wolf Den is clear · 2 of 2 · +5 Heart Tokens · +3 points") and notes.has(LABEL) and (rows()[4] as Array) == [true, LABEL, ""], "the den cleared: its note, the row's own note, and the row ticked")
	hud_card("BagCard").call(&"open")
	hud_card("BagCard").call(&"show_page", &"journey")
	await wait(0.4)
	await shot("u9_journey")
	hud_card("BagCard").call(&"close")

	# --- They come back ------------------------------------------------------------------
	await stand(Vector2i(186, 102))
	state.set(&"day", int(state.get(&"day")) + 1)
	await wait(0.4)
	check(undead(&"bear").is_empty() and not state.call(&"den_troubled", &"wolf"), "the next morning the dens are still clear")
	state.set(&"day", int(state.get(&"day")) + 1)
	await wait(0.4)
	check(undead(&"bear").size() == 3 and undead(&"wolf").size() == 3 and state.call(&"dens_cleared") == 2 and (rows()[4] as Array) == [true, LABEL, ""], "two mornings on both are troubled again, and the row stays ticked")
	var points: int = state.get(&"points")
	tokens = state.get(&"tokens")
	notes.clear()
	for each: Node2D in undead(&"bear"):
		each.call(&"hit", 6, Vector2.ZERO)
	await wait(0.4)
	await room_clear(&"bear")
	check(notes == ["The way into the Bear Cave is open", "The Bear Cave is clear again · +1 point"] and state.get(&"points") == points + 1 and state.get(&"tokens") == tokens, "cleared again: one point, no tokens")

	# --- The settings' button ---------------------------------------------------------------
	var settings: Control = hud_card("SettingsCard")
	var card: Script = settings.get_script()
	check(card.call(&"undead_next") == "clear", "the Undead button reads 'clear' with the den still troubled")
	settings.call(&"open")
	await wait(0.3)
	await shot("u10_settings")
	var button: BaseButton = find_named(settings, "TestUndead") as BaseButton
	await click(center(button))
	await wait(0.4)
	check(undead(&"wolf").is_empty() and not settings.visible and card.call(&"undead_next") == "back", "a tap clears what is troubled")
	settings.call(&"open")
	await wait(0.2)
	await click(center(button))
	await wait(0.4)
	check(undead(&"wolf").size() == 3 and undead(&"bear").size() == 3, "the next brings them back")
	settings.call(&"open")
	await wait(0.2)
	await click(center(button))
	await wait(0.4)
	check(main.get_tree().get_nodes_in_group(&"undead").is_empty(), "and the next clears them")

	# --- Saves --------------------------------------------------------------------------------
	main.call(&"save_game")
	var newest: Dictionary = state.call(&"to_save")
	check(newest.has("den_cleared_on") and (newest["den_cleared_on"] as Dictionary).size() == 2, "the save keeps the day each den was cleared")
	var older: Dictionary = newest.duplicate(true)
	older.erase("den_cleared_on")
	notes.clear()
	state.call(&"load_save", older)
	check(state.get(&"dens_trouble_owed") == true and state.call(&"den_troubled", &"bear") and state.call(&"den_troubled", &"wolf"), "a save from before the undead, with the dens marked and found: both troubled, and a note owed")
	# A banner the load owes comes first: the note waits until she can move.
	await wait(1.5)
	if party.get(&"banner"):
		check(state.get(&"dens_trouble_owed") == true and notes.is_empty(), "with a banner up the note waits")
		party.call(&"close_banner")
	await until(func() -> bool: return not state.get(&"dens_trouble_owed"), 6.0)
	await wait(0.5)
	check(notes.count("!Something is at the dens") == 1 and undead(&"bear").size() == 3 and undead(&"wolf").size() == 3, "it is told once, and the undead are there")
	older.erase("dens_marked")
	notes.clear()
	state.call(&"load_save", older)
	await wait(1.5)
	check(not state.get(&"dens_trouble_owed") and notes.is_empty() and main.get_tree().get_nodes_in_group(&"undead").is_empty(), "a save with nothing marked is told nothing and has none")
	# Left for the relaunch: the cave cleared, the den not.
	newest["den_cleared_on"] = {"bear": int(state.get(&"day"))}
	state.call(&"load_save", newest)
	await wait(0.6)
	check(undead(&"bear").is_empty() and undead(&"wolf").size() == 3, "a save with the cave cleared loads with undead at the den only")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()
