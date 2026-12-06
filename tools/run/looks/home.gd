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
	player.position = island.call(&"cell_to_world", Vector2i(258, 99))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	await shot("h1_outside")
	root.get_node("Events").emit_signal(&"home_sign_opened")
	await wait(0.5)
	await shot("h2_card")
	(state.get(&"shed") as Dictionary)[&"mushroom"] = 40
	await wait(0.3)
	await shot("h3_card_can")
	print("BUY ", state.call(&"buy_home"), " left ", state.call(&"mushrooms_owned"))
	await wait(0.4)
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "HomeCard": c.call(&"close")
	await shot("h4_owned")
	island.call(&"enter_home")
	await wait(1.0)
	await shot("h5_inside")
	root.get_node("DayClock").set(&"day_seconds", 960.0)
	await wait(0.6)
	await shot("h6_inside_night")
	island.call(&"leave_home")
	await wait(1.0)
	await shot("h7_out_night")
	quit(0)
