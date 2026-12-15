extends SceneTree
## The Bear Cave and the Wolf Den as places (Design Bible: 'The Bear Cave and
## the Wolf Den as places'). Each stands on its cell, blocks its cells, keeps
## the ground round it clear and can be walked to; the cave is in Kind Woods,
## the den in Duck Pond three cells north of the ruined arch, which can still
## be walked past; each is inside its ring and off its middle. In phase 1
## nothing is found and no animal is out. From phase 2 a bear and a wolf are
## at home: out by day, into the mouth when she comes close and out again
## when she is away, in at night, away while their kind visits, and in no
## group a power, Call or the mini-map's bear looks in. Finding: within five
## cells, marked or not, a note, two points, the Journey row's count, the
## ring gone and a head at the den's own cell; both found ticks the row. The
## settings' Dens button marks the map, then puts her near each. An older
## save with the dens marked gets one note that the wolves' mark has moved.
## PHASE=2: the dens found are saved. Marking the map brings the undead
## (drive_undead): this driver sets both dens cleared at once, so the
## animals are at home for the rest of it.
const CELL: float = 64.0
const LABEL: String = "Find the Wolf Den and Bear Cave"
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

func found() -> Array:
	return (state.get(&"dens_found") as Array).map(func(den: StringName) -> String: return String(den))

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
	if phase_run == "2":
		check(found() == ["bear", "wolf"] and state.get(&"dens_marked") == true and not state.get(&"dens_moved_owed"), "after a relaunch: both dens are still found, and no note is owed")
		check((rows()[3] as Array) == [true, LABEL, ""], "the Journey row is still ticked")
		check((map.call(&"den_ring", &"wolf") as Vector3) == Vector3.INF and (map.call(&"den_mark", &"bear") as Vector2) != Vector2.INF, "no rings on the map, and a head at each den")
		await wait(4.0)
		check(not notes.has("The wolves' mark has moved · Duck Pond, by the lagoon"), "and nothing says the mark has moved")
		print("FAILS %d" % fails)
		quit()
		return
	var consts: Dictionary = island.get_script().get_script_constant_map()
	var dens: Dictionary = consts.DENS
	var rings: Dictionary = consts.DEN_RINGS
	var bear_cell: Vector2i = dens[&"bear"]
	var wolf_cell: Vector2i = dens[&"wolf"]

	# --- The places -------------------------------------------------------------
	var at_cell: Dictionary = {}
	for n: Node in (island.get(&"entities") as Node).get_children():
		if named(n) == "Obstacle":
			at_cell[n.get(&"cell")] = n
	check(bear_cell == Vector2i(114, 42) and wolf_cell == Vector2i(28, 116), "the Bear Cave is at 114, 42 and the Wolf Den at 28, 116")
	for den: Array in [[&"bear", 24, "Bear Cave"], [&"wolf", 25, "Wolf Den"]]:
		var landmark: Array = []
		for one: Array in consts.LANDMARKS:
			if one[0] == den[1]:
				landmark = one
		var base: Vector2i = dens[den[0]]
		var blocked: Rect2i = landmark[2] if not landmark.is_empty() else Rect2i()
		var solid: bool = not landmark.is_empty() and landmark[1] == base
		for dy: int in range(blocked.position.y, blocked.end.y):
			for dx: int in range(blocked.position.x, blocked.end.x):
				solid = solid and not island.call(&"is_walkable", base + Vector2i(dx, dy))
		var crowded: int = 0
		for cell: Vector2i in at_cell:
			if cell != base and not landmark.is_empty() and Vector2(cell - base).length() <= landmark[3]:
				crowded += 1
		var front: Vector2i = base + Vector2i(0, 1 if den[0] == &"wolf" else 1)
		var way: PackedVector2Array = island.call(&"find_path", cell_world(Vector2i(84, 81)), cell_world(front))
		check(at_cell.has(base) and at_cell[base].get(&"kind") == den[1] and solid and blocked.size.x == 3, "the %s stands at %s and its %d by %d cells cannot be walked" % [den[2], base, blocked.size.x, blocked.size.y])
		check(crowded == 0 and island.call(&"is_walkable", front) and way.size() > 2, "nothing grows within %.1f cells of it, and the cell at its mouth can be walked to from the meadow sign (%d steps)" % [landmark[3] if not landmark.is_empty() else 0.0, way.size()])
		var ring: Vector3 = rings[den[0]]
		var off: float = Vector2(base).distance_to(Vector2(ring.x, ring.y))
		check(off < ring.z - 2.0 and off > 3.0, "it is inside its ring and off its middle (%.1f of %d cells)" % [off, int(ring.z)])
	check(island.call(&"section_at", bear_cell) == 1 and island.call(&"section_at", wolf_cell) == 2, "the cave is in Kind Woods and the den in Duck Pond")
	var arch: Vector2i = Vector2i(28, 120)
	var past: PackedVector2Array = island.call(&"find_path", cell_world(island.call(&"nearest_walkable", wolf_cell + Vector2i(0, -4))), cell_world(island.call(&"nearest_walkable", arch + Vector2i(0, 4))))
	check(wolf_cell == arch + Vector2i(0, -4) and island.call(&"terrain_at", wolf_cell + Vector2i(6, 0)) == 4 and past.size() > 2 and past.size() < 30, "the den is four cells north of the arch's base (three clear rows between), six cells from the lagoon's water, and the shore can be walked past both (%d steps)" % past.size())
	var pieces: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	check(pieces.has(&"bear_cave") and pieces.has(&"wolf_den") and (pieces[&"bear_cave"] as Rect2).size == Vector2(164, 196) and (pieces[&"wolf_den"] as Rect2).size == Vector2(126, 100), "both have their picture in the sheet: the cave 164 by 196, the den 126 by 100")

	# --- Phase 1: only places ---------------------------------------------------
	var bear: Node2D = at_home(&"bear")
	var wolf: Node2D = at_home(&"wolf")
	check(bear != null and wolf != null and not bear.visible and not wolf.visible, "in phase 1 no bear and no wolf is out")
	var points: int = state.get(&"points")
	await stand(bear_cell + Vector2i(0, 3))
	await wait(0.6)
	check(found().is_empty() and state.get(&"points") == points and not bear.visible, "and walking up to the cave finds nothing")
	await shot("d1_cave_phase1")

	# --- Phase 2: a bear and a wolf at home ---------------------------------------
	await stand(Vector2i(186, 102))
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"storm_warned", true)
	state.set(&"bear_due", -1.0)
	state.set(&"wolf_due", -1.0)
	await until(func() -> bool: return bear.get(&"state") == 0 and wolf.get(&"state") == 0, 8.0)
	check(bear.get(&"state") == 0 and wolf.get(&"state") == 0 and bear.visible and wolf.visible and bear.modulate.a == 1.0, "from phase 2, by day and with her far off, both come out and stay out")
	check(not bear.is_in_group(&"bear") and not bear.is_in_group(&"call_target") and not bear.is_in_group(&"animal") and not wolf.is_in_group(&"bear") and (map.call(&"bear_world") as Vector2) == Vector2.INF, "neither is in a group a power, Call or a pal looks in, and the mini-map marks no bear")
	check((rows()[3] as Array) == [false, LABEL, "0 of 2"] and (map.call(&"den_ring", &"bear") as Vector3) == Vector3.INF, "the Journey row counts '0 of 2', and with nothing marked there are no rings")
	# The row's words clear its count.
	var bag: Control = hud_card("BagCard")
	var font: Font = bag.get_theme_default_font()
	var gap: float = (230.0 - font.get_string_size("1 of 2", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) - (-218.0 + 26.0 + font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x)
	var old_gap: float = (230.0 - font.get_string_size("Marked on your map", HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) - (-218.0 + 26.0 + font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x)
	check(gap > 12.0 and old_gap < 0.0, "on the card the row's words end %d pixels before its count ('Marked on your map' ran %d over them)" % [int(gap), int(-old_gap)])

	# Shy: six cells off it stays, close it goes in, away it comes out again.
	var spot: Vector2 = bear.position
	await stand(bear_cell + Vector2i(-5, 5))
	await wait(0.8)
	check(bear.get(&"state") == 0 and bear.visible and found().is_empty(), "six or seven cells from the cave the bear stays out, and nothing is found yet (%.1f cells from the cave)" % (player.position.distance_to(cell_world(bear_cell)) / CELL))
	await shot("d2_bear_out")
	await stand(bear_cell + Vector2i(-2, 3))
	check(found() == ["bear"], "within five cells the Bear Cave is found, unmarked as it is")
	await shot("d3_bear_going_in")
	var took: float = await until(func() -> bool: return bear.get(&"state") == 2, 6.0)
	check(bear.get(&"state") == 2 and not bear.visible and bear.position.distance_to(cell_world(bear_cell)) < CELL, "with her within four cells of it the bear backs into the mouth and is gone (%.1f s)" % took)
	check(notes.has("Found the Bear Cave · 1 of 2 · +2 points") and state.get(&"points") == points + 2 and (rows()[3] as Array) == [false, LABEL, "1 of 2"], "a note, two points, and the row counts '1 of 2'")
	check((map.call(&"den_mark", &"bear") as Vector2).distance_to(map.call(&"marker_at", cell_world(bear_cell))) < 0.01 and (map.call(&"den_mark", &"wolf") as Vector2) == Vector2.INF, "the mini-map has a head at the cave's own cell, and none for the den")
	await wait(0.5)
	await shot("d4_bear_in")
	var saved_file: Dictionary = state.call(&"to_save")
	check(saved_file.get("dens_found") == ["bear"], "the save has the cave found")
	await stand(bear_cell + Vector2i(-4, 12))
	took = await until(func() -> bool: return bear.get(&"state") == 0, 8.0)
	check(bear.get(&"state") == 0 and bear.visible and bear.position.distance_to(spot) < 1.0, "with her more than eight cells from the cave it comes out to its place again (%.1f s)" % took)
	await stand(bear_cell + Vector2i(-2, 3))
	await wait(0.5)
	check(found() == ["bear"] and state.get(&"points") == points + 2 and notes.count("Found the Bear Cave · 1 of 2 · +2 points") == 1, "coming back finds nothing a second time")

	# --- The settings' Dens button ------------------------------------------------
	await stand(Vector2i(186, 102))
	var settings: Control = hud_card("SettingsCard")
	var button: BaseButton = find_named(settings, "TestDens") as BaseButton
	settings.call(&"open")
	await wait(0.3)
	await shot("d5_settings")
	await click(center(button))
	await wait(0.3)
	check(state.get(&"dens_marked") == true and not settings.visible and notes.has(LABEL + " · Marked on your map") and island.call(&"world_to_cell", player.position) == Vector2i(186, 102), "the Dens button's first tap marks the map, with the elder's note, and moves nobody")
	# Marking brings the undead (drive_undead's business), and with them the
	# bear and the wolf stay inside: here both dens are set cleared today, so
	# that what follows is the animals at home as before.
	await wait(0.3)
	check(main.get_tree().get_nodes_in_group(&"undead").size() == 6 and state.call(&"den_troubled", &"bear"), "marked, both dens are troubled: six undead")
	for which: StringName in [&"bear", &"wolf"]:
		(state.get(&"den_cleared_on") as Dictionary)[which] = int(state.get(&"day"))
	await wait(0.3)
	check(main.get_tree().get_nodes_in_group(&"undead").is_empty() and not state.call(&"den_troubled", &"wolf"), "set cleared, they are gone")
	var wolf_ring: Vector3 = map.call(&"den_ring", &"wolf")
	var wolf_at: Vector2 = map.call(&"marker_at", cell_world(Vector2i(34, 112)))
	check(Vector2(wolf_ring.x, wolf_ring.y).distance_to(wolf_at) < 0.01 and absf(wolf_ring.z - 14.0 * 244.0 / 346.0) < 0.01 and (map.call(&"den_ring", &"bear") as Vector3) == Vector3.INF and island.call(&"section_at", Vector2i(34, 112)) == 2, "the wolf's ring is round 34, 112 in Duck Pond, 14 cells wide, and the found cave has no ring")
	settings.call(&"open")
	await wait(0.3)
	await click(center(button))
	await wait(0.4)
	check(island.call(&"world_to_cell", player.position) == Vector2i(110, 48) and player.get(&"input_enabled"), "the second tap puts her down on the trail near the cave")
	settings.call(&"open")
	await wait(0.3)
	await click(center(button))
	await wait(0.4)
	check(island.call(&"world_to_cell", player.position) == Vector2i(24, 112) and found() == ["bear"] and wolf.get(&"state") == 0 and wolf.visible, "the third near the den: not found from there, and the wolf is out (at %s, found %s, wolf %s)" % [island.call(&"world_to_cell", player.position), found(), wolf.get(&"state")])
	await shot("d6_wolf_out")

	# --- Night, and a visit -------------------------------------------------------
	var day_at: float = clock.get(&"day_seconds")
	clock.set(&"day_seconds", 850.0)
	took = await until(func() -> bool: return wolf.get(&"state") == 2 and bear.get(&"state") == 2, 8.0)
	check(clock.call(&"is_night") and wolf.get(&"state") == 2 and bear.get(&"state") == 2 and not wolf.visible, "at night both go inside")
	clock.set(&"day_seconds", day_at)
	await stand(Vector2i(60, 100))
	await until(func() -> bool: return wolf.get(&"state") == 0 and bear.get(&"state") == 0, 8.0)
	check(wolf.get(&"state") == 0 and bear.get(&"state") == 0, "and by day they are out again")
	state.set(&"bear_about", true)
	await until(func() -> bool: return bear.get(&"state") == 2, 8.0)
	check(bear.get(&"state") == 2 and wolf.get(&"state") == 0, "while a bear is visiting the sanctuary the cave's bear is away and the wolf is not")
	state.set(&"wolf_about", true)
	await until(func() -> bool: return bear.get(&"state") == 0 and wolf.get(&"state") == 2, 8.0)
	check(bear.get(&"state") == 0 and wolf.get(&"state") == 2, "while a wolf is visiting it is the other way round")
	state.set(&"wolf_about", false)
	state.set(&"bear_about", false)
	await until(func() -> bool: return wolf.get(&"state") == 0, 8.0)

	# --- The Wolf Den, and both found ----------------------------------------------
	await stand(wolf_cell + Vector2i(-1, 2))
	check(found() == ["bear", "wolf"] and notes.has("Found the Wolf Den · 2 of 2 · +2 points") and notes.has(LABEL) and state.get(&"points") == points + 4, "the Wolf Den found: its note, the row's own note, and two more points")
	await until(func() -> bool: return wolf.get(&"state") == 2, 6.0)
	check(wolf.get(&"state") == 2 and not wolf.visible, "and the wolf has gone in")
	check((rows()[3] as Array) == [true, LABEL, ""] and (map.call(&"den_ring", &"wolf") as Vector3) == Vector3.INF and (map.call(&"den_mark", &"wolf") as Vector2).distance_to(map.call(&"marker_at", cell_world(wolf_cell))) < 0.01, "the row is ticked, the last ring is gone and the den has its head")
	await wait(0.6)
	await shot("d7_den_found")
	bag.call(&"open")
	bag.call(&"show_page", &"journey")
	await wait(0.4)
	await shot("d8_journey")
	bag.call(&"close")

	# --- An older save with the dens marked ----------------------------------------
	await stand(Vector2i(186, 102))
	main.call(&"save_game")
	var newest: Dictionary = state.call(&"to_save")
	var older: Dictionary = newest.duplicate(true)
	older.erase("dens_found")
	notes.clear()
	state.call(&"load_save", older)
	check(found().is_empty() and state.get(&"dens_moved_owed") == true, "an older save with the dens marked: nothing found, and a note owed")
	await until(func() -> bool: return not state.get(&"dens_moved_owed"), 6.0)
	check(notes.count("The wolves' mark has moved · Duck Pond, by the lagoon") == 1 and (state.call(&"to_save") as Dictionary).has("dens_found"), "it is told once that the wolves' mark has moved")
	wolf_ring = map.call(&"den_ring", &"wolf")
	check(wolf_ring != Vector3.INF and Vector2(wolf_ring.x, wolf_ring.y).distance_to(map.call(&"marker_at", cell_world(Vector2i(34, 112)))) < 0.01, "and its wolf ring is in the new place")
	older.erase("dens_marked")
	notes.clear()
	state.call(&"load_save", older)
	await wait(1.5)
	check(not state.get(&"dens_moved_owed") and notes.is_empty(), "a save with nothing marked is told nothing")
	state.call(&"load_save", newest)
	await wait(0.6)
	check(found() == ["bear", "wolf"] and not state.get(&"dens_moved_owed"), "today's save loads with both found")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit()
