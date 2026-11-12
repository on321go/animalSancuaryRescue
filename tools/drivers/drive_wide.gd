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

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var events: Node = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	build = find_script(main, "BuildMode")
	state.set(&"tokens", 20)
	pass
	await wait(0.3)
	pass
	pass
	for id: StringName in state.get(&"BUILDABLE_IDS"):
		(state.get(&"plans") as Array).append(id)
	player.position = sanc.position + Vector2(10.5, 7.5) * 64.0
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)
	await click(center(build.get(&"_hammer")))
	await wait(0.3)
	var strip: Control = build.get(&"_strip")
	var tray: Control = build.get(&"_tray")
	print("strip ", strip.size, " tray ", tray.size)
	check(tray.size.x > strip.size.x and build.get(&"_item") == &"fence", "seven plans are wider than the tray's window; the fence starts picked")
	var last: Control = item_button(&"pen_big")
	check(not strip.get_global_rect().encloses(last.get_global_rect()), "the big pen starts out of sight")
	await shot("w2_tray_start")
	var y: float = strip.global_position.y + 70.0
	# Swipe left, starting on a button.
	await drag(center(item_button(&"comfy_bed")), center(item_button(&"comfy_bed")) + Vector2(-300, 4))
	await wait(0.1)
	check(build.get(&"_tray_offset") > 100.0, "a swipe that starts on a button slides the tray: %.0f" % build.get(&"_tray_offset"))
	check(build.get(&"_item") == &"fence", "and picks nothing")
	check(strip.get_global_rect().encloses(last.get_global_rect()), "the big pen is now in view")
	await shot("w3_tray_swiped")
	await click(center(last))
	check(build.get(&"_item") == &"pen_big", "a tap after the swipe picks the big pen")
	# Swipe right past the start: it stops at the first plan.
	await drag(Vector2(500, y), Vector2(1100, y))
	await wait(0.1)
	check(build.get(&"_tray_offset") == 0.0 and build.get(&"_item") == &"pen_big", "swiping back stops at the start and picks nothing")
	await click(center(item_button(&"path")))
	check(build.get(&"_item") == &"path", "a tap still picks")
	# A swipe on the tray must not slide the world or build anything.
	check((player.get("camera") as Camera2D).offset == Vector2.ZERO and (state.get(&"placed") as Array).size() == 6, "swiping the tray does not move the view or build")
	# With few plans the tray is centred and does not slide.
	await click(center(build.get(&"_done")))
	(state.get(&"plans") as Array).resize(2)
	await click(center(build.get(&"_hammer")))
	await wait(0.2)
	await drag(Vector2(600, y), Vector2(300, y))
	check(build.get(&"_tray_offset") == 0.0 and absf(tray.global_position.x + tray.size.x / 2.0 - strip.global_position.x - strip.size.x / 2.0) < 1.0, "with two plans the tray stays centred")
	print("FAILS %d" % fails)
	quit(fails)
