extends SceneTree
## Pictures of the rain: each place in PLACES ("name,x,y;...") dry by day,
## in rain by day and in rain at night, then the room at the sanctuary and
## the settings card while it rains.
var out: String = OS.get_environment("SHOTS")
func _initialize() -> void:
	_run()
func wait(s: float) -> void:
	await create_timer(s).timeout
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
func rain(weather: Node, on: bool) -> void:
	weather.set(&"raining", on)
	weather.set(&"seconds_left", 5000.0)
	weather.set(&"amount", 1.0 if on else 0.0)
func _run() -> void:
	await process_frame
	var clock: Node = root.get_node("DayClock")
	var weather: Node = root.get_node("Weather")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var places: Dictionary = {}
	for part: String in OS.get_environment("PLACES").split(";"):
		var p: PackedStringArray = part.split(",")
		places[p[0]] = Vector2i(int(p[1]), int(p[2]))
	for time: String in ["dry_day", "rain_day", "rain_night"]:
		clock.set(&"day_seconds", 960.0 if time == "rain_night" else 100.0)
		rain(weather, time != "dry_day")
		for place: String in places:
			player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", places[place]))
			player.get("camera").call(&"reset_smoothing")
			await wait(1.2)
			await shot("%s_%s" % [place, time])
	clock.set(&"day_seconds", 100.0)
	island.call(&"enter_sanctuary", true)
	await wait(1.0)
	await shot("room_rain_day")
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == "SettingsCard":
			c.call(&"open")
	await wait(0.4)
	await shot("settings_rain")
	quit(0)
