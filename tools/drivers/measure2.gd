extends SceneTree
func _initialize() -> void:
	_run()
func _run() -> void:
	await process_frame
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var sanc: Node = main.get_tree().get_first_node_in_group(&"sanctuary")
	var island: Node = sanc.get(&"_biome")
	for fn: String in ["_make_terrain", "_map_habitats"]:
		var a: int = Time.get_ticks_usec()
		for i: int in 5:
			if fn == "_make_terrain":
				(island.get(&"_meadow_cells") as Array).clear()
				(island.get(&"_pond_cells") as Array).clear()
			island.call(fn)
		print(fn, " ms: ", (Time.get_ticks_usec() - a) / 5000.0)
	quit(0)
