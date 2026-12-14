extends SceneTree
## The Call button in a bear's or a wolf's visit (Design Bible: 'The Call
## button as built'). The third button of the bear row, a paw with a badge
## counting the player's pals: faded with none. The settings' 'Test: pal'
## button in a debug build, three and no more. With a bear out and three pals
## (one along, two at home) a tap sends them one at a time, half a second
## apart: each runs up, stops short, makes its noise and takes one whole part
## of the ring (the dots read from the screen), the bear flinching away from
## it; the pal along is the player's again and the two from home are back on
## their cushions. The player is not held still. Twelve seconds before the
## next call. A pal near adds nothing to a bang. A pal being petted does not
## go. A ring with two parts left: the second pal's noise empties it, the
## bear runs, counted and paid, and the third makes no noise. A wolf: the
## button faded before it has walked out, then called from far away.
## No phase 2: nothing new is saved.
var out: String = OS.get_environment("SHOTS")
var phase: String = OS.get_environment("PHASE")
var fails: int = 0
var main: Node
var state: Node
var events: Node
var clock: Node
var island: Node2D
var sanc: Node2D
var player: Node2D

const CREAM: Color = Color("fff7e8")
const ORANGE: Color = Color("ff6a3d")
const BED: StringName = &"garden_bed"
const CELL: float = 64.0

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

func center(c: Control) -> Vector2:
	return c.global_position + c.size / 2.0

func near(a: Color, b: Color, by: float = 0.12) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < by

func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func group(name: StringName) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for n: Node in main.get_tree().get_nodes_in_group(name):
		if not n.is_queued_for_deletion():
			found.append(n as Node2D)
	return found

func bear() -> Node2D:
	var all: Array[Node2D] = group(&"bear")
	return all[0] if not all.is_empty() else null

func rec(uid: String) -> Dictionary:
	return (state.get(&"animals") as Dictionary)[uid]

func of(uid: String, among: StringName) -> Node2D:
	for n: Node2D in group(among):
		if (n.get(&"record") as Dictionary).uid == uid:
			return n
	return null

func on_screen(world: Vector2) -> Vector2:
	return (island.get_viewport().get_canvas_transform() * world).round()

func stand(world: Vector2) -> void:
	player.call(&"stop")
	player.position = world
	player.get("camera").call(&"reset_smoothing")
	await wait(0.3)

func stand_by(b: Node2D, cells: float) -> void:
	var cell: Vector2i = island.call(&"nearest_walkable", island.call(&"world_to_cell", b.position + Vector2(cells * CELL, 0)))
	await stand(island.call(&"cell_to_world", cell))

func until(what: Callable, longest: float) -> float:
	var t: float = 0.0
	while not what.call() and t < longest:
		await wait(0.2)
		t += 0.2
	return t

## The ring's dots read from the screen: [whole, partly gone, empty], or [] if
## one reads as nothing known. A part partly gone is orange at its middle and
## the empty dot's cream five pixels out.
func dots(b: Node2D) -> Array[int]:
	var seen: Image = await screen()
	var found: Array[int] = [0, 0, 0]
	for i: int in int(b.get(&"ring")):
		var at: Vector2i = Vector2i(on_screen(b.position + (b.call(&"pip_at", i) as Vector2)))
		if not Rect2i(6, 0, 1268, 720).has_point(at):
			return []
		var mid: Color = seen.get_pixelv(at)
		var edge: Color = seen.get_pixelv(at + Vector2i(5, 0))
		if near(mid, ORANGE) and near(edge, CREAM):
			found[1] += 1
		elif near(mid, ORANGE):
			found[0] += 1
		elif near(mid, CREAM):
			found[2] += 1
		else:
			print("dot %d reads %s %s" % [i, mid.to_html(), edge.to_html()])
			return []
	return found


func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func put(b: Node2D, world: Vector2) -> void:
	b.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", world)))
	b.call(&"_head_for_food")

func pals() -> Array[Node2D]:
	return group(&"pal")

func charging() -> int:
	var n: int = 0
	for p: Node2D in pals():
		if p.get(&"charging") != 0:
			n += 1
	return n

## Watch a call through: returns the seconds at which each part went, and
## takes a picture the first time a pal is making its noise.
func watch(b: Node2D, name: String, longest: float = 9.0) -> Array[float]:
	var went: Array[float] = []
	var last: float = b.get(&"nerve")
	var t: float = 0.0
	var pictured: bool = false
	var flinched: bool = false
	while t < longest and (charging() > 0 or t < 0.3):
		await process_frame
		t += root.get_process_delta_time()
		if is_instance_valid(b) and float(b.get(&"nerve")) < last - 0.5:
			last = b.get(&"nerve")
			went.append(snappedf(t, 0.01))
		if not pictured and name != "":
			for p: Node2D in pals():
				if p.get(&"charging") == 3 and float(p.get(&"_charge_time")) < 0.62:
					pictured = true
					await shot(name)
	return went

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	clock = root.get_node("DayClock")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var bar: Control = hud_card("ActionBar")
	var bang: BaseButton = bar.get(&"bang_button")
	var throw: BaseButton = bar.get(&"throw_button")
	var call: BaseButton = bar.get(&"call_button")
	var keys_before: Array = (state.call(&"to_save") as Dictionary).keys()
	# Phase 2, past the first warnings, with the shovel.
	state.set(&"homes_found", 20)
	state.set(&"points", 20)
	state.set(&"level", 3)
	state.set(&"celebrated_level", 3)
	state.set(&"phase", 2)
	state.set(&"celebrated_phase", 2)
	state.set(&"has_shovel", true)
	state.set(&"bear_warned", true)
	state.set(&"wolf_warned", true)
	state.set(&"carrots", 30)
	var yard: Vector2 = island.call(&"cell_to_world", island.call(&"nearest_walkable", (sanc.get(&"barn_cell") as Vector2i) + Vector2i(0, 2)))
	# A bear, and no pals: the third button is there, faded, its badge 0.
	await stand(yard)
	state.call(&"call_bear")
	await until(func() -> bool: return bear() != null, 4.0)
	var b: Node2D = bear()
	if b == null:
		print("FAIL  no bear walked out")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	put(b, yard + Vector2(4.0 * CELL, 0))
	await wait(0.4)
	var row: Control = bar.get(&"_bear_row")
	check(call != null and row.visible and row.get_child_count() == 3 and row.get_child(2) == call and call.get(&"icon") == &"call", "with a bear out the row has three buttons, the third the pals' call")
	check(center(call).x > center(throw).x and center(throw).x > center(bang).x and absf(center(call).y - center(bang).y) < 1.0 and absf((center(bang).x + center(call).x) / 2.0 - 640.0) < 2.0, "Bang, Carrot, Call from left to right, the row still in the middle (%s)" % str(center(call)))
	check(call.disabled and call.get(&"count") == 0 and not player.call(&"can_call"), "with no pals it is faded and its badge says 0")
	var seen: Image = await screen()
	var badge: Color = seen.get_pixelv(Vector2i(call.global_position + Vector2(call.size.x - 24.0, 14.0)))
	check(absf(badge.r - badge.b) < 0.12 and badge.r > 0.5, "on the screen: a grey badge on it, faded with its button (%s)" % badge.to_html(false))
	await shot("k1_no_pals")
	await click(center(call))
	await wait(0.3)
	check(float(b.get(&"nerve")) == 6.0 and player.call(&"bear_cooldown_ratio", -3) == 0.0, "a tap on it then does nothing")
	# The settings' test button: a pal while a spot is free.
	var settings: Control = find_script(main, "SettingsCard")
	settings.call(&"open")
	await wait(0.3)
	var test: BaseButton = settings.find_child("TestPal", true, false)
	check(OS.is_debug_build() and test != null, "a debug build's settings have the pal button")
	if test:
		for i: int in 4:
			await click(center(test))
			await wait(0.3)
		await shot("k2_settings")
	check((state.call(&"pals") as Array).size() == 3 and pals().size() == 3, "three taps give three pals, and a fourth gives none (%d)" % pals().size())
	settings.call(&"close")
	await wait(1.0)
	var all: Array[Node2D] = pals()
	if all.size() < 3:
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	all.sort_custom(func(x: Node2D, y: Node2D) -> bool: return int((x.get(&"record") as Dictionary).pal_spot) < int((y.get(&"record") as Dictionary).pal_spot))
	var along: Node2D = all[0]
	along.call(&"set_along", true)
	await wait(1.5)
	check(along.get(&"mode") == 1 and all[1].get(&"mode") == 0 and all[2].get(&"mode") == 0, "one pal is along and two are at home")
	put(b, yard + Vector2(4.0 * CELL, 0))
	b.set(&"nerve", 6.0)
	await wait(0.3)
	check(not call.disabled and call.get(&"count") == 3 and player.call(&"can_call"), "with three pals and the bear out it can be pressed, its badge 3")
	seen = await screen()
	badge = seen.get_pixelv(Vector2i(call.global_position + Vector2(call.size.x - 24.0, 12.0)))
	var paw: Color = seen.get_pixelv(Vector2i(center(call) + Vector2(0, 14)))
	check(near(badge, Color("c8364b"), 0.2) and near(paw, Color("8a5a34"), 0.15), "on the screen: a red badge and the brown paw (%s, %s)" % [badge.to_html(false), paw.to_html(false)])
	# A pal near adds nothing to a bang.
	await until(func() -> bool: return player.call(&"can_bang") and b.call(&"in_reach", along.position), 6.0)
	await click(center(bang))
	await wait(0.3)
	check(float(b.get(&"nerve")) == 5.0, "a bang with a pal near takes one whole part (%.2f left)" % float(b.get(&"nerve")))
	b.set(&"nerve", 6.0)
	await wait(1.3)
	put(b, yard + Vector2(4.0 * CELL, 0))
	# The call.
	var homes: Array[Vector2] = [all[1].get(&"_home"), all[2].get(&"_home")]
	var was: Vector2 = b.position
	await until(func() -> bool: return player.call(&"can_call"), 3.0)
	await click(center(call))
	await process_frame
	check(charging() == 3 and call.disabled and player.call(&"bear_cooldown_ratio", -3) > 0.9, "a tap sets all three off, and the button is on its cooldown")
	check(float(player.get(&"_call_wait")) == 12.0 and float(player.get(&"call_cooldown_short")) == 2.0, "called at a bear the wait is the visit's twelve seconds, not the short two")
	check(player.get(&"input_enabled") and float(player.get(&"_action_lock")) <= 0.0 and player.call(&"can_bang"), "the player is not held still: Bang is free while they charge")
	var steps: Array = [all[0].get(&"charging"), all[1].get(&"charging"), all[2].get(&"charging")]
	var went: Array[float] = await watch(b, "k3_noise")
	check(went.size() == 3 and float(b.get(&"nerve")) == 3.0, "each pal's noise takes one whole part: three gone, three left (%s, %.2f)" % [str(went), float(b.get(&"nerve"))])
	check(went.size() == 3 and went[1] - went[0] > 0.2 and went[2] - went[1] > 0.2, "one at a time, a part going after each (%s s)" % str(went))
	check(b.position.distance_to(was) > 20.0 or b.get(&"state") == 1, "the bear flinched back from them (%d px)" % int(b.position.distance_to(was)))
	var read: Array[int] = await dots(b)
	check(read == [3, 0, 3], "on the screen: three dots whole, three empty (%s)" % str(read))
	await shot("k4_after")
	await wait(2.5)
	check(charging() == 0 and along.get(&"mode") == 1 and along.position.distance_to(player.position) < 4.0 * CELL, "the pal along is back at the player's side (%d px)" % int(along.position.distance_to(player.position)))
	await until(func() -> bool: return all[1].position.distance_to(homes[0]) < 6.0 and all[2].position.distance_to(homes[1]) < 6.0, 6.0)
	check(all[1].position.distance_to(homes[0]) < 6.0 and all[2].position.distance_to(homes[1]) < 6.0 and all[1].get(&"mode") == 0 and all[2].get(&"mode") == 0, "the two from home are back on their cushions, still at home")
	# Twelve seconds before the next.
	var ratio: float = player.call(&"bear_cooldown_ratio", -3)
	check(not player.call(&"can_call") and call.disabled and ratio > 0.2 and ratio < 0.8 and charging() == 0, "every pal home and none charging, it is still on its cooldown, the pie part gone (%.2f)" % ratio)
	var waited: float = await until(func() -> bool: return player.call(&"can_call"), 14.0)
	check(player.call(&"can_call") and player.get(&"call_cooldown") == 12.0, "twelve seconds from the tap it is ready again")
	# A pal being petted does not go; a ring with two left.
	put(b, yard + Vector2(4.0 * CELL, 0))
	b.set(&"nerve", 2.0)
	all[2].set(&"_caring", true)
	check((player.call(&"pals_to_call") as Array).size() == 2, "a pal being petted or fed would not answer")
	all[2].set(&"_caring", false)
	var tokens: int = state.get(&"tokens")
	var defended: int = state.get(&"attacks_defended")
	await wait(0.2)
	await click(center(call))
	went = await watch(b, "")
	check(went.size() == 2 and is_instance_valid(b) and b.get(&"state") == 4 and b.get(&"turned_away") and float(b.get(&"nerve")) == 0.0, "with two parts left the second pal's noise empties the ring and the bear runs; the third makes none (%s)" % str(went))
	await shot("k5_runs")
	await until(func() -> bool: return bear() == null, 20.0)
	await wait(0.4)
	check(state.get(&"attacks_defended") == defended + 1 and state.get(&"tokens") == tokens + 3, "scared off by the pals: counted and paid like a bear scared off by bangs")
	await until(func() -> bool: return charging() == 0, 8.0)
	check(charging() == 0, "and every pal has finished its charge")
	# A wolf: faded before it walks out, then called from far away.
	var COOP: StringName = state.get(&"COOP")
	(state.get(&"plans") as Array).append(COOP)
	(state.get(&"shed") as Dictionary)[&"wood"] = 40
	(state.get(&"shed") as Dictionary)[&"feather"] = 20
	var data_coop: Resource = state.call(&"buildable_by_id", COOP)
	var spot: Vector2i = Vector2i(-1, -1)
	for y: int in range(13, 0, -1):
		for x: int in range(17, 2, -1):
			if spot.x < 0 and sanc.call(&"can_build_at", Vector2i(x, y), data_coop) and sanc.call(&"can_build_at", Vector2i(x, y + 1), data_coop) and x % 3 == 1 and y % 3 == 1:
				spot = Vector2i(x, y)
	check(sanc.call(&"try_build", COOP, spot) == &"ok", "a coop is built")
	state.set(&"attacks_defended", 0)
	state.set(&"bear_due", -1.0)
	await wait(13.0)
	state.call(&"call_wolf")
	await wait(0.5)
	check(state.get(&"wolf_about") and bear() == null and row.visible and call.disabled and call.get(&"count") == 3, "from the howl the row shows, and Call is faded until the wolf has walked out")
	state.set(&"wolf_howled", float(state.get(&"play_seconds")) - 30.0)
	await until(func() -> bool: return bear() != null, 4.0)
	var w: Node2D = bear()
	if w == null:
		print("FAIL  no wolf walked out")
		print("FAILS %d" % (fails + 1))
		quit(1)
		return
	put(w, yard + Vector2(3.0 * CELL, 0))
	await stand(yard + Vector2(14.0 * CELL, 0))
	await wait(1.5)
	check(w.get(&"ring") == 4 and not w.call(&"in_reach", player.position) and player.call(&"can_call") and not call.disabled, "with the wolf out and the player well out of a bang's reach, Call can still be pressed")
	# With the attack test on and its stand-in animal right beside the
	# player, the wolf that is out is still what Call finds.
	var attack_test: Script = load("res://ui/hud/attack_test.gd")
	attack_test.set(&"on", true)
	await wait(0.5)
	var stand_ins: Array[Node2D] = group(&"animal_dummy")
	check(stand_ins.size() == 1 and stand_ins[0].is_in_group(&"call_target") and w.is_in_group(&"call_target"), "the attack test on: its stand-in animal and the wolf are both things the pals can be called at")
	if stand_ins.size() == 1:
		stand_ins[0].position = player.position + Vector2(2.0 * CELL, 0)
		check(stand_ins[0].position.distance_to(player.position) < 3.0 * CELL and player.call(&"call_target") == w and w.position.distance_to(player.position) > 8.0 * CELL, "with the stand-in animal two cells from the player and the wolf far off, Call still finds the wolf (%d px off)" % int(w.position.distance_to(player.position)))
	attack_test.set(&"on", false)
	await wait(0.5)
	check(group(&"animal_dummy").size() == 1 and player.call(&"call_target") == w and player.call(&"can_call"), "the test off again: the only stand-in is the one at the elder's training ground and Call is as it was")
	await click(center(call))
	went = await watch(w, "")
	check(went.size() == 3 and is_instance_valid(w) and float(w.get(&"nerve")) == 1.0 and w.call(&"is_about"), "from far away the three run to it and take three of its four parts (%s, %.2f left)" % [str(went), float(w.get(&"nerve")) if is_instance_valid(w) else -1.0])
	await stand(w.position + Vector2(3.0 * CELL, 0))
	read = await dots(w)
	check(read == [1, 0, 3], "on the screen: one dot whole, three empty (%s)" % str(read))
	await shot("k6_wolf")
	await until(func() -> bool: return player.call(&"can_bang") and w.call(&"in_reach", player.position), 4.0)
	await stand_by(w, 2.5)
	await click(center(bang))
	await wait(0.4)
	check(w.get(&"turned_away") and not w.call(&"is_about"), "and one bang then sends it running")
	# Nothing new is saved.
	var keys_after: Array = (state.call(&"to_save") as Dictionary).keys()
	check(keys_after == keys_before, "the save has the same things in it as before the call existed in this run")
	print("FAILS %d" % fails)
	quit(fails)
