extends SceneTree
## Run with: godot --headless -s tests/test_shed.gd
## Reaches GameState through the tree, because a -s script cannot name
## autoloads directly.

var _failed: int = 0


func _initialize() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	state.call(&"reset")
	for i: int in 12:
		state.call(&"add_item", &"wood")
	for i: int in 3:
		state.call(&"add_item", &"feather")
	for i: int in 2:
		state.call(&"add_item", &"berry")
	var moved: Dictionary = state.call(&"stow_bag")
	_check(moved.get(&"wood", 0) == 12 and moved.get(&"feather", 0) == 3 and moved.size() == 2, "reports what went in")
	_check(state.call(&"item_count", &"wood") == 0 and state.call(&"item_count", &"feather") == 0, "materials leave the bag")
	_check(state.call(&"item_count", &"berry") == 2 and state.call(&"slots_used") == 1, "berries stay in the bag")
	var shed: Dictionary = state.get(&"shed")
	_check(shed.get(&"wood", 0) == 12 and shed.get(&"feather", 0) == 3, "the shed holds them")
	_check((state.call(&"stow_bag") as Dictionary).is_empty(), "an empty bag adds nothing")
	state.call(&"add_item", &"wood")
	state.call(&"stow_bag")
	_check((state.get(&"shed") as Dictionary).get(&"wood", 0) == 13, "the shed adds up, past a bag stack")
	# Through a save and back, by way of JSON.
	var saved: Variant = JSON.parse_string(JSON.stringify(state.call(&"to_save")))
	state.call(&"reset")
	_check((state.get(&"shed") as Dictionary).is_empty(), "a new game empties the shed")
	state.call(&"load_save", saved)
	shed = state.get(&"shed")
	_check(shed.get(&"wood", 0) == 13 and shed.get(&"feather", 0) == 3, "the shed survives a save")
	# A save from before the shed existed still loads.
	(saved as Dictionary).erase("shed")
	state.call(&"load_save", saved)
	_check((state.get(&"shed") as Dictionary).is_empty(), "an older save loads with an empty shed")
	print("test_shed: %s" % ("FAILED %d" % _failed if _failed > 0 else "all passed"))
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAIL: %s" % what)
