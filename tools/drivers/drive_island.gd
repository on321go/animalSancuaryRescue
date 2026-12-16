extends SceneTree
## The long home island: its size and sections, the rivers and their
## crossings, that every part can be walked to, the three signs, and a real
## walk from the west end of the main road to the lighthouse.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0
var main: Node
var island: Node2D
var grid: AStarGrid2D
var player: Node2D

const SEA: int = 0
const WATER: int = 4
const ROAD: int = 5
const BRIDGE: int = 6
const HOME: int = 8
const FORD: int = 10
const HOME_CELL: Vector2i = Vector2i(186, 102)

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

func terrain(cell: Vector2i) -> int:
	return island.call(&"terrain_at", cell)

func section(cell: Vector2i) -> int:
	return island.call(&"section_at", cell)

func walkable(cell: Vector2i) -> Vector2i:
	return island.call(&"nearest_walkable", cell)

func steps(from: Vector2i, to: Vector2i) -> int:
	return grid.get_id_path(walkable(from), walkable(to)).size()

## How many cells of one terrain lie within a few cells of a spot.
func count_near(cell: Vector2i, kind: int, reach: int = 3) -> int:
	var found: int = 0
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			if terrain(cell + Vector2i(dx, dy)) == kind:
				found += 1
	return found

func look_at(cell: Vector2i, name: String) -> void:
	player.call(&"stop")
	player.position = island.call(&"cell_to_world", walkable(cell))
	(player.get(&"camera") as Camera2D).reset_smoothing()
	await wait(0.4)
	await shot(name)

func _run() -> void:
	await process_frame
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var sanc: Node = main.get_tree().get_first_node_in_group(&"sanctuary")
	island = sanc.get(&"_biome")
	grid = island.get(&"grid")
	player = main.get_tree().get_first_node_in_group(&"player")
	var events: Node = root.get_node("Events")
	var size: Vector2i = island.get(&"size_cells")
	check(size.x >= 320 and size.y >= 150, "the island is about 330 by 150 cells: %s" % size)

	# Sections: each about the size of the old whole map (104 by 66 = 6864),
	# the neck's woods smaller.
	var cells: Dictionary = {}
	var land: int = 0
	for y: int in size.y:
		for x: int in size.x:
			var part: int = section(Vector2i(x, y))
			cells[part] = cells.get(part, 0) + 1
			if terrain(Vector2i(x, y)) != SEA and terrain(Vector2i(x, y)) != 9:
				land += 1
	print("land cells ", land, "  section cells ", cells)
	check(cells.get(1, 0) > 4500 and cells.get(2, 0) > 4500 and cells.get(3, 0) > 1000 and cells.get(4, 0) > 2500, "Kind Woods, Duck Pond, Sherman Mills and Morgan Town all have their ground")
	check(land > 6864 * 3, "the land is more than three times the old whole map")
	check(section(Vector2i(70, 45)) == 1 and section(Vector2i(60, 100)) == 2 and section(Vector2i(186, 78)) == 3 and section(Vector2i(270, 100)) == 4, "each section is where the layout puts it")

	# The sanctuary and town, moved into place.
	var origin: Vector2i = sanc.get(&"origin")
	check(origin == Vector2i(176, 94) and terrain(origin + Vector2i(5, 5)) == HOME, "the sanctuary stands on the neck, on home ground")
	check(terrain(origin + Vector2i(10, 10)) == ROAD and terrain(origin + Vector2i(10, 18)) == ROAD, "the main road and the beach road run through it as before")
	check(section(origin + Vector2i(5, -3)) == 0 and terrain(origin + Vector2i(5, -3)) == 2, "the field north of it is still plain grass")
	var town: Node = island.get(&"town")
	var streets: Rect2i = town.get(&"streets_rect")
	check(section(streets.position + Vector2i(3, 3)) == 4, "the town's streets are inside Morgan Town")
	var adopters: int = 0
	for child: Node in (island.get(&"entities") as Node).get_children():
		var script: Script = child.get_script()
		if script and script.get_global_name() == "Adopter":
			adopters += 1
			check(steps(HOME_CELL, island.call(&"world_to_cell", (child as Node2D).position) + Vector2i(0, 1)) > 0, "an adopter can be walked to from home")
	check(adopters == 8, "all eight adopters are in town: %d" % adopters)

	# The rivers. The main river cuts the western end off except at its
	# two bridges and one thin stretch.
	# Roads and trails are laid straight: every run goes east to west or north
	# to south, and no road, bridge or stepping-stone cell hangs on by a corner.
	var laid: Dictionary = island.get_script().get_script_constant_map()
	var straight: bool = true
	var runs: int = 0
	for way: Array in (laid.ROADS as Array) + (laid.TRAILS as Array):
		for i: int in way.size() - 1:
			runs += 1
			straight = straight and (is_equal_approx(way[i].x, way[i + 1].x) or is_equal_approx(way[i].y, way[i + 1].y))
	check(straight and runs > 20, "every run of every road and trail is straight (%d runs)" % runs)
	var whole_map: Vector2i = island.get(&"size_cells")
	var loose: int = 0
	var way_cells: int = 0
	for way_y: int in whole_map.y:
		for way_x: int in whole_map.x:
			var way_kind: int = terrain(Vector2i(way_x, way_y))
			if way_kind != ROAD and way_kind != BRIDGE and way_kind != FORD:
				continue
			way_cells += 1
			var joined: bool = false
			for way_step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next_kind: int = terrain(Vector2i(way_x, way_y) + way_step)
				joined = joined or next_kind == ROAD or next_kind == BRIDGE or next_kind == FORD
			if not joined:
				loose += 1
	check(loose == 0 and way_cells > 1000, "no cell of a road or trail joins the rest only by a corner (%d cells)" % way_cells)
	check(count_near(Vector2i(136, 96), BRIDGE) >= 4 and count_near(Vector2i(126, 68), BRIDGE) >= 4, "the main river has its two road bridges")
	check(count_near(Vector2i(133, 118), FORD) >= 2, "it runs thin south of the road and can be waded there")
	check(count_near(Vector2i(80, 58), FORD) >= 1, "the south arm round the river island can be waded")
	check(count_near(Vector2i(100, 112), FORD, 2) >= 1, "the trail crosses the lagoon branch on stepping stones")
	check(terrain(Vector2i(82, 42)) != WATER and terrain(Vector2i(82, 50)) != WATER and count_near(Vector2i(82, 40), WATER, 3) > 0 and count_near(Vector2i(82, 59), WATER, 3) > 0, "the Kind Woods river splits round an island and joins again")
	check(terrain(Vector2i(62, 118)) == WATER and terrain(Vector2i(50, 22)) == WATER and terrain(Vector2i(112, 96)) == WATER and terrain(Vector2i(34, 98)) == WATER, "the lagoon, the spring pool and the two side ponds hold water")
	# Follow water from the main river along the branch into the lagoon.
	var seen: Dictionary = {Vector2i(137, 101): true}
	var queue: Array[Vector2i] = [Vector2i(137, 101)]
	var reached_lagoon: bool = false
	var reached_spring: bool = false
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		reached_lagoon = reached_lagoon or cell == Vector2i(62, 118)
		reached_spring = reached_spring or cell == Vector2i(50, 22)
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			var next: Vector2i = cell + step
			var kind: int = terrain(next)
			if not seen.has(next) and (kind == WATER or kind == BRIDGE or kind == FORD):
				seen[next] = true
				queue.append(next)
	check(reached_lagoon, "one branch of the river feeds the lagoon")
	check(reached_spring, "the Kind Woods river runs unbroken from the spring pool to the main river")
	# With the crossings closed there is no way over the main river.
	var closed: Array[Vector2i] = []
	for y: int in size.y:
		for x: int in range(100, 150):
			var cell: Vector2i = Vector2i(x, y)
			if (terrain(cell) == BRIDGE or terrain(cell) == FORD) and not grid.is_point_solid(cell):
				grid.set_point_solid(cell, true)
				closed.append(cell)
	check(steps(HOME_CELL, Vector2i(84, 80)) == 0, "without its bridges and ford the main river cannot be crossed")
	for cell: Vector2i in closed:
		grid.set_point_solid(cell, false)

	# Walkable end to end, and into every corner.
	var places: Dictionary = {
		"the west end of the main road": Vector2i(46, 82), "the north shore of Kind Woods": Vector2i(64, 16),
		"the spring pool": Vector2i(56, 24), "the river island": Vector2i(82, 50),
		"the north-east of Kind Woods": Vector2i(100, 30), "the west of Kind Woods": Vector2i(30, 60),
		"the lagoon's west shore": Vector2i(28, 118), "the south shore of Duck Pond": Vector2i(70, 140),
		"the end of the Duck Pond trail": Vector2i(100, 130), "the small pond in Duck Pond": Vector2i(41, 95),
		"the north bridge": Vector2i(126, 68), "the woods of Sherman Mills": Vector2i(196, 71),
		"the east of Sherman Mills": Vector2i(214, 86), "the beach": Vector2i(188, 126),
		"the town notice board": Vector2i(255, 91), "the harbour road": Vector2i(260, 113),
		"the east side of town": Vector2i(297, 92), "the lighthouse": Vector2i(324, 70),
	}
	for name: String in places:
		check(steps(HOME_CELL, places[name]) > 0 and Vector2(walkable(places[name])).distance_to(Vector2(places[name])) < 3.0, "you can walk from home to " + name)
	var whole: int = steps(Vector2i(46, 82), Vector2i(324, 70))
	check(whole > 270, "end to end is a walk of %d cells" % whole)
	# No walkable land is cut off from home.
	var room_floor: Rect2i = island.get(&"home_room").get_script().get_script_constant_map().FLOOR
	var sanctuary_floor: Rect2i = (island.get(&"home_room").get_script().get_script_constant_map().FLOORS as Array)[4]
	var barn_floor: Rect2i = (island.get(&"home_room").get_script().get_script_constant_map().FLOORS as Array)[5]
	var cut_off: int = 0
	var first_cut: Vector2i = Vector2i(-1, -1)
	for y: int in range(0, size.y, 2):
		for x: int in range(0, size.x, 2):
			var cell: Vector2i = Vector2i(x, y)
			# The room of the player's home stands apart from the land on purpose,
			# and so do their room at the sanctuary and the barn.
			# And the dens' boss rooms.
			var den_floors: Dictionary = (island.get(&"den_room") as Node).get_script().get_script_constant_map().FLOORS
			if (den_floors[&"bear"] as Rect2i).has_point(cell) or (den_floors[&"wolf"] as Rect2i).has_point(cell):
				continue
			if room_floor.has_point(cell) or sanctuary_floor.has_point(cell) or barn_floor.has_point(cell):
				continue
			if not grid.is_point_solid(cell) and grid.get_id_path(HOME_CELL, cell).is_empty():
				cut_off += 1
				first_cut = cell
	check(cut_off <= 30, "only small pockets among the trees are walled in: %d of the cells checked, e.g. %s" % [cut_off, first_cut])

	# Animals, berries and things to gather, as before.
	var bushes: int = main.get_tree().get_nodes_in_group(&"hiding_place").size()
	check(bushes == 4, "four animals are hiding: %d" % bushes)
	for node: Node in main.get_tree().get_nodes_in_group(&"hiding_place"):
		var at: Vector2i = island.call(&"world_to_cell", (node as Node2D).position)
		print("  ", (node.get(&"species") as Resource).get(&"id"), " hides at ", at, " in section ", section(at))
		check((section(at) == 4) == node.is_in_group(&"town_hiding") and section(at) >= 1 and section(at) <= 4, "it hides in a wild section, or in Morgan Town if it is one of the town's")

	# The signs.
	for trip: Array in [[&"meadow", Vector2i(84, 81), 0], [&"town", Vector2i(255, 92), 4], [&"home", HOME_CELL, 0]]:
		events.emit_signal(&"fast_travel_requested", trip[0])
		await wait(0.3)
		var landed: Vector2i = island.call(&"world_to_cell", player.position)
		check(Vector2(landed).distance_to(Vector2(trip[1])) < 3.0 and not grid.is_point_solid(landed), "the %s sign sets the player down at %s" % [trip[0], landed])

	# Pictures of each part, by day.
	for view: Array in [
		["i1_sanctuary", HOME_CELL], ["i2_main_bridge", Vector2i(133, 96)], ["i3_north_bridge", Vector2i(124, 68)],
		["i4_meadow_sign", Vector2i(84, 81)], ["i5_river_island", Vector2i(79, 56)], ["i6_spring_pool", Vector2i(56, 25)],
		["i7_lagoon_branch", Vector2i(100, 111)], ["i8_lagoon", Vector2i(88, 104)], ["i9_wade_main", Vector2i(130, 118)],
		["i10_sherman", Vector2i(184, 80)], ["i11_town", Vector2i(262, 91)], ["i12_harbour", Vector2i(260, 112)],
		["i13_lighthouse", Vector2i(322, 70)], ["i14_west_end", Vector2i(46, 82)],
	]:
		await look_at(view[1], view[0])

	# A real walk, end to end, speeded up.
	player.position = island.call(&"cell_to_world", walkable(Vector2i(46, 82)))
	await wait(0.2)
	Engine.time_scale = 6.0
	var goal: Vector2 = island.call(&"cell_to_world", walkable(Vector2i(324, 70)))
	player.call(&"move_to", goal)
	var started: int = Time.get_ticks_msec()
	while player.position.distance_to(goal) > 40.0 and Time.get_ticks_msec() - started < 60000:
		await wait(1.0)
	Engine.time_scale = 1.0
	var took: float = (Time.get_ticks_msec() - started) / 1000.0 * 6.0
	check(player.position.distance_to(goal) <= 40.0, "the player walks from the west end to the lighthouse in one go (about %d seconds of play)" % int(took))
	await shot("i15_arrived")
	print("FAILS %d" % fails)
	quit(fails)
