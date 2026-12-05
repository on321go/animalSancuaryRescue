extends SceneTree
## Not a test: saves a picture of the game at four places, by day and by night,
## to SHOTS (home_day.png and so on), for looking at.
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
	var home: Vector2 = player.position
	var places: Dictionary = {"home": home, "woods": Vector2(60, 60) * 64.0, "marsh": Vector2(120, 100) * 64.0, "town": Vector2.ZERO}
	var town: Node2D = main.get_tree().get_first_node_in_group(&"town")
	if town: places["town"] = town.global_position
	else: places.erase("town")
	for time: String in ["day", "night"]:
		clock.set(&"day_seconds", 100.0 if time == "day" else 960.0)
		for place: String in places:
			player.position = places[place]
			player.get("camera").call(&"reset_smoothing")
			await wait(1.2)
			await shot("%s_%s" % [place, time])
	quit(0)
