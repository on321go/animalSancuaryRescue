extends SceneTree
## Not a test: saves a picture of each look at three places, by day and by night,
## to SHOTS (home_day_storybook.png and so on), for looking at side by side.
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
			for look: StringName in ([&"pixel"] if OS.get_environment("ONLY") == "pixel" else state.get(&"LOOKS")):
				state.call(&"set_look", look)
				await wait(0.3)
				await shot("%s_%s_%s" % [place, time, look])
	state.call(&"set_look", &"current")
	quit(0)
