extends SceneTree
## The game is pixel art, with no other look to choose: the ground has its
## shader, the trees, bushes and rocks, the player and the six species are
## drawn from pictures, in the world and on cards, and the settings hold only
## the three helper rows and the joystick row. PHASE=2 checks it is the same after a relaunch, and
## that an older save that named a look still loads.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var island: Node2D
var sanc: Node2D
var player: Node2D
var card: Control
var wagon: Node2D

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

func mouse(pos: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = pos
	e.global_position = pos
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func click(pos: Vector2) -> void:
	await mouse(pos, true)
	await mouse(pos, false)

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func pal_of(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"pal"):
		if not n.is_queued_for_deletion() and (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func cells_from_player(node: Node2D) -> float:
	return node.position.distance_to(player.position) / 64.0

func on_ground(node: Node2D) -> bool:
	return island.call(&"is_walkable", island.call(&"world_to_cell", node.position))

func refind() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	card = find_script(main, "AnimalCard")

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func item_button(id: StringName) -> Control:
	for b: Control in build.get(&"_items"):
		if (b.get(&"data") as Resource).get(&"id") == id:
			return b
	return null

var build: Control

func count_script(node: Node, cls: String) -> int:
	var sc: Script = node.get_script()
	var n: int = 1 if sc and sc.get_global_name() == cls else 0
	for c: Node in node.get_children():
		n += count_script(c, cls)
	return n

func yard_pets() -> int:
	return count_script(main, "YardPet")

func visuals_with_paint() -> Array[int]:
	var painted: int = 0
	var plain: int = 0
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		var v: CanvasItem = n.get(&"visual")
		if v.material != null:
			painted += 1
		else:
			plain += 1
	return [painted, plain]

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	wagon = main.get_tree().get_first_node_in_group(&"wagon")
	if phase == "2":
		await wait(2.0)
		var again: Array[int] = visuals_with_paint()
		check(again[0] == 6 and again[1] == 0, "after a relaunch all six animals at home are drawn from their pictures (%d)" % again[0])
		check((island.get(&"_ground_base") as CanvasItem).material != null, "and the ground has its shader")
		await shot("p6_loaded")
		var now_save: Dictionary = state.call(&"to_save")
		check(not now_save.has("look"), "the save no longer names a look")
		for old_look: String in ["current", "storybook", "pixel"]:
			var old: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
			old["look"] = old_look
			old.helpers["pixels"] = old_look == "pixel"
			state.call(&"load_save", old)
			check((state.get(&"animals") as Dictionary).size() == 6 and not (state.get(&"helpers") as Dictionary).has(&"pixels") and not state.call(&"to_save").has("look"), "an older save that chose the look '%s' loads, with its six animals, and the choice is dropped" % old_look)
		print("FAILS %d" % fails)
		quit(fails)
		return
	var uids: Array[String] = []
	var kinds: Array[String] = ["bunny", "kitten", "duckling", "fox", "hedgehog", "owl"]
	for i: int in kinds.size():
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", kinds[i]))
		sanc.call(&"welcome", rec(uid), wagon.position + Vector2(-200 + i * 80, 130))
		uids.append(uid)
	await wait(6.0)
	var middle: Vector2 = Vector2.ZERO
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		middle += (n as Node2D).global_position / 6.0
	player.position = middle + Vector2(0, 150)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	check(find_script(main, "StorybookLook") == null and state.get(&"look") == null and not state.has_method(&"set_look"), "there is no storybook sheet and no look to choose")
	var settings: Control = find_script(main, "SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var rows: Array[Control] = []
	var others: int = 0
	var test_button: Control = null
	for c: Node in (settings.get(&"_panel") as Control).get_children():
		if c.name == &"TestMushrooms":
			test_button = c
		elif c.name == &"TestRain" or c.name == &"TestBear":
			# The other testing buttons of a debug build: rain on or off, and a bear.
			pass
		elif c is BaseButton and not (c is IconButton):
			rows.append(c)
		elif not (c is IconButton):
			others += 1
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
	var inside: bool = true
	for b: Control in rows:
		inside = inside and (settings.get(&"_panel") as Control).get_global_rect().encloses(b.get_global_rect())
	check(rows.size() == 4 and others == 0 and inside and screen.encloses((settings.get(&"_panel") as Control).get_global_rect()), "the settings card has its three helper rows and the joystick row and nothing else, and fits the screen")
	await shot("p2_settings")
	# The testing button (debug builds only) gives thirty mushrooms a tap.
	var had: int = state.call(&"mushrooms_owned")
	check(test_button != null and (settings.get(&"_panel") as Control).get_global_rect().encloses(test_button.get_global_rect()), "in a debug build the settings card has a test button for mushrooms, inside the card")
	if test_button:
		await click(center(test_button))
		await wait(0.3)
	check(int(state.call(&"mushrooms_owned")) == had + 30, "a tap on it adds thirty mushrooms")
	await shot("p2b_settings_tested")
	await click(center(rows[1]))
	await wait(0.3)
	check(state.call(&"helper_on", &"tracks"), "a tap on the paw prints row still switches them on")
	await click(center(rows[1]))
	await wait(0.3)
	settings.call(&"close")
	await wait(0.6)
	# The pixel scene: the ground, the things standing on it and the player.
	var ground: CanvasItem = island.get(&"_ground_base")
	var pieces: Dictionary = (load("res://ui/look/pixel_things.gd") as Script).get_script_constant_map().REGIONS
	var sheet_size: Vector2 = (load("res://art/world/pixel/things.png") as Texture2D).get_size()
	var fits: bool = true
	for piece: StringName in pieces:
		fits = fits and Rect2(Vector2.ZERO, sheet_size).encloses(pieces[piece])
	var named: bool = true
	for kind: int in 13:
		for step: int in 5:
			var thing: Node2D = (load("res://entities/props/obstacle.tscn") as PackedScene).instantiate()
			thing.set(&"kind", kind)
			thing.set(&"variation", step / 4.0)
			named = named and pieces.has(thing.call(&"_piece"))
			thing.free()
	check(ground.material != null and fits and named, "the ground has its shader, and every tree, bush and rock has a picture in the sheet")
	var girl: bool = true
	for pose: String in ["right", "step", "front", "back"]:
		var picture: Texture2D = load("res://art/player/pixel/girl_%s.png" % pose)
		girl = girl and picture != null and picture.get_height() == 90
	check(girl, "and the player's four pictures are there, all one height")
	var now: Array[int] = visuals_with_paint()
	check(now[0] == 6 and now[1] == 0, "all six animals at home are drawn from their pictures (%d)" % now[0])
	await shot("p3_on")
	# Every coat in a species' list has its own picture.
	var all_five: bool = true
	for kind: String in kinds:
		var species: Resource = state.call(&"species_by_id", kind)
		var coats: Array = species.get(&"coat_colors")
		var seen: Dictionary = {}
		var look: Node2D = (species.get(&"visual_scene") as PackedScene).instantiate()
		root.add_child(look)
		look.call(&"set_species", species)
		for coat: Color in coats:
			look.call(&"set_coat", coat)
			var picture: Texture2D = look.call(&"_pixel_texture")
			if picture:
				seen[picture.resource_path] = true
		look.queue_free()
		all_five = all_five and coats.size() == 5 and seen.size() == 5
	check(all_five, "each of the six species has five coats and a different picture for each")
	# The close-up pictures: one for every coat, twice the size of the usual.
	var all_fine: bool = true
	for kind: String in kinds:
		for coat: int in 5:
			var file_name: String = kind if coat == 0 else "%s_%d" % [kind, coat]
			var usual: Texture2D = load("res://art/animals/pixel/%s.png" % file_name)
			var close: Texture2D = load("res://art/animals/pixel/fine/%s.png" % file_name) if ResourceLoader.exists("res://art/animals/pixel/fine/%s.png" % file_name) else null
			all_fine = all_fine and close != null and (close.get_size() - usual.get_size() * 2.0).abs().x <= 3.0 and (close.get_size() - usual.get_size() * 2.0).abs().y <= 3.0
	check(all_fine, "and each has a close-up picture, twice the size to within three pixels")
	var in_world: int = 0
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		in_world += 1 if (n.get(&"visual") as Node).get(&"_fine") else 0
	check(in_world == 0, "out in the world the animals keep their usual pictures")
	# One of each coat side by side, to look at.
	var row: Array[Node2D] = []
	for i: int in 5:
		for k: int in kinds.size():
			var species: Resource = state.call(&"species_by_id", kinds[k])
			var look: Node2D = (species.get(&"visual_scene") as PackedScene).instantiate()
			island.add_child(look)
			look.call(&"set_species", species)
			look.call(&"set_coat", (species.get(&"coat_colors") as Array)[i])
			look.scale = Vector2.ONE * float(species.get(&"visual_scale"))
			look.position = player.position + Vector2(-260 + i * 90, -20 + k * 46)
			look.z_index = 50
			row.append(look)
	await wait(0.3)
	await shot("p3b_all_coats")
	for look: Node2D in row:
		look.queue_free()
	rec(uids[1]).coat = (state.call(&"species_by_id", "kitten").get(&"coat_colors") as Array)[2].to_html(false)
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if (n.get(&"record") as Dictionary).uid == uids[1]:
			state.call(&"dress", n.get(&"visual"), rec(uids[1]))
	await wait(0.3)
	await shot("p4_grey_kitten")
	# On a card.
	for uid: String in uids:
		rec(uid).needs_today = []
		rec(uid).status = "ready"
	events.emit_signal(&"board_requested")
	await wait(0.6)
	await shot("p5_card")
	var req_card: Control = find_script(main, "RequestCard")
	req_card.call(&"_close")
	await wait(0.3)
	events.emit_signal(&"animal_card_requested", uids[0])
	await wait(0.6)
	await shot("p5b_animal_card")
	var on_card: Node2D = find_script(main, "AnimalCard").get(&"_visual")
	var usual_picture: Texture2D = on_card.call(&"_pixel_texture")
	var close_picture: Texture2D = on_card.call(&"_pixel_texture", true)
	check(on_card.get(&"_fine") and close_picture.resource_path.contains("/fine/") and close_picture != usual_picture, "on its card an animal is drawn from its close-up picture")
	find_script(main, "AnimalCard").call(&"_close")
	await wait(0.3)
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)
