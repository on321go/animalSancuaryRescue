extends SceneTree
## The whole-number view: the camera's zoom brings the window's stretch to the
## nearest whole number, so one of the world's pixels is 1, 2 or 3 screen
## pixels and never a part of one. Run it at any window size (WIDE=1 for a
## phone's 2556x1179, with a display that big); it checks the size it is given.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + name + ".png")

func _run() -> void:
	await process_frame
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	var player: Node2D = main.get_tree().get_first_node_in_group(&"player")
	var camera: Camera2D = player.get(&"camera")
	var all_whole: bool = true
	for stretch: float in [0.8, 1.0, 1.04, 1.4, 1.5, 1.6375, 1.79, 2.0, 2.13, 2.6, 3.2]:
		var on_screen: float = stretch * (player.call(&"view_zoom", stretch) as float)
		all_whole = all_whole and on_screen >= 1.0 and absf(on_screen - roundf(on_screen)) < 0.0001 and absf(on_screen - stretch) <= 0.5001
	check(all_whole, "for every stretch from 0.8 to 3.2 the world lands on a whole number of screen pixels, the nearest one, and never under 1")
	var stretch_now: float = root.get_stretch_transform().get_scale().y
	var world_now: float = stretch_now * camera.zoom.y
	print("window %s stretch %.4f zoom %.4f world pixel = %.4f screen pixels" % [root.size, stretch_now, camera.zoom.y, world_now])
	check(absf(world_now - roundf(world_now)) < 0.0001 and camera.zoom.x == camera.zoom.y, "at this window's size one world pixel is a whole number of screen pixels (%.3f)" % world_now)
	if root.size == Vector2i(1280, 720):
		check(camera.zoom == Vector2.ONE, "at 1280x720 the zoom is 1, as it always was")
	var shown: Vector2 = (player.get_canvas_transform().affine_inverse() * player.get_viewport_rect()).size
	print("world shown: %s (cells %s)" % [shown, shown / 64.0])
	# A tap still lands where it points: the middle of the screen is the player.
	camera.reset_smoothing()
	await create_timer(0.3).timeout
	var middle: Vector2 = player.get_canvas_transform().affine_inverse() * (player.get_viewport_rect().size / 2.0)
	check(middle.distance_to(camera.get_screen_center_position()) < 2.0, "the middle of the screen is the middle of the view")
	await shot("v1_home")
	player.position = Vector2(60, 60) * 64.0
	camera.reset_smoothing()
	await create_timer(1.2).timeout
	await shot("v2_woods")
	print("FAILS %d" % fails)
	quit(fails)
