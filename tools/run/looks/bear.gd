extends SceneTree
## Not a test: the bear beside the player at a height given in HEIGHT (130 or
## 180), and the warning card, to look at.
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
	(load("res://entities/animal/bear.gd") as Script).set(&"height", float(tall))
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(1, 3)))
	player.get("camera").call(&"reset_smoothing")
	state.set(&"has_shovel", true)
	state.call(&"call_bear")
	await wait(0.6)
	await shot("warning")
	for c: Node in main.get_node("HUD").get_children():
		if c.has_method(&"panel_rect"):
			c.call(&"close")
	await wait(0.5)
	var bear: Node2D = main.get_tree().get_first_node_in_group(&"bear")
	bear.position = player.position + Vector2(-190, 10)
	bear.set_process(false)
	bear.set(&"_facing", 1.0)
	bear.queue_redraw()
	await wait(0.4)
	await shot("bear_%s" % tall)
	quit(0)
