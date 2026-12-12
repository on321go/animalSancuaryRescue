extends Node
## The weather. Rain comes and goes by time played, over the whole island at
## once, and a shower is a look only: sleeping does not change it. In phase 2
## a shower now and then comes as a storm instead: a dark cloud on the day
## dial warns of it a minute ahead, and if every animal in care and every hen
## is under a roof, and the player indoors, when it breaks, that pays a small
## reward. Nothing is lost by missing it.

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

## How long before a storm breaks its warning comes, and how long one lasts.
const STORM_LEAD: float = 60.0
const STORM_MIN: float = 120.0
const STORM_MAX: float = 180.0
## How long a storm takes to come on once it breaks.
const STORM_FADE: float = 6.0
## Play between storms, and from the first bear's visit to the first storm.
const STORM_RETURN: Vector2 = Vector2(2400.0, 3600.0)
const STORM_FIRST_AFTER: float = 600.0
## Heart Tokens for everyone under a roof when it breaks.
const STORM_REWARD: int = 3
## What a full storm does to the day's light, in place of RAIN_LIGHT.
const STORM_LIGHT: Color = Color(0.68, 0.72, 0.85)

## The rain falling now is a storm.
var storm: bool = false
## How much of the storm is here, from 0 to 1.
var storm_amount: float = 0.0
## Seconds until a storm warned of breaks; zero or less with none warned of.
var warn_left: float = 0.0
## The play_seconds after which the next shower comes as a storm (below
## zero: none is on its way). Saved, with the three below.
var storm_due: float = -1.0
## Storms that have broken, and those that found everyone under a roof.
var storms: int = 0
var storms_sheltered: int = 0
## The first warning's card has been shown.
var storm_warned: bool = false

## A reward earned by going to bed with everyone in: its note waits for the
## morning.
var _owed_note: String = ""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	reset()
	Events.day_ended.connect(_on_slept)
	Events.morning_started.connect(_on_morning)


func _process(delta: float) -> void:
	if warn_left > 0.0:
		warn_left -= delta
		if warn_left <= 0.0:
			_break()
	else:
		seconds_left -= delta
		# A storm that is due takes the next shower's place, with its warning
		# a minute ahead: never while a bear or a wolf is about.
		if not raining and seconds_left <= STORM_LEAD and storm_due >= 0.0 and GameState.play_seconds >= storm_due and not GameState.bear_about:
			call_storm()
		elif seconds_left <= 0.0:
			turn(not raining)
	amount = move_toward(amount, 1.0 if raining else 0.0, delta / FADE_SECONDS)
	storm_amount = move_toward(storm_amount, 1.0 if storm else 0.0, delta / (STORM_FADE if storm else FADE_SECONDS))


## Start a shower or a dry spell now, of a length picked for it.
func turn(to_rain: bool) -> void:
	if storm and not to_rain:
		# The storm is over: the next is a good while off.
		storm_due = GameState.play_seconds + _rng.randf_range(STORM_RETURN.x, STORM_RETURN.y)
	storm = false
	warn_left = 0.0
	raining = to_rain
	seconds_left = _rng.randf_range(RAIN_MIN, RAIN_MAX) if raining else _rng.randf_range(DRY_MIN, DRY_MAX)


## A storm is warned of or here: the bell by the barn's doors also sends the
## hens in, and no bear or wolf comes.
func storm_near() -> bool:
	return storm or warn_left > 0.0


## A storm is on its way: the warning now, the first time with its card, and
## the storm when the warning has run. Nothing while one is warned of or here.
func call_storm() -> void:
	if storm_near():
		return
	warn_left = STORM_LEAD
	storm_due = -1.0
	if storm_warned:
		Events.journey_noted.emit("!A storm is coming")
	else:
		storm_warned = true
		Events.storm_spotted.emit()


## The first bear has been faced: storms may come, after a while.
func bear_faced() -> void:
	if storm_due < 0.0 and storms == 0 and not storm_near():
		storm_due = GameState.play_seconds + STORM_FIRST_AFTER


## How many are under a roof for a storm (animals in care in the barn or the
## wagon, hens in the coop), or -1 with any of them, or the player, outside.
func sheltered() -> int:
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	if island == null or island.sanctuary == null or not island.indoors():
		return -1
	return island.sanctuary.under_a_roof()


## The storm breaks. Everyone under a roof, and at least one animal or hen
## there, pays; anything else costs nothing.
func _break() -> void:
	warn_left = 0.0
	raining = true
	storm = true
	storms += 1
	seconds_left = _rng.randf_range(STORM_MIN, STORM_MAX)
	if _pay():
		Events.journey_noted.emit(_owed_note)
		_owed_note = ""
	else:
		Events.journey_noted.emit("!The storm has broken")
	Events.storm_broke.emit()


func _pay() -> bool:
	if sheltered() < 1:
		return false
	storms_sheltered += 1
	GameState.tokens += STORM_REWARD
	_owed_note = "Everyone stayed dry · +%d Heart Tokens" % STORM_REWARD
	return true


## Going to bed ends a storm, and one only warned of: it blows over in the
## night. With everyone in at bedtime a storm only warned of still pays, and
## the morning says so.
func _on_slept(_day: int) -> void:
	if not storm_near():
		return
	if warn_left > 0.0:
		storms += 1
		_pay()
		storm = true
	turn(false)
	amount = 0.0
	storm_amount = 0.0


func _on_morning(_day: int) -> void:
	if _owed_note != "":
		Events.journey_noted.emit(_owed_note)
		_owed_note = ""


## What the weather does to the light outdoors: white when dry.
func light() -> Color:
	return Color.WHITE.lerp(RAIN_LIGHT.lerp(STORM_LIGHT, storm_amount), amount)


func to_save() -> Dictionary:
	return {
		"raining": raining, "seconds_left": seconds_left, "storm": storm, "storm_due": storm_due,
		"storms": storms, "storms_sheltered": storms_sheltered, "storm_warned": storm_warned,
	}


## A save from before there was weather starts dry, with a dry spell ahead.
func load_save(data: Dictionary) -> void:
	reset()
	if not data.has("raining"):
		return
	raining = bool(data.raining)
	seconds_left = maxf(float(data.get("seconds_left", seconds_left)), 0.0)
	# Rain that was falling is falling at once, not fading in again.
	amount = 1.0 if raining else 0.0
	# A storm that was on is on, with nothing more to earn; one only warned
	# of is still due, and warns again.
	storm = raining and bool(data.get("storm", false))
	storm_amount = 1.0 if storm else 0.0
	storms = int(data.get("storms", 0))
	storms_sheltered = int(data.get("storms_sheltered", 0))
	storm_warned = bool(data.get("storm_warned", false))
	storm_due = float(data.get("storm_due", -1.0))
	# A save from before storms that has faced a bear has one on its way.
	if not data.has("storm_due") and GameState.bear_visits > 0:
		bear_faced()


## A new game starts dry.
func reset() -> void:
	amount = 0.0
	storm = false
	storm_amount = 0.0
	storm_due = -1.0
	storms = 0
	storms_sheltered = 0
	storm_warned = false
	_owed_note = ""
	turn(false)
