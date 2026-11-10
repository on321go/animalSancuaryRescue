extends Node
## Everything that gets saved. See the Technical Plan, "Data model".

var day: int = 1
## Expeditions finished so far. Varies the biome layout between trips.
var expeditions: int = 0
var tokens: int = 0:
	set(value):
		tokens = max(value, 0)
		Events.tokens_changed.emit(tokens)
var materials: Dictionary[StringName, int] = {}
## AnimalInstance records keyed by uid. Filled from M2.2.
var animals: Dictionary[String, Dictionary] = {}
var unlocks: Array[StringName] = []
