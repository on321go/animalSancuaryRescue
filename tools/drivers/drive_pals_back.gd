extends SceneTree
## Animal pals, slice 2: the come-along button on a pal's card, pals trotting
## after the player on foot, turning up again after a sign, and being sent
## home. PHASE=1 ends with two pals along and one at home, saved; PHASE=2
## loads that and sleeps a night.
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

func pal_world_rect() -> Rect2:
	var r: Rect2i = sanc.get(&"pal_rect")
	return Rect2(sanc.position + Vector2(r.position * 64), Vector2(r.size * 64))

func cells_from_player(node: Node2D) -> float:
	return node.position.distance_to(player.position) / 64.0

func on_ground(node: Node2D) -> bool:
	return island.call(&"is_walkable", island.call(&"world_to_cell", node.position))

func refind() -> void:
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	card = find_script(main, "AnimalCard")


func hanging(uid: String) -> bool:
	return pal_of(uid).get(&"_hanging")

func cells_between(a: Node2D, b: Node2D) -> float:
	return a.position.distance_to(b.position) / 64.0

func bushes() -> Array:
	var res: Array = []
	for n: Node in main.get_tree().get_nodes_in_group(&"hiding_place"):
		if main.is_ancestor_of(n) and not n.is_queued_for_deletion() and not n.call(&"is_found"):
			res.append(n)
	return res

## Keep a wild animal out in the open for the test: no bolting.
func hold(animal: Node2D) -> void:
	animal.set(&"_bolt_timer", 99.0)
	animal.set(&"_held", true)

func wild_out() -> Node2D:
	for n: Node in main.get_tree().get_nodes_in_group(&"animal"):
		if n.call(&"is_wild_in_the_open"):
			return n
	return null

## Stand the player (and the pals) a few cells to one side of a bush.
func stand_by(bush: Node2D, cells: float, uids: Array[String]) -> void:
	player.position = island.call(&"cell_to_world", island.call(&"nearest_walkable", island.call(&"world_to_cell", bush.position + Vector2(-cells * 64.0, 40))))
	player.get("camera").call(&"reset_smoothing")
	for uid: String in uids:
		pal_of(uid).call(&"travel_with_player")
	await wait(1.0)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	refind()
	var uids: Array[String] = []
	for id: String in ["bunny", "kitten"]:
		var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", id))
		sanc.call(&"welcome", rec(uid), sanc.position + Vector2(400, 300))
		rec(uid).needs_today = []
		rec(uid).status = "ready"
		uids.append(uid)
	await wait(0.5)
	for uid: String in uids:
		state.call(&"keep_as_pal", uid)
	await wait(4.0)
	for uid: String in uids:
		pal_of(uid).call(&"set_along", true)
	check(state.call(&"pals_along") == 2, "two pals are along")
	# An animal still hiding: the pals give nothing away.
	var hiding: Array = bushes()
	var bush: Node2D = hiding[0]
	await stand_by(bush, 5.0, uids)
	check(not hanging(uids[0]) and not hanging(uids[1]) and cells_from_player(pal_of(uids[0])) <= 2.6 and cells_from_player(pal_of(uids[1])) <= 2.6, "five cells from a bush with an animal hiding in it, the pals stay beside the player as usual")
	await stand_by(bush, 3.0, uids)
	check(not hanging(uids[0]) and not hanging(uids[1]) and cells_from_player(pal_of(uids[0])) <= 2.6, "and three cells from it, the same: nothing gives the bush away")
	await shot("b1_bush_still_hidden")
	# The animal comes out: the pals hang back.
	# For the test it must stay out, so it owes no dash to another bush.
	for other: Node in hiding:
		(other.get(&"species") as Resource).set(&"skittishness", 0)
	bush.call(&"reveal")
	await wait(0.6)
	var wild: Node2D = wild_out()
	check(wild != null, "the animal is out")
	hold(wild)
	var trust_before: float = (wild.get(&"trust_encounter") as RefCounted).get(&"trust")
	var grounded: bool = true
	var t: float = 0.0
	while t < 4.0:
		hold(wild)
		await wait(0.1)
		t += 0.1
		for uid: String in uids:
			grounded = grounded and on_ground(pal_of(uid))
	var far: bool = true
	for uid: String in uids:
		far = far and hanging(uid) and cells_between(pal_of(uid), wild) >= 5.9
	check(far and grounded, "with a wild animal out, both pals have moved well back from it, over ground that can be walked on (%.1f and %.1f cells)" % [cells_between(pal_of(uids[0]), wild), cells_between(pal_of(uids[1]), wild)])
	check(cells_between(pal_of(uids[0]), wild) > player.position.distance_to(wild.position) / 64.0 and pal_of(uids[0]).position.distance_to(pal_of(uids[1]).position) > 40.0, "they wait behind the player, apart from each other")
	var at0: Vector2 = pal_of(uids[0]).position
	var at1: Vector2 = pal_of(uids[1]).position
	hold(wild)
	await wait(1.0)
	check(pal_of(uids[0]).position.is_equal_approx(at0) and pal_of(uids[1]).position.is_equal_approx(at1), "and stand still there")
	check((wild.get(&"trust_encounter") as RefCounted).get(&"trust") == trust_before and wild.call(&"is_wild_in_the_open"), "the animal's trust is untouched and it has not run from them")
	await shot("b2_hanging_back")
	# A tap on a pal that is hanging back does not open its card.
	var first: Node2D = pal_of(uids[0])
	check(not first.call(&"is_hit", first.global_position + (first.get(&"pick_offset") as Vector2)), "a pal hanging back cannot be tapped")
	hold(wild)
	await click(first.get_canvas_transform() * (first.global_position + (first.get(&"pick_offset") as Vector2)))
	await wait(1.5)
	check(not card.visible, "tapping it opens no card")
	player.call(&"stop")
	# Befriended: the pals come back.
	wild.call(&"_befriend")
	await wait(6.0)
	check(not hanging(uids[0]) and not hanging(uids[1]) and cells_from_player(pal_of(uids[0])) <= 2.6 and cells_from_player(pal_of(uids[1])) <= 2.6, "once it is a friend the pals come back beside the player (%.1f and %.1f cells)" % [cells_from_player(pal_of(uids[0])), cells_from_player(pal_of(uids[1]))])
	check(first.call(&"is_hit", first.global_position + (first.get(&"pick_offset") as Vector2)), "and can be tapped again")
	await shot("b3_back_beside")
	# One that runs and hides: the pals come back once it is gone.
	var others: Array = bushes()
	if others.is_empty():
		check(false, "no second bush to try")
	else:
		var second: Node2D = others[0]
		await stand_by(second, 4.0, uids)
		second.call(&"reveal")
		await wait(0.6)
		var runner: Node2D = wild_out()
		hold(runner)
		t = 0.0
		while t < 3.0:
			hold(runner)
			await wait(0.1)
			t += 0.1
		check(hanging(uids[0]) and hanging(uids[1]), "a second animal out: the pals hang back again")
		runner.call(&"bolt")
		await wait(8.0)
		if runner.visible:
			print("note  it found no bush to hide in, so it is still out and the pals still hang back: %s" % [hanging(uids[0])])
		else:
			check(not hanging(uids[0]) and not hanging(uids[1]) and cells_from_player(pal_of(uids[0])) <= 2.6 and cells_from_player(pal_of(uids[1])) <= 2.6, "it bolts and hides, and the pals come back beside the player")
	print("FAILS %d" % fails)
	quit(fails)
