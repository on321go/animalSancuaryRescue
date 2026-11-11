extends SceneTree
## Run with: godot --headless -s tests/test_trust_encounter.gd

var _failed: int = 0


func _initialize() -> void:
	var shy: TrustEncounter = TrustEncounter.new(SpeciesData.Temperament.SHY)
	_check(shy.preferred == TrustEncounter.Action.WAIT, "shy animals prefer waiting")
	_check(shy.apply(TrustEncounter.Action.WAIT) == TrustEncounter.Reaction.LOVED, "preferred is loved")
	shy.apply(TrustEncounter.Action.WAIT)
	shy.apply(TrustEncounter.Action.WAIT)
	_check(not shy.is_full(), "three preferred actions are not enough")
	shy.apply(TrustEncounter.Action.WAIT)
	_check(shy.is_full(), "four preferred actions fill the meter")
	shy = TrustEncounter.new(SpeciesData.Temperament.SHY)
	shy.apply(TrustEncounter.Action.TREAT)
	_check(shy.apply(TrustEncounter.Action.TREAT) == TrustEncounter.Reaction.LIKED, "food is never refused")

	shy = TrustEncounter.new(SpeciesData.Temperament.SHY)
	_check(shy.apply(TrustEncounter.Action.BERRY) == TrustEncounter.Reaction.LOVED, "a berry is loved")
	_check(shy.apply(TrustEncounter.Action.BERRY) == TrustEncounter.Reaction.LOVED, "a second berry is still loved")
	_check(is_equal_approx(shy.trust, TrustEncounter.GAIN_LOVED * 2.0), "berries give the loved gain")
	_check(TrustEncounter.is_food(TrustEncounter.Action.BERRY), "a berry is food")
	_check(not TrustEncounter.is_food(TrustEncounter.Action.HUM), "humming is not food")

	var playful: TrustEncounter = TrustEncounter.new(SpeciesData.Temperament.PLAYFUL)
	_check(playful.apply(TrustEncounter.Action.WAIT) == TrustEncounter.Reaction.LIKED, "other action is liked")
	_check(playful.apply(TrustEncounter.Action.WAIT) == TrustEncounter.Reaction.UNSURE, "repeating it is unsure")
	_check(playful.trust > TrustEncounter.GAIN_LIKED, "unsure still raises trust")

	# The worst possible play still finishes: trust never drops or stalls.
	var worst: TrustEncounter = TrustEncounter.new(SpeciesData.Temperament.CALM)
	var presses: int = 0
	var before: float = 0.0
	while not worst.is_full() and presses < 100:
		worst.apply(TrustEncounter.Action.HUM)
		_check(worst.trust > before, "trust rises on every press")
		before = worst.trust
		presses += 1
	_check(worst.is_full() and presses <= 16, "worst play fills within 16 presses")

	print("trust encounter tests: %s" % ("FAILED" if _failed > 0 else "passed"))
	quit(_failed)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failed += 1
		printerr("FAIL: " + label)
