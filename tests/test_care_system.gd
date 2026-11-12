extends SceneTree
## Run with: godot --headless -s tests/test_care_system.gd

var _failed: int = 0


func _initialize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	var record: Dictionary = {"uid": "bunny_1", "status": "healing", "care_days_done": 0}
	CareSystem.start_care(record, 100.0, rng)
	_check(record.needs_today.is_empty() and record.met_today == 0, "starts with no need open")
	_check(record.next_need_at > 100.0 and record.next_need_at <= 106.0, "first need comes within seconds")
	_check(not CareSystem.update(record, 101.0, rng), "no need before its time")
	_check(CareSystem.update(record, 107.0, rng) and record.needs_today.size() == 1, "one need opens when due")
	_check(not CareSystem.update(record, 500.0, rng), "needs never pile up")

	# Meeting needs: each wait is longer than the last, and never the same need twice running.
	var now: float = 107.0
	var last_wait: float = 0.0
	for i: int in 5:
		var need: String = record.needs_today[0]
		CareSystem.clear_need(record, need, now)
		var wait: float = record.next_need_at - now
		_check(wait > last_wait, "wait grows after need %d" % (i + 1))
		last_wait = wait
		now = record.next_need_at
		CareSystem.update(record, now, rng)
		_check(record.needs_today[0] != need, "a different need follows")
	_check(CareSystem.is_cared_for(record), "three or more needs met is a care day")

	var day_one_first_wait: float = CareSystem.BASE_INTERVAL
	var first: Dictionary = CareSystem.end_day(record, 2, now, rng)
	_check(first.advanced and record.care_days_done == 1 and not first.ready, "a care day advances")
	_check(record.met_today == 0 and record.needs_today.is_empty(), "morning starts fresh")
	CareSystem.update(record, now + 10.0, rng)
	CareSystem.clear_need(record, record.needs_today[0], now + 10.0)
	_check(record.next_need_at - (now + 10.0) > day_one_first_wait, "a settled animal waits longer")

	# Where an animal sleeps sets how many needs make a care day.
	_check(CareSystem.target_for(false, false, false) == 5, "no bed: five needs")
	_check(CareSystem.target_for(true, false, false) == 4, "a bed outside a pen: four")
	_check(CareSystem.target_for(true, true, false) == 3, "a bed in a pen: three")
	_check(CareSystem.target_for(true, false, true) == 3 and CareSystem.target_for(true, true, true) == 2, "a comfy bed takes one off")
	var waiting: Dictionary = {"uid": "kitten_9", "status": "healing", "care_days_done": 0, "care_target": 5}
	CareSystem.start_care(waiting, 0.0, rng)
	waiting.met_today = 4
	_check(not CareSystem.is_cared_for(waiting), "four of five is not yet a care day")
	waiting.met_today = 5
	_check(CareSystem.is_cared_for(waiting), "five of five is")
	_check(CareSystem.daily_target({}) == 3, "a record with no target asks for three")

	# A day that falls short does not count, and costs nothing.
	var short: Dictionary = CareSystem.end_day(record, 2, now + 50.0, rng)
	_check(not short.advanced and record.care_days_done == 1, "one need met is not a care day")

	record.met_today = CareSystem.DAILY_TARGET
	var second: Dictionary = CareSystem.end_day(record, 2, now + 60.0, rng)
	_check(second.ready and record.status == "ready", "enough care days makes it ready")
	_check(not CareSystem.update(record, now + 9999.0, rng), "a ready animal has no needs")
	var after: Dictionary = CareSystem.end_day(record, 2, now + 70.0, rng)
	_check(not after.advanced and record.care_days_done == 2, "a ready animal does not change")

	print("care system tests: %s" % ("FAILED" if _failed > 0 else "passed"))
	quit(_failed)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failed += 1
		printerr("FAIL: " + label)
