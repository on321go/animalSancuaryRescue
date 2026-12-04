extends SceneTree
func _initialize() -> void:
	_run()
func _run() -> void:
	await process_frame
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var sanc: Node = main.get_tree().get_first_node_in_group(&"sanctuary")
	var island: Node2D = sanc.get(&"_biome")
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	for cell: Vector2i in [Vector2i(186, 102), Vector2i(60, 60), Vector2i(120, 100), Vector2i(40, 100), Vector2i(262, 84)]:
		player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", cell))
		player.get("camera").call(&"reset_smoothing")
		for i: int in 12: await process_frame
		var all: int = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var prims: int = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var calls: int = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var g: CanvasItem = island.get(&"_ground")
		var n: int = (island.get(&"_ground_pieces") as Dictionary).size() if g else -1
		if g: g.visible = false
		else:
			for p: Node2D in island.get(&"_ground_pieces"): p.visible = false
		for i: int in 6: await process_frame
		var without: int = Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var calls2: int = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if g: g.visible = true
		else:
			for p: Node2D in island.get(&"_ground_pieces"): p.visible = true
		print("cell %s: objects %d (ground %d, rest %d), draw calls %d (ground %d), prims %d, pieces %d" % [cell, all, all - without, without, calls, calls - calls2, prims, n])
	quit(0)
