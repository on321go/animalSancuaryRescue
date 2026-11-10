extends SceneTree
## Run with: godot --headless -s tests/test_care_system.gd

var _failed: int = 0


func _initialize() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 1
	for i: int in 50:
		var needs: Array = CareSystem.roll_needs(rng)
		_check(needs.size() >= 1 and needs.size() <= 2, "one or two needs")
		_check(needs.size() == 1 or needs[0] != needs[1], "needs are different")

	var record: Dictionary = {
		"uid": "bunny_1", "status": "healing", "care_days_done": 0, "needs_today": ["hungry"],
	}
	var missed: Dictionary = CareSystem.end_day(record, 2, rng)
	_check(not missed.advanced and record.care_days_done == 0, "a missed day does not advance")
	_check(record.status == "healing" and not record.needs_today.is_empty(), "a missed day rolls new needs")

	for need: String in record.needs_today.duplicate():
		CareSystem.clear_need(record, need)
	var first: Dictionary = CareSystem.end_day(record, 2, rng)
	_check(first.advanced and record.care_days_done == 1 and not first.ready, "a care day advances")
	_check(is_equal_approx(CareSystem.progress(record, 2), 0.5), "progress is half way")

	record.needs_today = []
	var second: Dictionary = CareSystem.end_day(record, 2, rng)
	_check(second.ready and record.status == "ready", "enough care days makes it ready")
	_check(record.needs_today.is_empty(), "a ready animal has no needs")

	var after: Dictionary = CareSystem.end_day(record, 2, rng)
	_check(not after.advanced and record.care_days_done == 2, "a ready animal does not change")

	print("care system tests: %s" % ("FAILED" if _failed > 0 else "passed"))
	quit(_failed)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failed += 1
		printerr("FAIL: " + label)
