class_name Wolf
extends Bear
## Phase 2's second predator, the dusk visitor. It comes for the eggs lying at
## a coop. It is the bear's script with its own answers: quicker and more
## skittish, a smaller ring that fills back sooner, and no taste for carrots.
## Food laid down for it (a Lure) draws it aside, and each one it eats away
## from a coop takes two parts of its ring: fed enough, it trots home, which
## counts as turned away like a wolf scared off. It wants food, never
## animals, and it is never hurt. Design Bible: 'Slice 3: the wolf at dusk
## and the food lure'.

const ANGRY_WOLF: String = "res://art/animals/pixel/wolf_angry.png"
const BACK_WOLF: String = "res://art/animals/pixel/wolf_back.png"
## How tall the wolf stands in the world's pixels. The player is 90, the bear
## 130. Its picture is 63 tall: at 63 every drawn pixel is one of the world's,
## at 78 it is drawn a quarter larger. To try another size, change this one
## number.
const TALL: float = 78.0
const WOLF_WALK: float = 75.0
const WOLF_REFILL: float = 5.0
const WOLF_FLINCH: float = Biome.CELL * 2.0
## A Warrior's Charge stops this far short of it, and this much of it stands
## out from its feet (Bear.STAND_OFF, Bear.EDGE). In cells.
const WOLF_STAND_OFF: float = 1.25
const WOLF_EDGE: float = 0.5
## How near a lure must be for the wolf to turn to it, in cells; how long it
## eats one; and the parts of its ring one takes.
const SMELL_CELLS: float = 6.0
const LURE_SECONDS: float = 5.0
const LURE_PARTS: float = 2.0

## For testing a size without changing the file: set before a wolf is made.
static var tall_now: float = TALL

## True once it has turned for home because it was fed, not scared.
var fed: bool = false

## The coop it is after, as the sanctuary's cell, or (-1, -1).
var _coop: Vector2i = Vector2i(-1, -1)
var _lure: Lure


func _angry() -> String:
	return ANGRY_WOLF


func _back() -> String:
	return BACK_WOLF


func tall() -> float:
	return tall_now


func _ring_parts() -> int:
	return GameState.wolf_ring()


func _walk_speed() -> float:
	return WOLF_WALK


func _refill_seconds() -> float:
	return WOLF_REFILL


func _flinch_step() -> float:
	return WOLF_FLINCH


func stand_off() -> float:
	return WOLF_STAND_OFF


func edge() -> float:
	return WOLF_EDGE


func _food_kind() -> StringName:
	return &"eggs" if _coop.x >= 0 and GameState.coop_eggs(_coop) > 0 else &"sniff"


func _gone() -> void:
	GameState.wolf_left(turned_away, fed)


## A wolf takes no notice of carrots.
func throw_carrot(_from: Vector2) -> bool:
	return false


## Where the eggs it came for are: its coop, or the middle of the yard.
func _food_world() -> Vector2:
	if _coop.x >= 0:
		return _biome.cell_to_world(_sanctuary.origin + _coop)
	return _biome.cell_to_world(_sanctuary.origin + _sanctuary.size_cells / 2)


## The lure nearest to it that it can smell, or null.
func nearest_lure() -> Lure:
	var best: Lure = null
	var best_far: float = SMELL_CELLS * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"lure"):
		var lure: Lure = node as Lure
		if lure and not lure.is_queued_for_deletion() and position.distance_to(lure.position) <= best_far:
			best_far = position.distance_to(lure.position)
			best = lure
	return best


## To a lure it can smell, or else to the coop with the most eggs lying.
func _head_for_food() -> void:
	_lure = nearest_lure() if is_inside_tree() else null
	if _lure:
		_walk_to(_lure.position)
		state = State.TO_CARROT
		return
	_coop = GameState.wolf_coop()
	var food: Vector2 = _food_world()
	var goal: Vector2i = _biome.approach_cell(food, position) if _coop.x >= 0 else _biome.nearest_walkable(_biome.world_to_cell(food))
	_walk_to(_biome.cell_to_world(goal))
	state = State.COMING


func _head_for_carrot() -> void:
	_head_for_food()


func _process(delta: float) -> void:
	if state == State.COMING and nearest_lure() != null:
		_head_for_food()
	elif state == State.TO_CARROT and not is_instance_valid(_lure):
		_head_for_food()
	super(delta)
	if state == State.EATING and eating == &"carrot":
		# It has reached a lure: longer to eat than a carrot, and its ring
		# does not fill back while it eats.
		eating = &"lure"
		_wait = LURE_SECONDS
		_quiet = -LURE_SECONDS


func _done_eating() -> void:
	var was: StringName = eating
	eating = &""
	match was:
		&"lure":
			var counts: bool = is_instance_valid(_lure) and not _lure.by_a_coop()
			if is_instance_valid(_lure):
				_lure.eaten()
			_lure = null
			_quiet = 0.0
			if counts:
				nerve = maxf(0.0, nerve - LURE_PARTS)
				if nerve <= 0.001:
					# Fed: it trots home, and that is a wolf turned away.
					fed = true
					_go_home(false)
					turned_away = true
					return
			_head_for_food()
		&"eggs":
			GameState.wolf_takes(_coop)
			_go_home(false)
		_:
			_go_home(false)
