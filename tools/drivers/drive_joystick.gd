extends SceneTree
## Joystick controls: off in a new game, with tap to move as it was; the
## settings card's fourth row under Controls switches it on and it is saved;
## the faint stick waits above the bag until the stick is first used; a thumb
## down in the lower left brings the stick up there and a pull walks the
## player at the usual speed, through the mouse and through a finger; nothing
## outside that part of the screen or on a button brings it up; a tap on bare
## ground does nothing; a tap on something walks over to it, in the stick's
## part of the screen too; a second finger presses a button while the first
## holds the stick; the stick comes up under a finger that is not the mouse;
## it goes while a card is open; it drives the wagon. The taps are placed by
## where things are, so it runs at any window size. PHASE=2: the choice is
## saved, a new game keeps it, and it can be switched off again.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var player: Node2D
var stick: Control

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok: fails += 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func shot(name: String) -> void:
	(await picture()).save_png(out + "/" + name + ".png")

## A place in the HUD, in the window's pixels: where events are parsed.
func win(pos: Vector2) -> Vector2:
	return root.get_final_transform() * pos

func mouse(pos: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = win(pos)
	e.global_position = e.position
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func move(pos: Vector2) -> void:
	var m: InputEventMouseMotion = InputEventMouseMotion.new()
	m.position = win(pos)
	m.global_position = m.position
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(m)
	await process_frame
	await process_frame

func click(pos: Vector2) -> void:
	await mouse(pos, true)
	await mouse(pos, false)

func finger(index: int, pos: Vector2, down: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = index
	e.pressed = down
	e.position = win(pos)
	Input.parse_input_event(e)
	await process_frame
	await process_frame

func slide(index: int, pos: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = index
	e.position = win(pos)
	Input.parse_input_event(e)
	await process_frame
	await process_frame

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

func on() -> bool:
	return state.call(&"helper_on", &"joystick")

func push() -> Vector2:
	return (stick.get_script() as Script).get(&"push")

## The colour on the screen at a place in the HUD.
func seen(image: Image, pos: Vector2) -> Color:
	var at: Vector2i = Vector2i(win(pos))
	return image.get_pixel(at.x, at.y)

## Whether the stick is what is drawn at each place: the screen with it and
## without it, a frame apart, with the player standing still.
func drawn(places: Array[Vector2]) -> Array[bool]:
	var with: Image = await picture()
	stick.visible = false
	await process_frame
	var without: Image = await picture()
	stick.visible = true
	await process_frame
	var res: Array[bool] = []
	for place: Vector2 in places:
		var a: Color = seen(with, place)
		var b: Color = seen(without, place)
		# More than the day's light drifts in a frame.
		res.append(absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.04)
	return res

func creamy(c: Color) -> bool:
	return c.r > 0.85 and c.g > 0.8 and c.b > 0.7

func screen_of(world: Vector2) -> Vector2:
	return player.get_canvas_transform() * world

func rows(settings: Control) -> Array[Control]:
	var res: Array[Control] = []
	for c: Node in (settings.get(&"_panel") as Control).get_children():
		if c is BaseButton and not (c is IconButton) and c.name != &"TestMushrooms" and c.name != &"TestRain" and c.name != &"TestBear" and c.name != &"TestWolf":
			res.append(c)
	return res

## Stand the player on open ground with room to walk each way.
func stand(at: Vector2) -> void:
	player.call(&"stop")
	player.position = at
	(player.get(&"camera") as Camera2D).reset_smoothing()
	await wait(0.3)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	player = main.get_tree().get_first_node_in_group(&"player")
	stick = find_script(main, "MoveStick")
	var settings: Control = find_script(main, "SettingsCard")
	var hud_size: Vector2 = stick.size
	print("window %s hud %s" % [root.size, hud_size])
	var rest: Vector2 = Vector2(190, hud_size.y - 250)
	var thumb: Vector2 = Vector2(300, hud_size.y - 230)
	var right: Vector2 = Vector2(hud_size.x - 300, hud_size.y * 0.45)
	if phase == "2":
		await _second(settings)
		print("FAILS %d" % fails)
		quit(fails)
		return
	# On the road, with open ground each way.
	var home: Vector2 = player.position + Vector2(-200, 110)
	await stand(home)
	check(stick != null and not on() and not state.call(&"to_save").helpers.joystick, "a new game starts in tap to move")
	var there: Array[bool] = await drawn([rest, rest + Vector2(0, -72)])
	check(not stick.get(&"_live") and not there[0] and not there[1], "and no stick is drawn")
	# Tap to move as it was.
	await click(screen_of(home + Vector2(192, 0)))
	# On a slow machine the tap lasts long enough to count as a held finger, which walks there too.
	check((player.get(&"_path") as PackedVector2Array).size() > 0 or player.position.x > home.x + 1.0, "in tap to move a tap on the ground walks there")
	await stand(home)
	await mouse(thumb, true)
	await move(thumb + Vector2(60, 0))
	check(not stick.call(&"is_held") and push() == Vector2.ZERO, "and a press in the lower left brings up no stick")
	await mouse(thumb + Vector2(60, 0), false)
	await stand(home)
	# The settings card.
	settings.call(&"open")
	await wait(0.3)
	var all: Array[Control] = rows(settings)
	var panel: Rect2 = (settings.get(&"_panel") as Control).get_global_rect()
	check(all.size() == 4 and Rect2(Vector2.ZERO, hud_size).encloses(panel) and panel.encloses(all[3].get_global_rect()) and all[3].position.y > all[2].position.y + all[2].size.y + 40.0, "the settings card has a fourth row, set apart under its heading, and still fits the screen")
	await click(center(all[3]))
	await wait(0.2)
	check(on() and state.call(&"to_save").helpers.joystick, "a tap on it switches the joystick on, and it is in the save")
	await shot("j1_settings")
	check(not stick.get(&"_live"), "with the card open there is no stick")
	settings.call(&"close")
	await wait(0.3)
	# The faint stick.
	there = await drawn([rest, rest + Vector2(0, -72), rest + Vector2(140, 0)])
	check(stick.get(&"_live") and there[0] and there[1] and not there[2], "back in the world a faint stick waits above the bag (seen on the screen)")
	await shot("j2_waiting")
	# Bare ground.
	await click(right)
	await wait(0.2)
	check((player.get(&"_path") as PackedVector2Array).is_empty() and player.position.distance_to(home) < 1.0, "a tap on bare ground does nothing")
	await mouse(right, true)
	await wait(0.5)
	check(not stick.call(&"is_held") and not player.get(&"_steering") and player.position.distance_to(home) < 1.0, "a finger held on the right brings up no stick and does not steer")
	await mouse(right, false)
	# The stick under the mouse.
	await mouse(thumb, true)
	check(stick.call(&"is_held") and (stick.get(&"_origin") as Vector2).distance_to(thumb) < 1.0 and push() == Vector2.ZERO, "a press in the lower left brings the stick up where it landed")
	await move(thumb + Vector2(10, 0))
	await wait(0.2)
	check(push() == Vector2.ZERO and player.position.distance_to(home) < 1.0, "a small pull does nothing")
	await move(thumb + Vector2(200, 0))
	var from: Vector2 = player.position
	await wait(0.5)
	var went: Vector2 = player.position - from
	check(push() == Vector2.RIGHT and went.x > 100.0 and went.x < 180.0 and absf(went.y) < 1.0, "a pull to the right walks right at the usual speed (%.0f in half a second)" % went.x)
	check((stick.get(&"_knob") as Vector2).distance_to(thumb + Vector2(80, 0)) < 0.01, "and the knob stops at the ring")
	# Held still for a look at the screen.
	var speed: float = player.get(&"speed")
	player.set(&"speed", 0.0)
	await wait(0.2)
	var held: Image = await picture()
	there = await drawn([thumb + Vector2(80, 0), thumb + Vector2(-72, 0), thumb + Vector2(-110, 0), rest + Vector2(-72, 0)])
	check(there[0] and there[1] and creamy(seen(held, thumb + Vector2(80, 0))) and creamy(seen(held, thumb + Vector2(-72, 0))) and not there[2] and not there[3], "the ring and the knob are on the screen where the thumb is, and the faint stick is gone")
	held.save_png(out + "/j3_held.png")
	player.set(&"speed", speed)
	await move(thumb + Vector2(0, -70))
	from = player.position
	await wait(0.3)
	check(push() == Vector2.UP and player.position.y < from.y - 40.0, "a pull up walks up")
	await mouse(thumb + Vector2(0, -70), false)
	from = player.position
	await wait(0.3)
	check(not stick.call(&"is_held") and push() == Vector2.ZERO and player.position == from, "letting go stops the player and the stick goes")
	# The view is still catching the player up for a moment after a walk.
	await wait(1.0)
	there = await drawn([thumb + Vector2(-72, 0), thumb, rest, rest + Vector2(0, -72)])
	check(not there.has(true), "and neither it nor the faint one is on the screen any more")
	# A button is a button.
	var bag: Control = find_script(main, "BagButton")
	var bag_card: Control = find_script(main, "BagCard")
	check(stick.call(&"in_zone", center(bag)), "the bag is in the stick's part of the screen")
	await click(center(bag))
	await wait(0.3)
	check(bag_card.visible and not stick.call(&"is_held"), "a tap on the bag opens the bag and brings up no stick")
	await mouse(thumb, true)
	check(not stick.call(&"is_held"), "with a card open a press brings up no stick")
	await mouse(thumb, false)
	bag_card.call(&"close")
	await wait(0.3)
	# A tap on something walks over to it.
	var wagon: Node2D = main.get_tree().get_first_node_in_group(&"wagon")
	await stand(home)
	var spot: Vector2 = screen_of(wagon.global_position)
	print("wagon on the screen at %s" % spot)
	await click(spot)
	check(player.get(&"_target") == wagon, "a tap on the wagon still walks over to it")
	await stand(home)
	# In the stick's part of the screen too: move the view so the wagon is there.
	var camera: Camera2D = player.get(&"camera")
	camera.offset = (spot - thumb) / camera.zoom.x
	await wait(0.4)
	spot = screen_of(wagon.global_position)
	check(stick.call(&"in_zone", spot), "the wagon is now in the stick's part of the screen (%s)" % spot)
	await click(spot)
	check(player.get(&"_target") == wagon and not stick.call(&"is_held"), "a short tap on it there walks over to it")
	# A pull lets it go again.
	await mouse(spot, true)
	await move(spot + Vector2(0, 60))
	await wait(0.2)
	check(player.get(&"_target") == null and push() == Vector2.DOWN, "and a pull that starts on it is the stick")
	await mouse(spot + Vector2(0, 60), false)
	camera.offset = Vector2.ZERO
	await stand(home)
	# Fingers: the first one down is the mouse.
	await finger(0, thumb, true)
	check(stick.call(&"is_held") and stick.get(&"_pointer") == -2, "a first finger in the lower left holds the stick")
	await slide(0, thumb + Vector2(-60, 0))
	from = player.position
	await wait(0.3)
	check(push() == Vector2.LEFT and player.position.x < from.x - 40.0, "sliding it left walks left")
	await finger(1, center(bag), true)
	await slide(0, thumb + Vector2(-70, 20))
	await finger(1, center(bag), false)
	await wait(0.3)
	check(bag_card.visible, "a second finger taps the bag while the first holds the stick, and the bag opens")
	check(not stick.call(&"is_held") and push() == Vector2.ZERO, "and the stick goes with the card open")
	await finger(0, thumb + Vector2(-70, 20), false)
	bag_card.call(&"close")
	await wait(0.3)
	await stand(home)
	# A second finger taps something in the world.
	await finger(0, thumb, true)
	await slide(0, thumb + Vector2(0, 5))
	spot = screen_of(wagon.global_position)
	await finger(1, spot, true)
	await finger(1, spot, false)
	check(player.get(&"_target") == wagon, "a second finger taps the wagon while the first rests on the stick")
	await finger(0, thumb, false)
	await stand(home)
	# The stick under a finger that is not the mouse.
	await finger(0, right, true)
	await finger(1, thumb, true)
	check(stick.call(&"is_held") and stick.get(&"_pointer") == 1, "with a finger resting on the right, a second one in the lower left holds the stick")
	await slide(1, thumb + Vector2(70, 0))
	from = player.position
	await wait(0.3)
	check(push() == Vector2.RIGHT and player.position.x > from.x + 40.0, "and sliding it walks (%s, %.0f)" % [push(), player.position.x - from.x])
	await slide(0, right + Vector2(30, 30))
	check(push() == Vector2.RIGHT, "the resting finger moving changes nothing")
	await finger(0, right + Vector2(30, 30), false)
	check(stick.call(&"is_held"), "nor does it lifting")
	await finger(1, thumb + Vector2(70, 0), false)
	check(not stick.call(&"is_held") and push() == Vector2.ZERO, "the stick's finger lifting lets it go")
	await stand(home)
	# The wagon.
	player.call(&"enter_vehicle", wagon)
	await wait(0.2)
	var parked: Vector2 = wagon.position
	await mouse(thumb, true)
	await move(thumb + Vector2(0, 80))
	await wait(0.5)
	var drove: float = wagon.position.distance_to(parked)
	check(player.call(&"is_driving") and drove > 150.0 and wagon.position == player.position, "the stick drives the wagon, faster than walking (%.0f in half a second)" % drove)
	await shot("j4_wagon")
	await mouse(thumb + Vector2(0, 80), false)
	await click(screen_of(wagon.global_position))
	check(not player.call(&"is_driving"), "a tap on the wagon still parks it")
	main.call(&"save_game")
	print("FAILS %d" % fails)
	quit(fails)

func _second(settings: Control) -> void:
	check(on(), "after a relaunch the joystick is still on")
	var title: Control = find_script(main, "TitleCard")
	check(title != null and not stick.get(&"_live"), "behind the title card there is no stick")
	main.call(&"_start_new_game")
	if title:
		title.queue_free()
	await wait(1.0)
	player = main.get_tree().get_first_node_in_group(&"player")
	player.set(&"input_enabled", true)
	await wait(0.2)
	check(on() and stick.get(&"_live"), "a new game keeps the joystick")
	settings.call(&"open")
	await wait(0.3)
	await click(center(rows(settings)[3]))
	settings.call(&"close")
	await wait(0.3)
	check(not on() and not stick.get(&"_live") and not state.call(&"to_save").helpers.joystick, "the row switches it off again, and that is saved")
	var from: Vector2 = player.position
	await click(Vector2(stick.size.x - 300, stick.size.y * 0.45))
	check((player.get(&"_path") as PackedVector2Array).size() > 0, "and a tap on the ground walks there again")
	# An older save, from before there was a joystick, loads with it off.
	state.call(&"set_helper", &"joystick", false)
	var old: Dictionary = state.call(&"to_save")
	(old.helpers as Dictionary).erase("joystick")
	state.call(&"load_save", old)
	check(not on(), "a save from before the joystick loads in tap to move")
