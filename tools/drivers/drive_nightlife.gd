extends SceneTree
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var sanc: Node2D
var player: Node2D
var build: Control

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

func drag(from: Vector2, to: Vector2) -> void:
	await mouse(from, true)
	for i: int in 8:
		var m: InputEventMouseMotion = InputEventMouseMotion.new()
		m.position = from.lerp(to, (i + 1) / 8.0)
		m.global_position = m.position
		m.relative = (to - from) / 8.0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)
		await process_frame
	await mouse(to, false)

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func count_script(node: Node, cls: String) -> int:
	var sc: Script = node.get_script()
	var n: int = 1 if sc and sc.get_global_name() == cls else 0
	for c: Node in node.get_children():
		n += count_script(c, cls)
	return n

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func screen_of(cell: Vector2i) -> Vector2:
	return sanc.get_canvas_transform() * (sanc.position + (Vector2(cell) + Vector2(0.5, 0.5)) * 64.0)

func on_screen_open() -> Array[Vector2i]:
	var res: Array[Vector2i] = []
	for cell: Vector2i in sanc.get(&"_open_cells"):
		var p: Vector2 = screen_of(cell)
		if p.x > 120 and p.x < 1160 and p.y > 110 and p.y < 540:
			res.append(cell)
	return res

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func resident(uid: String) -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"resident"):
		if (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func item_button(id: StringName) -> Control:
	for b: Control in build.get(&"_items"):
		if (b.get(&"data") as Resource).get(&"id") == id:
			return b
	return null

func glows(node: Node, out: Array) -> void:
	if node is PointLight2D:
		out.append(node)
	for c: Node in node.get_children():
		glows(c, out)

## A free spot to stand by a bush: near enough to see its eyes and not so near
## as to flush the animal, as close as can be to down and left of it.
func beside(biome: Node, bush: Node2D) -> Vector2:
	var want: Vector2 = bush.position + Vector2(-190, 130)
	var best: Vector2 = want
	var best_off: float = INF
	var middle: Vector2i = biome.call(&"world_to_cell", bush.position)
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			var cell: Vector2i = middle + Vector2i(dx, dy)
			var at: Vector2 = biome.call(&"cell_to_world", cell)
			var far: float = at.distance_to(bush.position)
			if biome.call(&"is_walkable", cell) and far > 170.0 and far < 260.0 and at.distance_to(want) < best_off:
				best = at
				best_off = at.distance_to(want)
	return best


func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var clock: Node = root.get_node("DayClock")
	clock.set(&"day_seconds", 100.0)
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	player = main.get_tree().get_first_node_in_group(&"player")
	var night: Node2D = find_script(main, "NightLife")
	check(night != null and (night.get(&"_fireflies") as Array).is_empty() and (night.get(&"_bats") as Array).is_empty(), "by day there are no night fireflies or bats")
	# Stand near a bush that hides an animal.
	var bush: Node2D = main.get_tree().get_first_node_in_group(&"hiding_place")
	var biome: Node = bush.get_parent().get_parent()
	player.position = beside(biome, bush)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.5)
	await shot("h1_bush_day")
	clock.set(&"day_seconds", 2000.0)
	night.set(&"_next_bats", 2.0)
	await wait(1.0)
	# The day animal has slipped away; stand by a bush a night animal is in.
	check(bush.call(&"is_found"), "the day animal's bush is empty at night")
	bush = main.get_tree().get_first_node_in_group(&"hiding_place")
	player.position = beside(biome, bush)
	player.get("camera").call(&"reset_smoothing")
	await wait(2.0)
	check((night.get(&"_fireflies") as Array).size() == 26, "at night 26 fireflies drift round the player")
	var bats: Array = night.get(&"_bats")
	check(bats.size() >= 7 and bats.size() <= 11, "a swarm of %d bats is crossing" % bats.size())
	# Bring the swarm over the player for the picture.
	for bat: Dictionary in bats:
		bat.at = player.position + Vector2(randf_range(-260, 60), randf_range(-250, -120))
	await wait(0.1)
	await shot("h2_bush_night")
	# Brightness: the eyes are drawn unshaded, so the dark does not dim them.
	var image: Image = root.get_texture().get_image()
	var eye: Vector2 = bush.get_viewport().get_canvas_transform() * (bush.position + Vector2(-9, -30))
	var brightest: float = 0.0
	for dy: int in range(-10, 11):
		for dx: int in range(-10, 11):
			var px: Color = image.get_pixel(clampi(int(eye.x) + dx, 0, 1279), clampi(int(eye.y) + dy, 0, 719))
			brightest = maxf(brightest, px.r + px.g)
	check(brightest > 0.9 and brightest < 1.75, "lit by the lantern, the eyes show but are fainter than a firefly (%.2f of 2)" % brightest)
	# Far from the bush the eyes are not drawn; found bushes have none (by rule).
	await wait(7.0)
	check((night.get(&"_bats") as Array).is_empty(), "the swarm passes and is gone")
	clock.call(&"sleep")
	await wait(0.3)
	check((night.get(&"_fireflies") as Array).is_empty(), "by morning the night fireflies are gone")
	print("FAILS %d" % fails)
	quit(fails)
