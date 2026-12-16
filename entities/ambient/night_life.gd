class_name NightLife
extends Node2D
## What the wild does after dark: fireflies drifting round the player, eyes
## glowing in the bushes where an animal hides, and a swarm of bats crossing
## now and then. None of it affects play. It is drawn unshaded, so the dark
## that dims the rest of the world leaves these bright.

const FIREFLIES: int = 26
## Fireflies stay within this many cells of the player.
const NEAR_CELLS: float = 10.0
## Eyes catch light a little further out than the light can be seen to reach.
const EYES_STRETCH: float = 1.3
## How strongly the eyes show at their brightest: fainter than a firefly.
const EYES_BRIGHTNESS: float = 0.75
## Seconds between one swarm of bats and the next.
const BAT_WAIT_MIN: float = 16.0
const BAT_WAIT_MAX: float = 34.0
const BAT_SPEED: float = 300.0

var _island: Island
var _fireflies: Array[Dictionary] = []
var _bats: Array[Dictionary] = []
var _next_bats: float = 6.0
var _time: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(island: Island) -> void:
	_island = island
	_rng.randomize()
	z_index = 41
	var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
	unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = unshaded


func _process(delta: float) -> void:
	_time += delta
	var dark: float = DayClock.darkness()
	# No fireflies or bats indoors.
	if dark <= 0.0 or _island.under_roof():
		if not _fireflies.is_empty() or not _bats.is_empty():
			_fireflies.clear()
			_bats.clear()
			queue_redraw()
		return
	var player_pos: Vector2 = _island.player.position
	var reach: float = NEAR_CELLS * Biome.CELL
	# Fireflies and bats keep out of the rain; eyes in a bush still shine.
	var wet: bool = Weather.amount > 0.5
	if wet:
		_fireflies.clear()
		_bats.clear()
	while not wet and _fireflies.size() < FIREFLIES:
		_fireflies.append(_new_firefly(player_pos, reach))
	for i: int in _fireflies.size():
		var fly: Dictionary = _fireflies[i]
		# Left behind by the player: start again somewhere near.
		if (fly.at as Vector2).distance_to(player_pos) > reach * 1.4:
			_fireflies[i] = _new_firefly(player_pos, reach)
			continue
		fly.turn -= delta
		if fly.turn <= 0.0:
			fly.turn = _rng.randf_range(1.0, 3.0)
			fly.goal = (fly.at as Vector2) + Vector2(_rng.randf_range(-80, 80), _rng.randf_range(-60, 60))
		fly.at = (fly.at as Vector2).move_toward(fly.goal, 22.0 * delta)
	# Bats come only once it is properly night.
	if DayClock.is_night() and not wet:
		_next_bats -= delta
		if _next_bats <= 0.0:
			_next_bats = _rng.randf_range(BAT_WAIT_MIN, BAT_WAIT_MAX)
			_send_bats(player_pos)
	for bat: Dictionary in _bats:
		bat.at = (bat.at as Vector2) + Vector2(BAT_SPEED * float(bat.heading), 0) * delta
		bat.life -= delta
	_bats = _bats.filter(func(bat: Dictionary) -> bool: return bat.life > 0.0)
	queue_redraw()


func _new_firefly(player_pos: Vector2, reach: float) -> Dictionary:
	var at: Vector2 = player_pos + Vector2(_rng.randf_range(-reach, reach), _rng.randf_range(-reach * 0.6, reach * 0.6))
	return {"at": at, "goal": at, "turn": 0.0, "phase": _rng.randf() * TAU}


## A swarm crosses the view from one side to the other, above the player.
func _send_bats(player_pos: Vector2) -> void:
	var heading: int = 1 if _rng.randf() < 0.5 else -1
	var start: Vector2 = player_pos + Vector2(-900.0 * heading, _rng.randf_range(-300.0, -120.0))
	for i: int in _rng.randi_range(7, 11):
		_bats.append({
			"at": start + Vector2(_rng.randf_range(-170, 170), _rng.randf_range(-70, 70)),
			"heading": heading, "life": 1900.0 / BAT_SPEED, "phase": _rng.randf() * TAU,
		})


func _draw() -> void:
	var dark: float = DayClock.darkness()
	if dark <= 0.0:
		return
	for fly: Dictionary in _fireflies:
		var glow: float = (0.5 + 0.5 * sin(_time * 2.6 + float(fly.phase))) * dark
		draw_circle(fly.at, 12.0, Color(1.0, 0.95, 0.5, 0.22 * glow))
		draw_circle(fly.at, 3.6, Color(1.0, 0.98, 0.7, glow))
	_draw_eyes()
	for bat: Dictionary in _bats:
		_draw_bat(bat)


## How much light falls on a spot from every lamp, window and lantern.
func light_on(world_pos: Vector2) -> float:
	var total: float = 0.0
	for node: Node in get_tree().get_nodes_in_group(&"glow"):
		total += (node as Glow).light_at(world_pos, EYES_STRETCH)
	return minf(total, 1.0)


## A small pair of eyes in each bush that still hides an animal, blinking
## now and then. Eyes only shine back light: with no lamp or lantern near
## the bush, there is nothing to see.
func _draw_eyes() -> void:
	for node: Node in get_tree().get_nodes_in_group(&"hiding_place"):
		var bush: RustlingBush = node as RustlingBush
		if bush == null or bush.is_found():
			continue
		var lit: float = light_on(bush.position + Vector2(0, -30))
		if lit <= 0.02:
			continue
		# Each bush blinks to its own beat: shut for a moment every few seconds.
		var beat: float = fposmod(_time + bush.position.x * 0.013, 3.7)
		var open: float = 0.15 if beat < 0.16 else 1.0
		var fade: float = EYES_BRIGHTNESS * clampf(lit * 2.5, 0.0, 1.0)
		var at: Vector2 = bush.position + Vector2(0, -30)
		for side: float in [-5.0, 5.0]:
			draw_set_transform(at + Vector2(side, 0), 0.0, Vector2(1.0, open))
			draw_circle(Vector2.ZERO, 3.3, Color(1.0, 0.9, 0.35, fade))
			draw_circle(Vector2.ZERO, 1.3, Color(0.1, 0.08, 0.12, fade))
		draw_set_transform(Vector2.ZERO)


func _draw_bat(bat: Dictionary) -> void:
	var at: Vector2 = (bat.at as Vector2) + Vector2(0, sin(_time * 5.0 + float(bat.phase)) * 14.0)
	var flap: float = sin(_time * 22.0 + float(bat.phase)) * 9.0
	var ink: Color = Color("241f36")
	draw_circle(at, 5.0, ink)
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(
			PackedVector2Array([at, at + Vector2(16 * side, -6 - flap), at + Vector2(22 * side, 4 - flap * 0.5), at + Vector2(9 * side, 5)]),
			ink
		)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -3), at + Vector2(-3, -9), at + Vector2(-1, -4)]), ink)
	draw_colored_polygon(PackedVector2Array([at + Vector2(4, -3), at + Vector2(3, -9), at + Vector2(1, -4)]), ink)
