extends SceneTree
## The wagon's seats: three animals ride, a fourth is turned away, and a
## seat that is given up can be taken again.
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

func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var island: Node2D = main.get_tree().get_first_node_in_group(&"island")
	var wagon: Node2D = main.get_tree().get_first_node_in_group(&"wagon")
	check(wagon.get(&"capacity") == 3, "the wagon has three seats")
	var riders: Array[Node2D] = []
	for id: String in ["bunny", "kitten", "duckling", "bunny"]:
		var species: Resource = state.call(&"species_by_id", id)
		var rider: Node2D = (species.get(&"visual_scene") as PackedScene).instantiate()
		(island.get(&"entities") as Node).add_child(rider)
		rider.scale = Vector2.ONE * (species.get(&"visual_scale") as float)
		rider.call(&"set_species", species)
		rider.position = wagon.position + Vector2(0, 80)
		riders.append(rider)
	for i: int in 3:
		check(wagon.call(&"seat", riders[i], false), "animal %d takes a seat" % (i + 1))
	check(not wagon.call(&"has_free_seat") and not wagon.call(&"seat", riders[3], false), "a fourth finds the wagon full")
	var places: Array[float] = []
	for i: int in 3:
		places.append(riders[i].position.x)
		check(riders[i].get_parent() == wagon and riders[i].position.x <= -20.0 and riders[i].position.x >= -70.0, "rider %d sits inside the cab (x %d)" % [i + 1, int(riders[i].position.x)])
	check(places[0] - places[1] >= 18.0 and places[1] - places[2] >= 18.0, "the three sit apart from each other, front to back")
	await wait(0.3)
	await shot("w_three")
	wagon.call(&"unseat", riders[1])
	riders[1].queue_free()
	check(wagon.call(&"has_free_seat") and wagon.call(&"seat", riders[3], false) and is_equal_approx(riders[3].position.x, places[1]), "when one gets out the fourth takes that seat")
	print("FAILS %d" % fails)
	quit(fails)
