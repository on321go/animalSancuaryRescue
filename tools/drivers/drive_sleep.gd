extends SceneTree
## The bedtime card with many animals in care: its buttons stay on screen
## and going to sleep still works.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0
var main: Node
var state: Node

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

func in_care() -> int:
	var n: int = 0
	for record: Dictionary in (state.get(&"animals") as Dictionary).values():
		if record.status == "healing" or record.status == "ready":
			n += 1
	return n

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	var events: Node = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var card: Control = find_script(main, "SleepCard")
	check(card != null, "there is a bedtime card")
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(1280, 720))
	var go: Control = card.get(&"_go")
	var back: Control = card.get(&"_back")
	var rows: Control = card.get(&"_rows")
	var scroll: ScrollContainer = card.get(&"_scroll")
	for target: int in [3, 6, 7, 10, 15, 22]:
		while in_care() < target:
			state.call(&"add_rescued", state.call(&"species_by_id", ["bunny", "kitten", "duckling"][in_care() % 3]))
		events.emit_signal(&"sleep_requested")
		await wait(0.3)
		var listed: int = rows.get_child_count()
		var fits: bool = screen.encloses(go.get_global_rect()) and screen.encloses(back.get_global_rect()) and screen.encloses(scroll.get_global_rect())
		check(card.visible and listed == target and fits, "with %d animals the card lists them all and its buttons are on screen (moon at %s)" % [target, go.get_global_rect()])
		if target <= 15:
			check(rows.size.y <= scroll.size.y + 1.0, "and all %d rows show without scrolling" % target)
		else:
			check(rows.size.y > scroll.size.y and scroll.get_v_scroll_bar().visible, "and past fifteen the list scrolls")
			scroll.scroll_vertical = 100000
			await wait(0.2)
			check(scroll.get_global_rect().intersects((rows.get_child(listed - 1) as Control).get_global_rect()), "scrolled down, the last animal is in view")
			scroll.scroll_vertical = 0
		await shot("z_sleep_%d" % target)
		if target < 22:
			await click(back.get_global_rect().get_center())
			await wait(0.2)
			check(not card.visible, "the arrow closes it")
	# Go to sleep with all 22, by tapping.
	var day: int = state.get(&"day")
	await click(go.get_global_rect().get_center())
	await wait(0.4)
	check(state.get(&"day") == day + 1 and card.visible and card.get(&"_mode") == 1, "tapping the moon sleeps: it is the next day and the journal shows")
	check(screen.encloses(go.get_global_rect()) and rows.get_child_count() == 22, "the journal lists all 22 and its sun button is on screen")
	await shot("z_journal_22")
	await click(go.get_global_rect().get_center())
	await wait(0.8)
	check(not card.visible, "tapping the sun starts the morning")
	print("FAILS %d" % fails)
	quit(fails)
