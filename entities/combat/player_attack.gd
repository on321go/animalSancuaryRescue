class_name PlayerAttack
extends Node
## The attack test on the girl (Design Bible: 'The attack test on the girl').
## A child of the player while the test is switched on (AttackTest). The bow
## fires by itself at the nearest practice dummy in range, walking or
## standing. Two powers, each with its own button and its own wait. The
## Whistling arrow: tapped, it goes to the nearest dummy a little farther
## off; aimed, it flies straight, farther still, and through every dummy on
## its line. The shock trap (ShockTrap): tapped, it is thrown at the nearest
## dummy or animal; aimed, it is thrown a set way off along the drag.
## Nothing here can find a real animal: what is hit comes from the group
## "attack_target" only, which is straw dummies and the undead (Undead). The test's stand-in animal (AnimalDummy, the group
## "animal_dummy") is never fired at by the bow; the power has its harmless
## form for it, which startles and takes nothing but nerve: half a part.
##
## A player who has learned the Hunter's class (GameState.learned_class)
## carries this all the time, and in a bear's or a wolf's visit the two
## powers have the same harmless forms for the real animal (Design Bible:
## 'The Hunter's powers in a bear's and a wolf's visit'): animals() is the
## one place that says which animals a power may startle. The bow still
## finds straw dummies only, and during a visit it is put away altogether.
##
## A Warrior (Design Bible: 'The Warrior on the test ground') has the
## sword's slash for the bow and Charge, Stomp and Sweep for powers: see the
## end of this file. In a bear's or a wolf's visit (Design Bible: 'The
## Warrior in a bear's and a wolf's visit') the three have their harmless
## forms for the real animal, and the sword stays at her hip.

## The automatic attack: its reach in cells, the seconds between arrows and
## what one takes.
const AUTO_CELLS: float = 5.0
const AUTO_SECONDS: float = 0.9
const AUTO_DAMAGE: int = 1
## The power: seconds before it is ready again, a tap's reach and an aimed
## shot's, what it takes and how many cells it pushes a dummy back. The wait
## is the Whistling arrow's own: each power says its own when it is built.
const POWER_COOLDOWN: float = 1.0
## The Whistling arrow's wait while a bear or a wolf is out.
const VISIT_COOLDOWN: float = 2.0
## The class whose powers these are (GameState.learned_class).
const HUNTER: StringName = &"hunter"
const MAGE: StringName = &"mage"
const WARRIOR: StringName = &"warrior"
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
## The shock trap: its own wait, a tap's reach, how far an aimed throw (and a
## tap with nothing in reach) lands, and how many can lie out at once.
const TRAP: StringName = &"trap"
const ARROW: StringName = &"arrow"
const TRAP_COOLDOWN: float = 6.0
const TRAP_TAP_CELLS: float = 5.0
const TRAP_CELLS: float = 4.0
const TRAPS_OUT: int = 2
## The Hunter's dog, her third power (Design Bible: 'The Hunter's dog, as
## decided'): its wait, how near her an animal or a straw dummy must be for
## it to be sent, what its bark takes from a ring and how far the animal is
## pushed, and what it does to a straw dummy it jumps at.
const DOG: StringName = &"dog"
const DOG_WAIT: float = 8.0
const DOG_CELLS: float = 8.0
const DOG_SCARE: float = 1.0
const DOG_PUSH: float = 2.0
const DOG_SHORT_ANIMAL: float = 1.0
const DOG_SHORT_DUMMY: float = 0.75
## Added to how short of an animal it stops (the animal's own stand_off, or
## DOG_SHORT_ANIMAL): the dog's own half length, so the pictures do not meet.
const DOG_ROOM: float = 0.35
## Aimed, how near its line an animal or a straw dummy must stand (cells).
const DOG_HALF_CELLS: float = 1.0
const DOG_DAMAGE: int = 3
const DOG_KNOCK: float = 2.0
## The Mage (Design Bible: 'The Mage's powers on the test ground'): her
## three powers and each one's wait, the staff's bolt, and each power's
## numbers. Cells are cells, seconds are seconds.
const ICE: StringName = &"ice"
const WIND: StringName = &"wind"
const BLINK: StringName = &"blink"
const MAGE_WAITS: Dictionary[StringName, float] = {ICE: 8.0, WIND: 5.0, BLINK: 1.0}
const BOLT_SECONDS: float = 1.2
const BOLT_DAMAGE: int = 1
const ICE_TAP_CELLS: float = 6.0
const ICE_CELLS: float = 6.0
const ICE_BURST_CELLS: float = 1.5
const ICE_FREEZE: float = 4.0
const ICE_BURST_FREEZE: float = 3.0
const ICE_HOLD: float = 2.5
## What Ice takes from an animal's ring: half a part, the arrow's.
const ICE_SCARE: float = 0.5
const ICE_DAMAGE: int = 1
const WIND_TAP_CELLS: float = 5.0
const WIND_CELLS: float = 6.0
const WIND_HALF_CELLS: float = 0.75
const WIND_PUSH: float = 3.0
const WIND_DAMAGE: int = 1
const WIND_SCARE: float = 1.0
const BLINK_TAP_CELLS: float = 3.0
const BLINK_CELLS: float = 5.0
## The Warrior (Design Bible: 'The Warrior on the test ground'): her three
## powers and each one's wait, the sword's slash, and each power's numbers.
const CHARGE: StringName = &"charge"
const STOMP: StringName = &"stomp"
const SWEEP: StringName = &"sweep"
const WARRIOR_WAITS: Dictionary[StringName, float] = {CHARGE: 5.0, STOMP: 8.0, SWEEP: 5.0}
## The slash: its reach, the seconds between two, what it takes from each
## straw dummy in its arc, and half the arc's width (120 degrees in all).
const SLASH_CELLS: float = 1.5
const SLASH_SECONDS: float = 0.7
const SLASH_DAMAGE: int = 2
const SLASH_HALF_ARC: float = PI / 3.0
const SLASH_SHOW: float = 0.25
## The sword is in her hand while a straw dummy is this near.
const SWORD_OUT_CELLS: float = 3.0
## Charge: a tap's reach and an aim's, how far she goes with nothing to
## rush at, how far short of a dummy and of an animal she stops, how near
## its line something must stand to be met, and her speed.
const CHARGE_TAP_CELLS: float = 5.0
const CHARGE_CELLS: float = 5.0
const CHARGE_FREE_CELLS: float = 3.0
const CHARGE_SHORT_DUMMY: float = 0.75
const CHARGE_SHORT_ANIMAL: float = 1.0
const CHARGE_HALF_CELLS: float = 0.6
const CHARGE_SPEED: float = 1400.0
const CHARGE_DAMAGE: int = 3
const CHARGE_KNOCK: float = 2.0
const CHARGE_PUSH: float = 2.0
const CHARGE_SCARE: float = 1.0
## Stomp: its reach round her, the seconds it holds, what it takes, and the
## moment after the button that her feet come down.
const STOMP_CELLS: float = 2.0
const STOMP_HOLD: float = 1.5
const STOMP_SCARE: float = 0.5
const STOMP_DAMAGE: int = 1
const STOMP_RAISE: float = 0.18
const STOMP_SHOW: float = 0.5
## Sweep: its reach round her, what it takes and how far it pushes a dummy.
const SWEEP_CELLS: float = 1.5
const SWEEP_SCARE: float = 1.0
const SWEEP_DAMAGE: int = 3
const SWEEP_KNOCK: float = 1.0
const SWEEP_SHOW: float = 0.4

## Arrows loosed by the automatic attack, and the power's shots, since the
## test was switched on: for whoever is counting.
var auto_shots: int = 0
var power_shots: int = 0
var trap_throws: int = 0
var dog_sends: int = 0
## True while she is a Mage (AttackTest sets it from the class learned), and
## what she has cast since the test was switched on.
var mage: bool = false
var bolt_shots: int = 0
var ice_casts: int = 0
var wind_casts: int = 0
var blinks: int = 0
## True while she is a Warrior, and what she has done since she took this up.
var warrior: bool = false
var slashes: int = 0
var charges: int = 0
var stomps: int = 0
var sweeps: int = 0
## How many times each power has been fired by a tap, and by an aim, since
## she took this up: for whoever is counting (the elder's training).
var taps: Dictionary[StringName, int] = {}
var aims: Dictionary[StringName, int] = {}
## Seconds each of the Mage's powers, and of the Warrior's, still has to wait.
var _mage_waits: Dictionary[StringName, float] = {}
## A Charge under way: where she is going, the way, and what she rushes at
## (a straw dummy or an animal, or nothing).
var _charging: bool = false
var _charge_to: Vector2
var _charge_way: Vector2
var _charge_at: Node2D
## Seconds until a Stomp's feet come down, or less than 0 with none raised.
var _stomp_in: float = -1.0

## Seconds she is still dazed for after an undead's swipe (Undead): nothing
## of hers fires meanwhile.
var dazed: float = 0.0

var _auto_wait: float = 0.0
var _cooldown: float = 0.0
## The wait the arrow's last shot set, for the pie on its button.
var _cooldown_from: float = POWER_COOLDOWN
## A tap that came just before the power was ready, waiting for it.
var _early_tap: bool = false
var _trap_cooldown: float = 0.0
## The traps lying out, oldest first.
var _traps: Array[ShockTrap] = []


func player() -> Player:
	return get_parent() as Player


## On foot, outdoors, with no card open.
func active() -> bool:
	var who: Player = player()
	return who != null and who.input_enabled and not who.is_driving() and dazed <= 0.0


## An undead's swipe has landed on her: nothing fires for `seconds`, and a
## Charge or a Stomp under way is lost.
func daze(seconds: float) -> void:
	dazed = maxf(dazed, seconds)
	_charging = false
	_charge_at = null
	_stomp_in = -1.0


## The nearest standing dummy within `cells` of the player, or null.
func nearest(cells: float) -> PracticeDummy:
	var who: Player = player()
	var best: PracticeDummy = null
	var best_away: float = cells * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"attack_target"):
		var dummy: PracticeDummy = node as PracticeDummy
		if dummy == null or not dummy.is_up() or dummy.is_queued_for_deletion():
			continue
		var away: float = dummy.position.distance_to(who.position)
		if away <= best_away:
			best = dummy
			best_away = away
	return best


## A bear or a wolf is out, or a wolf has howled: the bear row's time.
func visit() -> bool:
	var who: Player = player()
	return who != null and (who.bear() != null or who.wolf_time())


## Every animal a power may startle just now: the test's stand-in always, a
## real bear or wolf only for a player who has learned a class.
## Each answers is_about(), body(), startle(from, parts),
## shock(from, parts, hold), freeze(hold, from, parts),
## blow(way, cells, parts) and hold_still(from, parts, hold), and none of
## those can hurt it.
static func animals(tree: SceneTree) -> Array[Node2D]:
	var found: Array[Node2D] = []
	for node: Node in tree.get_nodes_in_group(&"animal_dummy"):
		var stand_in: AnimalDummy = node as AnimalDummy
		if stand_in != null and stand_in.is_about() and not stand_in.is_queued_for_deletion():
			found.append(stand_in)
	if GameState.learned_class != &"":
		for node: Node in tree.get_nodes_in_group(&"bear"):
			var visitor: Bear = node as Bear
			if visitor != null and visitor.is_about() and not visitor.is_queued_for_deletion():
				found.append(visitor)
	return found


## The nearest animal that can be startled within `cells`, or null.
func nearest_animal(cells: float) -> Node2D:
	var who: Player = player()
	var best: Node2D = null
	var best_away: float = cells * Biome.CELL
	for animal: Node2D in animals(get_tree()):
		var away: float = animal.position.distance_to(who.position)
		if away <= best_away:
			best = animal
			best_away = away
	return best


func power_ready() -> bool:
	return active() and _cooldown <= 0.0


## 1 = just used, 0 = ready again.
func power_ratio() -> float:
	return clampf(_cooldown / _cooldown_from, 0.0, 1.0)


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
	var animal: Node2D = nearest_animal(TAP_CELLS)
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


# --- The shock trap ---------------------------------------------------------

func trap_ready() -> bool:
	return active() and _trap_cooldown <= 0.0


## Where a trap thrown along `way` from her feet lands: `cells` off, or the
## last ground before that which can be walked on.
func trap_spot(way: Vector2, cells: float = TRAP_CELLS) -> Vector2:
	var who: Player = player()
	var biome: Biome = who.get(&"_biome") as Biome
	var best: Vector2 = who.position
	var steps: int = int(ceilf(cells * 4.0))
	for i: int in range(1, steps + 1):
		var at: Vector2 = who.position + way.normalized() * cells * Biome.CELL * i / steps
		if biome != null and not biome.is_walkable(biome.world_to_cell(at)):
			break
		best = at
	return best


## The trap, tapped: thrown at the nearest dummy or animal in a tap's reach,
## or with none there the set way off, the way she faces.
func throw_trap_tap() -> bool:
	if not trap_ready():
		return false
	var who: Player = player()
	var target: PracticeDummy = nearest(TRAP_TAP_CELLS)
	var animal: Node2D = nearest_animal(TRAP_TAP_CELLS)
	if animal != null and (target == null or animal.position.distance_to(who.position) < target.position.distance_to(who.position)):
		# Beside the animal, on her side of it: never on it.
		var toward: Vector2 = who.position - animal.position
		_throw(animal.position + toward.normalized() * minf(BESIDE_CELLS * Biome.CELL, toward.length() * 0.5))
	elif target != null:
		_throw(target.position)
	else:
		_throw(trap_spot(Vector2(who.visual.facing(), 0.0)))
	return true


## The trap, aimed: thrown the set way off along `direction`.
func throw_trap_aimed(direction: Vector2) -> bool:
	if not trap_ready() or direction == Vector2.ZERO:
		return false
	_throw(trap_spot(direction))
	return true


## The traps lying out or in the air just now.
func traps() -> Array[ShockTrap]:
	var live: Array[ShockTrap] = []
	for trap: ShockTrap in _traps:
		if is_instance_valid(trap) and not trap.went_off and not trap.is_queued_for_deletion():
			live.append(trap)
	_traps = live
	return live


func _throw(spot: Vector2) -> void:
	var who: Player = player()
	# A third takes the oldest away.
	var out: Array[ShockTrap] = traps()
	while out.size() >= TRAPS_OUT:
		(out.pop_front() as ShockTrap).fizzle()
	who.visual.face(spot.x - who.position.x)
	var trap: ShockTrap = ShockTrap.new()
	who.get_parent().add_child(trap)
	trap.throw(_hand(), spot)
	out.append(trap)
	_traps = out
	_trap_cooldown = TRAP_COOLDOWN
	trap_throws += 1


# --- What a power's button asks, whichever power it is ----------------------

func ready_for(power: StringName) -> bool:
	if power == DOG:
		var dog: Dog = Dog.find(get_tree())
		return active() and _mage_waits.get(DOG, 0.0) <= 0.0 and dog != null and dog.can_go()
	if WARRIOR_WAITS.has(power):
		# One move at a time.
		return active() and not _busy() and _mage_waits.get(power, 0.0) <= 0.0
	if MAGE_WAITS.has(power):
		return active() and _mage_waits.get(power, 0.0) <= 0.0
	return trap_ready() if power == TRAP else power_ready()


## 1 = just used, 0 = ready again.
func ratio_for(power: StringName) -> float:
	if power == DOG:
		return clampf(_mage_waits.get(DOG, 0.0) / DOG_WAIT, 0.0, 1.0)
	if WARRIOR_WAITS.has(power):
		return clampf(_mage_waits.get(power, 0.0) / WARRIOR_WAITS[power], 0.0, 1.0)
	if MAGE_WAITS.has(power):
		return clampf(_mage_waits.get(power, 0.0) / MAGE_WAITS[power], 0.0, 1.0)
	return clampf(_trap_cooldown / TRAP_COOLDOWN, 0.0, 1.0) if power == TRAP else power_ratio()


func tap_for(power: StringName) -> bool:
	var fired: bool = _tap_for(power)
	if fired:
		taps[power] = int(taps.get(power, 0)) + 1
	return fired


func _tap_for(power: StringName) -> bool:
	match power:
		ICE:
			return ice_tap()
		WIND:
			return wind_tap()
		BLINK:
			return blink_tap()
		CHARGE:
			return charge_tap()
		STOMP:
			return stomp()
		SWEEP:
			return sweep()
		DOG:
			return dog_tap()
	return throw_trap_tap() if power == TRAP else fire_tap()


func aimed_for(power: StringName, direction: Vector2) -> bool:
	var fired: bool = _aimed_for(power, direction)
	if fired:
		aims[power] = int(aims.get(power, 0)) + 1
	return fired


func _aimed_for(power: StringName, direction: Vector2) -> bool:
	match power:
		ICE:
			return ice_aimed(direction)
		WIND:
			return wind_aimed(direction)
		BLINK:
			return blink_aimed(direction)
		CHARGE:
			return charge_aimed(direction)
		STOMP:
			# Round her: the drag only says 'go'.
			return direction != Vector2.ZERO and stomp()
		SWEEP:
			return direction != Vector2.ZERO and sweep()
		DOG:
			return dog_aimed(direction)
	return throw_trap_aimed(direction) if power == TRAP else fire_aimed(direction)


## A tap during the wait: only the arrow's short wait keeps one.
func early_for(power: StringName) -> bool:
	return false if power == TRAP or power == DOG or MAGE_WAITS.has(power) or WARRIOR_WAITS.has(power) else tap_early()


# --- The Hunter's dog --------------------------------------------------------
# Design Bible: 'The Hunter's dog, as decided'. The dog is at her side (Dog);
# its button sends it at the nearest animal, or with none in reach the
# nearest straw dummy. It barks an animal back and never touches it.

## What the dog would be sent at just now: the nearest animal within its
## reach of her, or with none the nearest standing straw dummy, or null.
func dog_target() -> Node2D:
	var animal: Node2D = nearest_animal(DOG_CELLS)
	return animal if animal != null else nearest(DOG_CELLS)


## How short of `met` the dog stops to bark, in cells.
func dog_short(met: Node2D) -> float:
	if met is PracticeDummy:
		return DOG_SHORT_DUMMY
	return DOG_ROOM + (float(met.call(&"stand_off")) if met.has_method(&"stand_off") else DOG_SHORT_ANIMAL)


## The dog, tapped: it runs straight in from her side and barks the animal
## away from her. With nothing in reach nothing is sent and nothing spent.
func dog_tap() -> bool:
	var met: Node2D = dog_target()
	if met == null:
		return false
	var to: Vector2 = met.position - player().position
	return _send_dog(met, to.normalized() if to != Vector2.ZERO else Vector2(player().visual.facing(), 0.0))


## What the dog would be sent at along `direction` from her: the first
## animal or standing straw dummy on that line within the dog's reach, or
## null. The line is wide (DOG_HALF_CELLS, and a real bear's or wolf's edge)
## so that a rough aim finds it.
func dog_on_line(direction: Vector2) -> Node2D:
	if direction == Vector2.ZERO:
		return null
	var who: Player = player()
	var way: Vector2 = direction.normalized()
	var standing: Array[Node2D] = animals(get_tree())
	for dummy: PracticeDummy in _dummies_within(DOG_CELLS + 1.0):
		standing.append(dummy)
	var met: Node2D = null
	var best: float = DOG_CELLS * Biome.CELL
	for other: Node2D in standing:
		var to: Vector2 = other.position - who.position
		var along: float = to.dot(way)
		var wide: float = DOG_HALF_CELLS + (float(other.call(&"edge")) if other.has_method(&"edge") else 0.0)
		if along > 0.0 and along <= best and absf(to.cross(way)) <= wide * Biome.CELL:
			met = other
			best = along
	return met


## The dog, aimed: it runs out from her along `direction`, as her other
## powers go, at the first animal or straw dummy on that line, and barks it
## on the same way. With nothing on the line nothing is sent or spent.
func dog_aimed(direction: Vector2) -> bool:
	var met: Node2D = dog_on_line(direction)
	if met == null:
		return false
	return _send_dog(met, direction.normalized())


func _send_dog(met: Node2D, way: Vector2) -> bool:
	var dog: Dog = Dog.find(get_tree())
	if not ready_for(DOG) or dog == null:
		return false
	var dummy: PracticeDummy = met as PracticeDummy
	if not dog.send(met, way, dog_short(met), _dog_barks.bind(met)):
		return false
	player().visual.face(met.position.x - player().position.x)
	_mage_waits[DOG] = DOG_WAIT
	dog_sends += 1
	return true


## The dog's bark lands, the dog standing at `from`. An animal is pushed
## away from the dog, as far as there is ground, and loses a part of its
## ring: it is never hurt. A straw dummy is knocked back.
func _dog_barks(from: Vector2, met: Node2D) -> void:
	if not is_instance_valid(met) or met.is_queued_for_deletion():
		return
	var away: Vector2 = (met.position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.RIGHT
	var dummy: PracticeDummy = met as PracticeDummy
	if dummy != null:
		if dummy.is_up():
			dummy.hit(DOG_DAMAGE, away, _room(dummy.position, away, DOG_KNOCK))
		return
	met.call(&"blow", away, DOG_PUSH, DOG_SCARE)


func _spend() -> void:
	# Two seconds in a bear's or a wolf's visit, one on the test ground.
	_cooldown_from = VISIT_COOLDOWN if visit() else POWER_COOLDOWN
	_cooldown = _cooldown_from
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
	dazed = maxf(0.0, dazed - delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	_trap_cooldown = maxf(0.0, _trap_cooldown - delta)
	for power: StringName in _mage_waits:
		_mage_waits[power] = maxf(0.0, _mage_waits[power] - delta)
	_auto_wait = maxf(0.0, _auto_wait - delta)
	_warrior_process(delta)
	if not active():
		_early_tap = false
	elif _early_tap and _cooldown <= 0.0:
		_early_tap = false
		if fire_tap():
			taps[ARROW] = int(taps.get(ARROW, 0)) + 1
	# While a bear or a wolf is out the bow is put away, straw dummies or not.
	if _auto_wait > 0.0 or not active() or visit():
		return
	if warrior:
		# The sword's slash, by itself, at sword's reach.
		var close: PracticeDummy = nearest(SLASH_CELLS)
		if close != null and not _busy():
			_slash(close)
			auto_shots += 1
			_auto_wait = SLASH_SECONDS
		return
	var target: PracticeDummy = nearest(AUTO_CELLS)
	if target == null:
		return
	if mage:
		# The staff's bolt, by itself, in the bow's place.
		_bolt(target)
		auto_shots += 1
		_auto_wait = BOLT_SECONDS
		return
	var arrow: Arrow = _loose(target.chest() - _hand())
	arrow.target = target
	arrow.damage = AUTO_DAMAGE
	auto_shots += 1
	_auto_wait = AUTO_SECONDS


# --- The Mage ---------------------------------------------------------------
# Design Bible: 'The Mage's powers on the test ground' and 'The Mage's powers
# in a bear's and a wolf's visit'. With `mage` set the staff's bolt takes
# the bow's place and Ice, Wind and Blink the arrow's and the trap's.
# Towards an animal each has only its harmless form (what answers freeze and
# blow): the test's stand-in, and a real bear or wolf in a visit.

## The automatic bolt, weaker than the bow.
func _bolt(target: PracticeDummy) -> void:
	var toward: Vector2 = target.chest() - _hand()
	player().visual.shoot(toward, BOW_SECONDS)
	var shot: MageShot = _shot(toward)
	shot.target = target
	shot.damage = BOLT_DAMAGE
	bolt_shots += 1


func _shot(toward: Vector2) -> MageShot:
	var who: Player = player()
	var shot: MageShot = MageShot.new()
	shot.position = _hand() + toward.normalized() * 30.0
	shot.rotation = toward.angle()
	who.get_parent().add_child(shot)
	return shot


## The nearest animal within `cells` that the Mage's powers have a form for.
func _mage_animal(cells: float) -> Node2D:
	var who: Player = player()
	var best: Node2D = null
	var best_away: float = cells * Biome.CELL
	for animal: Node2D in animals(get_tree()):
		if not animal.has_method(&"freeze"):
			continue
		var away: float = animal.position.distance_to(who.position)
		if away <= best_away:
			best = animal
			best_away = away
	return best


func _fx(kind: OnceFx.Kind, at: Vector2, turn: float = 0.0, big: float = 1.0) -> void:
	var fx: OnceFx = OnceFx.new()
	fx.kind = kind
	fx.position = at
	fx.rotation = turn
	fx.scale = Vector2(big, big)
	fx.z_index = 1
	player().get_parent().add_child(fx)


## Ice, tapped: a shard at the nearest dummy or animal in reach. A dummy is
## frozen and loses a little; an animal is frozen for a moment by a shard
## that lands beside it, and loses nothing. With none in reach nothing is
## cast and nothing is spent.
func ice_tap() -> bool:
	if not ready_for(ICE):
		return false
	var who: Player = player()
	var target: PracticeDummy = nearest(ICE_TAP_CELLS)
	var animal: Node2D = _mage_animal(ICE_TAP_CELLS)
	if animal != null and (target == null or animal.position.distance_to(who.position) < target.position.distance_to(who.position)):
		var toward: Vector2 = who.position - animal.position
		var spot: Vector2 = animal.position + toward.normalized() * minf(BESIDE_CELLS * Biome.CELL, toward.length() * 0.5)
		who.visual.shoot(spot - _hand(), BOW_SECONDS)
		var beside: MageShot = _shot(spot - _hand())
		beside.ice = true
		beside.to_ground = true
		beside.ground = spot
		beside.beside = animal
		beside.hold = ICE_HOLD
		beside.scare = ICE_SCARE
	elif target != null:
		who.visual.shoot(target.chest() - _hand(), BOW_SECONDS)
		var shard: MageShot = _shot(target.chest() - _hand())
		shard.ice = true
		shard.target = target
		shard.damage = ICE_DAMAGE
		shard.freeze = ICE_FREEZE
	else:
		return false
	_spend_mage(ICE)
	ice_casts += 1
	return true


## Ice, aimed: thrown along `direction`, it bursts into frost where it lands
## and freezes every dummy, and the animal, within the burst.
func ice_aimed(direction: Vector2) -> bool:
	if not ready_for(ICE) or direction == Vector2.ZERO:
		return false
	var spot: Vector2 = trap_spot(direction, ICE_CELLS)
	player().visual.shoot(direction, BOW_SECONDS)
	var shard: MageShot = _shot(spot - _hand())
	shard.ice = true
	shard.to_ground = true
	shard.ground = spot
	shard.burst_cells = ICE_BURST_CELLS
	shard.damage = ICE_DAMAGE
	shard.freeze = ICE_BURST_FREEZE
	shard.hold = ICE_HOLD
	shard.scare = ICE_SCARE
	_spend_mage(ICE)
	ice_casts += 1
	return true


## A whirlwind takes a dummy `way`: it loses a little and is pushed as many
## of the push's cells as there is ground for.
func push(dummy: PracticeDummy, way: Vector2) -> void:
	var biome: Biome = player().get(&"_biome") as Biome
	var cells: float = WIND_PUSH
	while cells > 0.0 and biome != null and not biome.is_walkable(biome.world_to_cell(dummy.position + way * cells * Biome.CELL)):
		cells -= 1.0
	dummy.hit(WIND_DAMAGE, way, cells)
	_fx(OnceFx.Kind.DUST, dummy.position)


## A whirlwind sets off from her along `way` and goes `reach` pixels.
func _whirl(way: Vector2, reach: float) -> void:
	var who: Player = player()
	who.visual.shoot(way, BOW_SECONDS)
	var wind: Whirlwind = Whirlwind.new()
	wind.attack = self
	wind.position = who.position + way * Biome.CELL * 0.5
	wind.way = way
	wind.reach = reach - Biome.CELL * 0.5
	who.get_parent().add_child(wind)
	_spend_mage(WIND)
	wind_casts += 1


## Wind, tapped: a whirlwind at the nearest dummy or animal in reach. A dummy
## is pushed back and loses a little; an animal is blown back and startled.
func wind_tap() -> bool:
	if not ready_for(WIND):
		return false
	var who: Player = player()
	var target: PracticeDummy = nearest(WIND_TAP_CELLS)
	var animal: Node2D = _mage_animal(WIND_TAP_CELLS)
	var to: Vector2
	if animal != null and (target == null or animal.position.distance_to(who.position) < target.position.distance_to(who.position)):
		to = animal.position - who.position
	elif target != null:
		to = target.position - who.position
	else:
		return false
	_whirl(to.normalized(), to.length() + Biome.CELL * 0.25)
	return true


## Wind, aimed: a whirlwind along `direction` that takes every dummy, and
## the animal, it passes over.
func wind_aimed(direction: Vector2) -> bool:
	if not ready_for(WIND) or direction == Vector2.ZERO:
		return false
	_whirl(direction.normalized(), WIND_CELLS * Biome.CELL)
	return true


## Blink, tapped: the way she faces. Aimed: along `direction`, farther.
func blink_tap() -> bool:
	return _blink(trap_spot(Vector2(player().visual.facing(), 0.0), BLINK_TAP_CELLS))


func blink_aimed(direction: Vector2) -> bool:
	if direction == Vector2.ZERO:
		return false
	return _blink(trap_spot(direction, BLINK_CELLS))


## She is gone from where she stands and is at `spot`. With nowhere to go
## nothing happens and nothing is spent.
func _blink(spot: Vector2) -> bool:
	var who: Player = player()
	if not ready_for(BLINK) or spot.distance_to(who.position) < Biome.CELL * 0.25:
		return false
	_fx(OnceFx.Kind.BLINK_OUT, who.position)
	who.visual.face(spot.x - who.position.x)
	who.stop()
	who.position = spot
	_fx(OnceFx.Kind.TELEPORT_IN, spot)
	_spend_mage(BLINK)
	blinks += 1
	return true


func _spend_mage(power: StringName) -> void:
	_mage_waits[power] = MAGE_WAITS[power]
	# The automatic bolt waits its turn after a power.
	_auto_wait = maxf(_auto_wait, BOLT_SECONDS * 0.5)


# --- The Warrior ------------------------------------------------------------
# Design Bible: 'The Warrior on the test ground'. With `warrior` set the
# sword's slash takes the bow's place and Charge, Stomp and Sweep the
# arrow's, the trap's and Blink's. Towards an animal each has only its
# harmless form: the test's stand-in, and a real bear or wolf in a visit
# (Design Bible: 'The Warrior in a bear's and a wolf's visit'), where the
# slash is put away with the bow and the sword stays at her hip.

## A Charge is under way, or a Stomp's feet are still in the air.
func _busy() -> bool:
	return _charging or _stomp_in >= 0.0


## The animals her powers have a form for: the test's stand-in, and a real
## bear or wolf in a visit.
func _warrior_animals() -> Array[Node2D]:
	var found: Array[Node2D] = []
	for animal: Node2D in animals(get_tree()):
		if animal.has_method(&"hold_still"):
			found.append(animal)
	return found


## How far short of `met` a Charge stops, in cells: a real bear and a real
## wolf say their own, being bigger than they stand.
func _short_of(met: Node2D) -> float:
	if met is PracticeDummy:
		return CHARGE_SHORT_DUMMY
	return float(met.call(&"stand_off")) if met.has_method(&"stand_off") else CHARGE_SHORT_ANIMAL


## Whether `animal` is within `cells` of her. A real bear's or wolf's reach
## is counted from its edge, not its feet.
func _animal_within(animal: Node2D, cells: float) -> bool:
	var edge: float = float(animal.call(&"edge")) if animal.has_method(&"edge") else 0.0
	return animal.position.distance_to(player().position) <= (cells + edge) * Biome.CELL


## Every standing straw dummy within `cells` of her.
func _dummies_within(cells: float) -> Array[PracticeDummy]:
	var who: Player = player()
	var found: Array[PracticeDummy] = []
	for node: Node in get_tree().get_nodes_in_group(&"attack_target"):
		var dummy: PracticeDummy = node as PracticeDummy
		if dummy != null and dummy.is_up() and not dummy.is_queued_for_deletion() and dummy.position.distance_to(who.position) <= cells * Biome.CELL:
			found.append(dummy)
	return found


## How many of `cells` along `way` from `from` can be stood on, a whole cell
## at a time from the far end.
func _room(from: Vector2, way: Vector2, cells: float) -> float:
	var biome: Biome = player().get(&"_biome") as Biome
	while cells > 0.0 and biome != null and not biome.is_walkable(biome.world_to_cell(from + way * cells * Biome.CELL)):
		cells -= 1.0
	return maxf(0.0, cells)


## The slash: she turns to `target`, the nearest, and every standing dummy
## in the arc round that way loses a little. Straw only: never an animal.
func _slash(target: PracticeDummy) -> void:
	var who: Player = player()
	var toward: Vector2 = (target.position - who.position).normalized()
	if toward == Vector2.ZERO:
		toward = Vector2(who.visual.facing(), 0.0)
	for dummy: PracticeDummy in _dummies_within(SLASH_CELLS):
		var to: Vector2 = dummy.position - who.position
		if dummy == target or absf(toward.angle_to(to)) <= SLASH_HALF_ARC:
			dummy.hit(SLASH_DAMAGE, Vector2.ZERO)
	who.visual.act(&"slash", SLASH_SHOW, toward)
	_fx(OnceFx.Kind.SLASH, who.position + Vector2(0, -40) + toward * 44.0, toward.angle())
	slashes += 1


## Charge, tapped: she rushes at the nearest dummy or animal in reach and
## stops short of it; with none in reach, a little way the way she faces.
func charge_tap() -> bool:
	if not ready_for(CHARGE):
		return false
	var who: Player = player()
	var met: Node2D = nearest(CHARGE_TAP_CELLS)
	for animal: Node2D in _warrior_animals():
		var away: float = animal.position.distance_to(who.position)
		if away <= CHARGE_TAP_CELLS * Biome.CELL and (met == null or away < met.position.distance_to(who.position)):
			met = animal
	if met == null:
		return _charge(Vector2(who.visual.facing(), 0.0), CHARGE_FREE_CELLS, null)
	var to: Vector2 = met.position - who.position
	return _charge(to.normalized() if to != Vector2.ZERO else Vector2(who.visual.facing(), 0.0), to.length() / Biome.CELL, met)


## Charge, aimed: along `direction`, as far as it reaches, stopping short of
## the first dummy or animal on its line.
func charge_aimed(direction: Vector2) -> bool:
	if not ready_for(CHARGE) or direction == Vector2.ZERO:
		return false
	var who: Player = player()
	var way: Vector2 = direction.normalized()
	var met: Node2D = null
	var best: float = CHARGE_CELLS * Biome.CELL
	var standing: Array[Node2D] = []
	for dummy: PracticeDummy in _dummies_within(CHARGE_CELLS + 1.0):
		standing.append(dummy)
	for animal: Node2D in _warrior_animals():
		standing.append(animal)
	for other: Node2D in standing:
		var to: Vector2 = other.position - who.position
		var along: float = to.dot(way)
		# A real bear or wolf is wider than where it stands.
		var wide: float = CHARGE_HALF_CELLS + (float(other.call(&"edge")) if other.has_method(&"edge") else 0.0)
		if along > 0.0 and along <= best and absf(to.cross(way)) <= wide * Biome.CELL:
			met = other
			best = along
	return _charge(way, best / Biome.CELL, met)


## She sets off along `way`: `cells` to what she rushes at (stopping short
## of it), or that far with nothing there, and no farther than the ground.
func _charge(way: Vector2, cells: float, met: Node2D) -> bool:
	var who: Player = player()
	var short: float = _short_of(met) if met != null else 0.0
	who.stop()
	_charge_way = way
	_charge_at = met
	_charge_to = trap_spot(way, maxf(0.0, cells - short)) if cells - short > 0.05 else who.position
	_charging = true
	who.visual.act(&"lunge", maxf(0.3, who.position.distance_to(_charge_to) / CHARGE_SPEED + 0.25), way)
	_fx(OnceFx.Kind.DUST, who.position)
	var lines: OnceFx = OnceFx.new()
	lines.kind = OnceFx.Kind.SPEED
	lines.position = Vector2(0, -40) - way * 30.0
	lines.rotation = way.angle()
	lines.lasts = who.position.distance_to(_charge_to) / CHARGE_SPEED + 0.1
	who.add_child(lines)
	_spend_warrior(CHARGE)
	charges += 1
	return true


## She has got there. A straw dummy she stopped short of is struck and
## knocked back; an animal is only blown back and startled.
func _land() -> void:
	_charging = false
	var who: Player = player()
	var met: Node2D = _charge_at
	_charge_at = null
	_fx(OnceFx.Kind.DUST, who.position)
	if met == null or not is_instance_valid(met) or met.is_queued_for_deletion():
		return
	var dummy: PracticeDummy = met as PracticeDummy
	if dummy == null:
		# The stand-in, or a real bear or wolf: as far as there is ground.
		if met.position.distance_to(who.position) <= (_short_of(met) + 0.5) * Biome.CELL:
			met.call(&"blow", _charge_way, CHARGE_PUSH, CHARGE_SCARE)
		return
	if dummy.is_up() and dummy.position.distance_to(who.position) <= (CHARGE_SHORT_DUMMY + 0.5) * Biome.CELL:
		dummy.hit(CHARGE_DAMAGE, _charge_way, _room(dummy.position, _charge_way, CHARGE_KNOCK))


## Stomp: her fists go up and her feet come down a moment later, and what
## is round her then is held still. It goes off with nothing in reach too.
func stomp() -> bool:
	if not ready_for(STOMP):
		return false
	_stomp_in = STOMP_RAISE
	player().visual.act(&"stomp", STOMP_SHOW, Vector2(player().visual.facing(), 0.0))
	_spend_warrior(STOMP)
	stomps += 1
	return true


func _stomp_lands() -> void:
	var who: Player = player()
	_fx(OnceFx.Kind.SLAM, who.position)
	for dummy: PracticeDummy in _dummies_within(STOMP_CELLS):
		dummy.hold(STOMP_HOLD, STOMP_DAMAGE)
	for animal: Node2D in _warrior_animals():
		if _animal_within(animal, STOMP_CELLS):
			animal.call(&"hold_still", who.position, STOMP_SCARE, STOMP_HOLD)


## Sweep: she spins with the sword out. Every straw dummy round her is
## struck and knocked away; an animal there is only startled, and hops off.
func sweep() -> bool:
	if not ready_for(SWEEP):
		return false
	var who: Player = player()
	who.visual.act(&"spin", SWEEP_SHOW, Vector2(who.visual.facing(), 0.0))
	_fx(OnceFx.Kind.SPIN, who.position + Vector2(0, -34))
	for dummy: PracticeDummy in _dummies_within(SWEEP_CELLS):
		var away: Vector2 = (dummy.position - who.position).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		dummy.hit(SWEEP_DAMAGE, away, _room(dummy.position, away, SWEEP_KNOCK))
	for animal: Node2D in _warrior_animals():
		if _animal_within(animal, SWEEP_CELLS):
			animal.call(&"startle", who.position, SWEEP_SCARE)
	_spend_warrior(SWEEP)
	sweeps += 1
	return true


func _spend_warrior(power: StringName) -> void:
	_mage_waits[power] = WARRIOR_WAITS[power]
	# The slash waits its turn after a power.
	_auto_wait = maxf(_auto_wait, SLASH_SECONDS * 0.5)


## Each frame: a Charge carries her on, a Stomp's feet come down, and the
## sword is in her hand while there is straw to use it on.
func _warrior_process(delta: float) -> void:
	var who: Player = player()
	if who == null:
		return
	if _charging:
		who.position = who.position.move_toward(_charge_to, CHARGE_SPEED * delta)
		if who.position.distance_to(_charge_to) < 0.5:
			_land()
	if _stomp_in >= 0.0:
		_stomp_in -= delta
		if _stomp_in < 0.0:
			_stomp_lands()
	# In a visit it stays at her hip, through her moves too.
	who.visual.sword_away = warrior and visit()
	who.visual.sword_out = warrior and active() and not visit() and nearest(SWORD_OUT_CELLS) != null
