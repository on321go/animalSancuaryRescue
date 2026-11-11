extends Node
## Ends the day when the player sleeps. Holds last night's results so the
## journal can show them.

## One entry per animal that was healing: { uid, advanced, ready }.
var last_night: Array[Dictionary] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func sleep() -> void:
	last_night = []
	for record: Dictionary in GameState.animals.values():
		if record.status == "healing":
			var species: SpeciesData = GameState.species_by_id(record.species_id)
			last_night.append(CareSystem.end_day(record, species.care_days, GameState.play_seconds, _rng))
	GameState.day += 1
	Events.day_ended.emit(GameState.day)
