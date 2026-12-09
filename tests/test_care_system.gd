extends SceneTree
## Run with: godot --headless -s tests/test_care_system.gd

var _failed: int = 0


func _initialize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var record: Dictionary = {"uid": "bunny_1", "status": "healing", "care_days_done": 0}
	CareSystem.start_care(record, 100.0, rng)
	_check(record.needs_today.is_empty() and record.met_today == 0, "starts with no need open")
	_check(not CareSystem.is_mending(record), "and not mending")
	_check(record.next_need_at > 100.0 and record.next_need_at <= 106.0, "first need comes within seconds")
	_check(not CareSystem.update(record, 101.0, rng), "no need before its time")
	_check(CareSystem.update(record, 107.0, rng) and record.needs_today.size() == 1, "one need opens when due")
	_check(not CareSystem.update(record, 500.0, rng), "needs never pile up")

	# The care round: each wait is longer than the last, never the same need twice running.
	var now: float = 107.0
	var last_wait: float = 0.0
	for i: int in 2:
		var need: String = record.needs_today[0]
		CareSystem.clear_need(record, need, now)
		var wait: float = record.next_need_at - now
		_check(wait > last_wait, "wait grows after need %d" % (i + 1))
		last_wait = wait
		_check(not CareSystem.is_mending(record), "not mending with the round part done")
		now = record.next_need_at
		CareSystem.update(record, now, rng)
		_check(record.needs_today[0] != need, "a different need follows")

	# A night changes nothing: nothing advances without the round, however long it waits.
	var idle: Dictionary = CareSystem.advance(record, 2, now + 5000.0, rng)
	_check(not idle.advanced and record.met_today == 2 and record.care_days_done == 0, "a round part done is kept and nothing moves on")

	# The third need ends the round and the animal mends.
	CareSystem.clear_need(record, record.needs_today[0], now)
	_check(CareSystem.is_cared_for(record) and CareSystem.is_mending(record), "three needs met ends the round and mending starts")
	_check(is_equal_approx(record.mend_until, now + CareSystem.MEND_SECONDS), "the wait is MEND_SECONDS from then")
	_check(not CareSystem.update(record, now + 200.0, rng) and record.needs_today.is_empty(), "no needs while it mends")
	_check(is_equal_approx(CareSystem.mend_progress(record, now + CareSystem.MEND_SECONDS / 2.0), 0.5), "half way through at half the wait")
	var early: Dictionary = CareSystem.advance(record, 2, now + CareSystem.MEND_SECONDS - 1.0, rng)
	_check(not early.advanced and record.care_days_done == 0, "not before the wait is over")
	now += CareSystem.MEND_SECONDS
	var first: Dictionary = CareSystem.advance(record, 2, now, rng)
	_check(first.advanced and record.care_days_done == 1 and not first.ready, "the stage ends when the wait is over")
	_check(record.met_today == 0 and record.needs_today.is_empty() and not CareSystem.is_mending(record), "the next round starts fresh")
	_check(CareSystem.mend_progress(record, now) == 0.0, "no mending progress outside a wait")
	var day_one_first_wait: float = CareSystem.BASE_INTERVAL
	CareSystem.update(record, now + 10.0, rng)
	CareSystem.clear_need(record, record.needs_today[0], now + 10.0)
	_check(record.next_need_at - (now + 10.0) > day_one_first_wait, "a settled animal waits longer")

	# Where an animal sleeps sets how many needs make a round.
	_check(CareSystem.target_for(false, false, false) == 5, "no bed: five needs")
	_check(CareSystem.target_for(true, false, false) == 4, "a bed outside a pen: four")
	_check(CareSystem.target_for(true, true, false) == 3, "a bed in a pen: three")
	_check(CareSystem.target_for(true, false, true) == 3 and CareSystem.target_for(true, true, true) == 2, "a comfy bed takes one off")
	var waiting: Dictionary = {"uid": "kitten_9", "status": "healing", "care_days_done": 0, "care_target": 5}
	CareSystem.start_care(waiting, 0.0, rng)
	waiting.met_today = 4
	_check(not CareSystem.is_cared_for(waiting), "four of five is not yet a round")
	waiting.met_today = 5
	_check(CareSystem.is_cared_for(waiting), "five of five is")
	_check(CareSystem.daily_target({}) == 3, "a record with no target asks for three")

	# A round found done with no wait running (an older save, a bed moved): the wait starts, full.
	var old: Dictionary = {"uid": "owl_3", "status": "healing", "care_days_done": 1, "needs_today": [], "met_today": 3, "last_need": "hungry", "next_need_at": 50.0}
	var found: Dictionary = CareSystem.advance(old, 3, 1000.0, rng)
	_check(not found.advanced and is_equal_approx(old.mend_until, 1000.0 + CareSystem.MEND_SECONDS) and old.care_days_done == 1, "an older save's finished round starts a full wait")

	# The last stage makes it ready.
	record.met_today = CareSystem.DAILY_TARGET
	record.needs_today = []
	CareSystem.advance(record, 2, now + 60.0, rng)
	var second: Dictionary = CareSystem.advance(record, 2, now + 60.0 + CareSystem.MEND_SECONDS, rng)
	_check(second.advanced and second.ready and record.status == "ready", "enough stages makes it ready")
	_check(not CareSystem.update(record, now + 9999.0, rng), "a ready animal has no needs")
	var after: Dictionary = CareSystem.advance(record, 2, now + 99999.0, rng)
	_check(not after.advanced and record.care_days_done == 2, "a ready animal does not change")

	print("care system tests: %s" % ("FAILED" if _failed > 0 else "passed"))
	quit(_failed)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failed += 1
		printerr("FAIL: " + label)
