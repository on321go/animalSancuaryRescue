class_name Dog
extends Interactable
## The Hunter's dog, her third power, from level 7 (Design Bible: 'The
## Hunter's dog, as decided'). It is the Rottweiler. It is her own and not a
## pal: no spot in the pal space, not one of the three, no treat, no card and
## no name; a tap pets it.
##
## While she is a Hunter it is always at her side: it trots after her in a
## place of its own, runs beside the wagon, turns up beside her when she goes
## through a sign or a door, and hangs back as pals do while she befriends a
## wild animal. While she is a Mage or a Warrior it waits at the sanctuary,
## beside the pal space, and cannot be sent.
##
## Sent by its button (PlayerAttack.dog_tap, dog_aimed) it runs at an animal,
## stops short of it on the side it was told, turns to its angry picture and
## barks. What the bark does is the sender's to say (`_on_bark`): a bear, a
## wolf or the test's stand-in is pushed away from the dog and loses a part
## of its ring, never hurt; a straw dummy is knocked back. Then the dog is
## hers again. A bear and a wolf take no notice of it otherwise.

enum Mode { SIDE, HOME }
## Sent: running in, barking.
enum Sent { NONE, OUT, BARK }

const CALM: Texture2D = preload("res://art/animals/pixel/dog.png")
const CALM_BACK: Texture2D = preload("res://art/animals/pixel/dog_back.png")
const ANGRY: Texture2D = preload("res://art/animals/pixel/dog_angry.png")
const ANGRY_BACK: Texture2D = preload("res://art/animals/pixel/dog_angry_back.png")

## How tall it stands: its picture's own size.
const TALL: float = 62.0
## Its place beside her on foot, in cells: close with no pals along, and
## outside theirs with any. Beside the wagon, and with the cart hitched on
## (for a wagon facing right; mirrored when it faces left).
const PLACE: Vector2 = Vector2(-1.1, 0.6)
const PLACE_WITH_PALS: Vector2 = Vector2(-2.3, 0.2)
const WAGON_PLACE: Vector2 = Vector2(1.0, 2.4)
const CART_PLACE: Vector2 = Vector2(1.6, 2.7)
const LEAD_SECONDS: float = 0.35
const FOLLOW_SPEED: float = 300.0
const CATCH_UP_SPEED: float = 400.0
## Left this far behind, or she has gone through a sign or a door (a jump of
## JUMP_CELLS in one frame), it turns up beside her.
const LOST_CELLS: float = 18.0
const JUMP_CELLS: float = 6.0
## A wild animal in the open this near her: it hangs back this far from it,
## and waits this long after it has gone, as pals do.
const HANG_NOTICE_CELLS: float = 10.0
const HANG_BACK_CELLS: float = 6.5
const HANG_LINGER: float = 1.5
## Sent: how fast it runs (the pals' charge), how long its bark lasts and
## when in it the bark lands, and how long it keeps trying to get there.
const RUN_SPEED: float = 520.0
const BARK_SECONDS: float = 0.8
const BARK_LANDS: float = 0.2
const RUN_LONGEST: float = 6.0
## Where it waits at the sanctuary, in the sanctuary's cells from the pal
## space's right-hand end.
const HOME_FROM_PALS: Vector2 = Vector2(0.6, 1.0)

## Barks made since the game was opened, for whoever is counting.
static var barks: int = 0

var mode: Mode = Mode.SIDE
var sent: Sent = Sent.NONE

var _biome: Biome
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _speed: float = 0.0
var _think: float = 0.0
var _goal_cell: Vector2i = Vector2i(-1, -1)
var _moving: bool = false
var _facing: float = 1.0
## True while it walks up the screen: its back is drawn.
var _away: bool = false
var _time: float = 0.0
var _player_was: Vector2
var _player_velocity: Vector2
var _hanging: bool = false
var _hang_linger: float = 0.0
var _petted: float = 0.0
## She is walking over to pet it: it waits for her.
var _awaited: bool = false
## What it was sent at, the way that is to be driven, how short of it the
## dog stops (cells) and what its bark does: called with where the dog stood.
var _prey: Node2D
var _way: Vector2
var _short: float = 1.0
var _on_bark: Callable
var _sent_time: float = 0.0
var _sent_think: float = 0.0
var _barked: bool = false


## Where the dog should be just now: at her side (SIDE), waiting at the
## sanctuary (HOME), or nowhere (-1). At her side for a Hunter who has the
## power (or the debug test's ground with no class, which is the Hunter's);
## at the sanctuary for another class once the elder has shown her the dog.
static func wanted() -> int:
	var hunter: bool = GameState.learned_class == PlayerAttack.HUNTER or (GameState.learned_class == &"" and AttackTest.on)
	if hunter and AttackTest.has_power(PlayerAttack.DOG):
		return Mode.SIDE
	if GameState.learned_class != &"" and GameState.powers_shown.has(PlayerAttack.DOG):
		return Mode.HOME
	return -1


## The dog on this island, or null.
static func find(tree: SceneTree) -> Dog:
	for node: Node in tree.get_nodes_in_group(&"dog"):
		var dog: Dog = node as Dog
		if dog != null and not dog.is_queued_for_deletion():
			return dog
	return null


## Kept each frame (AttackTest): the dog is there when it should be, in the
## right place, and gone when it should not.
static func keep(island: Island) -> void:
	if island == null or island.player == null:
		return
	var dog: Dog = find(island.get_tree())
	var want: int = wanted()
	if want < 0:
		if dog != null:
			dog.queue_free()
		return
	if dog == null or not island.is_ancestor_of(dog):
		dog = Dog.new()
		dog._biome = island
		dog.mode = want as Mode
		island.entities.add_child(dog)
		if want == Mode.SIDE:
			dog._turn_up()
		else:
			dog.position = dog.home()
	elif dog.mode != want:
		dog.mode = want as Mode
		dog.come_back()
		dog._hanging = false
		dog._stop()
		if want == Mode.HOME:
			dog._go(dog.home(), CATCH_UP_SPEED)


func _init() -> void:
	pick_radius = 40.0
	pick_offset = Vector2(0, -28)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	add_to_group(&"dog")


## Its spot at the sanctuary: on the ground just past the pal space.
func home() -> Vector2:
	var island: Island = _biome as Island
	if island == null or island.sanctuary == null:
		return position
	var sanctuary: Sanctuary = island.sanctuary
	var at: Vector2 = sanctuary.position + (Vector2(sanctuary.pal_rect.end.x, sanctuary.pal_rect.position.y) + HOME_FROM_PALS) * Biome.CELL
	return _biome.cell_to_world(_biome.nearest_walkable(_biome.world_to_cell(at)))


## True while it can be sent: at her side, and not sent already.
func can_go() -> bool:
	return mode == Mode.SIDE and sent == Sent.NONE


## Sent at `prey`, to drive it along `way`: it runs to the far side of it
## from that way, stops `short` cells off, and barks. `on_bark` is called
## with where the dog stands as the bark lands. `prey` may answer is_about()
## or is_up(); if it has gone by then the dog comes back with nothing done.
func send(prey: Node2D, way: Vector2, short: float, on_bark: Callable) -> bool:
	if not can_go() or prey == null:
		return false
	_prey = prey
	_way = way.normalized() if way != Vector2.ZERO else Vector2(signf(prey.position.x - position.x), 0.0)
	_short = short
	_on_bark = on_bark
	sent = Sent.OUT
	_sent_time = RUN_LONGEST
	_sent_think = 0.0
	_hanging = false
	_awaited = false
	_petted = 0.0
	_stop()
	_speed = RUN_SPEED
	_moving = true
	_puff()
	return true


## Whatever it was doing, it is hers again.
func come_back() -> void:
	sent = Sent.NONE
	_prey = null
	_on_bark = Callable()
	_stop()
	_moving = false
	_think = 0.0


func is_hit(world_pos: Vector2) -> bool:
	return not _hanging and sent == Sent.NONE and super.is_hit(world_pos)


func on_targeted() -> void:
	if sent == Sent.NONE:
		_awaited = true
		_stop()
		_moving = false


func on_untargeted() -> void:
	_awaited = false


## A tap pets it.
func _on_interact(by: Player) -> void:
	_awaited = false
	if sent != Sent.NONE:
		return
	_stop()
	_moving = false
	by.reach(position)
	_face(by.position.x - position.x)
	var heart: Emote = Emote.new()
	heart.kind = Emote.Kind.HEART
	heart.position = Vector2(4, -TALL - 62.0)
	add_child(heart)
	_petted = 0.9


func _prey_there() -> bool:
	if not is_instance_valid(_prey) or _prey.is_queued_for_deletion():
		return false
	if _prey.has_method(&"is_about"):
		return _prey.call(&"is_about") as bool
	if _prey.has_method(&"is_up"):
		return _prey.call(&"is_up") as bool
	return true


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if sent != Sent.NONE:
		_process_sent(delta)
		return
	if _petted > 0.0 or _awaited:
		_petted -= delta
		if _biome.player:
			_player_was = _biome.player.position
		return
	if mode == Mode.HOME:
		_moving = _advance(delta)
		return
	_process_side(delta)


func _process_sent(delta: float) -> void:
	_sent_time -= delta
	var there: bool = _prey_there()
	if sent == Sent.BARK:
		if not _barked and _sent_time <= BARK_SECONDS - BARK_LANDS:
			_barked = true
			barks += 1
			if there and _on_bark.is_valid():
				_on_bark.call(position)
		if _sent_time <= 0.0:
			come_back()
		return
	if not there or _sent_time <= 0.0:
		come_back()
		return
	var spot: Vector2 = _prey.position - _way * _short * Biome.CELL
	if position.distance_to(spot) <= 10.0:
		_bark()
		return
	_sent_think -= delta
	if _sent_think <= 0.0 or _path_index >= _path.size():
		# What it runs at walks on: aim again for its far side.
		_sent_think = 0.3
		var cell: Vector2i = _biome.nearest_walkable(_biome.world_to_cell(spot))
		var goal: Vector2 = spot if _biome.is_walkable(_biome.world_to_cell(spot)) else _biome.cell_to_world(cell)
		if position.distance_to(goal) <= 10.0:
			# As near that side as there is ground: it barks from here.
			_bark()
			return
		_path = _biome.find_path(position, goal)
		if _path.size() > 1:
			_path.remove_at(0)
		if _path.is_empty():
			_bark()
			return
		_path[_path.size() - 1] = goal
		_path_index = 0
	_advance(delta)


func _bark() -> void:
	sent = Sent.BARK
	_sent_time = BARK_SECONDS
	_barked = false
	_stop()
	_moving = false
	if is_instance_valid(_prey):
		_face(_prey.position.x - position.x)
		_away = _prey.position.y < position.y - Biome.CELL * 0.75 and absf(_prey.position.x - position.x) < Biome.CELL * 0.75
	_puff()
	var lines: OnceFx = OnceFx.new()
	lines.kind = OnceFx.Kind.SHOCK
	lines.position = Vector2(_facing * 26.0, -TALL * 0.65)
	add_child(lines)


## At her side: trot to its own place by her, or beside the wagon.
func _process_side(delta: float) -> void:
	var player: Player = _biome.player
	if player == null:
		return
	var driving: bool = player.is_driving()
	if player.position.distance_to(_player_was) > JUMP_CELLS * Biome.CELL:
		# Through a sign or a door.
		_turn_up()
		return
	if delta > 0.0:
		var now: Vector2 = ((player.position - _player_was) / delta).limit_length(600.0)
		_player_velocity = _player_velocity.lerp(now, minf(1.0, delta * 8.0))
	_player_was = player.position
	_think -= delta
	if _think <= 0.0:
		_think = 0.15 if driving else 0.3
		var away: float = position.distance_to(player.position)
		var wild: Animal = null if driving else _wild_near(player)
		if wild:
			if not _hanging:
				_hanging = true
				_stop()
			_hang_linger = HANG_LINGER
			_hang_back_from(wild, player)
		elif _hanging:
			_hang_linger -= _think
			if _hang_linger <= 0.0 or driving:
				_hanging = false
		elif away > LOST_CELLS * Biome.CELL:
			_turn_up()
		else:
			var lead: Vector2 = _player_velocity * LEAD_SECONDS if driving else Vector2.ZERO
			var place: Vector2i = _place_cell(player, lead)
			var to_place: float = position.distance_to(_biome.cell_to_world(place))
			if place != _goal_cell and to_place > Biome.CELL * 0.9:
				_goal_cell = place
				_path = _biome.find_path(position, _biome.cell_to_world(place))
				if _path.size() > 1:
					_path.remove_at(0)
				_path_index = 0
			if driving and _biome.wagon:
				_speed = _biome.wagon.current_speed() * clampf(to_place / maxf(lead.length(), Biome.CELL), 0.7, 1.3)
			else:
				_speed = CATCH_UP_SPEED if away > Biome.CELL * 4.0 else FOLLOW_SPEED
	_moving = _advance(delta)


## Its own walkable cell beside her, or beside the wagon.
func _place_cell(player: Player, lead: Vector2 = Vector2.ZERO) -> Vector2i:
	var place: Vector2 = PLACE if GameState.pals_along() == 0 else PLACE_WITH_PALS
	if player.is_driving():
		place = CART_PLACE if GameState.cart > 0 else WAGON_PLACE
		if _biome.wagon:
			place.x *= _biome.wagon.facing
	return _biome.nearest_walkable(_biome.world_to_cell(player.position + lead + place * Biome.CELL))


func _turn_up() -> void:
	_stop()
	_moving = false
	_hanging = false
	var player: Player = _biome.player
	position = _biome.cell_to_world(_place_cell(player))
	_player_was = player.position
	_player_velocity = Vector2.ZERO


## The nearest wild animal out in the open near her, or null (as Pal).
func _wild_near(player: Player) -> Animal:
	var best: Animal = null
	var best_distance: float = HANG_NOTICE_CELLS * Biome.CELL
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal == null or not _biome.is_ancestor_of(animal) or not animal.is_wild_in_the_open():
			continue
		var distance: float = animal.position.distance_to(player.position)
		if distance <= best_distance:
			best_distance = distance
			best = animal
	return best


func _hang_back_from(wild: Animal, player: Player) -> void:
	var enough: float = (HANG_BACK_CELLS - 0.5) * Biome.CELL
	if position.distance_to(wild.position) >= enough:
		return
	if _path_index < _path.size() and _biome.cell_to_world(_goal_cell).distance_to(wild.position) >= enough:
		return
	var back: Vector2 = (player.position - wild.position).normalized()
	if back == Vector2.ZERO:
		back = Vector2.RIGHT
	var spot: Vector2 = wild.position + (back * (HANG_BACK_CELLS + 0.5) + back.orthogonal() * PLACE_WITH_PALS.x) * Biome.CELL
	_goal_cell = _biome.nearest_walkable(_biome.world_to_cell(spot))
	_go(_biome.cell_to_world(_goal_cell), FOLLOW_SPEED)


func _go(to: Vector2, speed: float) -> void:
	_path = _biome.find_path(position, to)
	if _path.size() > 1:
		_path.remove_at(0)
	_path_index = 0
	_speed = speed


func _advance(delta: float) -> bool:
	if _path_index >= _path.size():
		return false
	var target: Vector2 = _path[_path_index]
	var step: Vector2 = target - position
	if absf(step.x) > 1.0:
		_face(step.x)
	if step.length() > 1.0:
		_away = step.y < 0.0 and absf(step.y) > absf(step.x) * 1.5
	position = position.move_toward(target, _speed * delta)
	if position.is_equal_approx(target):
		_path_index += 1
	return true


func _stop() -> void:
	_path = PackedVector2Array()
	_path_index = 0
	_goal_cell = Vector2i(-1, -1)


func _face(direction_x: float) -> void:
	if absf(direction_x) > 0.01:
		_facing = signf(direction_x)


func _puff() -> void:
	var dust: OnceFx = OnceFx.new()
	dust.kind = OnceFx.Kind.DUST
	dust.flipped = _facing < 0.0
	dust.position = position
	get_parent().add_child(dust)


## True while its angry picture is the one drawn: running in and barking.
func is_angry() -> bool:
	return sent != Sent.NONE


## The picture drawn just now, for whoever reads it from the screen.
func picture() -> Texture2D:
	if is_angry():
		return ANGRY_BACK if _away else ANGRY
	return CALM_BACK if _away and _moving else CALM


func _draw() -> void:
	super._draw()
	var shown: Texture2D = picture()
	var extent: Vector2 = shown.get_size()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, CALM.get_size().x * 0.38, Color(0, 0, 0, 0.18))
	var lift: float = 0.0
	var shake: float = 0.0
	if sent == Sent.BARK:
		# Each bark is a little jump at it.
		lift = absf(sin(_time * 16.0)) * 9.0
		shake = roundf(sin(_time * 40.0) * 1.0)
	elif _petted > 0.0:
		lift = absf(sin(_time * 8.0)) * 14.0
	elif _moving:
		lift = absf(sin(_time * (14.0 if sent == Sent.OUT else 9.0))) * 7.0
	draw_set_transform(Vector2(shake, -roundf(lift)), 0.0, Vector2(_facing, 1.0))
	draw_texture(shown, Vector2(-roundf(extent.x / 2.0), 1.0 - extent.y))
	draw_set_transform(Vector2.ZERO)
