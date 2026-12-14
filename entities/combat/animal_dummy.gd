class_name AnimalDummy
extends Node2D
## A stand-in animal for the attack test (Design Bible: 'The animal dummy and
## the Whistling arrow's harmless form'). It shows how each attack behaves
## towards an animal without a real visit: nothing can hurt it, and the only
## thing that can be done to it is to startle it. Its nerve is the bear's
## ring, drawn the same way: a startle takes one part (the Whistling arrow's
## takes half) and it hops away from the noise; left alone the ring fills back; with none left it runs off,
## and comes back a little later with a full ring.
## It is not a Wolf or a Bear: it starts no visit, eats nothing, is not in
## the groups "bear" or "animal", and nothing of it is saved. Attacks find it
## in the group "animal_dummy", and only to startle it; a shock trap also
## holds it still for a moment, which takes nothing more. The Mage's Ice
## freezes it where it stands and takes nothing at all (freeze); her Wind
## blows it back and startles it (blow). The Warrior's Charge blows it back
## the same way, her Stomp holds it still in the dust (hold_still) and her
## Sweep startles it. The pals can be
## called at it (the group "call_target"): a pal's noise startles it too.
## The picture is the wolf's, at the wolf's height.

enum State { STANDING, FLINCH, FLEEING, AWAY, RETURNING }

## To try the bear instead: its two pictures here, and TALL 130.
const ANGRY: String = "res://art/animals/pixel/wolf_angry.png"
const BACK: String = "res://art/animals/pixel/wolf_back.png"
const TALL: float = 78.0
## The parts of its ring, and the quiet seconds that bring one back.
const RING: int = 6
const REFILL_SECONDS: float = 8.0
## How long a startle stops it for, and how far it hops, in cells.
const FLINCH_SECONDS: float = 1.0
const HOP_CELLS: float = 1.0
## Emptied: how far it runs, how long it stays away, and its speeds.
const RUN_CELLS: float = 6.0
const AWAY_SECONDS: float = 3.0
const FLEE: float = 300.0
const RETURN: float = 90.0
## An arrow's line this close to its middle would be seen going through it:
## such an arrow drops into the ground short of it instead.
const BODY_RADIUS: float = 30.0

var ring: int = RING
var nerve: float = RING
var state: State = State.STANDING
## Startles since it was put up, and times it has run off, for whoever is
## counting.
var startles: int = 0
var runs: int = 0
## Times a shock trap has held it still.
var stuns: int = 0
## Times Ice has frozen it, and times Wind has blown it back.
var freezes: int = 0
var blows: int = 0
## Times the Warrior's Stomp has held it still.
var holds: int = 0

var _biome: Biome
var _home: Vector2
var _quiet: float = 0.0
var _wait: float = 0.0
var _to: Vector2
var _facing: float = -1.0
var _time: float = 0.0
## Seconds a shock trap still holds it where it stands, and whether it runs
## off when that ends (its ring was emptied while it was held).
var _hold: float = 0.0
var _run_next: bool = false
var _run_to: Vector2
## Seconds of ice still on it, for the bits that break off as it ends.
var _frozen: float = 0.0

static var _pictures: Dictionary[String, Texture2D] = {}


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group(&"animal_dummy")
	add_to_group(&"call_target")


func setup(biome: Biome, at: Vector2) -> void:
	_biome = biome
	_home = at
	position = at


## True while it can be startled: not once it has turned to run, or is away.
func is_about() -> bool:
	return (state == State.STANDING or state == State.FLINCH) and not _run_next


## True while a shock trap holds it still.
func is_held() -> bool:
	return _hold > 0.0


## Its middle, for an arrow's line.
func body() -> Vector2:
	return position + Vector2(0, -TALL * 0.45)


## A pal called by the player has made its noise at `from`: a startle of one
## whole part, as a bear takes it.
func hear_charge(from: Vector2) -> bool:
	return startle(from)


## A shock trap goes off at `from`, beside it. It is not hurt: it is held
## still, crackling, for `hold` seconds, `parts` of its ring go at once, and
## when the hold ends it hops away as from any startle, or runs off if its
## ring is empty. False if it has already turned to go.
func shock(from: Vector2, parts: float, hold: float) -> bool:
	if not is_about():
		return false
	stuns += 1
	_hold = hold
	var crackle: OnceFx = OnceFx.new()
	crackle.kind = OnceFx.Kind.ELECTRIFIED
	crackle.lasts = hold
	add_child(crackle)
	return startle(from, parts)


## The Warrior's Stomp shakes the ground at `from`, near it. It is not hurt:
## it stands still for `hold` seconds, in the dust, `parts` of its ring go,
## and then it hops away as from any startle. False if it has already
## turned to go.
func hold_still(from: Vector2, parts: float, hold: float) -> bool:
	if not is_about():
		return false
	holds += 1
	_hold = maxf(_hold, hold)
	var dust: OnceFx = OnceFx.new()
	dust.kind = OnceFx.Kind.DUST
	add_child(dust)
	return startle(from, parts)


## The Mage's Ice closes over it. It is not hurt: it stands frozen for
## `hold` seconds, its ring not filling back, `parts` of its ring go as by a
## noise at `from`, and then the ice breaks off it and it hops away. False
## if it has already turned to go.
func freeze(hold: float, from: Vector2 = Vector2.ZERO, parts: float = 0.0) -> bool:
	if not is_about():
		return false
	freezes += 1
	_hold = maxf(_hold, hold)
	_frozen = hold
	var ice: OnceFx = OnceFx.new()
	ice.kind = OnceFx.Kind.ENCASE
	ice.stays = hold
	ice.speed = 4.0
	# Seen through, so that what is in it still shows.
	ice.modulate.a = 0.8
	ice.scale = Vector2(1.3, 1.3)
	add_child(ice)
	if parts > 0.0:
		startle(from, parts)
	return true


## The Mage's Wind blows it `cells` along `way`, as far as it can stand, and
## startles it: `parts` of its ring go. It is not hurt. False if it has
## already turned to go.
func blow(way: Vector2, cells: float, parts: float) -> bool:
	if not startle(position - way.normalized() * Biome.CELL, parts):
		return false
	blows += 1
	if state == State.FLINCH and not _run_next:
		_to = _far_along(way.normalized(), cells)
	return true


## A noise at `from` (a place on the ground). `parts` of the ring go (one,
## or the Whistling arrow's half) and it hops away from the noise, a cell
## for a whole part; with the ring empty it runs off. False if it has
## already turned to go. This is all an attack can ever do to it.
func startle(from: Vector2, parts: float = 1.0) -> bool:
	if not is_about():
		return false
	startles += 1
	nerve -= parts
	_quiet = 0.0
	var away: Vector2 = (position - from).normalized() if position.distance_to(from) > 1.0 else Vector2.RIGHT
	_facing = signf(from.x - position.x) if absf(from.x - position.x) > 1.0 else _facing
	var shock: OnceFx = OnceFx.new()
	shock.kind = OnceFx.Kind.SHOCK
	# Above the row of dots, so that the part going out can be seen.
	shock.position = Vector2(0, -TALL - 66.0)
	add_child(shock)
	if nerve <= 0.001:
		nerve = 0.0
		runs += 1
		_run_to = _far_along(away, RUN_CELLS)
		if _hold > 0.0:
			# Held by a shock trap: it runs when the hold ends.
			_run_next = true
			_to = position
			state = State.FLINCH
			_wait = 0.0
		else:
			state = State.FLEEING
			_to = _run_to
		queue_redraw()
		return true
	_to = _far_along(away, HOP_CELLS * parts)
	state = State.FLINCH
	_wait = FLINCH_SECONDS
	queue_redraw()
	return true


## The farthest place up to `cells` along `way` it can stand, a quarter cell
## at a time, stopping at the first that cannot be walked.
func _far_along(way: Vector2, cells: float) -> Vector2:
	var best: Vector2 = position
	var steps: int = int(ceilf(cells * 4.0))
	for i: int in range(1, steps + 1):
		var at: Vector2 = position + way * cells * Biome.CELL * i / steps
		if _biome != null and not _biome.is_walkable(_biome.world_to_cell(at)):
			break
		best = at
	return best


func _process(delta: float) -> void:
	_time += delta
	if _frozen > 0.0:
		_frozen = maxf(0.0, _frozen - delta)
		if _frozen <= 0.0:
			var bits: OnceFx = OnceFx.new()
			bits.kind = OnceFx.Kind.SHATTER
			add_child(bits)
	match state:
		State.STANDING, State.FLINCH:
			_quiet += delta
			if _quiet >= REFILL_SECONDS:
				_quiet = 0.0
				nerve = minf(ring, nerve + 1.0)
			if _hold > 0.0:
				# Held where it stands: the hop, or the run, waits.
				_hold = maxf(0.0, _hold - delta)
				_quiet = 0.0
			elif _run_next:
				_run_next = false
				state = State.FLEEING
				_to = _run_to
			elif state == State.FLINCH:
				position = position.move_toward(_to, 200.0 * delta)
				_wait -= delta
				if _wait <= 0.0:
					position = _to
					state = State.STANDING
		State.FLEEING:
			var left: float = position.distance_to(_to)
			modulate.a = clampf(left / (Biome.CELL * 2.0), 0.0, 1.0)
			position = position.move_toward(_to, FLEE * delta)
			if position.distance_to(_to) < 0.5:
				state = State.AWAY
				_wait = AWAY_SECONDS
				modulate.a = 0.0
		State.AWAY:
			_wait -= delta
			if _wait <= 0.0:
				state = State.RETURNING
				nerve = ring
				_quiet = 0.0
				_facing = signf(_home.x - position.x) if absf(_home.x - position.x) > 1.0 else _facing
		State.RETURNING:
			modulate.a = minf(1.0, modulate.a + delta * 2.0)
			position = position.move_toward(_home, RETURN * delta)
			if position.distance_to(_home) < 0.5:
				position = _home
				modulate.a = 1.0
				state = State.STANDING
	queue_redraw()


## Where the dot for one part of the ring is drawn, over its head.
func pip_at(part: int) -> Vector2:
	return Vector2((part - (ring - 1) / 2.0) * 22.0, -TALL - 22.0)


static func _picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load(path)
	return _pictures[path]


func _draw() -> void:
	var away: bool = state == State.FLEEING or state == State.AWAY
	var picture: Texture2D = _picture(BACK if away else ANGRY)
	var extent: Vector2 = picture.get_size()
	var scale_by: float = TALL / _picture(ANGRY).get_size().y
	var wide: float = _picture(ANGRY).get_size().x * scale_by
	# Its shadow, then the ring of its nerve: the bear's, drawn the same way.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, wide * 0.42, Color(0, 0, 0, 0.2))
	if is_about():
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.45))
		var radius: float = wide * 0.62
		var part: float = TAU / ring
		for i: int in ring:
			var from: float = -PI / 2.0 + i * part + 0.07
			var left: float = clampf(nerve - i, 0.0, 1.0)
			draw_arc(Vector2.ZERO, radius, from, from + part - 0.14, 14, Color("5a2a22") if left > 0.0 else Color(1, 1, 1, 0.55), 13.0, true)
			if left > 0.0:
				draw_arc(Vector2.ZERO, radius, from + 0.03, from + part - 0.17, 14, Color("ff6a3d"), maxf(3.0, 8.0 * left), true)
	var lift: float = 0.0
	var shake: float = 0.0
	if state == State.FLINCH:
		shake = roundf(sin(_time * 40.0) * 3.0)
	elif state == State.FLEEING or state == State.RETURNING:
		lift = absf(sin(_time * (14.0 if away else 6.0))) * 5.0
	draw_set_transform(Vector2(shake, -roundf(lift)), 0.0, Vector2((1.0 if away else _facing) * scale_by, scale_by))
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 2.0 - extent.y))
	draw_set_transform(Vector2.ZERO)
	if is_about():
		for i: int in ring:
			var dot: Vector2 = pip_at(i)
			draw_circle(dot, 9.0, Color("5a2a22"))
			# Whole, part gone (a smaller dot), or out.
			var here: float = clampf(nerve - i, 0.0, 1.0)
			draw_circle(dot, 6.0, Color("ff6a3d") if here > 0.999 else Color("fff7e8"))
			if here > 0.001 and here <= 0.999:
				draw_circle(dot, 3.0, Color("ff6a3d"))
