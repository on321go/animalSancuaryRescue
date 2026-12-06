extends SceneTree
## The wagon: parked and empty, driven with three riders, with the small
## cart, with the big cart and eight riders, facing left, and after dark.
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
	var clock: Node = root.get_node("DayClock")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var wagon: Node2D = main.get_tree().get_first_node_in_group(&"wagon")
	player.position = wagon.position + Vector2(-150, 70)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.8)
	await shot("w1_parked")
	var riders: Array[Node2D] = []
	for id: String in ["bunny", "kitten", "duckling", "fox", "owl", "hedgehog", "bunny", "kitten"]:
		var species: Resource = state.call(&"species_by_id", id)
		var rider: Node2D = (species.get(&"visual_scene") as PackedScene).instantiate()
		(island.get(&"entities") as Node).add_child(rider)
		rider.scale = Vector2.ONE * (species.get(&"visual_scale") as float)
		rider.call(&"set_species", species)
		rider.position = wagon.position + Vector2(0, 80)
		riders.append(rider)
	for i: int in 3:
		wagon.call(&"seat", riders[i], false)
	player.call(&"enter_vehicle", wagon)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.6)
	await shot("w2_driver_three")
	state.set(&"cart", 1)
	for i: int in range(3, 6):
		wagon.call(&"seat", riders[i], false)
	await wait(0.4)
	await shot("w3_small_cart")
	state.set(&"cart", 2)
	for i: int in 6:
		wagon.call(&"unseat", riders[i])
	for i: int in 8:
		wagon.call(&"seat", riders[i], false)
	await wait(0.4)
	await shot("w4_big_cart")
	wagon.call(&"face", -1.0)
	await wait(0.4)
	await shot("w5_left")
	clock.set(&"day_seconds", 960.0)
	await wait(1.0)
	await shot("w6_night")
	quit(0)
