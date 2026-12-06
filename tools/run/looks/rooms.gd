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
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	state.set(&"purse", 900)
	state.call(&"buy_home")
	island.call(&"enter_home", true)
	await wait(0.8)
	await shot("m1_two_shut_doors")
	player.position = island.call(&"cell_to_world", Vector2i(316 + 10, 12 + 2))
	await wait(0.8)
	await shot("m2_near_east_door")
	root.get_node("Events").emit_signal(&"room_door_opened", 1)
	await wait(0.5)
	await shot("m3_room_card")
	print("ROOM1 ", state.call(&"buy_room", 1), " ROOM3 ", state.call(&"buy_room", 3), " ROOM2 ", state.call(&"buy_room", 2))
	for c: Node in main.get_node("HUD").get_children():
		if c.get_script() and c.get_script().get_global_name() == "RoomCard": c.call(&"close")
	await wait(0.5)
	await shot("m4_doors_open")
	island.call(&"go_home_room", 1, 0)
	await wait(1.2)
	await shot("m5_room1")
	island.call(&"go_home_room", 3, 0)
	await wait(1.2)
	await shot("m6_room3")
	island.call(&"go_home_room", 2, 1)
	await wait(1.2)
	await shot("m7_room2")
	quit(0)
