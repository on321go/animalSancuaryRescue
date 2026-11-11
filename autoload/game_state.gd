extends Node
## Everything that gets saved. See the Technical Plan, "Data model".

var day: int = 1
## Seconds the game has been open and running. Need timers are measured on
## this, so nothing happens while the game is closed.
var play_seconds: float = 0.0
## Expeditions finished so far. Varies the biome layout between trips.
var expeditions: int = 0
## Beds in the pen, and waiting spots beside it. Until adoption exists
## (Milestone 3) animals cannot leave, so the limit that stops expeditions
## is beds plus waiting spots. Once they can be adopted it drops to beds.
var pen_capacity: int = 3
var waiting_capacity: int = 3
## Foraged berries in the bag. A special treat for wild animals.
var berries: int = 0
var tokens: int = 0:
	set(value):
		tokens = max(value, 0)
		Events.tokens_changed.emit(tokens)
var materials: Dictionary[StringName, int] = {}
## AnimalInstance records keyed by uid. Plain dictionaries so they save as JSON.
var animals: Dictionary[String, Dictionary] = {}
var unlocks: Array[StringName] = []

var _next_animal_number: int = 1
## Species ids still to turn up before any repeats.
var _species_bag: Array[StringName] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	play_seconds += delta


## Add a newly rescued animal. Returns its uid.
func add_rescued(species: SpeciesData, coat: Variant = null) -> String:
	var uid: String = "%s_%d" % [species.id, _next_animal_number]
	_next_animal_number += 1
	animals[uid] = {
		"uid": uid,
		"species_id": String(species.id),
		"nickname": "",
		# This individual's colour, as a hex string so it saves as JSON.
		"coat": (species.random_coat() if coat == null else (coat as Color)).to_html(false),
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


## Which animal is hiding out there this trip. Every species in the pool
## turns up once, in a random order, before any comes round again. Species
## in `avoid` (already out on this trip) are passed over where possible.
func next_species(pool: Array[SpeciesData], avoid: Array[StringName] = []) -> SpeciesData:
	if _species_bag.is_empty():
		for species: SpeciesData in pool:
			_species_bag.append(species.id)
		# Fisher-Yates, on our own generator.
		for i: int in range(_species_bag.size() - 1, 0, -1):
			var j: int = _rng.randi_range(0, i)
			var swap: StringName = _species_bag[i]
			_species_bag[i] = _species_bag[j]
			_species_bag[j] = swap
	var pick: int = _species_bag.size() - 1
	while pick > 0 and _species_bag[pick] in avoid:
		pick -= 1
	var wanted: StringName = _species_bag.pop_at(pick)
	for species: SpeciesData in pool:
		if species.id == wanted:
			return species
	return pool[0]


## Give a visual the look of one particular animal.
func dress(visual: Node, record: Dictionary) -> void:
	if record.has("coat") and visual.has_method(&"set_coat"):
		visual.call(&"set_coat", Color(String(record.coat)))


func animals_in_care() -> int:
	return animals_with_status(&"healing").size() + animals_with_status(&"ready").size()


## Room left at the sanctuary for newcomers.
func room_left() -> int:
	return maxi(0, pen_capacity + waiting_capacity - animals_in_care())


## Whether the player may set off: "ok", or "full" (no room for another
## animal). There is no limit on trips in a day.
func can_explore() -> StringName:
	return &"ok" if room_left() > 0 else &"full"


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
