class_name CareSystem
extends RefCounted
## Rules for healing at the sanctuary. Pure logic on animal records: no nodes.
## A day on which every need was met is a care day. Enough care days and the
## animal is ready for a home. Nothing ever goes backwards.

## Needs the game can currently resolve. "dirty" and "hurt" join this list
## when their mini-games exist (M2.5 onward).
const NEEDS_AVAILABLE: Array[String] = ["hungry", "lonely"]


## One or two different needs for the day.
static func roll_needs(rng: RandomNumberGenerator) -> Array:
	var pool: Array[String] = NEEDS_AVAILABLE.duplicate()
	var count: int = mini(rng.randi_range(1, 2), pool.size())
	var needs: Array = []
	for i: int in count:
		var pick: int = rng.randi_range(0, pool.size() - 1)
		needs.append(pool[pick])
		pool.remove_at(pick)
	return needs


static func clear_need(record: Dictionary, need: String) -> void:
	record.needs_today.erase(need)


static func is_cared_for(record: Dictionary) -> bool:
	return record.needs_today.is_empty()


static func progress(record: Dictionary, care_days_needed: int) -> float:
	return clampf(float(record.care_days_done) / float(care_days_needed), 0.0, 1.0)


## Close out the day for one healing animal. Returns what happened, for the
## journal: { uid, advanced, ready }.
static func end_day(record: Dictionary, care_days_needed: int, rng: RandomNumberGenerator) -> Dictionary:
	var result: Dictionary = {"uid": record.uid, "advanced": false, "ready": false}
	if record.status != "healing":
		return result
	if is_cared_for(record):
		record.care_days_done += 1
		result.advanced = true
	if record.care_days_done >= care_days_needed:
		record.status = "ready"
		record.needs_today = []
		result.ready = true
	else:
		# Unmet needs are simply replaced: no penalty for a missed day.
		record.needs_today = roll_needs(rng)
	return result
