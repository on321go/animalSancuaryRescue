class_name Undead
extends PracticeDummy
## The first undead (Design Bible: 'Undead targets'): a skeleton at the Bear
## Cave, a skeleton in a bandana at the Wolf Den. Not an animal: it is the
## one thing in the world her bow, staff, sword and powers may hurt, and it
## takes from each exactly what a straw dummy takes, which is why it is one
## (the attacks look in the group "attack_target", where both are). With
## nothing left it crumbles into bones and is gone.
##
## It shuffles about its post in front of the den. It notices her on foot
## within NOTICE_CELLS, walks at her slower than she walks, and gives up
## once she, or it, is LEASH_CELLS from the den. One that notices her, or is
## hit, warns the others standing within CHAIN_CELLS of it in the same room
## ('zone'), which come a moment later with a '!' over them and warn on in
## the same way: a chain takes the ones near each other (Design Bible: 'The
## dens as dungeons'). The two bosses neither warn nor are warned. Within
## reach it winds up, showing its attacking picture, and swipes with a
## short step at her: she is knocked back
## BUMP_CELLS, her powers wait DAZE seconds and the swipe takes its kind's
## 'swipe' from her pool of health (PlayerHealth), which lets nothing else
## land for a moment after. Emptied, she is knocked out and brought home. A pal beside a swipe that lands runs home
## (Pal.flee_home). The pals can be called at it (the group "call_target"):
## a pal's noise takes a little and staggers it.

enum Mind { POST, CHASE, WIND_UP, REST, BACK, LUNGE }

const KINDS: Dictionary[StringName, Dictionary] = {
	&"skeleton": {
		"stand": preload("res://art/undead/pixel/skeleton.png"),
		"attack": preload("res://art/undead/pixel/skeleton_attack.png"),
		"life": 6, "walk": 80.0, "swipe": 2,
	},
	&"bandit": {
		"stand": preload("res://art/undead/pixel/bandit.png"),
		"attack": preload("res://art/undead/pixel/bandit_attack.png"),
		"life": 4, "walk": 105.0, "swipe": 1,
	},
	# The two of the dens' boss rooms (Design Bible: 'The dens' boss rooms'):
	# bones in a bear's and a wolf's shape, and no animal. The Bone Bear is
	# slow, long in winding up and heavy; the Bone Wolf is quick and springs
	# 'lunge' cells in a straight line, the way it was facing as it wound up.
	&"bone_bear": {
		"stand": preload("res://art/undead/pixel/bone_bear.png"),
		"attack": preload("res://art/undead/pixel/bone_bear_attack.png"),
		"life": 14, "walk": 70.0, "swipe": 3,
		"wind_up": 0.8, "reach": 1.5, "swipe_cells": 2.6, "shadow": 58.0, "pile": 1.7,
	},
	&"bone_wolf": {
		"stand": preload("res://art/undead/pixel/bone_wolf.png"),
		"attack": preload("res://art/undead/pixel/bone_wolf_attack.png"),
		"life": 8, "walk": 150.0, "swipe": 2,
		"wind_up": 0.6, "reach": 3.0, "swipe_cells": 1.6, "lunge": 3.0, "shadow": 48.0, "pile": 1.4,
	},
}
## What a note calls each of the two.
const BOSS_NAMES: Dictionary[StringName, String] = {&"bone_bear": "Bone Bear", &"bone_wolf": "Bone Wolf"}
const LUNGE_SECONDS: float = 0.22
const BONES: Texture2D = preload("res://art/undead/pixel/bones.png")
const NOTICE_CELLS: float = 6.0
const LEASH_CELLS: float = 9.0
## How near her it stops to wind up, and how near she must still be for the
## swipe to land.
## It stops inside the reach of a sword's slash (a cell and a half), so a
## Warrior standing her ground can still hit it.
const REACH_CELLS: float = 1.35
const SWIPE_CELLS: float = 2.0
## How far it steps at her as it swipes, and how long the step takes.
const JAB_CELLS: float = 0.5
const JAB_SECONDS: float = 0.1
const WIND_UP: float = 0.5
const REST: float = 0.9
const BUMP_CELLS: float = 2.0
const BUMP_SECONDS: float = 0.18
const DAZE: float = 0.75
## A pal this near a swipe that lands runs home.
const PAL_CELLS: float = 1.75
## What a pal's noise takes, and the seconds it staggers.
const NOISE_DAMAGE: int = 1
const NOISE_STAGGER: float = 1.0
## Left alone at its post this long, it is whole again.
const MEND_SECONDS: float = 8.0
## How far from its post it shuffles, and how long it stands between.
const SHUFFLE_CELLS: float = 0.8
const SHUFFLE_WAIT: Vector2 = Vector2(1.5, 4.0)
const SHUFFLE_SPEED: float = 30.0
## Two of them keep this far apart.
const APART: float = 44.0
const BONES_SECONDS: float = 5.0
const THINK: float = 0.4
## A chain: how near another must stand to be warned, how long after the
## warning it comes, and how long the '!' shows over one that has noticed.
const CHAIN_CELLS: float = 3.0
const CHAIN_WAIT: float = 0.25
const ALERT_SECONDS: float = 0.8

## Whether they warn each other at all: a debug build's 'Chain' button.
static var chain: bool = true

## Sent as it crumbles.
signal crumbled(who: Undead)

var kind: StringName = &"skeleton"
## The den it troubles: &"bear" or &"wolf".
var den: StringName = &"bear"
var max_life: int = 6
var mind: Mind = Mind.POST
## Swipes made, and those that landed on her, for whoever is counting.
var swipes: int = 0
var bumps: int = 0
## How near her it notices, and how far from its den it gives up, in cells:
## a boss room's undead are kept in by the room (DenRoom).
var notice_cells: float = NOTICE_CELLS
var leash_cells: float = LEASH_CELLS
## The room of a den it stands in (DenRoom), or -1 outside: a warning is
## heard only by those of the same room.
var zone: int = -1
## Warned by another: the seconds left before it comes, or 0. And how long
## its '!' still shows.
var warned: float = 0.0
var alert: float = 0.0

var _island: Island
var _post: Vector2
var _den_at: Vector2
var _clock: float = 0.0
var _facing: float = -1.0
var _alone: float = 0.0
var _shuffle_to: Vector2
var _shuffle_wait: float = 1.0
var _walking: bool = false
## The way it is walking, found again every THINK seconds.
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _think: float = 0.0
## A spring: the way it goes, set as it winds up, and its two ends.
var _lunge_way: Vector2 = Vector2.RIGHT
var _lunge_from: Vector2
var _lunge_to: Vector2
## The short step at her as it swipes: its speed and the seconds left of it.
var _jab: Vector2 = Vector2.ZERO
var _jab_left: float = 0.0


func _init() -> void:
	super._init()
	# Not straw: the training ground counts and clears its own.
	remove_from_group(&"practice_dummy")
	add_to_group(&"undead")
	add_to_group(&"call_target")


## `at` is its post, `den_at` the den's own place, both in the world.
func place(island: Island, what: StringName, which_den: StringName, at: Vector2, den_at: Vector2) -> void:
	_island = island
	kind = what
	den = which_den
	max_life = int(KINDS[kind]["life"])
	life = max_life
	_post = at
	_den_at = den_at
	_shuffle_to = at
	setup(island, at)
	# Seen first at night.
	add_child(Glow.make(Vector2(0, -56), 120.0, 0.6))


## Whether one that still stands is within `cells` of `at`.
static func near(tree: SceneTree, at: Vector2, cells: float) -> bool:
	for node: Node in tree.get_nodes_in_group(&"undead"):
		var one: Undead = node as Undead
		if one != null and one.is_about() and one.position.distance_to(at) <= cells * Biome.CELL:
			return true
	return false


## A number of its kind's, or `otherwise` where its kind has none.
func _of_kind(what: String, otherwise: float) -> float:
	return float(KINDS[kind].get(what, otherwise))


func is_boss() -> bool:
	return BOSS_NAMES.has(kind)


func is_about() -> bool:
	return is_up() and not is_queued_for_deletion()


## A pal's noise: a little taken, and a stagger.
func hear_charge(_from: Vector2) -> bool:
	if not is_about():
		return false
	hit(NOISE_DAMAGE, Vector2.ZERO)
	if is_up():
		stunned = maxf(stunned, NOISE_STAGGER)
	return true


func hit(amount: int, from: Vector2, knock: float = 0.0) -> void:
	if not is_up():
		return
	super.hit(amount, from, knock)
	_alone = 0.0
	if mind == Mind.POST or mind == Mind.BACK:
		# Whatever hit it, it comes looking.
		_notice()
	if life <= 0:
		_crumble()


func _crumble() -> void:
	var pile: Sprite2D = Sprite2D.new()
	pile.texture = BONES
	pile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pile.centered = false
	pile.offset = Vector2(-roundf(BONES.get_width() / 2.0), 2.0 - BONES.get_height())
	pile.position = position
	pile.scale = Vector2.ONE * _of_kind("pile", 1.0)
	pile.add_to_group(&"bones")
	get_parent().add_child(pile)
	var fade: Tween = pile.create_tween()
	fade.tween_interval(BONES_SECONDS)
	fade.tween_property(pile, "modulate:a", 0.0, 1.0)
	fade.tween_callback(pile.queue_free)
	var dust: OnceFx = OnceFx.new()
	dust.kind = OnceFx.Kind.DUST
	dust.position = position
	get_parent().add_child(dust)
	crumbled.emit(self)
	queue_free()


func _process(delta: float) -> void:
	super._process(delta)
	_walking = false
	alert = maxf(0.0, alert - delta)
	if not is_up() or _knock < 1.0 or not is_instance_valid(_island):
		return
	if stunned > 0.0:
		# Held, frozen or staggered: a wind-up is lost, and a warning.
		_jab_left = 0.0
		if mind == Mind.WIND_UP or mind == Mind.LUNGE:
			mind = Mind.CHASE
		warned = 0.0
		return
	if _jab_left > 0.0:
		position += _jab * minf(delta, _jab_left)
		_jab_left -= delta
	var who: Player = _island.player
	if who == null or not who.input_enabled:
		return
	var on_foot: bool = not who.is_driving() and not _island.indoors()
	var away: float = position.distance_to(who.position) / Biome.CELL
	var in_bounds: bool = on_foot and who.position.distance_to(_den_at) <= leash_cells * Biome.CELL
	if warned > 0.0 and (mind == Mind.POST or mind == Mind.BACK):
		warned -= delta
		if warned <= 0.0:
			warned = 0.0
			# With her gone meanwhile there is nothing to come at.
			if in_bounds:
				_notice()
				return
	match mind:
		Mind.POST:
			_alone += delta
			if _alone >= MEND_SECONDS and life < max_life:
				life = max_life
			if in_bounds and away <= notice_cells:
				_notice()
			else:
				_shuffle(delta)
		Mind.CHASE:
			if not in_bounds or position.distance_to(_den_at) > leash_cells * Biome.CELL:
				mind = Mind.BACK
			elif away <= _of_kind("reach", REACH_CELLS):
				mind = Mind.WIND_UP
				_clock = _of_kind("wind_up", WIND_UP)
				_facing = signf(who.position.x - position.x) if who.position.x != position.x else _facing
				_lunge_way = (who.position - position).normalized() if who.position != position else Vector2(_facing, 0.0)
			else:
				_go(who.position, float(KINDS[kind]["walk"]) * delta, delta)
		Mind.WIND_UP:
			_clock -= delta
			if _clock <= 0.0 and _of_kind("lunge", 0.0) > 0.0:
				# It springs the way it was facing, as far as there is ground.
				_lunge_from = position
				_lunge_to = position
				for i: int in range(1, int(_of_kind("lunge", 0.0) * 4.0) + 1):
					var at: Vector2 = position + _lunge_way * Biome.CELL * i / 4.0
					if not _island.is_walkable(_island.world_to_cell(at)):
						break
					_lunge_to = at
				mind = Mind.LUNGE
				_clock = LUNGE_SECONDS
			elif _clock <= 0.0:
				_swipe(who, on_foot)
				mind = Mind.REST
				_clock = REST
		Mind.LUNGE:
			_clock -= delta
			position = _lunge_from.lerp(_lunge_to, clampf(1.0 - _clock / LUNGE_SECONDS, 0.0, 1.0))
			if _clock <= 0.0:
				_swipe(who, on_foot)
				mind = Mind.REST
				_clock = REST
		Mind.REST:
			_clock -= delta
			if _clock <= 0.0:
				mind = Mind.CHASE
		Mind.BACK:
			if in_bounds and away <= notice_cells * 0.66:
				_notice()
			elif position.distance_to(_post) <= 4.0:
				mind = Mind.POST
				_alone = 0.0
				_shuffle_to = _post
			else:
				_go(_post, float(KINDS[kind]["walk"]) * delta, delta)


## It has seen her and comes. Whoever is come at has found the den too,
## however far from its mouth that was.
func _notice() -> void:
	mind = Mind.CHASE
	_think = 0.0
	warned = 0.0
	alert = ALERT_SECONDS
	GameState.find_den(den)
	_warn()


## The chain: every other of its den standing at its post, or on its way
## back there, within CHAIN_CELLS and in the same room, comes a moment
## later, and warns on from where it stands. A boss neither warns nor is
## warned.
func _warn() -> void:
	if not chain or is_boss() or not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group(&"undead"):
		var other: Undead = node as Undead
		if other == null or other == self or not other.is_about() or other.is_boss() or other.den != den or other.zone != zone:
			continue
		if (other.mind == Mind.POST or other.mind == Mind.BACK) and other.warned <= 0.0 and other.position.distance_to(position) <= CHAIN_CELLS * Biome.CELL:
			other.warned = CHAIN_WAIT
			other.alert = CHAIN_WAIT + ALERT_SECONDS


## Towards `to` by the way that can be walked (found again every THINK
## seconds), `far` pixels of it; straight at it with no way found.
func _go(to: Vector2, far: float, delta: float) -> void:
	_think -= delta
	if _think <= 0.0:
		_think = THINK
		_path = _island.find_path(position, to)
		if _path.size() > 1:
			_path.remove_at(0)
		_path_index = 0
	while _path_index < _path.size() - 1 and position.distance_to(_path[_path_index]) <= far + 2.0:
		_path_index += 1
	# A way that was found is walked as it lies, corners and all.
	if _path_index >= _path.size() - 1:
		_step(to, far, not _path.is_empty() and _island.is_walkable(_island.world_to_cell(to)))
	else:
		_step(_path[_path_index], far, true)


## A little way from its post and back, with a wait between.
func _shuffle(delta: float) -> void:
	if position.distance_to(_shuffle_to) > 2.0:
		_step(_shuffle_to, SHUFFLE_SPEED * delta)
		return
	_shuffle_wait -= delta
	if _shuffle_wait > 0.0:
		return
	_shuffle_wait = randf_range(SHUFFLE_WAIT.x, SHUFFLE_WAIT.y)
	var to: Vector2 = _post + Vector2(randf_range(-1.0, 1.0), randf_range(-0.4, 0.4)) * SHUFFLE_CELLS * Biome.CELL
	if _island.is_walkable(_island.world_to_cell(to)):
		_shuffle_to = to


## A step of `far` pixels towards `to`, round what cannot be walked on and
## clear of the others. `sure`: the straight step is on a way already found,
## and is taken whatever the ground under it says.
func _step(to: Vector2, far: float, sure: bool = false) -> void:
	var way: Vector2 = to - position
	if way.length() <= far:
		position = to
		return
	way = way.normalized()
	var clear: Vector2 = way
	for node: Node in get_tree().get_nodes_in_group(&"undead"):
		var other: Undead = node as Undead
		if other != null and other != self and other.is_about():
			var off: Vector2 = position - other.position
			if off.length() < APART and off != Vector2.ZERO:
				clear = (clear + off.normalized() * 0.8).normalized()
	# Clear of the others if it can; past them if that is the only way.
	for move: Vector2 in [clear, way, Vector2(way.x, 0.0), Vector2(0.0, way.y)]:
		if move == Vector2.ZERO:
			continue
		var next: Vector2 = position + move.normalized() * far
		if (sure and move == way) or _island.is_walkable(_island.world_to_cell(next)):
			position = next
			_walking = true
			if absf(move.x) > 0.2:
				_facing = signf(move.x)
			return


## The swipe. If she is still in reach she is knocked back, as far as there
## is ground, her powers wait and it takes from her pool; a pal beside it
## runs home.
func _swipe(who: Player, on_foot: bool) -> void:
	swipes += 1
	var away: Vector2 = who.position - position
	# The blow goes the way she is, from a short step at her.
	var way: Vector2 = away.normalized() if away.length() > 1.0 else Vector2(_facing, 0.0)
	var slash: OnceFx = OnceFx.new()
	slash.kind = OnceFx.Kind.SLASH
	slash.position = position + Vector2(0, -44) + way * 72.0
	slash.rotation = way.angle()
	get_parent().add_child(slash)
	if _of_kind("lunge", 0.0) <= 0.0:
		var to: Vector2 = position + way * minf(JAB_CELLS * Biome.CELL, maxf(0.0, away.length() - 0.8 * Biome.CELL))
		if _island.is_walkable(_island.world_to_cell(to)):
			_jab = (to - position) / JAB_SECONDS
			_jab_left = JAB_SECONDS
	# A pal beside it has a fright, whether or not the swipe finds her.
	for node: Node in get_tree().get_nodes_in_group(&"pal"):
		var pal: Pal = node as Pal
		if pal != null and pal.position.distance_to(position) <= PAL_CELLS * Biome.CELL:
			pal.flee_home()
	if not on_foot or away.length() > _of_kind("swipe_cells", SWIPE_CELLS) * Biome.CELL:
		return
	if strike(self, _facing, who, _island, int(KINDS[kind]["swipe"])):
		bumps += 1


## A blow from `from` lands on her: she is knocked back BUMP_CELLS as far as
## there is ground, her powers wait DAZE seconds and `amount` is taken from
## her pool. False, and nothing done, in the moment after another blow has
## landed or once she is out. A straw dummy that fights back uses it too
## (PracticeDummy.fights).
static func strike(from: Node2D, facing: float, who: Player, ground: Biome, amount: int) -> bool:
	var pool: PlayerHealth = who.get_node_or_null(^"Health") as PlayerHealth
	if pool != null and not pool.can_be_hit():
		return false
	var away: Vector2 = who.position - from.position
	var way: Vector2 = away.normalized() if away != Vector2.ZERO else Vector2(facing, 0.0)
	var to: Vector2 = who.position
	for i: int in range(1, int(BUMP_CELLS * 4.0) + 1):
		var at: Vector2 = who.position + way * Biome.CELL * i / 4.0
		if not ground.is_walkable(ground.world_to_cell(at)):
			break
		to = at
	who.stop()
	var carried: PlayerAttack = who.get_node_or_null(^"Attack") as PlayerAttack
	if carried != null:
		carried.daze(DAZE)
	var push: Tween = who.create_tween()
	push.tween_property(who, "position", to, BUMP_SECONDS).set_ease(Tween.EASE_OUT)
	var stars: OnceFx = OnceFx.new()
	stars.kind = OnceFx.Kind.SHOCK
	stars.position = Vector2(0, -70)
	who.add_child(stars)
	if pool != null:
		pool.hurt(amount)
	return true


func _draw() -> void:
	var winding: bool = mind == Mind.WIND_UP or mind == Mind.LUNGE or (mind == Mind.REST and _clock > REST - 0.3)
	var picture: Texture2D = KINDS[kind]["attack" if winding else "stand"]
	var extent: Vector2 = picture.get_size()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, _of_kind("shadow", 26.0), Color(0, 0, 0, 0.2))
	var lift: float = roundf(absf(sin(_time * 7.0)) * 3.0) if _walking else 0.0
	# It leans back as it winds up and forward as it swipes.
	var lean: float = 0.0
	if mind == Mind.WIND_UP:
		lean = -6.0 * (1.0 - _clock / _of_kind("wind_up", WIND_UP))
	elif winding:
		lean = 8.0
	var tint: Color = Color.WHITE
	if frozen > 0.0:
		tint = Color(0.72, 0.88, 1.0)
	elif _hit_time >= 0.0:
		tint = Color(1.0, 0.72, 0.68)
	draw_set_transform(Vector2(roundf(lean * _facing), -lift), 0.0, Vector2(_facing, 1.0))
	draw_texture(picture, Vector2(-roundf(extent.x / 2.0), 2.0 - extent.y), tint)
	draw_set_transform(Vector2.ZERO)
	# It has noticed her, or been warned: a '!' over its head for a moment.
	if alert > 0.0 and is_up():
		var top: Vector2 = Vector2(0.0, -maxf(132.0, (KINDS[kind]["stand"] as Texture2D).get_height() + 40.0) - roundf(minf(alert, 0.2) * 30.0))
		draw_rect(Rect2(top + Vector2(-7, -22), Vector2(14, 34)), Color("3a2a22"))
		draw_rect(Rect2(top + Vector2(-4, -19), Vector2(8, 18)), Color("ffd24a"))
		draw_rect(Rect2(top + Vector2(-4, 3), Vector2(8, 6)), Color("ffd24a"))
	# What is left of it, as dots over its head, once it has been hit.
	if life < max_life:
		var over: float = maxf(112.0, (KINDS[kind]["stand"] as Texture2D).get_height() + 20.0)
		for i: int in max_life:
			var dot: Vector2 = Vector2((i - (max_life - 1) / 2.0) * 14.0, -over).round()
			draw_rect(Rect2(dot - Vector2(6, 6), Vector2(12, 12)), Color("5a4a42"))
			draw_rect(Rect2(dot - Vector2(4, 4), Vector2(8, 8)), Color("b565d8") if i < life else Color("fff7e8"))
