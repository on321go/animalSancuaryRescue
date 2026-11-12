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
	_check((state.get(&"placed") as Array).is_empty(), "a new game has nothing built")
	state.call(&"load_save", saved)
	_check((state.get(&"placed") as Array).size() == 2 and state.call(&"placed_at", Vector2i(6, 12)) >= 0, "what was built survives a save")
	_check(state.call(&"unbuild", Vector2i(6, 12)) and _shed(state, &"wood") == 5, "taking a fence away gives back its wood")
	_check(state.call(&"unbuild", Vector2i(4, 11)) and _shed(state, &"stone") == 2, "taking a path away gives back its stone")
	_check(not state.call(&"unbuild", Vector2i(4, 11)), "nothing there, nothing to take away")
	print("test_building: %s" % ("FAILED %d" % _failed if _failed > 0 else "all passed"))
	quit(1 if _failed > 0 else 0)


func _shed(state: Node, item: StringName) -> int:
	return (state.get(&"shed") as Dictionary).get(item, 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("  FAIL: %s" % what)
