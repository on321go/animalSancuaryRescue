class_name TrustEncounter
extends RefCounted
## Rules for befriending one animal. Pure logic: no nodes, no signals.
## Trust only ever goes up. The animal's temperament decides which action
## it likes best; repeating an action it is unsure about gives the least.
## Food is never refused: a treat is always at least liked. A foraged berry
## is a special treat that every animal loves.

enum Action { WAIT, TREAT, HUM, BERRY }
enum Reaction { UNSURE, LIKED, LOVED }

const MAX_TRUST: float = 100.0
const GAIN_LOVED: float = 25.0
const GAIN_LIKED: float = 15.0
const GAIN_UNSURE: float = 6.0

var trust: float = 0.0
var preferred: Action
## How the animal took the most recent action, or -1 before the first one.
var last_reaction: int = -1
var _last_action: int = -1


func _init(temperament: SpeciesData.Temperament) -> void:
	preferred = preferred_for(temperament)


static func preferred_for(temperament: SpeciesData.Temperament) -> Action:
	match temperament:
		SpeciesData.Temperament.SHY:
			return Action.WAIT
		SpeciesData.Temperament.PLAYFUL:
			return Action.HUM
		_:
			return Action.TREAT


## Carrots and berries: things the animal eats.
static func is_food(action: Action) -> bool:
	return action == Action.TREAT or action == Action.BERRY


func is_full() -> bool:
	return trust >= MAX_TRUST


func apply(action: Action) -> Reaction:
	var reaction: Reaction = Reaction.LIKED
	var gain: float = GAIN_LIKED
	if action == preferred or action == Action.BERRY:
		reaction = Reaction.LOVED
		gain = GAIN_LOVED
	elif action == _last_action and not is_food(action):
		reaction = Reaction.UNSURE
		gain = GAIN_UNSURE
	_last_action = action
	trust = minf(trust + gain, MAX_TRUST)
	last_reaction = reaction
	return reaction
