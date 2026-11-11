class_name Matchmaking
extends RefCounted
## Rules for traits, adopters' wishes and grading a match. Pure logic on
## plain data: no nodes, no autoloads, so it can be unit tested.
##
## A wish is { "axis": String, "value": String }. The axis is "species",
## "energy" or "social". Every adoption succeeds; the grade only says how
## well the animal fits.

enum Grade { GOOD, GREAT, PERFECT }

## Trait axes an animal has, and the values on each.
const AXES: Array[String] = ["energy", "social"]
const VALUES: Dictionary[String, Array] = {
	"energy": ["calm", "playful", "zoomy"],
	"social": ["shy", "friendly", "cuddly"],
}
## Heart Tokens for a Good, Great and Perfect match.
const TOKENS: Array[int] = [5, 8, 12]
## Chance of a request having 1, 2 or 3 wishes.
const WISH_COUNT_WEIGHTS: Array[float] = [0.3, 0.5, 0.2]


## One value on every axis, for a newly rescued animal.
static func roll_traits(rng: RandomNumberGenerator) -> Dictionary:
	var traits: Dictionary = {}
	for axis: String in AXES:
		var values: Array = VALUES[axis]
		traits[axis] = values[rng.randi_range(0, values.size() - 1)]
	return traits


## The one axis that can be seen at rescue. The rest are found out later.
static func roll_revealed(rng: RandomNumberGenerator) -> Array:
	return [AXES[rng.randi_range(0, AXES.size() - 1)]]


static func is_known(record: Dictionary, axis: String) -> bool:
	return axis == "species" or record.get("revealed", []).has(axis)


static func wish_met(record: Dictionary, wish: Dictionary) -> bool:
	if wish.axis == "species":
		return record.species_id == wish.value
	return record.get("traits", {}).get(wish.axis, "") == wish.value


## A request from a pool of "axis:value" strings: 1 to 3 wishes, never two
## about the same axis.
static func roll_wishes(pool: Array[String], rng: RandomNumberGenerator) -> Array[Dictionary]:
	var by_axis: Dictionary = {}
	for entry: String in pool:
		var parts: PackedStringArray = entry.split(":")
		if parts.size() != 2:
			continue
		if not by_axis.has(parts[0]):
			by_axis[parts[0]] = []
		by_axis[parts[0]].append(parts[1])
	var axes: Array = by_axis.keys()
	var wishes: Array[Dictionary] = []
	if axes.is_empty():
		return wishes
	var roll: float = rng.randf()
	var count: int = 1
	if roll >= WISH_COUNT_WEIGHTS[0] + WISH_COUNT_WEIGHTS[1]:
		count = 3
	elif roll >= WISH_COUNT_WEIGHTS[0]:
		count = 2
	count = mini(count, axes.size())
	# Shuffle the axes on our own generator, then take the first few.
	for i: int in range(axes.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: String = axes[i]
		axes[i] = axes[j]
		axes[j] = swap
	for i: int in count:
		var values: Array = by_axis[axes[i]]
		wishes.append({"axis": axes[i], "value": values[rng.randi_range(0, values.size() - 1)]})
	return wishes


## How well an animal fits a request:
## { grade, met, total, tokens, surprises }. `surprises` lists the axes of
## wishes it met through a trait nobody had found out yet.
static func grade(record: Dictionary, wishes: Array) -> Dictionary:
	var met: int = 0
	var surprises: Array[String] = []
	for wish: Dictionary in wishes:
		if wish_met(record, wish):
			met += 1
			if not is_known(record, wish.axis):
				surprises.append(wish.axis)
	var total: int = wishes.size()
	var result: Grade = Grade.GOOD
	if total > 0 and met == total:
		result = Grade.PERFECT
	elif total > 0 and met * 2 >= total:
		result = Grade.GREAT
	return {
		"grade": result, "met": met, "total": total,
		"tokens": TOKENS[result], "surprises": surprises,
	}
