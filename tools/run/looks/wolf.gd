extends SceneTree
## Not a test: the wolf between the player and a bear at a height given in
## HEIGHT (78 as in the game, 63 its picture's own size, or any other), and the howl's card, to
## look at.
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
	var tall: String = OS.get_environment("HEIGHT")
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var sanc: Node2D = main.get_tree().get_first_node_in_group(&"sanctuary")
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	(load("res://entities/animal/wolf.gd") as Script).set(&"tall_now", float(tall))
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(1, 3)))
	player.get("camera").call(&"reset_smoothing")
	state.set(&"has_shovel", true)
	var at: Array[float] = [-150.0, 190.0]
	var scripts: Array[String] = ["res://entities/animal/wolf.gd", "res://entities/animal/bear.gd"]
	for i: int in 2:
		var beast: Node2D = (load(scripts[i]) as Script).new()
		(island.get(&"entities") as Node).add_child(beast)
		beast.call(&"setup", island, sanc, player.position + Vector2(at[i], 10))
		beast.set_process(false)
		beast.set(&"_facing", 1.0 if i == 0 else -1.0)
		beast.queue_redraw()
	await wait(0.5)
	await shot("wolf_%s" % tall)
	quit(0)
