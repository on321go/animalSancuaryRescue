extends SceneTree
var out: String = OS.get_environment("SHOTS")
func _initialize() -> void:
	_run()
func wait(s: float) -> void:
	await create_timer(s).timeout
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
func _run() -> void:
	await process_frame
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	print("REQUESTS ", (root.get_node("GameState").get(&"requests") as Dictionary).keys())
	for place: Array in [["p1", Vector2i(264, 83)], ["p2", Vector2i(274, 83)], ["p3", Vector2i(258, 91)], ["p4", Vector2i(272, 91)], ["p5", Vector2i(262, 99)]]:
		player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", place[1]))
		player.get("camera").call(&"reset_smoothing")
		await wait(1.0)
		await shot(place[0])
	root.get_node("Events").emit_signal(&"board_requested")
	await wait(0.8)
	await shot("board")
	for c: Node in main.get_node("HUD").get_children():
		if c.has_method(&"close") and (c as CanvasItem).visible: c.call(&"close")
	await wait(0.4)
	root.get_node("Events").emit_signal(&"adopter_visited", &"keeper")
	await wait(0.8)
	await shot("visit")
	quit(0)
