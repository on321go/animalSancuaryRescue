extends Node
## The shape of a day. Tracks how long today has been going, turns the light
## golden, then to dusk, then to night, and ends the day when the player
## sleeps. Nothing is ever forced: the day lasts until the player
## chooses to go to bed.

## Seconds into the day when the light starts to turn golden, and when dusk
## (and the fireflies) arrive. Design Bible: about 8 and 12 minutes.
const GOLDEN_AT: float = 480.0
const DUSK_AT: float = 720.0
## Seconds into the day when dusk starts turning to night.
const NIGHT_AT: float = 840.0
## How long each change of light takes to fade in.
const FADE_SECONDS: float = 60.0

const DAYLIGHT: Color = Color(1, 1, 1)
const GOLDEN: Color = Color(1.0, 0.93, 0.8)
const DUSK: Color = Color(0.76, 0.77, 0.96)
## Dark, but everything can still be made out.
const NIGHT: Color = Color(0.34, 0.38, 0.62)
## How far the lights have come up by the end of dusk, before night proper.
const DUSK_DARKNESS: float = 0.4

## Seconds of play since this morning.
var day_seconds: float = 0.0
## One entry per animal that was healing last night: { uid, advanced, ready }.
var last_night: Array[Dictionary] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	day_seconds += delta


func to_save() -> Dictionary:
	return {"day_seconds": day_seconds}


func load_save(data: Dictionary) -> void:
	last_night = []
	day_seconds = float(data.get("day_seconds", 0.0))


## The first morning of a new game.
func reset() -> void:
	last_night = []
	day_seconds = 0.0


## 0 at sunrise, 1 at dusk and after.
func day_ratio() -> float:
	return clampf(day_seconds / DUSK_AT, 0.0, 1.0)


func is_dusk() -> bool:
	return day_seconds >= DUSK_AT


func is_night() -> bool:
	return day_seconds >= NIGHT_AT


## How dark it is, from 0 in daylight to 1 at full night. Lights that come
## on by themselves follow this.
func darkness() -> float:
	if day_seconds >= NIGHT_AT:
		return lerpf(DUSK_DARKNESS, 1.0, clampf((day_seconds - NIGHT_AT) / FADE_SECONDS, 0.0, 1.0))
	if day_seconds >= DUSK_AT:
		return DUSK_DARKNESS * clampf((day_seconds - DUSK_AT) / FADE_SECONDS, 0.0, 1.0)
	return 0.0


## The tint for the world right now.
func light() -> Color:
	if day_seconds >= NIGHT_AT:
		return DUSK.lerp(NIGHT, clampf((day_seconds - NIGHT_AT) / FADE_SECONDS, 0.0, 1.0))
	if day_seconds >= DUSK_AT:
		return GOLDEN.lerp(DUSK, clampf((day_seconds - DUSK_AT) / FADE_SECONDS, 0.0, 1.0))
	if day_seconds >= GOLDEN_AT:
		return DAYLIGHT.lerp(GOLDEN, clampf((day_seconds - GOLDEN_AT) / FADE_SECONDS, 0.0, 1.0))
	return DAYLIGHT


func sleep() -> void:
	last_night = []
	for record: Dictionary in GameState.animals.values():
		if record.status == "healing":
			var species: SpeciesData = GameState.species_by_id(record.species_id)
			last_night.append(
				CareSystem.end_day(record, species.care_days, GameState.play_seconds, _rng)
			)
	GameState.day += 1
	GameState.refresh_requests()
	GameState.deliver_post()
	day_seconds = 0.0
	Events.day_ended.emit(GameState.day)
