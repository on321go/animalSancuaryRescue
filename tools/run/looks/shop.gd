extends SceneTree
var out: String = OS.get_environment("SHOTS")
func _initialize() -> void:
	_run()
func wait(s: float) -> void:
	await create_timer(s).timeout
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
func close_cards(main: Node) -> void:
	for c: Node in main.get_node("HUD").get_children():
		if c.has_method(&"close") and (c as CanvasItem).visible: c.call(&"close")
func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	state.set(&"purse", 60)
	player.position = island.call(&"cell_to_world", Vector2i(263, 90))
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	await shot("s1_hall_door")
	island.call(&"enter_shop")
	await wait(1.2)
	await shot("s2_inside")
	root.get_node("Events").emit_signal(&"store_opened")
	await wait(0.5)
	await shot("s3_store_no_home")
	state.call(&"buy_home")
	await wait(0.3)
	await shot("s4_store")
	for id: String in ["flower_pot", "chair", "pantry"]:
		print("BUY ", id, " ", state.call(&"buy_furniture", StringName(id)))
	await wait(0.4)
	await shot("s5_store_bought")
	close_cards(main)
	state.set(&"purse", 500)
	for id: String in ["leaf_plant", "herbs", "nightstand", "runner", "low_shelf", "sofa", "rug_blue"]:
		print("BUY ", id, " ", state.call(&"buy_furniture", StringName(id)))
	island.call(&"enter_home", true)
	await wait(1.0)
	await shot("s6_home_furnished")
	quit(0)
