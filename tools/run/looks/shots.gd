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
	var clock: Node = root.get_node("DayClock")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var places: Dictionary = {}
	for part: String in OS.get_environment("PLACES").split(";"):
		var p: PackedStringArray = part.split(",")
		places[p[0]] = Vector2i(int(p[1]), int(p[2]))
	for time: String in OS.get_environment("TIMES").split(","):
		clock.set(&"day_seconds", 100.0 if time == "day" else 960.0)
		for place: String in places:
			player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", places[place]))
			player.get("camera").call(&"reset_smoothing")
			await wait(1.2)
			await shot("%s_%s" % [place, time])
	quit(0)
