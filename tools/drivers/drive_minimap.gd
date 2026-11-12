extends SceneTree
## The mini-map (the island's picture, the player's marker and the wagon's)
## and how far the wagon's battery goes on the long island.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	var events: Node = root.get_node("Events")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var wagon: Node2D = main.get_tree().get_first_node_in_group(&"wagon")
	var map: Control = find_script(main, "MiniMap")
	check(map != null and island != null, "there is a mini-map, and it can find the island")
	var size: Vector2i = island.get(&"size_cells")
	var picture: Texture2D = map.get(&"_picture")
	check(picture != null and Vector2i(picture.get_size()) == size, "its picture is the whole island, one dot a cell")
	var image: Image = picture.get_image()
	check(image.get_pixel(2, 2).a == 0.0 and image.get_pixel(186, 99).is_equal_approx((island.get(&"COLOURS") as Dictionary)[8][0]) and image.get_pixel(62, 118).is_equal_approx((island.get(&"COLOURS") as Dictionary)[4][0]), "sea is left clear, the sanctuary and the lagoon are drawn")
	var area: Rect2 = map.call(&"map_rect")
	check(area.position.x > 1000 and area.end.x < 1280 and area.position.y > 100 and area.end.y < 260, "it sits in the top right corner under the day dial: %s" % area)
	var home: Vector2 = map.call(&"marker_at", player.position)
	check(area.has_point(home) and absf((home.x - area.position.x) / area.size.x - 186.5 / size.x) < 0.01, "the player's marker starts at the sanctuary")
	await shot("m1_home")
	# Walk away: the player's marker moves and the wagon's stays behind.
	var wagon_before: Vector2 = map.call(&"marker_at", wagon.position)
	events.emit_signal(&"fast_travel_requested", &"meadow")
	await wait(0.3)
	wagon.position = island.call(&"cell_to_world", Vector2i(190, 103))
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", Vector2i(60, 60)))
	(player.get(&"camera") as Camera2D).reset_smoothing()
	await wait(0.4)
	var away: Vector2 = map.call(&"marker_at", player.position)
	check(away.x < home.x - 60 and away.y < home.y and (map.call(&"marker_at", wagon.position) as Vector2).distance_to(wagon_before) < 1.0, "walking off moves the player's marker; the wagon's stays where it was parked")
	await shot("m2_kind_woods")
	player.position = island.call(&"cell_to_world", Vector2i(324, 70))
	(player.get(&"camera") as Camera2D).reset_smoothing()
	await wait(0.4)
	await shot("m3_lighthouse")
	# A new morning makes a new island; the map follows it.
	main.call(&"show_world", "res://scenes/island/island.tscn")
	await wait(0.5)
	var fresh: Node2D = main.get_tree().get_first_node_in_group(&"island")
	check(fresh != island and map.get(&"_island") == fresh and map.get(&"_picture") != null, "after a new morning the map shows the new island")
	# Buying a field shows on the map.
	state.set(&"tokens", 100)
	var before: Color = (map.get(&"_picture") as Texture2D).get_image().get_pixel(181, 90)
	state.call(&"buy_land")
	await wait(0.3)
	var after: Color = (map.get(&"_picture") as Texture2D).get_image().get_pixel(181, 90)
	check(not before.is_equal_approx(after) and after.is_equal_approx((fresh.get(&"COLOURS") as Dictionary)[8][0]), "a field just bought turns to sanctuary ground on the map")
	# The battery.
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	wagon.set(&"battery", 1.0)
	wagon.call(&"driven_to", wagon.position, 279.0 * 64.0)
	var left: float = wagon.get(&"battery")
	check(left > 0.4, "a full battery drives the island end to end with %d%% left" % int(left * 100.0))
	wagon.call(&"driven_to", wagon.position, 230.0 * 64.0)
	check(wagon.get(&"battery") > 0.0 and wagon.get(&"battery") < 0.05, "and most of the way back before it is flat")
	print("FAILS %d" % fails)
	quit(fails)
