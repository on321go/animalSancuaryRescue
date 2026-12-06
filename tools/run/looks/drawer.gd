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
	state.set(&"purse", 900)
	state.call(&"buy_home")
	for entry: Dictionary in (load("res://data/furniture.gd") as Script).get_script_constant_map().ITEMS:
		state.call(&"buy_furniture", entry.id)
	island.call(&"enter_home", true)
	await wait(1.0)
	var arrange: Node = null
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "HomeArrange": arrange = c
	arrange.call(&"open")
	await wait(0.5)
	await shot("w1_all")
	arrange.set(&"kind", &"seats")
	await wait(0.4)
	await shot("w2_seats")
	island.get(&"home_room").call(&"pick", &"sofa")
	await wait(0.3)
	await shot("w3_sofa_picked")
	arrange.set(&"kind", &"rugs")
	await wait(0.4)
	await shot("w4_rugs")
	quit(0)
