extends Node
## The weather. For now that is rain, as a look and a cycle only: it comes
## and goes by time played, over the whole island at once, and nothing in the
## game reacts to it yet. Sleeping does not change it.

## How long a dry spell and a shower last, in seconds of play.
const DRY_MIN: float = 600.0
const DRY_MAX: float = 1200.0
const RAIN_MIN: float = 180.0
const RAIN_MAX: float = 300.0
## How long the rain takes to come on and to clear.
const FADE_SECONDS: float = 20.0
## What full rain does to the day's light: a little darker and cooler.
const RAIN_LIGHT: Color = Color(0.8, 0.84, 0.92)

var raining: bool = false
## Seconds of play until the weather changes.
var seconds_left: float = DRY_MAX
## How much of the rain is here, from 0 (dry) to 1: it fades in and out.
var amount: float = 0.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	reset()


func _process(delta: float) -> void:
	seconds_left -= delta
	if seconds_left <= 0.0:
		turn(not raining)
	amount = move_toward(amount, 1.0 if raining else 0.0, delta / FADE_SECONDS)


## Start a shower or a dry spell now, of a length picked for it.
func turn(to_rain: bool) -> void:
	raining = to_rain
	seconds_left = _rng.randf_range(RAIN_MIN, RAIN_MAX) if raining else _rng.randf_range(DRY_MIN, DRY_MAX)


## What the weather does to the light outdoors: white when dry.
func light() -> Color:
	return Color.WHITE.lerp(RAIN_LIGHT, amount)


func to_save() -> Dictionary:
	return {"raining": raining, "seconds_left": seconds_left}


## A save from before there was weather starts dry, with a dry spell ahead.
func load_save(data: Dictionary) -> void:
	reset()
	if not data.has("raining"):
		return
	raining = bool(data.raining)
	seconds_left = maxf(float(data.get("seconds_left", seconds_left)), 0.0)
	# Rain that was falling is falling at once, not fading in again.
	amount = 1.0 if raining else 0.0


## A new game starts dry.
func reset() -> void:
	amount = 0.0
	turn(false)
