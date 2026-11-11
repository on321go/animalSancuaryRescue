extends Node
## Everything that gets saved. See the Technical Plan, "Data model".

## Adopters in town, in house order. Their data lives in data/adopters/<id>.tres.
const ADOPTER_IDS: Array[String] = ["baker", "gardener", "keeper"]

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
## What each adopter is wishing for: adopter id -> { wishes, posted_day }.
## An adopter with no entry has just adopted and has no wish until morning.
var requests: Dictionary[String, Dictionary] = {}
## Postcards waiting in the mailbox: { uid, adopter_id, tokens }.
var mailbox: Array[Dictionary] = []
## Uids of Ready animals sitting in the wagon for a trip to town.
var travelling: Array[String] = []

var _next_animal_number: int = 1
## Species ids still to turn up before any repeats.
var _species_bag: Array[StringName] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	refresh_requests()


func _process(delta: float) -> void:
	play_seconds += delta


## Add a newly rescued animal. Returns its uid.
## What makes one animal itself: decided the moment it is found in the wild,
## and carried into its record when it is rescued.
func new_identity(species: SpeciesData) -> Dictionary:
	return {
		# Its own colour, as a hex string so it saves as JSON.
		"coat": species.random_coat().to_html(false),
		# One value per axis; only the revealed axes are known to the player.
		"traits": Matchmaking.roll_traits(_rng),
		"revealed": Matchmaking.roll_revealed(_rng),
		"nickname": AnimalNames.pick(_rng),
	}


func add_rescued(species: SpeciesData, identity: Dictionary = {}) -> String:
	if identity.is_empty():
		identity = new_identity(species)
	var uid: String = "%s_%d" % [species.id, _next_animal_number]
	_next_animal_number += 1
	animals[uid] = {
		"uid": uid,
		"species_id": String(species.id),
		"nickname": identity.nickname,
		"coat": identity.coat,
		"traits": identity.traits,
		"revealed": identity.revealed,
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


func adopter_by_id(adopter_id: String) -> AdopterData:
	return load("res://data/adopters/%s.tres" % adopter_id) as AdopterData


## Called each morning (and at the start). Adopters with no wish get a new
## one. If everyone still had one, the oldest is swapped for something new.
func refresh_requests() -> void:
	var any_empty: bool = false
	var oldest: String = ""
	for adopter_id: String in ADOPTER_IDS:
		if not requests.has(adopter_id):
			any_empty = true
			_post_request(adopter_id)
		elif oldest == "" or requests[adopter_id].posted_day < requests[oldest].posted_day:
			oldest = adopter_id
	if not any_empty and oldest != "":
		_post_request(oldest)


## Called each morning: adopted pets write home.
func deliver_post() -> void:
	for record: Dictionary in animals_with_status(&"adopted"):
		if Matchmaking.sends_postcard(record, day, _rng):
			mailbox.append({
				"uid": record.uid,
				"adopter_id": String(record.adopter_id),
				"tokens": _rng.randi_range(1, 3),
			})


## A finished mini-game may teach the player a hidden trait. Returns the
## axis found out, or "".
func discover_trait(record: Dictionary) -> String:
	return Matchmaking.roll_discovery(record, _rng)


func _post_request(adopter_id: String) -> void:
	requests[adopter_id] = {
		"wishes": Matchmaking.roll_wishes(adopter_by_id(adopter_id).wish_pool, _rng),
		"posted_day": day,
	}


## Give an animal a home. Always succeeds if that adopter has a wish today.
## Returns Matchmaking.grade()'s result, or {} if they have none.
func adopt(animal_uid: String, adopter_id: String) -> Dictionary:
	if not requests.has(adopter_id) or not animals.has(animal_uid):
		return {}
	var record: Dictionary = animals[animal_uid]
	var result: Dictionary = Matchmaking.grade(record, requests[adopter_id].wishes)
	record.status = "adopted"
	record.adopter_id = adopter_id
	record.adopted_on_day = day
	# Its new family knows it through and through.
	record.revealed = Matchmaking.AXES.duplicate()
	requests.erase(adopter_id)
	travelling.erase(animal_uid)
	tokens += result.tokens
	Events.adoption_completed.emit(animal_uid, StringName(adopter_id), result.grade)
	return result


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
