extends Node
## Everything that gets saved. See the Technical Plan, "Data model".

var day: int = 1
## Seconds the game has been open and running. Need timers are measured on
## this, so nothing happens while the game is closed.
var play_seconds: float = 0.0
## Expeditions finished so far. Varies the biome layout between trips.
var expeditions: int = 0
var tokens: int = 0:
	set(value):
		tokens = max(value, 0)
		Events.tokens_changed.emit(tokens)
var materials: Dictionary[StringName, int] = {}
## AnimalInstance records keyed by uid. Plain dictionaries so they save as JSON.
var animals: Dictionary[String, Dictionary] = {}
var unlocks: Array[StringName] = []

var _next_animal_number: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	play_seconds += delta


## Add a newly rescued animal. Returns its uid.
func add_rescued(species: SpeciesData) -> String:
	var uid: String = "%s_%d" % [species.id, _next_animal_number]
	_next_animal_number += 1
	animals[uid] = {
		"uid": uid,
		"species_id": String(species.id),
		"nickname": "",
		"traits": [],
		"revealed": [],
		"care_days_done": 0,
		"status": "healing",
		"adopter_id": "",
		"rescued_on_day": day,
	}
	# A newcomer asks for something within seconds, so there is care to give on day one.
	CareSystem.start_care(animals[uid], play_seconds, _rng)
	return uid


## Records with a status (wild, healing, ready, adopted, forever), oldest first.
func animals_with_status(status: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for uid: String in animals:
		if animals[uid].status == String(status):
			result.append(animals[uid])
	return result


## Species are looked up by id, never by file path, so saves survive renames
## as long as the file is named after the id.
func species_by_id(species_id: String) -> SpeciesData:
	return load("res://data/species/%s.tres" % species_id) as SpeciesData
