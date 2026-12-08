extends SceneTree
## Townsfolk's wishes: every kind of animal in data/species is in the list
## wishes pick from; a new wish that names a kind can name any of them, a
## townsperson's own favourites more often, and a kind nobody on the board
## asks for more often still, so a morning's board shows a spread; some
## wishes still name no kind; a wish stays until it is met. The notice
## board's card lists only the townsfolk who are still looking. No phase 2.
var out: String = OS.get_environment("SHOTS")
var fails: int = 0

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

func find_script(node: Node, cls: String) -> Node:
	var sc: Script = node.get_script()
	if sc and sc.get_global_name() == cls:
		return node
	for c: Node in node.get_children():
		var r: Node = find_script(c, cls)
		if r: return r
	return null

func _run() -> void:
	await process_frame
	var state: Node = root.get_node("GameState")
	var events: Node = root.get_node("Events")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await wait(1.0)
	var requests: Dictionary = state.get(&"requests")
	var ids: Array = state.get_script().get_script_constant_map().ADOPTER_IDS
	var kinds: Array = state.get_script().get_script_constant_map().SPECIES_IDS
	# The list is every kind there is.
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at("res://data/species"):
		if file.ends_with(".tres"):
			files.append(file.trim_suffix(".tres"))
	var listed: bool = files.size() == kinds.size()
	for file: String in files:
		listed = listed and kinds.has(file)
	check(listed and kinds.size() >= 6, "every kind of animal in data/species is in the list wishes pick from (%d)" % kinds.size())
	# What counts for how much.
	requests.clear()
	var alone: Dictionary = state.call(&"wish_kinds", "baker")
	check(alone.size() == kinds.size() and alone["kitten"] == alone["fox"] * 2.0 and alone["bunny"] == alone["kitten"], "with an empty board the baker may wish for any kind, a favourite (kitten, bunny) twice as readily")
	requests["gardener"] = {"wishes": [{"axis": "species", "value": "kitten"}], "posted_day": 1}
	var beside: Dictionary = state.call(&"wish_kinds", "baker")
	check(beside["bunny"] == beside["kitten"] * 4.0 and beside["fox"] == beside["kitten"] * 2.0, "a kind somebody else is asking for counts a quarter as much")
	requests["baker"] = {"wishes": [{"axis": "species", "value": "fox"}], "posted_day": 1}
	check((state.call(&"wish_kinds", "baker") as Dictionary)["fox"] == beside["fox"], "a townsperson's own old wish does not count against a kind")
	# Many first mornings: who asks for what.
	var seen: Dictionary = {}
	for kind: String in kinds:
		seen[kind] = 0
	var by_person: Dictionary = {}
	var named: int = 0
	var traits_only: int = 0
	var spread: float = 0.0
	var boards: int = 400
	for i: int in boards:
		requests.clear()
		state.call(&"refresh_requests")
		var on_board: Dictionary = {}
		var naming: int = 0
		for id: String in ids:
			var kind: String = ""
			for wish: Dictionary in requests[id].wishes:
				if wish.axis == "species":
					kind = wish.value
			if kind == "":
				traits_only += 1
				continue
			named += 1
			naming += 1
			seen[kind] += 1
			on_board[kind] = true
			if not by_person.has(id):
				by_person[id] = {}
			by_person[id][kind] = true
		if naming > 0:
			spread += float(on_board.size()) / float(mini(naming, kinds.size()))
	var least: int = named
	var most: int = 0
	for kind: String in kinds:
		least = mini(least, seen[kind])
		most = maxi(most, seen[kind])
	check(least * 2 > most and least > 0, "over %d mornings every kind is wished for, the rarest more than half as often as the commonest (%s)" % [boards, str(seen)])
	check(spread / boards > 0.85, "a morning's board names nearly as many different kinds as it could (%.2f)" % (spread / boards))
	var everyone: bool = by_person.size() == ids.size()
	for id: String in by_person:
		everyone = everyone and (by_person[id] as Dictionary).size() == kinds.size()
	check(everyone, "every townsperson wished for every kind at some time")
	check(traits_only > boards and named > boards * 3, "some wishes still name no kind (%d of %d)" % [traits_only, traits_only + named])
	# A wish stays until it is met.
	requests.clear()
	state.call(&"refresh_requests")
	var before: String = var_to_str(requests["baker"].wishes) + var_to_str(requests["fisher"].wishes)
	requests.erase("teacher")
	state.call(&"refresh_requests")
	check(requests.has("teacher") and var_to_str(requests["baker"].wishes) + var_to_str(requests["fisher"].wishes) == before, "next morning only the townsperson without a wish gets a new one")
	# The board's card: only who is still looking.
	for c: Node in main.get_node("HUD").get_children():
		var sc: Script = c.get_script()
		if sc and sc.get_global_name() == "TitleCard":
			c.queue_free()
	var card: Control = find_script(main, "RequestCard")
	events.emit_signal(&"board_requested")
	await wait(0.4)
	check(card.visible and (card.get(&"_adopter_ids") as Array).size() == 8, "with eight wishes the board's card shows all eight townsfolk")
	await shot("w1_eight")
	card.call(&"_close")
	var uid: String = state.call(&"add_rescued", state.call(&"species_by_id", "kitten"))
	(state.get(&"animals") as Dictionary)[uid].status = "ready"
	check(not (state.call(&"adopt", uid, "keeper") as Dictionary).is_empty() and not requests.has("keeper"), "the keeper's wish is met")
	requests.erase("fisher")
	requests.erase("baker")
	events.emit_signal(&"board_requested")
	await wait(0.4)
	var shown: Array = card.get(&"_adopter_ids")
	check(card.visible and shown.size() == 5 and not shown.has("keeper") and not shown.has("fisher") and not shown.has("baker") and shown.has("gardener"), "then the card shows only the five still looking, without the keeper")
	await shot("w2_five")
	card.call(&"_close")
	for id: String in ids:
		requests.erase(id)
	events.emit_signal(&"board_requested")
	await wait(0.4)
	check(card.visible and (card.get(&"_adopter_ids") as Array).is_empty(), "with every wish met the card opens with nobody on it")
	await shot("w3_none")
	card.call(&"_close")
	print("FAILS %d" % fails)
	quit(fails)
