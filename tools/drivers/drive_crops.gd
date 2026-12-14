extends SceneTree
## The other crops for the garden beds. Strawberries, tomatoes and pumpkins
## beside carrots: 1, 2 and 3 mornings, a harvest of 3, 4 and 2, sold for 1, 2
## and 8 mushrooms each, 20 of each held at most. A tap on an empty bed opens
## a row of the four over it (read from the screen), a tap elsewhere puts it
## away, a tap on a crop plants it. A growing bed opens the row with its crop
## ringed; another crop starts it over. A crop of more than one morning shows
## a middle stage from its second day. On the screen: more green as it grows
## and its fruit's colour when ready. A harvest goes into the farm pocket
## (carrots into their stock as before), bounces the bag and plants the same
## crop again; a full pocket leaves the bed ready. The bag's card shows the
## three in a second row that takes no slot. The store's tile sells eggs and
## crops together, and is there with a bed's plan alone. An older save's beds
## grow carrots. PHASE=2: the crops, what each bed grows and how far along.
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
var bag: Control
var bumps: int = 0
## The farm pocket's second row in the bag's card, a third for each crop.
const POCKET_CROPS: Rect2 = Rect2(61, 504, 478, 56)
## A colour only that crop's little picture has.
const TINT: Dictionary[StringName, Color] = {
	&"carrot": Color("f28c38"), &"strawberry": Color("e8435a"), &"tomato": Color("e23b2e"), &"pumpkin": Color("ec8a2e"),
}
const RING: Color = Color("e2a53f")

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

func shed(item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)

func hud_card(cls: String) -> Control:
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == cls:
			return c as Control
	return null

func beds() -> Array[Node2D]:
	var found: Array[Node2D] = []
	_beds(main, found)
	return found

func _beds(node: Node, found: Array[Node2D]) -> void:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == "GardenBed" and not node.get_parent().is_queued_for_deletion():
		found.append(node as Node2D)
	for c: Node in node.get_children():
		_beds(c, found)

func bed_at(cell: Vector2i) -> Node2D:
	for bed: Node2D in beds():
		if bed.get(&"cell") == cell:
			return bed
	return null

func bed_state(cell: Vector2i) -> StringName:
	return state.call(&"bed_state", cell)

## Tap a bed and give the player time to walk up to it.
func tap_bed(cell: Vector2i) -> void:
	var bed: Node2D = bed_at(cell)
	await click(bed.get_viewport().get_canvas_transform() * (bed.global_position + (bed.get(&"pick_offset") as Vector2)))
	await wait(3.0)

## Tap a crop in the row over a bed.
func pick(crop: StringName) -> void:
	var row: Control = hud_card("CropRow")
	await click(center((row.get(&"tiles") as Dictionary)[crop] as Control))
	await wait(0.3)

func treat_button() -> Control:
	for b: Control in (find_script(main, "ActionBar").get(&"_buttons") as Array):
		if b.get(&"action") == 1:
			return b
	return null

## The bag's card opened on its bag page; the picture of the screen with it.
func open_bag() -> Image:
	bag.call(&"open")
	await wait(0.3)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

## Whether a colour shows anywhere in a part of the bag's card.
func in_card(seen: Image, part: Rect2, colour: Color) -> bool:
	var corner: Vector2i = Vector2i(((bag.get(&"_panel") as Control).global_position + part.position).round())
	for y: int in int(part.size.y):
		for x: int in int(part.size.x):
			var c: Color = seen.get_pixelv(corner + Vector2i(x, y))
			if absf(c.r - colour.r) + absf(c.g - colour.g) + absf(c.b - colour.b) < 0.06:
				return true
	return false

func next_morning() -> void:
	state.set(&"day", int(state.get(&"day")) + 1)
	events.emit_signal(&"day_ended", state.get(&"day"))
	await wait(0.3)


func screen() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

## Whether a colour shows anywhere in a part of the screen.
func has_colour(seen: Image, part: Rect2, colour: Color) -> bool:
	for y: int in range(int(part.position.y), int(part.end.y)):
		for x: int in range(int(part.position.x), int(part.end.x)):
			var c: Color = seen.get_pixel(x, y)
			if absf(c.r - colour.r) + absf(c.g - colour.g) + absf(c.b - colour.b) < 0.06:
				return true
	return false

## The part of the screen a bed and what grows in it are drawn on.
func bed_part(cell: Vector2i) -> Rect2:
	var bed: Node2D = bed_at(cell)
	var foot: Vector2 = bed.get_viewport().get_canvas_transform() * bed.global_position
	var zoom: float = bed.get_viewport().get_canvas_transform().get_scale().x
	return Rect2(foot + Vector2(-44, -100) * zoom, Vector2(88, 104) * zoom)

## How many pixels over a bed are leaf green, fruit red and pumpkin orange.
func tally(seen: Image, cell: Vector2i) -> Dictionary:
	var part: Rect2 = bed_part(cell)
	var count: Dictionary = {"green": 0, "red": 0, "orange": 0}
	for y: int in range(int(part.position.y), int(part.end.y)):
		for x: int in range(int(part.position.x), int(part.end.x)):
			var c: Color = seen.get_pixel(x, y)
			if c.g > c.r * 1.15 and c.g > c.b * 1.15 and c.g > 0.3:
				count.green += 1
			elif c.r > 0.55 and c.g < c.r * 0.45 and c.b < c.r * 0.5:
				count.red += 1
			elif c.r > 0.75 and c.g > c.r * 0.45 and c.g < c.r * 0.68 and c.b < c.r * 0.35:
				count.orange += 1
	return count

func crop_of(cell: Vector2i) -> StringName:
	return state.call(&"bed_crop", cell)

func stage_of(cell: Vector2i) -> StringName:
	return state.call(&"bed_stage", cell)

func held(crop: StringName) -> int:
	return state.call(&"crop_count", crop)

func cell_growing(crop: String) -> Vector2i:
	for piece: Dictionary in state.get(&"placed"):
		if piece.id == "garden_bed" and piece.get("crop", "") == crop:
			return Vector2i(int(piece.x), int(piece.y))
	return Vector2i(-99, -99)

func _run() -> void:
	await process_frame
	state = root.get_node("GameState")
	events = root.get_node("Events")
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	island = main.get_tree().get_first_node_in_group(&"island")
	sanc = main.get_tree().get_first_node_in_group(&"sanctuary")
	player = main.get_tree().get_first_node_in_group(&"player")
	var BED: StringName = state.get(&"GARDEN_BED")
	bag = find_script(main, "BagCard")
	events.connect(&"bag_changed", func(added: bool) -> void:
		if added:
			bumps += 1
	)
	var row: Control = hud_card("CropRow")
	if phase == "2":
		var title: Control = hud_card("TitleCard")
		check(title != null, "a saved game opens behind the title card")
		check(held(&"strawberry") == 3 and held(&"tomato") == 0 and held(&"pumpkin") == 2, "the farm pocket is as it was saved")
		check(state.get(&"carrots") == 35, "and the carrot stock (%d)" % state.get(&"carrots"))
		var s: Vector2i = cell_growing("strawberry")
		var t: Vector2i = cell_growing("tomato")
		var p: Vector2i = cell_growing("pumpkin")
		check(bed_at(s) != null and bed_at(t) != null and bed_at(p) != null, "a bed of each crop stands again")
		check(bed_state(s) == &"ready" and stage_of(t) == &"mid" and stage_of(p) == &"sprout", "each as far along as it was saved: %s %s %s" % [bed_state(s), stage_of(t), stage_of(p)])
		await click(center(title.get(&"_continue")))
		await wait(0.4)
		player.position = bed_at(t).global_position + Vector2(0, 96)
		player.get("camera").call(&"reset_smoothing")
		await wait(0.5)
		var seen: Image = await screen()
		check(tally(seen, s).red > 20, "on the screen the strawberries are red again")
		await next_morning()
		check(bed_state(t) == &"ready" and stage_of(p) == &"mid", "the next morning the tomatoes are ready and the pumpkins half grown")
		await tap_bed(t)
		check(held(&"tomato") == 4 and crop_of(t) == &"tomato" and stage_of(t) == &"sprout", "and are harvested and planted again")
		await shot("k9_relaunch")
		print("FAILS %d" % fails)
		quit(fails)
		return
	var store: Control = hud_card("StoreCard")
	var data: Resource = state.call(&"buildable_by_id", BED)
	check(state.get(&"CROPS") == [&"carrot", &"strawberry", &"tomato", &"pumpkin"], "four crops: carrot, strawberry, tomato, pumpkin")
	check(state.get(&"CROP_MORNINGS") == {&"carrot": 1, &"strawberry": 1, &"tomato": 2, &"pumpkin": 3}, "1, 1, 2 and 3 mornings")
	check(state.get(&"CROP_YIELD") == {&"carrot": 5, &"strawberry": 3, &"tomato": 4, &"pumpkin": 2}, "a harvest gives 5, 3, 4 and 2")
	check(state.get(&"CROP_PRICE") == {&"strawberry": 1, &"tomato": 2, &"pumpkin": 8} and state.get(&"CROP_MAX") == 20, "sold for 1, 2 and 8; carrots are not sold; 20 held of each")
	# The farm opens with the tenth home; the plan is bought.
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	rec(uid).needs_today = []
	rec(uid).status = "ready"
	state.set(&"homes_found", 9)
	state.set(&"points", 9)
	state.set(&"celebrated_level", 2)
	state.call(&"adopt", uid, (state.get(&"requests") as Dictionary).keys()[0])
	await wait(0.5)
	store.call(&"open")
	await wait(0.2)
	check(not (store.get(&"sell") as Control).visible, "before a plan is bought the store has no tile to sell at")
	store.call(&"close")
	state.set(&"tokens", 5)
	check(state.call(&"farm_open") and state.call(&"buy_plan", BED) and not state.call(&"owns_plan", state.get(&"COOP")), "the farm is open and the bed's plan bought; no coop's plan")
	var spots: Array[Vector2i] = []
	for y: int in range(14, 0, -1):
		for x: int in range(19, 0, -1):
			if spots.size() < 6 and sanc.call(&"can_build_at", Vector2i(x, y), data) and x % 2 == 1 and y % 2 == 1:
				spots.append(Vector2i(x, y))
	print("spots ", spots)
	player.position = sanc.position + (Vector2(spots[2]) + Vector2(0.5, 1.5)) * 64.0
	player.get("camera").call(&"reset_smoothing")
	(state.get(&"shed") as Dictionary)[&"wood"] = 20
	for i: int in 5:
		sanc.call(&"try_build", BED, spots[i])
	await wait(0.6)
	check(state.call(&"garden_beds") == 5, "five beds")
	var S: Vector2i = spots[0]
	var T: Vector2i = spots[1]
	var P: Vector2i = spots[2]
	var C: Vector2i = spots[3]
	var bare: Image = await screen()
	# The row.
	await tap_bed(S)
	var tiles: Dictionary = row.get(&"tiles")
	var panel: Control = row.get(&"_panel")
	check(row.visible and bed_state(S) == &"empty" and not player.get(&"input_enabled"), "a tap on an empty bed opens the row and plants nothing")
	check(tiles.keys() == [&"carrot", &"strawberry", &"tomato", &"pumpkin"], "the row has the four crops")
	var foot: Vector2 = bed_at(S).get_viewport().get_canvas_transform() * bed_at(S).global_position
	var box: Rect2 = panel.get_global_rect()
	check(Rect2(0, 0, 1280, 720).encloses(box) and box.end.y < foot.y - 60.0 and box.position.x < foot.x and box.end.x > foot.x, "it is on the screen, over its bed: %s, bed at %s" % [str(box), str(foot)])
	var seen: Image = await screen()
	var shown: bool = true
	for crop: StringName in tiles:
		var part: Rect2 = (tiles[crop] as Control).get_global_rect()
		shown = shown and has_colour(seen, part, TINT[crop]) and has_colour(seen, part, Color("ffd24a")) and not has_colour(bare, part, TINT[crop])
		check(not has_colour(seen, part, RING), "no ring round the %s over an empty bed" % crop)
	check(shown, "on the screen: each crop's picture and its suns in its tile, and not before the row opened")
	await shot("k1_row")
	var stood: Vector2 = player.position
	await click(Vector2(1000, 620))
	await wait(0.6)
	check(not row.visible and bed_state(S) == &"empty" and player.get(&"input_enabled") and player.position.distance_to(stood) < 2.0, "a tap elsewhere puts it away: nothing planted, nobody walks")
	seen = await screen()
	check(not has_colour(seen, box, Color("ffd24a")), "and it is gone from the screen")
	# Planting each.
	await tap_bed(S)
	await pick(&"strawberry")
	await tap_bed(T)
	await pick(&"tomato")
	await tap_bed(P)
	await pick(&"pumpkin")
	await tap_bed(C)
	await pick(&"carrot")
	check(crop_of(S) == &"strawberry" and crop_of(T) == &"tomato" and crop_of(P) == &"pumpkin" and crop_of(C) == &"carrot", "a tap on a crop plants it: one bed of each")
	check(stage_of(S) == &"sprout" and stage_of(T) == &"sprout" and stage_of(P) == &"sprout" and crop_of(spots[4]) == &"", "all four are sprouts; an empty bed grows nothing")
	check(not state.call(&"plant_bed", T, &"tomato") and not state.call(&"plant_bed", T, &"turnip") and crop_of(T) == &"tomato", "a bed is not planted again with its own crop, nor with one there is not")
	await wait(0.5)
	var day1: Image = await screen()
	var sprout_t: Dictionary = tally(day1, T)
	var sprout_p: Dictionary = tally(day1, P)
	var empty_s: Dictionary = tally(bare, S)
	check(tally(day1, S).green > empty_s.green + 20 and sprout_t.green > tally(bare, T).green + 20 and sprout_p.green > tally(bare, P).green + 20, "on the screen: sprouts in each bed where there was bare soil")
	check(tally(day1, S).red < 6 and sprout_t.red < 6 and sprout_p.orange < 6, "and no fruit yet")
	await shot("k2_sprouts")
	# The first morning.
	await next_morning()
	check(bed_state(S) == &"ready" and bed_state(C) == &"ready", "the next morning the strawberries and the carrots are ready")
	check(stage_of(T) == &"mid" and stage_of(P) == &"mid" and bed_state(T) == &"planted", "the tomatoes and pumpkins are half grown, not ready")
	await wait(0.5)
	var day2: Image = await screen()
	check(tally(day2, S).red > 20, "on the screen: red strawberries (%d)" % tally(day2, S).red)
	check(tally(day2, T).green > sprout_t.green + 40 and tally(day2, T).red < 6, "a taller tomato plant with no fruit (%d green from %d)" % [tally(day2, T).green, sprout_t.green])
	check(tally(day2, P).green > sprout_p.green + 20 and tally(day2, P).orange < 6, "more pumpkin vine and no pumpkin (%d green from %d)" % [tally(day2, P).green, sprout_p.green])
	await shot("k3_morning_one")
	bumps = 0
	var carrots: int = state.get(&"carrots")
	await tap_bed(S)
	check(held(&"strawberry") == 3 and bumps == 1 and bed_at(S).get(&"_pop_text") == "+3", "a tap harvests 3 strawberries into the farm pocket, with +3 and a bounce of the bag")
	check(crop_of(S) == &"strawberry" and stage_of(S) == &"sprout" and state.get(&"carrots") == carrots and not row.visible, "the bed is planted with strawberries again; the carrot stock is as it was")
	await tap_bed(C)
	check(state.get(&"carrots") == carrots + 5 and bed_at(C).get(&"_pop_text") == "+5" and crop_of(C) == &"carrot", "carrots still go into their stock, 5 at a time")
	check(state.call(&"slots_used") == 0, "none of it takes a slot in the bag")
	# A growing bed: the row again, its crop ringed; another crop starts over.
	await tap_bed(T)
	check(row.visible and stage_of(T) == &"mid", "a tap on a growing bed opens the row")
	seen = await screen()
	check(has_colour(seen, (tiles[&"tomato"] as Control).get_global_rect(), RING) and not has_colour(seen, (tiles[&"pumpkin"] as Control).get_global_rect(), RING), "on the screen: a ring round the tomato, what it grows, and none round the pumpkin")
	await shot("k4_row_growing")
	await pick(&"tomato")
	check(not row.visible and crop_of(T) == &"tomato" and stage_of(T) == &"mid", "choosing what it grows changes nothing")
	await tap_bed(T)
	await pick(&"pumpkin")
	check(crop_of(T) == &"pumpkin" and stage_of(T) == &"sprout", "choosing another crop plants that, and it starts over")
	await tap_bed(T)
	await pick(&"tomato")
	check(crop_of(T) == &"tomato" and stage_of(T) == &"sprout", "and back to tomatoes, as sprouts again")
	# Moving keeps the crop.
	check(sanc.call(&"try_move", P, spots[5]) == &"ok" and crop_of(spots[5]) == &"pumpkin" and stage_of(spots[5]) == &"mid", "a bed moved keeps its crop and how far along it is")
	check(sanc.call(&"try_move", spots[5], P) == &"ok", "and moved back")
	# The second and third mornings.
	await next_morning()
	check(stage_of(P) == &"mid" and stage_of(T) == &"mid" and bed_state(S) == &"ready", "the second morning: pumpkins still growing, the tomatoes planted yesterday half grown")
	check(not state.call(&"harvest_bed", P) and held(&"pumpkin") == 0, "a pumpkin not ready is not harvested")
	await next_morning()
	check(bed_state(P) == &"ready" and bed_state(T) == &"ready", "the third morning: the pumpkins are ready, and the tomatoes two mornings after they were planted again")
	await wait(0.5)
	var day4: Image = await screen()
	check(tally(day4, T).red > 60, "on the screen: red tomatoes (%d)" % tally(day4, T).red)
	check(tally(day4, P).orange > 60, "and orange pumpkins (%d)" % tally(day4, P).orange)
	await shot("k5_all_ready")
	await tap_bed(T)
	await tap_bed(P)
	check(held(&"tomato") == 4 and held(&"pumpkin") == 2 and bed_at(T).get(&"_pop_text") == "+4" and bed_at(P).get(&"_pop_text") == "+2", "4 tomatoes and 2 pumpkins are harvested")
	check(stage_of(T) == &"sprout" and stage_of(P) == &"sprout", "and both planted again")
	seen = await screen()
	check(tally(seen, T).red < 6 and tally(seen, P).orange < 6, "on the screen the fruit is gone from both")
	# A full pocket.
	(state.get(&"crops") as Dictionary)[&"strawberry"] = 18
	bumps = 0
	await tap_bed(S)
	check(held(&"strawberry") == 18 and bed_state(S) == &"ready" and bed_at(S).get(&"_pop_text") == "Full" and bumps == 0, "3 more than the pocket holds leaves the strawberries in the bed")
	(state.get(&"crops") as Dictionary)[&"strawberry"] = 17
	await tap_bed(S)
	check(held(&"strawberry") == 20 and stage_of(S) == &"sprout", "17 and 3 is 20, the most it holds")
	# The bag's farm pocket.
	seen = await open_bag()
	var card: Control = bag.get(&"_panel")
	check(card.size.y == 470.0 + 142.0 and card.get_global_rect().end.y <= 720.0, "the bag's card has the farm pocket's two rows and is on the screen")
	check(bag.call(&"crop_line", &"strawberry") == "20 of 20" and bag.call(&"crop_line", &"tomato") == "4 of 20" and bag.call(&"crop_line", &"pumpkin") == "2 of 20", "its second row says 20, 4 and 2 of 20")
	var third: float = POCKET_CROPS.size.x / 3.0
	var in_order: bool = true
	var crops_sold: Array[StringName] = [&"strawberry", &"tomato", &"pumpkin"]
	for i: int in 3:
		var part: Rect2 = Rect2(card.global_position + POCKET_CROPS.position + Vector2(i * third, 0), Vector2(third, POCKET_CROPS.size.y))
		for j: int in 3:
			in_order = in_order and has_colour(seen, part, TINT[crops_sold[j]]) == (i == j)
		in_order = in_order and has_colour(seen, part, Color("5a4a42"))
	check(in_order, "on the screen: a strawberry, a tomato and a pumpkin, each in its own third with its count")
	check(state.call(&"slots_used") == 0 and (state.call(&"bag_stacks") as Array).is_empty(), "and the slots are all free")
	await shot("k6_bag")
	bag.call(&"close")
	# Selling.
	state.set(&"eggs", 2)
	state.set(&"purse", 5)
	carrots = state.get(&"carrots")
	check(state.call(&"goods_count") == 28 and state.call(&"goods_value") == 4 + 20 + 8 + 16, "2 eggs, 20 strawberries, 4 tomatoes and 2 pumpkins are 28 goods worth 48")
	store.call(&"open")
	await wait(0.3)
	var sell: BaseButton = store.get(&"sell")
	check(sell.visible and not sell.disabled, "the store has the tile to sell at, with only a bed's plan")
	check(sell.get_global_rect().intersection((store.get(&"_panel") as Control).get_global_rect()) == sell.get_global_rect(), "inside the card")
	seen = await screen()
	check(has_colour(seen, sell.get_global_rect(), TINT[&"tomato"]) and has_colour(seen, sell.get_global_rect(), Color("f3d3a6")), "on the screen: an egg and a tomato on it")
	await shot("k7_store")
	await click(center(sell))
	await wait(0.3)
	check(state.get(&"purse") == 53 and state.call(&"goods_count") == 0 and state.get(&"eggs") == 0, "one tap sells everything for 48 mushrooms (%d)" % state.get(&"purse"))
	check(state.get(&"carrots") == carrots, "the carrots are kept")
	check(sell.visible and sell.disabled, "with nothing left the tile is washed out")
	await click(center(sell))
	await wait(0.2)
	check(state.get(&"purse") == 53, "and a tap on it does nothing")
	store.call(&"close")
	# Older saves.
	(state.get(&"crops") as Dictionary)[&"pumpkin"] = 2
	var kept: Dictionary = (state.call(&"to_save") as Dictionary).duplicate(true)
	check((kept.crops as Dictionary) == {"pumpkin": 2}, "what is in the farm pocket is in the save")
	var older: Dictionary = kept.duplicate(true)
	older.erase("crops")
	for piece: Dictionary in older.placed:
		piece.erase("crop")
	state.call(&"load_save", older)
	check(state.call(&"goods_count") == 0 and crop_of(S) == &"carrot" and crop_of(T) == &"carrot" and crop_of(spots[4]) == &"" and bed_state(spots[4]) == &"empty", "an older save: its planted beds grow carrots, its empty beds are empty, its pocket holds no crops")
	check(state.call(&"plant_bed", spots[4], &"pumpkin") and crop_of(spots[4]) == &"pumpkin", "and it can plant the new crops")
	state.call(&"load_save", kept)
	check(held(&"pumpkin") == 2 and crop_of(S) == &"strawberry" and crop_of(T) == &"tomato" and crop_of(P) == &"pumpkin", "and the game is as it was")
	# What phase 2 finds: strawberries ready, tomatoes half grown, pumpkins just planted.
	await next_morning()
	state.call(&"plant_bed", P, &"carrot")
	state.call(&"plant_bed", P, &"pumpkin")
	(state.get(&"crops") as Dictionary)[&"strawberry"] = 3
	state.set(&"carrots", 35)
	check(bed_state(S) == &"ready" and stage_of(T) == &"mid" and stage_of(P) == &"sprout", "(left for the relaunch: strawberries ready, tomatoes half grown, pumpkins just planted)")
	main.call(&"save_game")
	var saved: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("user://save.json")) as Dictionary).game
	check(int((saved.crops as Dictionary).strawberry) == 3 and int((saved.crops as Dictionary).pumpkin) == 2, "the save file holds the farm pocket")
	print("FAILS %d" % fails)
	quit(fails)
