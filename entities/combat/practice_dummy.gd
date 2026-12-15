class_name PracticeDummy
extends Node2D
## A straw training dummy for the attack test (Design Bible: 'The attack test
## on the girl'). It takes hits, shows what is left of it as dots, falls when
## nothing is left and stands up again a little later. One of the three walks
## slowly back and forth. An attack can find it and the undead (Undead, which
## is one of these with a mind of its own) and nothing else: the attacks look
## in the group "attack_target" and nowhere else.
## The picture is the Village pack's dummy, drawn at twice its size.

const SHEET: Texture2D = preload("res://art/combat/pixel/dummy.png")
const FRAME: Vector2 = Vector2(68, 71)
const FRAMES: int = 7
const FRAME_SECONDS: float = 0.07
## The frame's point that stands on the ground.
const FOOT: Vector2 = Vector2(33, 70)
const BIG: float = 2.0
## Where an arrow lands on it, from its feet.
const CHEST: Vector2 = Vector2(0, -78)
const LIFE: int = 6
const DOWN_SECONDS: float = 3.0
const WALK: float = 30.0
const KNOCK_SECONDS: float = 0.15
## An arrow passing this close to its chest hits it.
const HIT_RADIUS: float = 34.0

var life: int = LIFE
var down: float = 0.0
## How far it walks to each side of where it was put, or 0 to stand still.
var walk_cells: float = 0.0
## Hits taken since it was put up, for whoever is counting.
var hits: int = 0
## Seconds it is still stunned for (a shock trap), and the times it has been.
var stunned: float = 0.0
var stuns: int = 0
## Seconds it is still frozen for (the Mage's Ice), and the times it has been.
var frozen: float = 0.0
var freezes: int = 0
## Times a Stomp has held it.
var holds: int = 0

var _biome: Biome
var _home: Vector2
var _heading: float = 1.0
var _hit_time: float = -1.0
var _knock_from: Vector2
var _knock_to: Vector2
var _knock: float = 1.0
var _time: float = 0.0

## A debug build's 'Straw: fights' (SettingsCard): straw fights back, so
## her health can be tried at the training ground. One of straw (not an
## Undead) with her on foot within FIGHT_CELLS winds up for FIGHT_WIND_UP
## seconds, turning red, and lands a blow as an undead's (Undead.strike)
## that takes FIGHT_TAKES; then it rests. Not saved, and off at each start.
static var fights: bool = false
const FIGHT_CELLS: float = 1.5
const FIGHT_WIND_UP: float = 0.6
const FIGHT_REST: float = 0.9
const FIGHT_TAKES: int = 2
## Blows it has landed, for whoever is counting.
var blows: int = 0
var _wind: float = 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group(&"practice_dummy")
	# What an attack may find: straw, and the undead (Undead).
	add_to_group(&"attack_target")


func setup(biome: Biome, at: Vector2, walk: float = 0.0) -> void:
	_biome = biome
	_home = at
	position = at
	walk_cells = walk


func is_up() -> bool:
	return down <= 0.0


func chest() -> Vector2:
	return position + CHEST


## An arrow lands. `from` is the way it was flying; `knock` cells it is pushed.
func hit(amount: int, from: Vector2, knock: float = 0.0) -> void:
	if not is_up():
		return
	hits += 1
	life = maxi(0, life - amount)
	_hit_time = 0.0
	if knock > 0.0 and from != Vector2.ZERO:
		var to: Vector2 = position + from.normalized() * knock * Biome.CELL
		if _biome == null or _biome.is_walkable(_biome.world_to_cell(to)):
			_knock_from = position
			_knock_to = to
			_knock = 0.0
			_home += to - position
	var fx: OnceFx = OnceFx.new()
	fx.kind = OnceFx.Kind.SPARK if life > 0 else OnceFx.Kind.SPLINTER
	fx.position = CHEST if life > 0 else Vector2(0, -20)
	add_child(fx)
	if life <= 0:
		down = DOWN_SECONDS
	queue_redraw()


## A shock trap goes off under it: `amount` is taken, and if it still stands
## it is held where it is for `seconds`, crackling.
func shock(seconds: float, amount: int) -> void:
	if not is_up():
		return
	stuns += 1
	hit(amount, Vector2.ZERO)
	if not is_up():
		return
	stunned = seconds
	var crackle: OnceFx = OnceFx.new()
	crackle.kind = OnceFx.Kind.ELECTRIFIED
	crackle.lasts = seconds
	add_child(crackle)


## The Warrior's Stomp shakes the ground under it: `amount` is taken, and if
## it still stands it is held where it is for `seconds`, in the dust.
func hold(seconds: float, amount: int) -> void:
	if not is_up():
		return
	holds += 1
	hit(amount, Vector2.ZERO)
	if not is_up():
		return
	stunned = seconds
	var dust: OnceFx = OnceFx.new()
	dust.kind = OnceFx.Kind.DUST
	add_child(dust)


## Ice closes over it: `amount` is taken, and if it still stands it is held
## where it is for `seconds`, in the ice, which then breaks off it.
func freeze(seconds: float, amount: int) -> void:
	if not is_up():
		return
	freezes += 1
	hit(amount, Vector2.ZERO)
	if not is_up():
		return
	stunned = seconds
	frozen = seconds
	var ice: OnceFx = OnceFx.new()
	ice.kind = OnceFx.Kind.ENCASE
	ice.stays = seconds
	ice.speed = 4.0
	# Seen through, so that what is in it still shows.
	ice.modulate.a = 0.8
	add_child(ice)


func _process(delta: float) -> void:
	_time += delta
	if frozen > 0.0:
		frozen = maxf(0.0, frozen - delta)
		if frozen <= 0.0 and is_up():
			var bits: OnceFx = OnceFx.new()
			bits.kind = OnceFx.Kind.SHATTER
			add_child(bits)
	if _hit_time >= 0.0:
		_hit_time += delta
		if _hit_time >= FRAMES * FRAME_SECONDS:
			_hit_time = -1.0
	if _knock < 1.0:
		_knock = minf(1.0, _knock + delta / KNOCK_SECONDS)
		position = _knock_from.lerp(_knock_to, _knock)
	elif down > 0.0:
		down -= delta
		if down <= 0.0:
			life = LIFE
	elif stunned > 0.0:
		stunned = maxf(0.0, stunned - delta)
	elif walk_cells > 0.0:
		position.x += _heading * WALK * delta
		if absf(position.x - _home.x) >= walk_cells * Biome.CELL:
			position.x = _home.x + _heading * walk_cells * Biome.CELL
			_heading = -_heading
	_fight(delta)
	queue_redraw()


func _fight(delta: float) -> void:
	var who: Player = _biome.player if is_instance_valid(_biome) else null
	var may: bool = fights and is_in_group(&"practice_dummy") and is_up() and _knock >= 1.0 and stunned <= 0.0 and frozen <= 0.0
	if not may or who == null or not who.input_enabled or who.is_driving():
		_wind = minf(_wind, 0.0)
		modulate = Color.WHITE
		return
	if _wind < 0.0:
		_wind = minf(0.0, _wind + delta)
	elif who.position.distance_to(position) <= FIGHT_CELLS * Biome.CELL or _wind > 0.0:
		_wind += delta
	modulate = Color.WHITE.lerp(Color(1.0, 0.6, 0.55), clampf(_wind / FIGHT_WIND_UP, 0.0, 1.0))
	if _wind >= FIGHT_WIND_UP:
		_wind = -FIGHT_REST
		var side: float = signf(who.position.x - position.x) if who.position.x != position.x else 1.0
		var slash: OnceFx = OnceFx.new()
		slash.kind = OnceFx.Kind.SLASH
		slash.position = position + Vector2(side * 40.0, -44.0)
		slash.rotation = 0.0 if side > 0.0 else PI
		get_parent().add_child(slash)
		if who.position.distance_to(position) <= FIGHT_CELLS * Biome.CELL and Undead.strike(self, side, who, _biome, FIGHT_TAKES):
			blows += 1


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.18))
	var at: int = 0
	if _hit_time >= 0.0:
		at = mini(int(_hit_time / FRAME_SECONDS), FRAMES - 1)
	var source: Rect2 = Rect2(Vector2(at * FRAME.x, 0), FRAME)
	if not is_up():
		# Knocked flat, on its back, until it stands up again.
		var fall: float = clampf((DOWN_SECONDS - down) / 0.25, 0.0, 1.0)
		var rise: float = clampf(down / 0.25, 0.0, 1.0)
		draw_set_transform(Vector2(0, -6), -PI / 2.0 * minf(fall, rise), Vector2(BIG, BIG))
	else:
		# A walking one bobs a little as it goes.
		var bob: float = roundf(absf(sin(_time * 6.0)) * 2.0) if walk_cells > 0.0 and _knock >= 1.0 and stunned <= 0.0 else 0.0
		draw_set_transform(Vector2(0, -bob), 0.0, Vector2(BIG, BIG))
	draw_texture_rect_region(SHEET, Rect2(-FOOT, FRAME), source)
	draw_set_transform(Vector2.ZERO)
	# What is left of it, as dots over its head, once it has been hit.
	if is_up() and life < LIFE:
		for i: int in LIFE:
			var dot: Vector2 = Vector2((i - (LIFE - 1) / 2.0) * 14.0, -150.0).round()
			draw_rect(Rect2(dot - Vector2(6, 6), Vector2(12, 12)), Color("5a4a42"))
			draw_rect(Rect2(dot - Vector2(4, 4), Vector2(8, 8)), Color("ff6a3d") if i < life else Color("fff7e8"))
