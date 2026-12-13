class_name PlayerAttack
extends Node
## The attack test on the girl (Design Bible: 'The attack test on the girl').
## A child of the player while the test is switched on (AttackTest). The bow
## fires by itself at the nearest practice dummy in range, walking or
## standing. One power, the Whistling arrow: tapped, it goes to the nearest
## dummy a little farther off; aimed, it flies straight, farther still, and
## through every dummy on its line.
## Nothing here can find a real animal: what is hit comes from the group
## "practice_dummy" only. The test's stand-in animal (AnimalDummy, the group
## "animal_dummy") is never fired at by the bow; the power has its harmless
## form for it, which startles and takes nothing but nerve: half a part.

## The automatic attack: its reach in cells, the seconds between arrows and
## what one takes.
const AUTO_CELLS: float = 5.0
const AUTO_SECONDS: float = 0.9
const AUTO_DAMAGE: int = 1
## The power: seconds before it is ready again, a tap's reach and an aimed
## shot's, what it takes and how many cells it pushes a dummy back. The wait
## is the Whistling arrow's own: each power says its own when it is built.
const POWER_COOLDOWN: float = 1.0
## What its startle takes from an animal's ring: half a part. A pal's charge
## takes a whole one.
const POWER_SCARE: float = 0.5
## A tap this late in the wait is kept, and fires as the power comes ready.
const EARLY_SECONDS: float = 0.3
const TAP_CELLS: float = 7.0
const AIM_CELLS: float = 10.0
const POWER_DAMAGE: int = 3
const POWER_KNOCK: float = 1.0
## Where an arrow leaves her, from her feet.
## A tapped power lands this far short of an animal, on the player's side.
const BESIDE_CELLS: float = 0.5
const HAND: Vector2 = Vector2(0, -46)
const BOW_SECONDS: float = 0.35

## Arrows loosed by the automatic attack, and the power's shots, since the
## test was switched on: for whoever is counting.
var auto_shots: int = 0
var power_shots: int = 0

var _auto_wait: float = 0.0
var _cooldown: float = 0.0
## A tap that came just before the power was ready, waiting for it.
var _early_tap: bool = false


func player() -> Player:
	return get_parent() as Player


## On foot, outdoors, with no card open.
func active() -> bool:
	var who: Player = player()
	return who != null and who.input_enabled and not who.is_driving()


## The nearest standing dummy within `cells` of the player, or null.
func nearest(cells: float) -> PracticeDummy:
	var who: Player = player()
	var best: PracticeDummy = null
	var best_away: float = cells * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"practice_dummy"):
		var dummy: PracticeDummy = node as PracticeDummy
		if dummy == null or not dummy.is_up() or dummy.is_queued_for_deletion():
			continue
		var away: float = dummy.position.distance_to(who.position)
		if away <= best_away:
			best = dummy
			best_away = away
	return best


## The nearest stand-in animal that can be startled within `cells`, or null.
func nearest_animal(cells: float) -> AnimalDummy:
	var who: Player = player()
	var best: AnimalDummy = null
	var best_away: float = cells * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"animal_dummy"):
		var animal: AnimalDummy = node as AnimalDummy
		if animal == null or not animal.is_about() or animal.is_queued_for_deletion():
			continue
		var away: float = animal.position.distance_to(who.position)
		if away <= best_away:
			best = animal
			best_away = away
	return best


func power_ready() -> bool:
	return active() and _cooldown <= 0.0


## 1 = just used, 0 = ready again.
func power_ratio() -> float:
	return clampf(_cooldown / POWER_COOLDOWN, 0.0, 1.0)


## A tap that found the power not ready: kept if the wait is nearly over
## (true), and fired by _process as the power comes ready.
func tap_early() -> bool:
	if not active() or _cooldown <= 0.0 or _cooldown > EARLY_SECONDS:
		return false
	_early_tap = true
	return true


## The power, tapped: at the nearest dummy or animal in a tap's reach. With
## none there nothing is fired and nothing is spent. True if it was fired.
## At an animal it lands in the ground beside it, on the player's side, and
## only startles it.
func fire_tap() -> bool:
	if not power_ready():
		return false
	var target: PracticeDummy = nearest(TAP_CELLS)
	var animal: AnimalDummy = nearest_animal(TAP_CELLS)
	var who: Player = player()
	if animal != null and (target == null or animal.position.distance_to(who.position) < target.position.distance_to(who.position)):
		var toward: Vector2 = who.position - animal.position
		var spot: Vector2 = animal.position + toward.normalized() * minf(BESIDE_CELLS * Biome.CELL, toward.length() * 0.5)
		var whistler: Arrow = _loose(spot - _hand())
		whistler.beside = animal
		whistler.ground = spot
		whistler.scare = POWER_SCARE
		_spend()
		return true
	if target == null:
		return false
	var arrow: Arrow = _loose(target.chest() - _hand())
	arrow.target = target
	arrow.damage = POWER_DAMAGE
	arrow.knock = POWER_KNOCK
	_spend()
	return true


## The power, aimed: straight along `direction`, as far as it reaches.
func fire_aimed(direction: Vector2) -> bool:
	if not power_ready() or direction == Vector2.ZERO:
		return false
	var arrow: Arrow = _loose(direction)
	arrow.heading = direction.normalized()
	arrow.reach = AIM_CELLS * Biome.CELL
	arrow.pierce = true
	arrow.whistles = true
	arrow.scare = POWER_SCARE
	arrow.damage = POWER_DAMAGE
	arrow.knock = POWER_KNOCK
	_spend()
	return true


## Where the aimed arrow's line starts, in the world.
func aim_from() -> Vector2:
	return _hand()


func _spend() -> void:
	_cooldown = POWER_COOLDOWN
	power_shots += 1
	# The automatic arrow waits its turn after a power.
	_auto_wait = maxf(_auto_wait, AUTO_SECONDS * 0.5)


func _hand() -> Vector2:
	return player().position + HAND


func _loose(toward: Vector2) -> Arrow:
	var who: Player = player()
	who.visual.shoot(toward, BOW_SECONDS)
	var arrow: Arrow = Arrow.new()
	arrow.position = _hand() + toward.normalized() * 30.0
	arrow.heading = toward.normalized()
	arrow.rotation = toward.angle()
	who.get_parent().add_child(arrow)
	return arrow


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_auto_wait = maxf(0.0, _auto_wait - delta)
	if not active():
		_early_tap = false
	elif _early_tap and _cooldown <= 0.0:
		_early_tap = false
		fire_tap()
	if _auto_wait > 0.0 or not active():
		return
	var target: PracticeDummy = nearest(AUTO_CELLS)
	if target == null:
		return
	var arrow: Arrow = _loose(target.chest() - _hand())
	arrow.target = target
	arrow.damage = AUTO_DAMAGE
	auto_shots += 1
	_auto_wait = AUTO_SECONDS
