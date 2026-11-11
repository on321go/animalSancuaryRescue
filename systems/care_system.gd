class_name CareSystem
extends RefCounted
## Rules for healing at the sanctuary. Pure logic on animal records: no nodes.
##
## An animal in care has one need at a time. Meeting it starts a timer to the
## next one; the timer grows with every need met that day and with every care
## day behind it, so a newcomer wants attention often and a settled animal
## only now and then. Meeting DAILY_TARGET needs makes the day a care day.
## Enough care days and the animal is ready for a home.
##
## Nothing is ever lost: an unmet need just waits, needs never pile up, and a
## day short of the target simply does not count.
##
## Times are GameState.play_seconds, which only moves while the game is open.

## Needs the game can currently resolve. "hurt" joins this list when the
## Bandage mini-game exists.
const NEEDS_AVAILABLE: Array[String] = ["hungry", "lonely", "dirty"]
## Needs to meet in a day for it to count towards healing.
const DAILY_TARGET: int = 3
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


## Give a fresh record its care fields. Called when an animal is rescued.
static func start_care(record: Dictionary, now: float, rng: RandomNumberGenerator) -> void:
	record.needs_today = []
	record.met_today = 0
	record.last_need = ""
	record.next_need_at = now + rng.randf_range(FIRST_NEED_MIN, FIRST_NEED_MAX)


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
	if now < record.next_need_at:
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


## Enough needs met today for the day to count.
static func is_cared_for(record: Dictionary) -> bool:
	return record.met_today >= DAILY_TARGET


static func progress(record: Dictionary, care_days_needed: int) -> float:
	return clampf(float(record.care_days_done) / float(care_days_needed), 0.0, 1.0)


## Close out the day for one healing animal. Returns what happened, for the
## journal: { uid, advanced, ready }.
static func end_day(
	record: Dictionary, care_days_needed: int, now: float, rng: RandomNumberGenerator
) -> Dictionary:
	var result: Dictionary = {"uid": record.uid, "advanced": false, "ready": false}
	if record.status != "healing":
		return result
	if is_cared_for(record):
		record.care_days_done += 1
		result.advanced = true
	# A fresh morning either way: no penalty for a day that fell short.
	start_care(record, now, rng)
	if record.care_days_done >= care_days_needed:
		record.status = "ready"
		result.ready = true
	return result
