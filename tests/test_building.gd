extends SceneTree
## Run with: godot --headless -s tests/test_building.gd
## Reaches GameState through the tree, because a -s script cannot name
## autoloads directly.

var _failed: int = 0


func _initialize() -> void:
	# The rules on their own.
	var stock: Dictionary = {&"wood": 3, &"stone": 1}
	_check(BuildRules.can_afford({&"wood": 2}, stock), "can afford what is in stock")
	_check(not BuildRules.can_afford({&"wood": 2, &"stone": 2}, stock), "short of one material is short")
	_check(not BuildRules.can_afford({&"feather": 1}, stock), "a material not in stock is short")
	_check(not BuildRules.pay({&"wood": 4}, stock) and stock[&"wood"] == 3, "a failed payment takes nothing")
	_check(BuildRules.pay({&"wood": 2, &"stone": 1}, stock) and stock[&"wood"] == 1 and stock[&"stone"] == 0, "paying takes the cost")
	BuildRules.refund({&"wood": 2, &"stone": 1}, stock)
	_check(stock[&"wood"] == 3 and stock[&"stone"] == 1, "a refund gives it all back")

	await process_frame
	var state: Node = root.get_node("GameState")
	state.call(&"reset")
	_check(not state.call(&"build", &"fence", Vector2i(3, 11)), "nothing is built from an empty shed")
	for i: int in 5:
		state.call(&"add_item", &"wood")
	for i: int in 2:
		state.call(&"add_item", &"stone")
	state.call(&"stow_bag")
	# Plans: bought once with Heart Tokens, and needed before building.
	_check(not state.call(&"build", &"fence", Vector2i(3, 11)), "nothing is built without its plan")
	_check(not state.call(&"buy_plan", &"fence") and not state.call(&"owns_plan", &"fence"), "no tokens, no plan")
	state.set(&"tokens", 7)
	_check(state.call(&"buy_plan", &"fence") and state.get(&"tokens") == 4, "a fence plan costs 3 tokens")
	_check(not state.call(&"buy_plan", &"fence") and state.get(&"tokens") == 4, "a plan is only bought once")
	_check(not state.call(&"buy_plan", &"lantern") and state.get(&"tokens") == 4, "a plan that costs too much is refused")
	_check(state.call(&"buy_plan", &"path") and state.get(&"tokens") == 1, "a path plan costs 3 tokens")
	_check((state.call(&"owned_buildables") as Array) == [&"fence", &"path"], "the tray lists owned plans in order")
	_check(state.call(&"build", &"fence", Vector2i(3, 11)), "a fence is built from the shed")
	_check(_shed(state, &"wood") == 3, "a fence costs 2 wood")
	_check(not state.call(&"build", &"path", Vector2i(3, 11)), "a taken cell is refused")
	_check(_shed(state, &"stone") == 2, "a refused build costs nothing")
	_check(state.call(&"build", &"path", Vector2i(4, 11)) and _shed(state, &"stone") == 0, "a path costs 2 stone")
	_check(not state.call(&"build", &"path", Vector2i(5, 11)), "no stone left, no path")
	_check(state.call(&"move_built", Vector2i(3, 11), Vector2i(6, 12)) and _shed(state, &"wood") == 3, "moving is free")
	_check(state.call(&"placed_at", Vector2i(6, 12)) >= 0 and state.call(&"placed_at", Vector2i(3, 11)) < 0, "it is where it was moved to")
	_check(not state.call(&"move_built", Vector2i(6, 12), Vector2i(4, 11)), "cannot move onto something else")
	# Through a save and back, by way of JSON.
	var saved: Variant = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	state.call(&"reset")
	_check((state.get(&"placed") as Array).size() == 6 and state.call(&"bed_count") == 6, "a new game has only the six starter beds")
	state.call(&"load_save", saved)
	_check((state.get(&"placed") as Array).size() == 8 and state.call(&"placed_at", Vector2i(6, 12)) >= 0, "what was built survives a save")
	_check(state.call(&"owns_plan", &"fence") and state.call(&"owns_plan", &"path") and not state.call(&"owns_plan", &"lantern"), "plans survive a save")
	# A save from before the shop keeps the plans for what it had built.
	var older: Dictionary = (saved as Dictionary).duplicate(true)
	older.erase("plans")
	(older.placed as Array).pop_back()
	state.call(&"load_save", older)
	_check(state.call(&"owns_plan", &"fence") and not state.call(&"owns_plan", &"path"), "an older save keeps the plans for what stands")
	state.call(&"load_save", saved)
	_check(state.call(&"unbuild", Vector2i(6, 12)) and _shed(state, &"wood") == 5, "taking a fence away gives back its wood")
	_check(state.call(&"unbuild", Vector2i(4, 11)) and _shed(state, &"stone") == 2, "taking a path away gives back its stone")
	_check(not state.call(&"unbuild", Vector2i(4, 11)), "nothing there, nothing to take away")
	# Beds: every bed is room for one animal, and the first pen starts with six.
	state.call(&"reset")
	_check(state.call(&"bed_count") == 6 and state.call(&"room_left") == 10, "six starter beds and four waiting spots: room for ten")
	state.set(&"tokens", 14)
	_check(state.call(&"buy_plan", &"bed") and state.call(&"buy_plan", &"comfy_bed") and state.get(&"tokens") == 0, "bed plans cost 4 and 10")
	var stockpile: Dictionary = state.get(&"shed")
	stockpile[&"wood"] = 6
	stockpile[&"feather"] = 8
	_check(state.call(&"build", &"bed", Vector2i(12, 12)) and state.call(&"room_left") == 11, "a new bed is room for one more")
	_check(_shed(state, &"wood") == 4 and _shed(state, &"feather") == 6, "a bed costs 2 wood and 2 feathers")
	_check(state.call(&"upgrade_bed", Vector2i(12, 12)) and _shed(state, &"wood") == 2 and _shed(state, &"feather") == 2, "making it comfy gives back the plain bed and takes 4 wood and 6 feathers")
	_check(not state.call(&"upgrade_bed", Vector2i(12, 12)), "a comfy bed cannot be made comfy again")
	_check(not state.call(&"upgrade_bed", Vector2i(3, 2)) and _shed(state, &"wood") == 2 and _shed(state, &"feather") == 2, "short of materials, an upgrade changes nothing")
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", "bunny"))
	var record: Dictionary = (state.get(&"animals") as Dictionary)[uid]
	record.bed = [12, 12]
	_check(state.call(&"sleeper_at", Vector2i(12, 12)) == uid, "the bed knows who sleeps in it")
	_check(not state.call(&"unbuild", Vector2i(12, 12)), "a bed with someone in it cannot be taken away")
	_check(state.call(&"move_built", Vector2i(12, 12), Vector2i(13, 12)) and state.call(&"bed_of", record) == Vector2i(13, 12), "moving a bed takes its sleeper along")
	record.status = "adopted"
	_check(state.call(&"unbuild", Vector2i(13, 12)), "once the sleeper has a home the bed can go")
	# An older save, from before beds were things: it gains the starter beds.
	var old_save: Dictionary = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	old_save.erase("starter_beds")
	old_save.placed = [{"id": "fence", "x": 12, "y": 12}]
	state.call(&"load_save", old_save)
	_check(state.call(&"bed_count") == 6 and (state.get(&"placed") as Array).size() == 7, "an older save gains the six starter beds")
	var again: Variant = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	state.call(&"load_save", again)
	_check(state.call(&"bed_count") == 6 and (state.get(&"placed") as Array).size() == 7, "and they are not added twice")
	# Pens: the sanctuary starts with one big pen; more are built from plans.
	state.call(&"reset")
	var pen_list: Array = state.get(&"pens")
	_check(pen_list.size() == 1 and pen_list[0].id == "pen_big", "a new game has the first pen")
	_check(state.call(&"pen_at", Vector2i(2, 2)) == 0 and state.call(&"pen_at", Vector2i(8, 5)) == 0, "the first pen covers 7 by 4 cells")
	_check(state.call(&"pen_at", Vector2i(9, 5)) < 0 and state.call(&"pen_at", Vector2i(8, 6)) < 0, "and no more")
	_check(not state.call(&"build_pen", &"pen_small", Vector2i(12, 11)), "no pen without its plan")
	state.set(&"tokens", 8)
	_check(state.call(&"buy_plan", &"pen_small") and state.get(&"tokens") == 0, "the small pen plan costs 8")
	_check(not state.call(&"build_pen", &"pen_small", Vector2i(12, 11)), "no pen from an empty shed")
	(state.get(&"shed") as Dictionary)[&"wood"] = 7
	(state.get(&"shed") as Dictionary)[&"stone"] = 2
	_check(state.call(&"build_pen", &"pen_small", Vector2i(12, 11)) and _shed(state, &"wood") == 1 and _shed(state, &"stone") == 0, "a small pen costs 6 wood and 2 stone")
	_check(state.call(&"pen_at", Vector2i(15, 13)) == 1 and state.call(&"pen_at", Vector2i(16, 13)) < 0, "a small pen covers 4 by 3 cells")
	state.call(&"move_pen", 1, Vector2i(0, 11))
	_check(state.call(&"pen_at", Vector2i(3, 13)) == 1 and state.call(&"pen_at", Vector2i(12, 11)) < 0 and _shed(state, &"wood") == 1, "moving a pen is free")
	var with_pens: Variant = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	state.call(&"load_save", with_pens)
	_check((state.get(&"pens") as Array).size() == 2 and state.call(&"pen_at", Vector2i(3, 13)) == 1, "pens survive a save, and the first is not added twice")
	state.call(&"unbuild_pen", 1)
	_check((state.get(&"pens") as Array).size() == 1 and _shed(state, &"wood") == 7 and _shed(state, &"stone") == 2, "taking a pen away gives back its materials")
	(with_pens as Dictionary).erase("pens")
	state.call(&"load_save", with_pens)
	_check((state.get(&"pens") as Array).size() == 1 and state.call(&"pen_at", Vector2i(2, 2)) == 0, "a save from before pens gains the first pen")
	# Land: the sanctuary starts with one area and can buy two fields.
	state.call(&"reset")
	_check(state.call(&"on_land", Vector2i(0, 0)) and state.call(&"on_land", Vector2i(19, 14)), "the starting land is 20 by 15")
	_check(not state.call(&"on_land", Vector2i(5, -1)) and not state.call(&"on_land", Vector2i(5, 15)) and not state.call(&"on_land", Vector2i(20, 5)), "and nothing beyond it")
	_check(state.call(&"land_price") == 20 and state.call(&"land_for_sale") == Rect2i(0, -8, 20, 8), "the north field is for sale first, for 20")
	state.set(&"tokens", 19)
	_check(not state.call(&"buy_land") and state.get(&"land") == 0 and state.get(&"tokens") == 19, "19 tokens do not buy it")
	state.set(&"tokens", 65)
	_check(state.call(&"buy_land") and state.get(&"tokens") == 45, "20 tokens do")
	_check(state.call(&"on_land", Vector2i(5, -8)) and not state.call(&"on_land", Vector2i(5, -9)) and not state.call(&"on_land", Vector2i(5, 15)), "the north field is now land; the south is not")
	_check(state.call(&"land_bounds") == Rect2i(0, -8, 20, 23), "the bounds grow to cover it")
	_check(state.call(&"land_price") == 40 and state.call(&"buy_land") and state.get(&"tokens") == 5, "the south field costs 40")
	_check(state.call(&"on_land", Vector2i(5, 22)) and not state.call(&"on_land", Vector2i(5, 23)), "the south field is 8 deep")
	_check(state.call(&"land_price") == -1 and not state.call(&"buy_land") and state.get(&"tokens") == 5, "then there is no more to buy")
	var with_land: Variant = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	state.call(&"reset")
	_check(state.get(&"land") == 0, "a new game owns only the starting land")
	state.call(&"load_save", with_land)
	_check(state.get(&"land") == 2 and state.call(&"on_land", Vector2i(5, 22)), "land survives a save")
	# A found plan: never bought, picked up once, then built like any other.
	state.call(&"reset")
	state.set(&"tokens", 50)
	_check(not state.call(&"buy_plan", &"duck_pond") and state.get(&"tokens") == 50, "the duck pond plan cannot be bought")
	_check(not state.call(&"build", &"duck_pond", Vector2i(12, 12)), "nor built before it is found")
	_check(state.call(&"find_plan", &"duck_pond") and state.call(&"owns_plan", &"duck_pond") and state.get(&"tokens") == 50, "finding it gives the plan for nothing")
	_check(not state.call(&"find_plan", &"duck_pond"), "it is only found once")
	(state.get(&"shed") as Dictionary)[&"stone"] = 8
	(state.get(&"shed") as Dictionary)[&"feather"] = 2
	_check(state.call(&"build", &"duck_pond", Vector2i(12, 12)) and _shed(state, &"stone") == 0 and _shed(state, &"feather") == 0, "a duck pond costs 8 stone and 2 feathers")
	var found: Variant = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	state.call(&"load_save", found)
	_check(state.call(&"owns_plan", &"duck_pond") and state.call(&"placed_at", Vector2i(12, 12)) >= 0, "the found plan and the pond survive a save")
	print("test_building: %s" % ("FAILED %d" % _failed if _failed > 0 else "all passed"))
	quit(1 if _failed > 0 else 0)


func _shed(state: Node, item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAIL: %s" % what)
