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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var clock: Node = root.get_node("DayClock")
	var events: Node = root.get_node("Events")
	# The clock on its own.
	clock.set(&"day_seconds", 100.0)
	check(clock.call(&"darkness") == 0.0 and clock.call(&"light") == Color(1, 1, 1) and not clock.call(&"is_night"), "midday: no darkness, full light")
	clock.set(&"day_seconds", 780.0)
	check(is_equal_approx(clock.call(&"darkness"), 0.4) and clock.call(&"is_dusk") and not clock.call(&"is_night"), "end of dusk: lights at 0.4")
	clock.set(&"day_seconds", 870.0)
	var half: float = clock.call(&"darkness")
	check(half > 0.6 and half < 0.8 and clock.call(&"is_night"), "night falling: %.2f" % half)
	clock.set(&"day_seconds", 2000.0)
	check(clock.call(&"darkness") == 1.0 and (clock.call(&"light") as Color).is_equal_approx(Color(0.34, 0.38, 0.62)), "full night: darkness 1 and the night tint")
	clock.set(&"day_seconds", 100.0)
	(state.get(&"placed") as Array).append({"id": "lantern", "x": 11, "y": 6})
	(state.get(&"placed") as Array).append({"id": "lantern", "x": 6, "y": 7})
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var all: Array = []
	glows(main, all)
	var on: int = 0
	for g: PointLight2D in all:
		if g.enabled: on += 1
	check(all.size() == 11 and on == 0, "eleven lights in the world (cottage, 2 lanterns, 2 homes, lighthouse, shop, the old tree, the lamps in the player's home and in the shop, hand lantern), all off by day: %d, %d on" % [all.size(), on])
	var hand: Node2D = player.get_node("HandLantern")
	check(hand != null and not hand.visible, "no hand lantern by day")
	player.position = sanc.position + Vector2(10.5, 6.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	await shot("g1_day")
	clock.set(&"day_seconds", 2000.0)
	await wait(0.4)
	on = 0
	for g: PointLight2D in all:
		if g.enabled and g.energy > 0.7: on += 1
	check(on == 11 and hand.visible, "at night every light is on and the hand lantern is out")
	await shot("g2_night_home")
	events.emit_signal(&"fast_travel_requested", &"town")
	await wait(0.6)
	player.position += Vector2(200, -260)
	player.get("camera").call(&"reset_smoothing")
	await wait(0.4)
	await shot("g3_night_town")
	events.emit_signal(&"fast_travel_requested", &"meadow")
	await wait(0.8)
	await shot("g4_night_meadow")
	# Morning again.
	clock.call(&"sleep")
	await wait(0.3)
	check(clock.call(&"darkness") == 0.0 and not hand.visible, "after sleep it is light and the lantern is put away")
	print("FAILS %d" % fails)
	quit(fails)
