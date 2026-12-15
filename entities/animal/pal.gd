class_name Pal
extends Interactable
## An animal the player has kept as their own instead of finding it a home.
## It lives in the pal space at the sanctuary and has no healing needs:
## tapping it says hello and opens its card. From the card it can be told to
## come along, and then it trots after the player on foot, runs beside the
## wagon, and goes through signs with them, until it is told to stay home
## again. While the player befriends a wild animal it hangs back out of the
## way. A pal is company only: it never helps find animals, and wild animals
## take no notice of it. A bear or a wolf is the one exception: called by the
## player (the Call button), every pal charges it in turn, along or at home
## (charge), and each one's noise takes a part of its ring. A pal along and
## near it also hops with each bang of the shovel, for show (join_bang), and
## a pal at home keeps to its cushion while one is out. From its card it can also be petted, or given a berry
## as a treat: the first of either makes it happy until the next morning,
## which only shows. Nothing happens if a day is skipped.

enum Mode { HOME, ALONG, GOING_HOME }
## A charge, step by step: waiting its turn, running at the predator, making
## its noise, and (a pal from home) trotting back to its cushion.
enum Charge { NONE, WAIT, OUT, NOISE, BACK }

## Where each pal walks relative to the player, in cells, so three do not
## pile up on one spot.
const PLACES: Array[Vector2] = [Vector2(-1.2, 0.7), Vector2(1.2, 0.8), Vector2(0.0, 1.5)]
## The same beside the wagon: wider, so nobody runs under the wheels.
const WAGON_PLACES: Array[Vector2] = [Vector2(-2.1, 0.6), Vector2(2.1, 0.7), Vector2(0.0, 1.7)]
## And with a cart hitched on behind: the one on that side drops below it.
## Both lists are for a wagon facing right, and mirror when it faces left.
const CART_PLACES: Array[Vector2] = [Vector2(-1.9, 1.6), Vector2(2.1, 0.7), Vector2(0.3, 1.8)]
## Beside the wagon it heads for where the wagon will be this many seconds
## on, so it runs alongside and not behind.
const LEAD_SECONDS: float = 0.35
## A safety net only: if it is ever left this far behind (its way was blocked,
## say), it turns up beside the player instead of being lost.
const LOST_CELLS: float = 18.0
## A wild animal out in the open this close to the player (cells): the pal
## hangs back and leaves the two of them to it.
const HANG_NOTICE_CELLS: float = 10.0
## Hanging back, it keeps at least this many cells from the wild animal.
const HANG_BACK_CELLS: float = 6.5
## It waits this long after the wild animal has gone before coming back.
const HANG_LINGER: float = 1.5
## Sent home from further than this, it trots off and is simply home.
const WALK_HOME_CELLS: float = 16.0
## A happy pal lets a small heart go this often (seconds, least and most).
const HAPPY_HEART_EVERY: Vector2 = Vector2(7.0, 12.0)
## And hops this much higher than usual when it trots.
const HAPPY_BOUNCE: float = 1.7
## For a pet or a treat it steps up this far to one side of the player
## (pixels), where the player's hand reaches.
const CARE_REACH: float = 58.0

## A charge: how fast it runs at the predator, how short of it it stops
## (cells), how long its noise lasts and when in it the part goes, and how
## long it keeps trying to reach a predator before giving up.
const CHARGE_SPEED: float = 520.0
const CHARGE_SHORT_CELLS: float = 1.5
const NOISE_SECONDS: float = 0.8
const NOISE_LANDS: float = 0.2
const CHARGE_LONGEST: float = 6.0
## A pal called from farther off than this, and as far from the player (so
## out of sight: one at home while she is at the elder's farm), starts its
## run this many cells from what it runs at, on its own side of it.
const CHARGE_FROM_CELLS: float = 12.0

## Noises made by charging pals since the game was opened: for whoever is
## counting (the elder's training).
static var noises: int = 0

@export var follow_speed: float = 300.0
## When it has fallen a few cells behind.
@export var catch_up_speed: float = 400.0

## The saved record for this animal, owned by GameState.
var record: Dictionary
var species: SpeciesData
var visual: Node2D
## Where it potters about at home (world pixels).
var roam_rect: Rect2
var mode: Mode = Mode.HOME

var _biome: Biome
var _home: Vector2
var _busy: bool = false
var _roam_tween: Tween
var _roam_wait: float = 2.0
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _speed: float = 0.0
var _think: float = 0.0
var _goal_cell: Vector2i = Vector2i(-1, -1)
var _moving: bool = false
var _player_was: Vector2
var _player_velocity: Vector2
var _hanging: bool = false
var _hang_linger: float = 0.0
## Being petted or fed just now: nothing else moves it until that is done.
var _caring: bool = false
## Its card is open: at home it stays where it is, so the player is still
## beside it for a pet or a treat.
var held: bool = false
## The player is on the way over to say hello: at home it waits for them.
var _awaited: bool = false
var _happy_heart: float = 0.0
## At home with a bear out: it keeps to its cushion.
var _cowering: bool = false
## Where it is in a charge, the predator charged, and the step's clock.
var charging: Charge = Charge.NONE
var _prey: Node2D
var _charge_time: float = 0.0
var _charge_think: float = 0.0
var _noise_made: bool = false
## Times an undead's swipe has sent it home, for whoever is counting.
var frights: int = 0


func setup(animal_record: Dictionary, biome: Biome, home_pos: Vector2, roam: Rect2) -> void:
	record = animal_record
	species = GameState.species_by_id(record.species_id)
	_biome = biome
	position = home_pos
	_home = home_pos
	roam_rect = roam


func _ready() -> void:
	pick_offset = Vector2(0, -20)
	add_to_group(&"pal")
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.scale = Vector2.ONE * species.visual_scale
	visual.call(&"set_species", species)
	GameState.dress(visual, record)
	visual.call(&"set_healing", 1.0)
	visual.call(&"play", &"idle")
	_roam_wait = randf_range(1.5, 4.0)
	_show_mood()
	Events.morning_started.connect(func(_day: int) -> void: _show_mood())
	if is_along():
		mode = Mode.ALONG
		if _biome.player:
			_turn_up_beside_player()


func is_along() -> bool:
	return bool(record.get("pal_along", false))


## Told from its card to come along, or to stay home.
func set_along(along: bool) -> void:
	if not GameState.set_pal_along(record.uid, along):
		return
	if _roam_tween:
		_roam_tween.kill()
	_stop()
	_hanging = false
	if along:
		mode = Mode.ALONG
		_think = 0.0
		_player_velocity = Vector2.ZERO
		if _biome.player:
			_player_was = _biome.player.position
		_emote(Emote.Kind.BIG_HEART)
	else:
		_emote(Emote.Kind.HEART)
		_head_home()


func is_happy() -> bool:
	return GameState.pal_is_happy(record)


## The player bangs the shovel at a bear. A pal that is along and within the
## bang's reach of the bear hops with it: true if it did. Only for show: the
## help a pal gives is its charge.
func join_bang(bear: Bear) -> bool:
	if mode != Mode.ALONG or _busy or _caring or not bear.in_reach(position):
		return false
	_face(bear.position.x - position.x)
	visual.call(&"play", &"happy")
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if not _caring and not _busy:
			_set_moving(_moving, true)
	)
	return true


## An undead's swipe has landed beside it (Undead): it is not hurt, it has
## had a fright. A pal that is along runs home and stays there until it is
## asked along again; one called from home runs back to its cushion. True
## if it ran.
func flee_home() -> bool:
	if _caring or mode == Mode.GOING_HOME or (mode == Mode.HOME and charging == Charge.NONE):
		return false
	frights += 1
	_emote(Emote.Kind.UNSURE)
	if mode != Mode.ALONG:
		if charging != Charge.BACK:
			_charge_back()
		return true
	if charging != Charge.NONE:
		_end_charge()
	GameState.set_pal_along(record.uid, false)
	if _roam_tween:
		_roam_tween.kill()
	_stop()
	_hanging = false
	_head_home()
	return true


## Whether it would answer a call: not while it is being petted or fed, is
## busy with something else, or is charging already. A pal trotting home
## after its noise does answer: it turns round from where it is.
func can_charge() -> bool:
	if _caring or mode == Mode.GOING_HOME:
		return false
	return charging == Charge.BACK or (charging == Charge.NONE and not _busy)


## Called by the player: after `wait` seconds (its turn) it runs at the
## predator, stops short, bounces and makes its noise, which takes a part of
## the ring, then goes back to the player's side or to its cushion.
## `prey` is anything in the group "call_target": it has a place, answers
## is_about(), and hear_charge(from) is what the noise does to it.
func charge(prey: Node2D, wait: float) -> void:
	if not can_charge():
		return
	if _roam_tween:
		_roam_tween.kill()
	_stop()
	_hanging = false
	held = false
	_awaited = false
	_busy = true
	_prey = prey
	charging = Charge.WAIT
	_charge_time = wait
	_face(prey.position.x - position.x)
	visual.call(&"play", &"idle")


func _process_charge(delta: float) -> void:
	_charge_time -= delta
	var prey_about: bool = is_instance_valid(_prey) and (_prey.call(&"is_about") as bool)
	match charging:
		Charge.WAIT:
			if _charge_time > 0.0:
				return
			if not prey_about:
				_charge_back()
				return
			var far: float = CHARGE_FROM_CELLS * Biome.CELL
			if position.distance_to(_prey.position) > far and (_biome.player == null or position.distance_to(_biome.player.position) > far):
				var from: Vector2 = _prey.position + (position - _prey.position).normalized() * far
				position = _biome.cell_to_world(_biome.nearest_walkable(_biome.world_to_cell(from)))
			charging = Charge.OUT
			_charge_time = CHARGE_LONGEST
			_charge_think = 0.0
			_speed = CHARGE_SPEED
			visual.call(&"play", &"hop")
			_puff(_prey.position.x - position.x)
		Charge.OUT:
			if not prey_about or _charge_time <= 0.0:
				_charge_back()
				return
			var short: float = CHARGE_SHORT_CELLS * Biome.CELL
			if position.distance_to(_prey.position) <= short + 8.0:
				_begin_noise()
				return
			_charge_think -= delta
			if _charge_think <= 0.0 or _path_index >= _path.size():
				# The predator walks on: aim again for the near side of it.
				_charge_think = 0.3
				var toward: Vector2 = (position - _prey.position).normalized()
				var spot: Vector2i = _biome.nearest_walkable(_biome.world_to_cell(_prey.position + toward * short))
				if position.distance_to(_biome.cell_to_world(spot)) <= 4.0:
					# Standing on the nearest ground there is to it, and still
					# not within its stopping distance: this is as near as it
					# can get, so it makes its noise from here.
					_begin_noise()
					return
				_path = _biome.find_path(position, _biome.cell_to_world(spot))
				if _path.size() > 1:
					_path.remove_at(0)
				_path_index = 0
				if _path.is_empty():
					# As near as it can get: it makes its noise from here.
					_begin_noise()
					return
			_advance(delta)
		Charge.NOISE:
			if not _noise_made and _charge_time <= NOISE_SECONDS - NOISE_LANDS:
				_noise_made = true
				noises += 1
				if prey_about:
					_prey.call(&"hear_charge", position)
			if _charge_time <= 0.0:
				_charge_back()
		Charge.BACK:
			if not _advance(delta) or _charge_time <= 0.0:
				position = _home
				_end_charge()


func _begin_noise() -> void:
	charging = Charge.NOISE
	_charge_time = NOISE_SECONDS
	_noise_made = false
	_stop()
	_face(_prey.position.x - position.x)
	_puff(_prey.position.x - position.x)
	visual.call(&"play", &"happy")
	var shock: OnceFx = OnceFx.new()
	shock.kind = OnceFx.Kind.SHOCK
	shock.position = Vector2(0, -AnimalVisualPlaceholder.top(species) * 0.5)
	add_child(shock)


## Its noise is made, or the predator has gone: a pal along is the player's
## again at once, and a pal from home trots back to its cushion.
func _charge_back() -> void:
	_prey = null
	_stop()
	if mode == Mode.ALONG:
		_end_charge()
		_think = 0.0
		return
	charging = Charge.BACK
	_charge_time = CHARGE_LONGEST
	_speed = catch_up_speed
	_path = _biome.find_path(position, _home)
	if _path.size() > 1:
		_path.remove_at(0)
	_path.append(_home)
	_path_index = 0
	visual.call(&"play", &"hop")


func _end_charge() -> void:
	charging = Charge.NONE
	_prey = null
	_busy = false
	_stop()
	_set_moving(false, true)


## Dust at its heels, flying out behind the way it runs.
func _puff(direction_x: float) -> void:
	var dust: OnceFx = OnceFx.new()
	dust.kind = OnceFx.Kind.DUST
	dust.flipped = direction_x < 0.0
	dust.position = position
	get_parent().add_child(dust)


## Not while it is hanging back from a wild animal, or charging a predator.
func can_be_cared_for() -> bool:
	return not _hanging and charging == Charge.NONE


## Petted from its card: always hearts, and the first pet or treat of the
## day makes it happy.
func pet() -> void:
	if not can_be_cared_for():
		return
	var first: bool = GameState.pet_pal(record.uid)
	var step: float = _begin_care(1.0, &"reach")
	get_tree().create_timer(step).timeout.connect(_celebrate.bind(first))


## Given a berry from its card: it eats from the player's hand, then is as
## pleased as can be. False if it could not have one.
func give_treat() -> bool:
	if not can_be_cared_for() or not GameState.treat_pal(record.uid):
		return false
	var step: float = _begin_care(1.3, &"offer_berry")
	get_tree().create_timer(step).timeout.connect(visual.call.bind(&"play", &"eat"))
	get_tree().create_timer(step + 1.1).timeout.connect(_celebrate.bind(true))
	return true


## Stop what it was doing and step up to the player's hand, which reaches out
## to one side with `pose`. Returns how long the step takes.
func _begin_care(reach_seconds: float, pose: StringName) -> float:
	if _roam_tween:
		_roam_tween.kill()
	_stop()
	_busy = true
	_caring = true
	var player: Player = _biome.player
	if player == null:
		return 0.0
	var side: float = -1.0 if position.x < player.position.x else 1.0
	var spot: Vector2 = player.position + Vector2(side * CARE_REACH, 6.0)
	if not _biome.is_walkable(_biome.world_to_cell(spot)):
		spot = position
	var step: float = clampf(position.distance_to(spot) / 260.0, 0.0, 0.5)
	player.reach(spot, reach_seconds + step, pose)
	if step > 0.05:
		visual.call(&"play", &"hop")
		create_tween().tween_property(self, "position", spot, step)
	else:
		step = 0.0
	_face(player.position.x - spot.x)
	return step


## A happy hop and a burst of hearts: a bigger one for the pet or treat that
## made its day.
func _celebrate(big: bool) -> void:
	_show_mood()
	visual.call(&"play", &"happy")
	_emote(Emote.Kind.BIG_HEART)
	for i: int in (4 if big else 2):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		get_tree().create_timer(0.12 + 0.14 * i).timeout.connect(
			_emote.bind(Emote.Kind.HEART, Vector2(side * (18.0 + 9.0 * i), 6.0 * i))
		)
	get_tree().create_timer(1.3 if big else 0.9).timeout.connect(func() -> void:
		_caring = false
		_rest()
	)


## A happy hop and a heart with the player, for something they are glad of.
func cheer() -> void:
	if _caring:
		return
	visual.call(&"play", &"happy")
	_emote(Emote.Kind.HEART)
	get_tree().create_timer(1.3).timeout.connect(func() -> void:
		if not _caring:
			_set_moving(_moving, true)
	)


## Happy today or not, as it shows: a springier hop, and a heart to come.
func _show_mood() -> void:
	if visual.has_method(&"set_bounce"):
		visual.call(&"set_bounce", HAPPY_BOUNCE if is_happy() else 1.0)
	_happy_heart = randf_range(HAPPY_HEART_EVERY.x, HAPPY_HEART_EVERY.y)


## Just kept: start where it stood and hop over to its spot.
func arrive_from(world_pos: Vector2) -> void:
	position = world_pos
	_busy = true
	visual.call(&"play", &"hop")
	_face(_home.x - position.x)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", _home, maxf(0.2, position.distance_to(_home) / 220.0))
	tween.tween_callback(_rest)
	_emote(Emote.Kind.BIG_HEART)


func on_targeted() -> void:
	if mode == Mode.HOME and not _busy:
		_awaited = true
		if _roam_tween:
			_roam_tween.kill()
		visual.call(&"play", &"idle")


func on_untargeted() -> void:
	_awaited = false


func _on_interact(by: Player) -> void:
	_awaited = false
	if _busy:
		return
	if _roam_tween:
		_roam_tween.kill()
	_stop()
	_busy = true
	by.reach(position)
	_emote(Emote.Kind.HEART)
	visual.call(&"play", &"happy")
	get_tree().create_timer(0.9).timeout.connect(_rest)
	get_tree().create_timer(0.6).timeout.connect(Events.animal_card_requested.emit.bind(record.uid))


func _rest() -> void:
	if _caring:
		return
	_busy = false
	_set_moving(false, true)


func _process(delta: float) -> void:
	if charging != Charge.NONE:
		_process_charge(delta)
		return
	if _busy:
		return
	if not _hanging and is_happy():
		_happy_heart -= delta
		if _happy_heart <= 0.0:
			_happy_heart = randf_range(HAPPY_HEART_EVERY.x, HAPPY_HEART_EVERY.y)
			_emote(Emote.Kind.HEART)
	match mode:
		Mode.HOME:
			_process_home(delta)
		Mode.ALONG:
			_process_along(delta)
		Mode.GOING_HOME:
			if not _advance(delta):
				position = _home
				mode = Mode.HOME
				_set_moving(false)


func _process_home(delta: float) -> void:
	if held or _awaited:
		return
	if GameState.bear_out:
		# A bear is out: back to its cushion, and it stays there.
		if not _cowering:
			_cowering = true
			if _roam_tween:
				_roam_tween.kill()
			_face(_home.x - position.x)
			visual.call(&"play", &"hop")
			_roam_tween = create_tween()
			_roam_tween.tween_property(self, "position", _home, maxf(0.05, position.distance_to(_home) / 220.0))
			_roam_tween.tween_callback(func() -> void: visual.call(&"play", &"idle"))
		return
	_cowering = false
	_roam_wait -= delta
	if _roam_wait > 0.0:
		return
	_roam_wait = randf_range(2.5, 5.0)
	var target: Vector2 = Vector2(
		randf_range(roam_rect.position.x + 24.0, roam_rect.end.x - 24.0),
		randf_range(roam_rect.position.y + 40.0, roam_rect.end.y - 16.0)
	)
	_face(target.x - position.x)
	visual.call(&"play", &"hop")
	_roam_tween = create_tween()
	_roam_tween.tween_property(self, "position", target, position.distance_to(target) / 80.0)
	_roam_tween.tween_callback(func() -> void: visual.call(&"play", &"idle"))


## Trot after the player, to this pal's own place beside them. When the
## player is driving, run beside the wagon.
func _process_along(delta: float) -> void:
	var player: Player = _biome.player
	if player == null:
		return
	var driving: bool = player.is_driving()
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
			_turn_up_beside_player()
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
				# In its place it matches the wagon; behind, it runs harder.
				_speed = _biome.wagon.current_speed() * clampf(to_place / maxf(lead.length(), Biome.CELL), 0.7, 1.3)
			else:
				_speed = catch_up_speed if away > Biome.CELL * 4.0 else follow_speed
	_set_moving(_advance(delta))


## The nearest wild animal out in the open near the player, or null. One
## still hiding in its bush is never noticed.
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


## Keep well back from a wild animal the player is befriending: stay put if
## far enough already, otherwise walk to a spot behind the player.
func _hang_back_from(wild: Animal, player: Player) -> void:
	var enough: float = (HANG_BACK_CELLS - 0.5) * Biome.CELL
	if position.distance_to(wild.position) >= enough:
		return
	if _path_index < _path.size() and _biome.cell_to_world(_goal_cell).distance_to(wild.position) >= enough:
		return
	var back: Vector2 = (player.position - wild.position).normalized()
	if back == Vector2.ZERO:
		back = Vector2.RIGHT
	var place: Vector2 = PLACES[int(record.get("pal_spot", 0)) % PLACES.size()]
	var spot: Vector2 = wild.position + (back * (HANG_BACK_CELLS + 0.5) + back.orthogonal() * place.x) * Biome.CELL
	_goal_cell = _biome.nearest_walkable(_biome.world_to_cell(spot))
	_path = _biome.find_path(position, _biome.cell_to_world(_goal_cell))
	if _path.size() > 1:
		_path.remove_at(0)
	_path_index = 0
	_speed = follow_speed


## Hanging back, a pal is not in the way of a tap either.
func is_hit(world_pos: Vector2) -> bool:
	return not _hanging and super.is_hit(world_pos)


## This pal's own walkable cell beside the player, or beside the wagon when
## they are driving. `lead` shifts it to where the wagon is heading.
func _place_cell(player: Player, lead: Vector2 = Vector2.ZERO) -> Vector2i:
	var places: Array[Vector2] = PLACES
	if player.is_driving():
		places = CART_PLACES if GameState.cart > 0 else WAGON_PLACES
	var place: Vector2 = places[int(record.get("pal_spot", 0)) % places.size()]
	if player.is_driving() and _biome.wagon:
		# The places are for a wagon facing right; they mirror when it turns.
		place.x *= _biome.wagon.facing
	return _biome.nearest_walkable(_biome.world_to_cell(player.position + lead + place * Biome.CELL))


## The player has gone through a sign: this pal goes with them.
func travel_with_player() -> void:
	if mode == Mode.ALONG and _biome.player:
		if charging != Charge.NONE:
			_end_charge()
		_turn_up_beside_player()


func _turn_up_beside_player() -> void:
	_stop()
	position = _biome.cell_to_world(_place_cell(_biome.player))
	_player_was = _biome.player.position
	_player_velocity = Vector2.ZERO
	_hanging = false
	_set_moving(false, true)


## Told to stay home: walk back if home is near, otherwise trot off and be
## home.
func _head_home() -> void:
	mode = Mode.GOING_HOME
	_speed = catch_up_speed
	_path = PackedVector2Array()
	if position.distance_to(_home) <= WALK_HOME_CELLS * Biome.CELL:
		_path = _biome.find_path(position, _home)
		if _path.size() > 1:
			_path.remove_at(0)
	_path_index = 0
	if _path.is_empty():
		_busy = true
		visual.call(&"play", &"hop")
		var tween: Tween = create_tween()
		tween.tween_property(self, "modulate:a", 0.0, 0.7)
		tween.tween_callback(func() -> void:
			position = _home
			modulate.a = 1.0
			mode = Mode.HOME
			_rest()
		)
	else:
		_path.append(_home)
		_set_moving(true)


func _advance(delta: float) -> bool:
	if _path_index >= _path.size():
		return false
	var target: Vector2 = _path[_path_index]
	if absf(target.x - position.x) > 1.0:
		_face(target.x - position.x)
	position = position.move_toward(target, _speed * delta)
	if position.is_equal_approx(target):
		_path_index += 1
	return true


func _stop() -> void:
	_path = PackedVector2Array()
	_path_index = 0
	_goal_cell = Vector2i(-1, -1)


func _set_moving(moving: bool, force: bool = false) -> void:
	if moving == _moving and not force:
		return
	_moving = moving
	visual.call(&"play", &"hop" if moving else &"idle")


func _face(direction_x: float) -> void:
	if visual.has_method(&"face"):
		visual.call(&"face", direction_x)


func _emote(kind: Emote.Kind, offset: Vector2 = Vector2.ZERO) -> void:
	var emote: Emote = Emote.new()
	emote.kind = kind
	emote.position = Vector2(4, -AnimalVisualPlaceholder.top(species) - 62.0) + offset
	add_child(emote)
