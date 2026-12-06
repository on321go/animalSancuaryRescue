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
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	state.set(&"purse", 300)
	state.call(&"buy_home")
	for id: String in ["chair", "sofa", "rug_blue", "herbs"]:
		state.call(&"buy_furniture", StringName(id))
	island.call(&"enter_home", true)
	await wait(1.0)
	await shot("a1_home")
	var room: Node = island.get(&"home_room")
	var arrange: Node = null
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "HomeArrange": arrange = c
	await shot("a1b_badge")
	arrange.call(&"open")
	await wait(0.4)
	await shot("a2_tray")
	room.call(&"pick", &"sofa")
	await wait(0.3)
	await shot("a3_stored_picked")
	state.call(&"move_furniture", &"sofa", Vector2i(1, 5))
	state.call(&"move_furniture", &"rug_blue", Vector2i(4, 5))
	room.call(&"pick", &"armchair")
	await wait(0.3)
	await shot("a4_placed_picked")
	state.call(&"flip_furniture", &"armchair")
	state.call(&"flip_furniture", &"sofa")
	state.call(&"store_furniture", &"table_set")
	room.call(&"pick", &"")
	await wait(0.4)
	await shot("a5_flipped_and_put_away")
	quit(0)
