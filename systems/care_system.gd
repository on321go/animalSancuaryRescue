class_name CareSystem
extends RefCounted
## Rules for healing at the sanctuary. Pure logic on animal records: no nodes.
##
## Healing goes in stages (a species' `care_days`). A stage is a care round,
## then a mending wait. In the round the animal has one need at a time.
## Meeting it starts a timer to the next one; the timer grows with every need
## met in the round and with every stage behind it, so a newcomer wants
## attention often and a settled animal only now and then. Meeting
## DAILY_TARGET needs ends the round and the animal mends for MEND_SECONDS,
## asking for nothing. Then the stage is done: the next round begins, or the
## animal is ready for a home. Sleeping a night changes none of this.
##
## Nothing is ever lost: an unmet need just waits, needs never pile up, and a
## round part done is kept for as long as it takes.
##
## Times are GameState.play_seconds, which only moves while the game is open.

## Needs the game can currently resolve. "hurt" joins this list when the
## Bandage mini-game exists.
const NEEDS_AVAILABLE: Array[String] = ["hungry", "lonely", "dirty"]
## Needs to meet in a stage's care round.
const DAILY_TARGET: int = 3
## Needs for a care round by where the animal sleeps. DAILY_TARGET is a bed in
## a pen; a bed outside a pen and no bed at all ask for more. A comfy bed
## takes COMFY_BONUS off.
const TARGET_BED: int = 4
const TARGET_NO_BED: int = 5
const COMFY_BONUS: int = 1
## Seconds to the next need after the first one of the day is met.
const BASE_INTERVAL: float = 16.0
## Each need met that day multiplies the wait by this.
const MET_GROWTH: float = 1.6
## Each care day completed adds this share of the wait again.
const SETTLED_GROWTH: float = 0.5
const MAX_INTERVAL: float = 180.0
## A newcomer, or any animal in the morning, asks for something this soon.
const FIRST_NEED_MIN: float = 2.0
const FIRST_NEED_MAX: float = 6.0
## Seconds of play an animal mends for once its care round is done.
const MEND_SECONDS: float = 240.0


## Give a fresh record its care fields. Called when an animal is rescued.
static func start_care(record: Dictionary, now: float, rng: RandomNumberGenerator) -> void:
	record.needs_today = []
	record.met_today = 0
	record.last_need = ""
	record.next_need_at = now + rng.randf_range(FIRST_NEED_MIN, FIRST_NEED_MAX)
	record.mend_until = 0.0


## Seconds from meeting a need to the next one appearing.
static func interval(record: Dictionary) -> float:
	var seconds: float = (
		BASE_INTERVAL
		* pow(MET_GROWTH, maxi(record.met_today - 1, 0))
		* (1.0 + SETTLED_GROWTH * record.care_days_done)
	)
	return minf(seconds, MAX_INTERVAL)


## Open the next need if its time has come. Returns true if one appeared.
static func update(record: Dictionary, now: float, rng: RandomNumberGenerator) -> bool:
	if record.status != "healing" or not record.needs_today.is_empty():
		return false
	if is_mending(record) or is_cared_for(record) or now < record.next_need_at:
		return false
	# Not the same thing twice running.
	var pool: Array[String] = NEEDS_AVAILABLE.duplicate()
	if pool.size() > 1:
		pool.erase(record.last_need)
	record.needs_today = [pool[rng.randi_range(0, pool.size() - 1)]]
	return true


static func clear_need(record: Dictionary, need: String, now: float) -> void:
	if not record.needs_today.has(need):
		return
	record.needs_today.erase(need)
	record.last_need = need
	record.met_today += 1
	record.next_need_at = now + interval(record)
	if is_cared_for(record) and record.get("status", "healing") == "healing":
		record.mend_until = now + MEND_SECONDS


## Needs for a care day, given where an animal sleeps.
static func target_for(has_bed: bool, in_pen: bool, comfy: bool) -> int:
	if not has_bed:
		return TARGET_NO_BED
	return (DAILY_TARGET if in_pen else TARGET_BED) - (COMFY_BONUS if comfy else 0)


## Needs this animal must have met for its care round to be done. The sanctuary writes
## `care_target` into the record whenever its sleeping place changes.
static func daily_target(record: Dictionary) -> int:
	return int(record.get("care_target", DAILY_TARGET))


## Enough needs met for the stage's care round to be done.
static func is_cared_for(record: Dictionary) -> bool:
	return record.met_today >= daily_target(record)


static func progress(record: Dictionary, care_days_needed: int) -> float:
	return clampf(float(record.care_days_done) / float(care_days_needed), 0.0, 1.0)


## The care round is done and the animal is mending.
static func is_mending(record: Dictionary) -> bool:
	return float(record.get("mend_until", 0.0)) > 0.0


## How far through its mending wait an animal is, 0 to 1 (0 when not mending).
static func mend_progress(record: Dictionary, now: float) -> float:
	if not is_mending(record):
		return 0.0
	return clampf(1.0 - (float(record.mend_until) - now) / MEND_SECONDS, 0.0, 1.0)


## Move one healing animal on with the time played. Starts the mending wait
## for a round that is done but has none (a bed moved, an older save), and
## ends the stage when the wait is over. Returns { uid, advanced, ready }.
static func advance(
	record: Dictionary, care_days_needed: int, now: float, rng: RandomNumberGenerator
) -> Dictionary:
	var result: Dictionary = {"uid": record.uid, "advanced": false, "ready": false}
	if record.status != "healing":
		return result
	if not is_mending(record):
		if is_cared_for(record):
			record.mend_until = now + MEND_SECONDS
		return result
	if now < float(record.mend_until):
		return result
	record.care_days_done += 1
	result.advanced = true
	# The next stage's round starts fresh.
	start_care(record, now, rng)
	if record.care_days_done >= care_days_needed:
		record.status = "ready"
		result.ready = true
	return result
