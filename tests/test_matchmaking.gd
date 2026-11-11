extends SceneTree
## Run with: godot --headless -s tests/test_matchmaking.gd

var _failed: int = 0


func _initialize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42

	var traits: Dictionary = Matchmaking.roll_traits(rng)
	_check(traits.size() == Matchmaking.AXES.size(), "one trait per axis")
	for axis: String in Matchmaking.AXES:
		_check(Matchmaking.VALUES[axis].has(traits[axis]), "trait value belongs to its axis")
	_check(Matchmaking.roll_revealed(rng).size() == 1, "one trait is known at rescue")

	var cat: Dictionary = {
		"species_id": "kitten",
		"traits": {"energy": "calm", "social": "cuddly"},
		"revealed": ["energy"],
	}
	var calm: Dictionary = {"axis": "energy", "value": "calm"}
	var zoomy: Dictionary = {"axis": "energy", "value": "zoomy"}
	var cuddly: Dictionary = {"axis": "social", "value": "cuddly"}
	var shy: Dictionary = {"axis": "social", "value": "shy"}
	var kitten: Dictionary = {"axis": "species", "value": "kitten"}
	var bunny: Dictionary = {"axis": "species", "value": "bunny"}

	var perfect: Dictionary = Matchmaking.grade(cat, [calm, kitten])
	_check(perfect.grade == Matchmaking.Grade.PERFECT, "every wish met is Perfect")
	_check(perfect.tokens == 12, "Perfect pays 12")
	_check(perfect.surprises.is_empty(), "known traits are no surprise")

	var great: Dictionary = Matchmaking.grade(cat, [calm, bunny])
	_check(great.grade == Matchmaking.Grade.GREAT, "half the wishes met is Great")
	_check(great.tokens == 8, "Great pays 8")
	_check(Matchmaking.grade(cat, [calm, kitten, shy]).grade == Matchmaking.Grade.GREAT, "two of three is Great")

	var good: Dictionary = Matchmaking.grade(cat, [zoomy, bunny, shy])
	_check(good.grade == Matchmaking.Grade.GOOD, "no wishes met is still Good")
	_check(good.tokens == 5, "Good pays 5")
	_check(Matchmaking.grade(cat, [calm, bunny, shy]).grade == Matchmaking.Grade.GOOD, "one of three is Good")
	_check(Matchmaking.grade(cat, [zoomy]).grade == Matchmaking.Grade.GOOD, "a single missed wish is Good")

	var surprise: Dictionary = Matchmaking.grade(cat, [cuddly])
	_check(surprise.grade == Matchmaking.Grade.PERFECT, "a hidden trait still counts")
	_check(surprise.surprises == ["social"], "a hidden match is a surprise")
	_check(not Matchmaking.is_known(cat, "social"), "grading does not reveal anything itself")

	var pool: Array[String] = ["energy:calm", "energy:zoomy", "social:shy", "species:bunny"]
	var seen_counts: Dictionary = {}
	for i: int in 300:
		var wishes: Array[Dictionary] = Matchmaking.roll_wishes(pool, rng)
		seen_counts[wishes.size()] = true
		var axes: Dictionary = {}
		for wish: Dictionary in wishes:
			_check_quiet(not axes.has(wish.axis), "never two wishes on one axis")
			axes[wish.axis] = true
			_check_quiet(pool.has("%s:%s" % [wish.axis, wish.value]), "wishes come from the pool")
	_check(seen_counts.has(1) and seen_counts.has(2) and seen_counts.has(3), "requests have 1 to 3 wishes")
	_check(seen_counts.size() == 3, "never none, never more than 3")
	var one_axis: Array[String] = ["energy:calm", "energy:zoomy"]
	for i: int in 50:
		_check_quiet(Matchmaking.roll_wishes(one_axis, rng).size() == 1, "a one-axis pool gives one wish")

	print("matchmaking tests: %s" % ("passed" if _failed == 0 else "%d FAILED" % _failed))
	quit(_failed)


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failed += 1
		printerr("FAILED: " + what)


func _check_quiet(condition: bool, what: String) -> void:
	_check(condition, what)
