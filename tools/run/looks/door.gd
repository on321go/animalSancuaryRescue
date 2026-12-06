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
	var state: Node = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	(state.get(&"shed") as Dictionary)[&"mushroom"] = 40
	state.call(&"buy_home")
	player.position = island.call(&"cell_to_world", Vector2i(262, 99))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	await shot("d1_far")
	player.position = island.call(&"cell_to_world", Vector2i(258, 98))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	await shot("d2_near")
	island.call(&"enter_home")
	await wait(1.2)
	await shot("d3_inside_near")
	player.position = island.call(&"cell_to_world", Vector2i(318, 16))
	await wait(0.8)
	await shot("d4_inside_far")
	quit(0)
