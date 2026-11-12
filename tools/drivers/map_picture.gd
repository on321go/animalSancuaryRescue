extends SceneTree
## Saves a picture of the whole island's terrain, a few pixels a cell, with a
## dot for everything standing on it: SHOTS/island_map.png. Also prints how
## many cells of each terrain and section there are.
const SCALE: int = 4

func _initialize() -> void:
	_run()

func _run() -> void:
	await process_frame
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var sanc: Node = main.get_tree().get_first_node_in_group(&"sanctuary")
	var island: Node2D = sanc.get(&"_biome")
	var size: Vector2i = island.get(&"size_cells")
	var colours: Dictionary = island.get(&"COLOURS")
	var image: Image = Image.create(size.x * SCALE, size.y * SCALE, false, Image.FORMAT_RGB8)
	image.fill(Color("7cc4e8"))
	var terrains: Dictionary = {}
	var sections: Dictionary = {}
	for y: int in size.y:
		for x: int in size.x:
			var kind: int = island.call(&"terrain_at", Vector2i(x, y))
			terrains[kind] = terrains.get(kind, 0) + 1
			var section: int = island.call(&"section_at", Vector2i(x, y))
			sections[section] = sections.get(section, 0) + 1
			if kind != 0:
				image.fill_rect(Rect2i(x * SCALE, y * SCALE, SCALE, SCALE), colours[kind][0])
	var dots: Dictionary = {"Obstacle": Color("2f6b3a"), "RustlingBush": Color("ff2d2d"), "BerryBush": Color("c0398f"), "Signpost": Color("202020"), "Player": Color("ffffff"), "Wagon": Color("8a5a34"), "FoundPlan": Color("ffd23f"), "Adopter": Color("3a4fd9")}
	for child: Node in (island.get(&"entities") as Node).get_children():
		var script: Script = child.get_script()
		var kind_name: String = script.get_global_name() if script else child.get_class()
		if dots.has(kind_name):
			var at: Vector2i = Vector2i(((child as Node2D).position / 64.0 * SCALE).floor())
			var big: int = 1 if kind_name == "Obstacle" else 3
			image.fill_rect(Rect2i(at - Vector2i(big, big), Vector2i(big * 2, big * 2)), dots[kind_name])
	image.save_png(OS.get_environment("SHOTS") + "/island_map.png")
	print("terrain cells: ", terrains)
	print("section cells: ", sections)
	quit(0)
