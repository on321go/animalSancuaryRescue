extends SceneTree
func _initialize() -> void:
	_run()
func solids(grid: AStarGrid2D, size: Vector2i) -> int:
	var n: int = 0
	for y: int in size.y:
		for x: int in size.x:
			if grid.is_point_solid(Vector2i(x, y)): n += 1
	return n
func snapshot(main: Node) -> Dictionary:
	var sanc: Node = main.get_tree().get_first_node_in_group(&"sanctuary")
	var island: Node = sanc.get(&"_biome")
	return {"terrain": (island.get(&"_terrain") as PackedByteArray).duplicate(), "meadow": (island.get(&"_meadow_cells") as Array).size(), "ponds": (island.get(&"_pond_cells") as Array).size(), "island": island}
func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var first: Dictionary = snapshot(main)
	var fails: int = 0
	var times: Array = []
	for i: int in 3:
		var a: int = Time.get_ticks_msec()
		main.call(&"show_world", "res://scenes/island/island.tscn")
		await process_frame
		times.append(Time.get_ticks_msec() - a)
	var again: Dictionary = snapshot(main)
	var same: bool = first.terrain == again.terrain and first.meadow == again.meadow and first.ponds == again.ponds
	print("ok    " if same else "FAIL  ", "a rebuilt island has the same land as the first (", (again.terrain as PackedByteArray).size(), " cells, ", again.meadow, " meadow, ", again.ponds, " pond)")
	if not same: fails += 1
	print("rebuild ms with the land kept: ", times)
	# Walking blocks: compare against a fresh working-out on the same island.
	var island: Node = again.island
	var kept: int = solids(island.get(&"grid"), island.get(&"size_cells"))
	# Buying land changes the land, and the next morning must show it.
	state.set(&"tokens", 100)
	state.call(&"buy_land")
	await process_frame
	var bought: PackedByteArray = (island.get(&"_terrain") as PackedByteArray).duplicate()
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await process_frame
	var after: Dictionary = snapshot(main)
	var ok2: bool = after.terrain == bought and after.terrain != first.terrain
	print("ok    " if ok2 else "FAIL  ", "after buying a field, the next morning's land includes it and matches what was shown when it was bought")
	if not ok2: fails += 1
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await process_frame
	var once_more: Dictionary = snapshot(main)
	var ok3: bool = once_more.terrain == bought
	print("ok    " if ok3 else "FAIL  ", "and the morning after that still has it")
	if not ok3: fails += 1
	# A new game goes back to the starting land.
	state.call(&"reset")
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await process_frame
	var fresh: Dictionary = snapshot(main)
	var ok4: bool = fresh.terrain == first.terrain
	var solid_now: int = solids((fresh.island as Node).get(&"grid"), (fresh.island as Node).get(&"size_cells"))
	print("ok    " if ok4 else "FAIL  ", "a new game has the starting land again")
	if not ok4: fails += 1
	print("blocked cells: kept-land build ", kept, ", fresh build ", solid_now)
	print("FAILS ", fails)
	quit(fails)
