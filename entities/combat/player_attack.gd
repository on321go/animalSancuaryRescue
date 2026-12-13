class_name PlayerAttack
extends Node
## The attack test on the girl (Design Bible: 'The attack test on the girl').
## A child of the player while the test is switched on (AttackTest). The bow
## fires by itself at the nearest practice dummy in range, walking or
## standing. One power, the Whistling arrow: tapped, it goes to the nearest
## dummy a little farther off; aimed, it flies straight, farther still, and
## through every dummy on its line.
## Nothing here can find an animal: targets come from the group
## "practice_dummy" only.

## The automatic attack: its reach in cells, the seconds between arrows and
## what one takes.
const AUTO_CELLS: float = 5.0
const AUTO_SECONDS: float = 0.9
const AUTO_DAMAGE: int = 1
## The power: seconds before it is ready again, a tap's reach and an aimed
## shot's, what it takes and how many cells it pushes a dummy back.
const POWER_COOLDOWN: float = 5.0
const TAP_CELLS: float = 7.0
const AIM_CELLS: float = 10.0
const POWER_DAMAGE: int = 3
const POWER_KNOCK: float = 1.0
## Where an arrow leaves her, from her feet.
const HAND: Vector2 = Vector2(0, -46)
const BOW_SECONDS: float = 0.35

## Arrows loosed by the automatic attack, and the power's shots, since the
## test was switched on: for whoever is counting.
var auto_shots: int = 0
var power_shots: int = 0

var _auto_wait: float = 0.0
var _cooldown: float = 0.0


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


func power_ready() -> bool:
	return active() and _cooldown <= 0.0


## 1 = just used, 0 = ready again.
func power_ratio() -> float:
	return clampf(_cooldown / POWER_COOLDOWN, 0.0, 1.0)


## The power, tapped: at the nearest dummy in a tap's reach. With none there
## nothing is fired and nothing is spent. True if it was fired.
func fire_tap() -> bool:
	if not power_ready():
		return false
	var target: PracticeDummy = nearest(TAP_CELLS)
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
