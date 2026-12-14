class_name Bear
extends Node2D
## Phase 2's first predator. It walks out of the woods above the sanctuary
## towards the garden bed that is furthest grown, to eat what grows there. It
## wants food, never animals, and it is never hurt: the player scares it off
## with noise. Its nerve is a ring of parts under it, the trust ring in
## reverse: each bang of the shovel in range takes one, and so does each pal
## that charges it when called (hear_charge), and with none left it turns and
## runs back to the woods. For a player who has learned a class, its powers
## join in, in their harmless forms only: a startle that takes part of the
## ring (startle), and a shock trap that holds it still for a moment and
## startles it (shock), the Mage's Ice and Wind (freeze, blow) and a
## Warrior's Stomp (hold_still). Nothing here takes anything but nerve. The parts show again as a row of dots
## over its head. Left alone the ring fills back. A thrown
## carrot draws it aside to eat, which buys time. Design Bible: 'Phase 2
## opens' and what follows it.

enum State { COMING, FLINCH, TO_CARROT, EATING, FLEEING, LEAVING }

const ANGRY: String = "res://art/animals/pixel/bear_angry.png"
const BACK: String = "res://art/animals/pixel/bear_back.png"
## How tall the bear stands in the world's pixels. The player is 90. To try
## another size, change this one number (Joey chooses between 130 and 180).
const HEIGHT: float = 130.0
## The parts of its ring to begin with (it grows as bears are turned away:
## GameState.bear_ring), and how far a bang carries, in cells.
const RING: int = 6
const REACH_CELLS: float = 5.0
## One part comes back for every this many seconds with no bang in range.
const REFILL_SECONDS: float = 8.0
const WALK: float = 40.0
const LEAVE: float = 90.0
const FLEE: float = 300.0
## How long it eats at a bed or a carrot, or sniffs about with no bed planted.
const EAT_SECONDS: float = 4.0
## How long a bang stops it for, and how far it steps back.
const FLINCH_SECONDS: float = 1.0
const FLINCH_STEP: float = Biome.CELL
## A Warrior (Design Bible: 'The Warrior in a bear's and a wolf's visit'):
## how far short of it her Charge stops, feet to feet, and how much of it
## stands out from its feet, which her Stomp's and Sweep's reach is counted
## from. In cells.
const STAND_OFF: float = 1.75
const EDGE: float = 0.75
## How far from the bear a thrown carrot lands, in cells.
const CARROT_CELLS: int = 3
const CARROT_FLIGHT: float = 0.5

## For testing a size without changing the file: set before a bear is made.
static var height: float = HEIGHT

## How many parts this bear's ring has, and how many are left. Bangs and
## pals' charges take whole parts; a part partly gone would show thinner.
var ring: int = RING
var nerve: float = RING
var state: State = State.COMING
## What it is eating in State.EATING: &"crop", &"carrot" or &"sniff".
var eating: StringName = &""
## Where a thrown carrot lies (or is flying to), and whether there is one.
var carrot_at: Vector2
var has_carrot: bool = false

var _biome: Biome
var _sanctuary: Sanctuary
var _den: Vector2
## The bed it is after, as the sanctuary's cell, or (-1, -1).
var _bed: Vector2i = Vector2i(-1, -1)
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _quiet: float = 0.0
var _wait: float = 0.0
var _flinch_to: Vector2
var _carrot_from: Vector2
var _carrot_flight: float = 1.0
var _facing: float = 1.0
var _moving: bool = false
var _time: float = 0.0
## Seconds a shock trap still holds it where it stands, and whether it runs
## for the woods when that ends (its ring was emptied while it was held).
var _hold: float = 0.0
var _run_next: bool = false

## True once it has turned to go because it was turned away: scared off by
## noise, or (a wolf) sent home fed.
var turned_away: bool = false

static var _pictures: Dictionary[String, Texture2D] = {}


# What a kind of predator has of its own. The wolf (wolf.gd) answers these
# differently; everything else here is shared.
func _angry() -> String:
	return ANGRY


func _back() -> String:
	return BACK


## How tall it stands in the world's pixels.
func tall() -> float:
	return height


func _ring_parts() -> int:
	return GameState.bear_ring()


func _walk_speed() -> float:
	return WALK


func _refill_seconds() -> float:
	return REFILL_SECONDS


func _flinch_step() -> float:
	return FLINCH_STEP


func stand_off() -> float:
	return STAND_OFF


func edge() -> float:
	return EDGE


## What it does on reaching what it came for: &"crop" or &"sniff".
func _food_kind() -> StringName:
	return &"crop" if _bed.x >= 0 else &"sniff"


## It has gone back into the woods.
func _gone() -> void:
	GameState.bear_left(turned_away)


func setup(biome: Biome, sanctuary: Sanctuary, den: Vector2) -> void:
	_biome = biome
	_sanctuary = sanctuary
	_den = den
	position = den
	ring = _ring_parts()
	nerve = ring
	_head_for_food()


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	add_to_group(&"bear")
	# What the pals can be called at (Player.call_target).
	add_to_group(&"call_target")


## True while it can still be scared or fed: not once it has turned to go.
func is_about() -> bool:
	return state != State.FLEEING and state != State.LEAVING and not _run_next


## True while a shock trap holds it still.
func is_held() -> bool:
	return _hold > 0.0


## Its middle, for an arrow's line, and how near that line may pass before
## the arrow would be seen going through it.
func body() -> Vector2:
	return position + Vector2(0, -tall() * 0.45)


func body_radius() -> float:
	return tall() * 0.38


func in_reach(from: Vector2) -> bool:
	return position.distance_to(from) <= REACH_CELLS * Biome.CELL


## A bang of the shovel. In range it takes one part of the ring and the bear
## flinches a step back; with the ring empty it runs. False out of range.
func hear_bang(from: Vector2) -> bool:
	if not is_about() or not in_reach(from):
		return false
	return _noise(from)


## A pal called by the player has charged up and made its noise at `from`:
## one part of the ring, like a bang, and the flinch is away from the pal.
## The pal has run up to it, so there is no range. False once it has turned
## to go.
func hear_charge(from: Vector2) -> bool:
	if not is_about():
		return false
	return _noise(from)


## A power's harmless form (PlayerAttack): a noise at `from`, a place on the
## ground, that takes `parts` of the ring, with a flinch to match: half a
## part is half the step back and half the stop. No range: the power has its
## own reach. False once it has turned to go. It is never hurt.
func startle(from: Vector2, parts: float = 1.0) -> bool:
	if not is_about():
		return false
	var lines: OnceFx = OnceFx.new()
	lines.kind = OnceFx.Kind.SHOCK
	# Above the row of dots, so that the part going out can be seen.
	lines.position = Vector2(0, -tall() - 66.0)
	add_child(lines)
	return _noise(from, parts)


## A shock trap goes off at `from`, beside it. It is not hurt: it is held
## still, crackling, for `hold` seconds, `parts` of its ring go at once, and
## when the hold ends it flinches away, or runs for the woods if its ring is
## empty. Held, it does not walk, eat or get nerve back; bangs and pals still
## count. False once it has turned to go.
func shock(from: Vector2, parts: float, hold: float) -> bool:
	if not is_about():
		return false
	_hold = hold
	var crackle: OnceFx = OnceFx.new()
	crackle.kind = OnceFx.Kind.ELECTRIFIED
	crackle.lasts = hold
	add_child(crackle)
	return startle(from, parts)


## A Warrior's Stomp shakes the ground under it (Design Bible: 'The Warrior
## in a bear's and a wolf's visit'). It is not hurt: it stands still for
## `hold` seconds, shivering, the ground cracked and dusty at its feet,
## `parts` of its ring go as by a noise at `from`, and when it is let go it
## flinches away, or runs if its ring is empty. Held, it does not walk, eat
## or get nerve back. False once it has turned to go.
func hold_still(from: Vector2, parts: float, hold: float) -> bool:
	if not is_about():
		return false
	_hold = maxf(_hold, hold)
	var cracks: OnceFx = OnceFx.new()
	cracks.kind = OnceFx.Kind.SLAM
	cracks.show_behind_parent = true
	add_child(cracks)
	var dust: OnceFx = OnceFx.new()
	dust.kind = OnceFx.Kind.DUST
	dust.lasts = hold
	add_child(dust)
	return startle(from, parts)


## The Mage's Ice closes over it (Design Bible: 'The Mage's powers in a
## bear's and a wolf's visit'). It is not hurt: it is held still in the ice
## for `hold` seconds, `parts` of its ring go as by a noise at `from`, and
## when the ice breaks it flinches away, or runs if its ring is empty. Held,
## it does not walk, eat or get nerve back. False once it has turned to go.
func freeze(hold: float, from: Vector2 = Vector2.ZERO, parts: float = 0.0) -> bool:
	if not is_about():
		return false
	_hold = maxf(_hold, hold)
	var ice: OnceFx = OnceFx.new()
	ice.kind = OnceFx.Kind.ENCASE
	ice.stays = hold
	ice.speed = 4.0
	# Seen through, so that what is in it still shows.
	ice.modulate.a = 0.8
	ice.scale = Vector2.ONE * (tall() / 60.0)
	add_child(ice)
	if parts > 0.0:
		_noise(from, parts)
	return true


## The Mage's Wind blows it up to `cells` along `way`, as far as there is
## ground, and startles it: `parts` of its ring go. It is not hurt. False
## once it has turned to go.
func blow(way: Vector2, cells: float, parts: float) -> bool:
	var along: Vector2 = way.normalized()
	if not startle(position - along * Biome.CELL, parts):
		return false
	if state == State.FLINCH and not _run_next:
		var best: Vector2 = position
		var steps: int = int(ceilf(cells * 4.0))
		for i: int in range(1, steps + 1):
			var at: Vector2 = position + along * cells * Biome.CELL * i / steps
			if not _biome.is_walkable(_biome.world_to_cell(at)):
				break
			best = at
		_flinch_to = best
	return true


func _noise(from: Vector2, parts: float = 1.0) -> bool:
	nerve -= parts
	_quiet = 0.0
	if nerve <= 0.001:
		nerve = 0.0
		if _hold > 0.0:
			# Held by a shock trap: it runs when the hold ends.
			_run_next = true
			_moving = false
			return true
		_go_home(true)
		return true
	var away: Vector2 = (position - from).normalized() if position.distance_to(from) > 1.0 else Vector2.UP
	_flinch_to = position + away * _flinch_step() * minf(parts, 1.0)
	if not _biome.is_walkable(_biome.world_to_cell(_flinch_to)):
		_flinch_to = position
	_facing = signf(from.x - position.x) if absf(from.x - position.x) > 1.0 else _facing
	state = State.FLINCH
	_wait = FLINCH_SECONDS * minf(parts, 1.0)
	_moving = false
	return true


## A carrot thrown from `from`. It aims itself: it lands a few cells from the
## bear, on its side away from the bed it is after, and the bear goes to it.
## False if it already has one, or has turned to go.
func throw_carrot(from: Vector2) -> bool:
	if not is_about() or has_carrot:
		return false
	var away: Vector2 = position - _food_world()
	away = away.normalized() if away.length() > 1.0 else Vector2.UP
	var cell: Vector2i = _biome.nearest_walkable(_biome.world_to_cell(position + away * CARROT_CELLS * Biome.CELL))
	carrot_at = _biome.cell_to_world(cell)
	has_carrot = true
	_carrot_from = from + Vector2(0, -40)
	_carrot_flight = 0.0
	if state != State.FLINCH:
		_head_for_carrot()
	return true


## Where the food it came for is: its bed, or the middle of the yard.
func _food_world() -> Vector2:
	if _bed.x >= 0 and GameState.bed_state(_bed) != &"" and GameState.bed_state(_bed) != &"empty":
		return _biome.cell_to_world(_sanctuary.origin + _bed)
	return _biome.cell_to_world(_sanctuary.origin + _sanctuary.size_cells / 2)


func _head_for_food() -> void:
	_bed = GameState.bear_bed()
	var food: Vector2 = _food_world()
	var goal: Vector2i = _biome.approach_cell(food, position) if _bed.x >= 0 else _biome.nearest_walkable(_biome.world_to_cell(food))
	_walk_to(_biome.cell_to_world(goal))
	state = State.COMING


func _head_for_carrot() -> void:
	_walk_to(carrot_at)
	state = State.TO_CARROT


func _go_home(scared: bool) -> void:
	_walk_to(_den)
	state = State.FLEEING if scared else State.LEAVING
	turned_away = scared
	has_carrot = false


func _walk_to(world_pos: Vector2) -> void:
	_path = _biome.find_path(position, world_pos)
	_path_index = 0


## Walk along the path. True once at its end.
func _advance(step: float) -> bool:
	_moving = false
	while _path_index < _path.size() and step > 0.0:
		var to: Vector2 = _path[_path_index] - position
		var distance: float = to.length()
		if distance <= step:
			position = _path[_path_index]
			_path_index += 1
			step -= distance
		else:
			position += to / distance * step
			if absf(to.x) > 0.5:
				_facing = signf(to.x)
			step = 0.0
		_moving = true
	return _path_index >= _path.size()


func _process(delta: float) -> void:
	_time += delta
	_carrot_flight = minf(1.0, _carrot_flight + delta / CARROT_FLIGHT)
	if _hold > 0.0:
		# Held where it stands by a shock trap: the flinch, or the run, waits,
		# and so does everything else.
		_hold = maxf(0.0, _hold - delta)
		_moving = false
		if _hold <= 0.0 and _run_next:
			_run_next = false
			_go_home(true)
		queue_redraw()
		return
	if is_about():
		_quiet += delta
		if _quiet >= _refill_seconds():
			_quiet = 0.0
			nerve = minf(ring, nerve + 1.0)
	match state:
		State.COMING:
			if _advance(_walk_speed() * delta):
				state = State.EATING
				eating = _food_kind()
				_wait = EAT_SECONDS
		State.TO_CARROT:
			if _advance(_walk_speed() * 1.5 * delta):
				state = State.EATING
				eating = &"carrot"
				_wait = EAT_SECONDS
		State.FLINCH:
			position = position.move_toward(_flinch_to, 200.0 * delta)
			_wait -= delta
			if _wait <= 0.0:
				if has_carrot:
					_head_for_carrot()
				else:
					_head_for_food()
		State.EATING:
			_moving = false
			_wait -= delta
			if _wait <= 0.0:
				_done_eating()
		State.FLEEING, State.LEAVING:
			var left: float = position.distance_to(_den)
			modulate.a = clampf(left / (Biome.CELL * 2.0), 0.0, 1.0)
			if _advance((FLEE if state == State.FLEEING else LEAVE) * delta):
				_gone()
				queue_free()
	queue_redraw()


func _done_eating() -> void:
	match eating:
		&"carrot":
			has_carrot = false
			_head_for_food()
		&"crop":
			GameState.bear_eats(_bed)
			_go_home(false)
		_:
			_go_home(false)
	eating = &""


## Where the dot for one part of the ring is drawn, over the bear's head.
func pip_at(part: int) -> Vector2:
	return Vector2((part - (ring - 1) / 2.0) * 22.0, -tall() - 22.0)


static func _picture(path: String) -> Texture2D:
	if not _pictures.has(path):
		_pictures[path] = load(path)
	return _pictures[path]


## The size it is drawn at now, for whoever needs to read it from the screen.
func drawn_size() -> Vector2:
	var angry: Vector2 = _picture(_angry()).get_size()
	return angry * (tall() / angry.y)


func _draw() -> void:
	var away: bool = state == State.FLEEING or state == State.LEAVING
	var picture: Texture2D = _picture(_back() if away else _angry())
	var extent: Vector2 = picture.get_size()
	# Both views are drawn to one scale, the side view's.
	var scale_by: float = tall() / _picture(_angry()).get_size().y
	var wide: float = _picture(_angry()).get_size().x * scale_by
	# Its shadow, then the ring of its nerve.
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, wide * 0.42, Color(0, 0, 0, 0.2))
	if not away:
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.45))
		var radius: float = wide * 0.62
		var part: float = TAU / ring
		for i: int in ring:
			var from: float = -PI / 2.0 + i * part + 0.07
			# How much of this part is left: a part partly gone is thinner.
			var left: float = clampf(nerve - i, 0.0, 1.0)
			draw_arc(Vector2.ZERO, radius, from, from + part - 0.14, 14, Color("5a2a22") if left > 0.0 else Color(1, 1, 1, 0.55), 13.0, true)
			if left > 0.0:
				draw_arc(Vector2.ZERO, radius, from + 0.03, from + part - 0.17, 14, Color("ff6a3d"), maxf(3.0, 8.0 * left), true)
	var lift: float = 0.0
	var shake: float = 0.0
	if state == State.FLINCH or _hold > 0.0:
		shake = roundf(sin(_time * 40.0) * 3.0)
	elif state == State.EATING:
		lift = -absf(sin(_time * 7.0)) * 4.0
	elif _moving:
		lift = absf(sin(_time * (14.0 if away else 6.0))) * 5.0
	draw_set_transform(Vector2(shake, -roundf(lift)), 0.0, Vector2((1.0 if away else _facing) * scale_by, scale_by))
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 2.0 - extent.y))
	draw_set_transform(Vector2.ZERO)
	if not away:
		# The ring again as a row of dots over its head, where every part
		# shows: the bear itself hides the back of the ring.
		for i: int in ring:
			var dot: Vector2 = pip_at(i)
			var left: float = clampf(nerve - i, 0.0, 1.0)
			draw_circle(dot, 9.0, Color("5a2a22"))
			# A part partly gone is a smaller dot on the empty one.
			draw_circle(dot, 6.0, Color("ff6a3d") if left >= 1.0 else Color("fff7e8"))
			if left > 0.0 and left < 1.0:
				draw_circle(dot, maxf(2.5, 6.0 * left), Color("ff6a3d"))
	if has_carrot:
		# The carrot, flying in an arc and then lying where it landed.
		var t: float = _carrot_flight
		var at: Vector2 = _carrot_from.lerp(carrot_at, t) + Vector2(0, -sin(t * PI) * 90.0) - position
		draw_set_transform(at, t * TAU if t < 1.0 else 0.6)
		draw_colored_polygon(PackedVector2Array([Vector2(-6, -9), Vector2(6, -9), Vector2(0, 14)]), Color("f28c38"))
		draw_line(Vector2(0, -9), Vector2(-4, -17), Color("4fa35a"), 3.0, true)
		draw_line(Vector2(0, -9), Vector2(4, -17), Color("4fa35a"), 3.0, true)
		draw_set_transform(Vector2.ZERO)
