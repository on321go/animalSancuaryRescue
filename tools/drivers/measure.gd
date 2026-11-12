extends SceneTree
func _initialize() -> void:
	_run()
func count(n: Node) -> int:
	var c: int = 1
	for ch: Node in n.get_children(): c += count(ch)
	return c
func _run() -> void:
	await process_frame
	var t0: int = Time.get_ticks_msec()
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var t1: int = Time.get_ticks_msec()
	var sanc: Node = main.get_tree().get_first_node_in_group(&"sanctuary")
	var island: Node = sanc.get(&"_biome")
	var ents: Node = island.get(&"entities")
	print("first build ms: ", t1 - t0, "  island size ", island.get(&"size_cells"), " cells ", (island.get(&"size_cells") as Vector2i).x * (island.get(&"size_cells") as Vector2i).y)
	print("entities children: ", ents.get_child_count(), "  nodes under island: ", count(island))
	var kinds: Dictionary = {}
	for ch: Node in ents.get_children():
		var sc: Script = ch.get_script()
		var k: String = sc.get_global_name() if sc else ch.get_class()
		kinds[k] = kinds.get(k, 0) + 1
	print(kinds)
	var times: Array = []
	for i: int in 3:
		var a: int = Time.get_ticks_msec()
		main.call(&"show_world", "res://scenes/island/island.tscn")
		await process_frame
		times.append(Time.get_ticks_msec() - a)
	print("rebuild ms: ", times)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	island = sanc.get(&"_biome")
	var grid: AStarGrid2D = island.get(&"grid")
	var a2: int = Time.get_ticks_usec()
	for i: int in 50:
		grid.get_id_path(Vector2i(186, 102), Vector2i(46, 82))
	print("cross-map path, avg usec: ", (Time.get_ticks_usec() - a2) / 50)
	# frame cost
	for i: int in 30: await process_frame
	var f0: int = Time.get_ticks_usec()
	for i: int in 120: await process_frame
	print("avg frame usec over 120 frames (rendered, this machine): ", (Time.get_ticks_usec() - f0) / 120, "  process ms ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, " objects drawn ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " draw calls ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit(0)
