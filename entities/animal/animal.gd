class_name Animal
extends Interactable
## An animal in the world. Logic only: the look is the Visual child, built
## from species.visual_scene so placeholder and final art can be swapped.
##
## A wild animal is skittish, and its nerve can always fail. Each thing the
## player does buys a little time before it bolts to another bush and hides:
## a few seconds at low trust, much longer once it is mostly befriended
## (settle_trust_ratio). Every action has its own cooldown, so the player
## has to choose what to do while the clock runs. A carrot left on the ground
## tempts it out once the player backs away. Trust is never lost, and it
## grows more patient each time it bolts.

enum State { WANDER, ENCOUNTER, FOLLOW, BOLT, HIDDEN, TO_FOOD, EATING, RIDING }

@export var species: SpeciesData

@export_group("Movement")
@export var wander_radius_cells: int = 2
@export var wander_speed: float = 70.0
@export var hop_speed: float = 185.0
@export var flee_speed: float = 210.0
@export var follow_speed: float = 250.0
## Faster than the player walks, so it always reaches its bush.
@export var bolt_speed: float = 330.0

@export_group("Distances (cells)")
## A befriended animal hops into the parked wagon once it is this close.
@export var board_range_cells: float = 5.0
## Distance the animal keeps from the player at zero and at full trust.
@export var comfort_far_cells: float = 3.2
@export var comfort_near_cells: float = 1.2
## The player stops this many cells away when tapping a wild animal.
@export var standoff_distance_cells: int = 3
## Walking further than this from the animal ends a trust encounter.
@export var leave_distance_cells: float = 6.5
## It notices a carrot on the ground within this range.
@export var food_notice_cells: float = 12.0
## A hidden animal pops out when the player comes this close to its bush (pixels).
@export var reveal_distance: float = 130.0

@export_group("Nerves")
## Below this share of full trust it bolts moments after every action.
## From here up, its nerve lasts longer and longer as the meter fills.
@export var settle_trust_ratio: float = 0.75
## Seconds of nerve after an action, at settle_trust_ratio and at full trust.
@export var settled_nerve_min: float = 6.0
@export var settled_nerve_max: float = 20.0
## Seconds before the same action can be used again.
@export var action_cooldown: float = 10.0
## A bush stays still this long after an animal dives in, before it rustles.
@export var rustle_delay_min: float = 2.5
@export var rustle_delay_max: float = 4.5
## Seconds it will wait for the player to do something, at zero and full trust.
@export var patience_min: float = 5.0
@export var patience_max: float = 10.0
## Extra seconds of patience gained each time it has bolted.
@export var patience_per_bolt: float = 1.5
## After something it likes, it stays curious this long before bolting again.
@export var curious_min: float = 2.5
@export var curious_max: float = 4.0
## After popping out of a bush it only edges away for this long, however
## close the player is, so one chase cannot turn into an endless chain.
@export var settle_seconds: float = 3.0
## How long a carrot takes to eat.
@export var eat_seconds: float = 3.5
## All buttons are locked this long after each action, so reactions can be seen.
@export var action_pause: float = 2.0

var visual: Node2D
var uid: String
var trust_encounter: TrustEncounter
var befriended: bool = false
## Dashes to a new bush still owed after being found (from species.skittishness).
var bolts_left: int = 0

var _biome: Biome
var _home: Vector2i
var _state: State = State.WANDER
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _speed: float = 0.0
var _wait: float = 1.5
var _held: bool = false
var _bush: Obstacle
var _bolt_count: int = 0
var _settle_time: float = 0.0
var _follow_timer: float = 0.0
var _idle_timer: float = 0.0
## Counts down to a bolt outside an encounter (after eating). Off when <= 0.
var _bolt_timer: float = 0.0
var _cooldowns: Dictionary[int, float] = {}
var _rustle_delay: float = 0.0
var _waiting_for_food: bool = false
var _action_lock: float = 0.0
var _eat_time: float = 0.0
var _reaction_time: float = 0.0
var _reaction_animation: StringName = &"idle"


func _ready() -> void:
	uid = "%s_%d" % [species.id, randi()]
	bolts_left = species.skittishness
	trust_encounter = TrustEncounter.new(species.temperament)
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.call(&"set_species", species)
	visual.call(&"set_healing", 0.0)
	visual.call(&"play", &"idle")


func setup(biome: Biome, home_cell: Vector2i) -> void:
	_biome = biome
	_home = home_cell
	position = biome.cell_to_world(home_cell)


# --- Being approached -------------------------------------------------------


func standoff_cells() -> int:
	return 1 if befriended else standoff_distance_cells


func on_targeted() -> void:
	if _state == State.WANDER:
		# Freeze and watch the player walk over.
		_held = true
		_stop()


func on_untargeted() -> void:
	_held = false


func _on_interact(_by: Player) -> void:
	_held = false
	if befriended:
		_react(&"happy", 0.9)
		_emote(Emote.Kind.HEART)
		return
	if _state != State.WANDER:
		return
	_state = State.ENCOUNTER
	_stop()
	_waiting_for_food = false
	_action_lock = 0.0
	_bolt_timer = 0.0
	_idle_timer = maxf(_patience(), _nerve_time()) if _is_settled() else _patience()
	Events.encounter_started.emit(self)


# --- The trust encounter ----------------------------------------------------


## True when the trust panel's buttons are live at all.
func can_act() -> bool:
	return (
		_state == State.ENCOUNTER
		and not befriended
		and not _waiting_for_food
		and _action_lock <= 0.0
	)


## True when this particular action can be used right now.
func can_use(action: TrustEncounter.Action) -> bool:
	return can_act() and _cooldowns.get(action, 0.0) <= 0.0


## 1 = just used, 0 = ready again.
func cooldown_ratio(action: TrustEncounter.Action) -> float:
	return clampf(_cooldowns.get(action, 0.0) / action_cooldown, 0.0, 1.0)


## Called by the trust panel when a button is pressed.
func perform_action(action: TrustEncounter.Action) -> void:
	var player: Player = _biome.player
	player.show_action(action, position)
	_action_lock = action_pause
	_cooldowns[action] = action_cooldown
	if action == TrustEncounter.Action.TREAT and not _is_settled():
		# Too nervous to eat from a hand: the carrot goes on the ground and
		# the animal waits for the player to back away.
		var toward: Vector2 = (position - player.position).normalized()
		_biome.place_food(player.position + toward * Biome.CELL)
		_waiting_for_food = true
		_idle_timer = _patience() + 6.0
		return

	var distance: float = position.distance_to(player.position)
	var reaction: TrustEncounter.Reaction = trust_encounter.apply(action)
	var side: float = 1.0 if randf() < 0.5 else -1.0
	Events.trust_changed.emit(uid, trust_encounter.trust)
	if reaction == TrustEncounter.Reaction.UNSURE:
		_emote(Emote.Kind.UNSURE)
		if _is_settled():
			var limit: float = (comfort_far_cells + 1.0) * Biome.CELL
			_go(_spot(minf(distance + Biome.CELL, limit), 0.0), hop_speed)
			_idle_timer = _nerve_time() * 0.5
		else:
			bolt()
		return

	var loved: bool = reaction == TrustEncounter.Reaction.LOVED
	_emote(Emote.Kind.BIG_HEART if loved else Emote.Kind.HEART)
	if action == TrustEncounter.Action.TREAT:
		_react(&"eat", 1.6)
	else:
		_react(&"happy" if loved else &"hop", 0.5)
	# Come closer, but circle round rather than walking straight in.
	var target_distance: float = minf(distance, _comfort_distance())
	_go(_spot(target_distance, side * 0.35), hop_speed, _spot(distance, side * 0.6))
	if trust_encounter.is_full():
		_befriend()
	else:
		# Curious for a while, then its nerve goes again.
		_idle_timer = _nerve_time()


func _befriend() -> void:
	befriended = true
	Events.trust_filled.emit(uid)
	if _state == State.ENCOUNTER:
		# Leave the full meter on screen for a moment before closing the panel.
		get_tree().create_timer(1.2).timeout.connect(_end_encounter)
	else:
		_state = State.FOLLOW
		_react(&"happy", 0.8)


func _end_encounter() -> void:
	if _state != State.ENCOUNTER:
		return
	_state = State.FOLLOW if befriended else State.WANDER
	_home = _biome.world_to_cell(position)
	_wait = 2.0
	_waiting_for_food = false
	_biome.player.clear_action()
	if befriended:
		_react(&"happy", 0.8)
	Events.encounter_ended.emit(self)


# --- Bolting and hiding -----------------------------------------------------


## Run to another bush and hide in it. Ends any encounter; keeps all trust.
func bolt() -> void:
	var bush: Obstacle = _biome.hiding_bush(position, _biome.player.position)
	if _state == State.ENCOUNTER:
		_end_encounter()
	_held = false
	_bolt_timer = 0.0
	if bush == null:
		# Nowhere to hide: just put some distance between them.
		_state = State.WANDER
		_home = _spot(_comfort_distance() + Biome.CELL, randf_range(-0.5, 0.5))
		_go(_home, flee_speed)
		return
	_bolt_count += 1
	_bush = bush
	_state = State.BOLT
	_go(_biome.approach_cell(bush.position, position), bolt_speed)


func _hide() -> void:
	_state = State.HIDDEN
	highlighted = false
	remove_from_group(&"interactable")
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", _bush.position + Vector2(0, -10), 0.18)
	# The bush keeps still for a few beats, so it is not a giveaway.
	_rustle_delay = randf_range(rustle_delay_min, rustle_delay_max)
	tween.tween_callback(func() -> void: visible = false)


## Found by the player: burst out of the far side of the bush.
func _leave_bush() -> void:
	var bush_pos: Vector2 = _bush.position
	_unhide()
	var away: Vector2 = (bush_pos - _biome.player.position).normalized()
	_home = _biome.nearest_walkable(_biome.world_to_cell(bush_pos + away * Biome.CELL * 2.0))
	position = _biome.cell_to_world(_home)
	_state = State.WANDER
	_wait = 2.0
	pop_out_from(bush_pos + Vector2(0, -10))


func _unhide() -> void:
	_bush.rustling = false
	_bush = null
	visible = true
	add_to_group(&"interactable")


## Hop out of a hiding place to the home cell.
func pop_out_from(world_pos: Vector2) -> void:
	var target: Vector2 = position
	position = world_pos
	_held = true
	_react(&"happy", 0.9)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", target, 0.5).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.4)
	tween.tween_callback(_after_pop_out)


func _after_pop_out() -> void:
	_held = false
	_settle_time = settle_seconds
	if bolts_left > 0:
		bolts_left -= 1
		bolt()


# --- Food -------------------------------------------------------------------


## The carrot on the ground, if this animal can see it and the coast is clear.
func _food_in_reach(from: Vector2) -> Carrot:
	var food: Carrot = _biome.food
	if befriended or not is_instance_valid(food) or food.is_queued_for_deletion():
		return null
	var player_distance: float = _biome.player.position.distance_to(food.position)
	food.player_inside = player_distance < food.space_radius
	if food.player_inside:
		return null
	if food.position.distance_to(from) > food_notice_cells * Biome.CELL:
		return null
	return food


func _go_to_food(food: Carrot) -> void:
	if _state == State.ENCOUNTER:
		_end_encounter()
	if _state == State.HIDDEN:
		# Creep out of the bush on the side nearest the carrot.
		var bush_pos: Vector2 = _bush.position
		_unhide()
		position = _biome.cell_to_world(_biome.approach_cell(bush_pos, food.position))
	_held = false
	_bolt_timer = 0.0
	_state = State.TO_FOOD
	# Not straight at it: swing out to one side first.
	var to_food: Vector2 = food.position - position
	var side: float = 1.0 if randf() < 0.5 else -1.0
	var swing: Vector2 = position + to_food * 0.5 + to_food.orthogonal().normalized() * minf(to_food.length() * 0.35, Biome.CELL * 2.0) * side
	var via: Vector2i = _biome.nearest_walkable(_biome.world_to_cell(swing))
	_go(_biome.approach_cell(food.position, position), hop_speed * 0.8, via)
	# Then right up to the carrot, nose over it, rather than a cell away.
	var last: Vector2 = _path[_path.size() - 1] if not _path.is_empty() else position
	var side_x: float = -1.0 if last.x <= food.position.x else 1.0
	_path.append(food.position + Vector2(side_x * 20.0, 1.0))


func _finish_eating(food: Carrot) -> void:
	food.queue_free()
	_biome.food = null
	trust_encounter.apply(TrustEncounter.Action.TREAT)
	_emote(Emote.Kind.HEART)
	Events.trust_changed.emit(uid, trust_encounter.trust)
	_home = _biome.world_to_cell(position)
	_wait = 1.5
	_state = State.WANDER
	if trust_encounter.is_full():
		_befriend()
	else:
		_bolt_timer = _nerve_time()


# --- Every frame ------------------------------------------------------------


func _process(delta: float) -> void:
	if _biome == null or _state == State.RIDING:
		return
	_action_lock -= delta
	for action: int in _cooldowns:
		_cooldowns[action] = maxf(0.0, _cooldowns[action] - delta)
	if _state == State.HIDDEN:
		_process_hidden(delta)
		return
	var moving: bool = _advance(delta)
	match _state:
		State.BOLT:
			if not moving:
				_hide()
		State.ENCOUNTER:
			_process_encounter(delta, moving)
		State.FOLLOW:
			_process_follow(delta)
		State.WANDER:
			_process_wander(delta, moving)
		State.TO_FOOD:
			_process_to_food(moving)
		State.EATING:
			_process_eating(delta)
	_reaction_time -= delta
	if _state == State.EATING:
		visual.call(&"play", &"eat")
	elif _reaction_time > 0.0:
		visual.call(&"play", _reaction_animation)
	else:
		visual.call(&"play", &"hop" if moving else &"idle")


func _process_hidden(delta: float) -> void:
	if visible:
		return  # Still hopping into the bush.
	if not _bush.rustling:
		_rustle_delay -= delta
		if _rustle_delay <= 0.0:
			_bush.rustling = true
	if _biome.player.position.distance_to(_bush.position) <= reveal_distance:
		_leave_bush()
		return
	var food: Carrot = _food_in_reach(_bush.position)
	if food:
		_go_to_food(food)


func _process_wander(delta: float, moving: bool) -> void:
	if _held:
		return
	_settle_time -= delta
	if _crowded():
		# Too close for comfort. Trust is not affected.
		if _settle_time > 0.0 or _is_settled():
			# Just came out of hiding, or nearly a friend: only edge away.
			if not moving:
				_home = _spot(_comfort_distance() + Biome.CELL * 0.5, randf_range(-0.5, 0.5))
				_go(_home, flee_speed)
		else:
			bolt()
		return
	var food: Carrot = _food_in_reach(position)
	if food:
		_go_to_food(food)
		return
	if _bolt_timer > 0.0:
		_bolt_timer -= delta
		if _bolt_timer <= 0.0:
			bolt()
			return
	if moving:
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(1.5, 4.0)
		var cell: Vector2i = _home + Vector2i(
			randi_range(-wander_radius_cells, wander_radius_cells),
			randi_range(-wander_radius_cells, wander_radius_cells)
		)
		if _biome.is_walkable(cell):
			_go(cell, wander_speed)


func _process_encounter(delta: float, moving: bool) -> void:
	var distance: float = position.distance_to(_biome.player.position)
	if not befriended and distance > leave_distance_cells * Biome.CELL:
		_end_encounter()
		return
	if befriended:
		return
	if _waiting_for_food:
		var food: Carrot = _food_in_reach(position)
		if food:
			_go_to_food(food)
			return
	# Its nerve is always running out, whatever else is going on.
	_idle_timer -= delta
	if _idle_timer <= 0.0:
		# Kept waiting, or its moment of curiosity is over: run for a bush.
		bolt()
		return
	if moving:
		return
	if distance < _comfort_distance() * 0.8:
		# The player walked up too fast.
		if _is_settled():
			_go(_spot(_comfort_distance(), randf_range(-0.4, 0.4)), flee_speed)
		else:
			bolt()


func _process_to_food(moving: bool) -> void:
	var food: Carrot = _biome.food
	if not is_instance_valid(food) or food.is_queued_for_deletion():
		_state = State.WANDER
		return
	food.player_inside = _biome.player.position.distance_to(food.position) < food.space_radius
	if _crowded() and not _is_settled():
		bolt()
	elif not moving:
		_state = State.EATING
		_eat_time = eat_seconds * food.amount
		if visual.has_method(&"face"):
			visual.call(&"face", food.position.x - position.x)


func _process_eating(delta: float) -> void:
	var food: Carrot = _biome.food
	if not is_instance_valid(food) or food.is_queued_for_deletion():
		_state = State.WANDER
		return
	if _crowded() and not _is_settled():
		# Interrupted: what is left of the carrot stays on the ground.
		bolt()
		return
	_eat_time -= delta
	food.amount = _eat_time / eat_seconds
	if _eat_time <= 0.0:
		_finish_eating(food)


## A befriended animal hops into the wagon if there is a seat. If the wagon
## is full (or there is none) it trots after the player instead.
func _process_follow(delta: float) -> void:
	_follow_timer -= delta
	if _follow_timer > 0.0:
		return
	_follow_timer = 0.3
	var wagon: Wagon = _biome.wagon
	if wagon and wagon.has_room() and wagon.is_parked():
		var to_wagon: float = position.distance_to(wagon.position)
		if to_wagon <= Biome.CELL * 1.7:
			_board(wagon)
			return
		if to_wagon <= board_range_cells * Biome.CELL:
			_go(_biome.approach_cell(wagon.position, position), follow_speed)
			return
	var player_pos: Vector2 = _biome.player.position
	if position.distance_to(player_pos) > Biome.CELL * 1.6:
		_go(_biome.approach_cell(player_pos, position), follow_speed)


func _board(wagon: Wagon) -> void:
	_stop()
	_state = State.RIDING
	highlighted = false
	remove_from_group(&"interactable")
	wagon.board(self)
	visual.call(&"play", &"happy")
	_emote(Emote.Kind.BIG_HEART)
	get_tree().create_timer(1.2).timeout.connect(visual.call.bind(&"play", &"idle"))
	Events.animal_rescued.emit(uid)


# --- Helpers ----------------------------------------------------------------


func _trust_ratio() -> float:
	return trust_encounter.trust / TrustEncounter.MAX_TRUST


## Mostly befriended: it holds its nerve for longer and only edges away
## when crowded.
func _is_settled() -> bool:
	return _trust_ratio() >= settle_trust_ratio


## How long its nerve holds after something it likes.
func _nerve_time() -> float:
	if not _is_settled():
		return randf_range(curious_min, curious_max)
	var progress: float = inverse_lerp(settle_trust_ratio, 1.0, _trust_ratio())
	return lerpf(settled_nerve_min, settled_nerve_max, progress) + randf_range(0.0, 1.0)


func _crowded() -> bool:
	return position.distance_to(_biome.player.position) < _comfort_distance() * 0.85


func _patience() -> float:
	return (
		lerpf(patience_min, patience_max, _trust_ratio())
		+ _bolt_count * patience_per_bolt
		+ randf_range(0.0, 1.0)
	)


func _comfort_distance() -> float:
	return lerpf(comfort_far_cells, comfort_near_cells, _trust_ratio()) * Biome.CELL


## A walkable cell at a distance from the player, on the animal's side of
## them, swung round by an angle (radians).
func _spot(distance: float, angle: float) -> Vector2i:
	var player_pos: Vector2 = _biome.player.position
	var direction: Vector2 = position - player_pos
	if direction.length() < 1.0:
		direction = Vector2.RIGHT
	direction = direction.normalized().rotated(angle)
	return _biome.nearest_walkable(_biome.world_to_cell(player_pos + direction * distance))


func _go(cell: Vector2i, speed: float, via: Variant = null) -> void:
	var destination: Vector2 = _biome.cell_to_world(cell)
	if via == null:
		_path = _biome.find_path(position, destination)
	else:
		var midpoint: Vector2 = _biome.cell_to_world(via as Vector2i)
		_path = _biome.find_path(position, midpoint)
		_path.append_array(_biome.find_path(midpoint, destination))
	_path_index = 0
	_speed = speed


func _stop() -> void:
	_path = PackedVector2Array()
	_path_index = 0


func _advance(delta: float) -> bool:
	if _path_index >= _path.size():
		return false
	var target: Vector2 = _path[_path_index]
	position = position.move_toward(target, _speed * delta)
	if position.is_equal_approx(target):
		_path_index += 1
	return true


func _react(animation: StringName, seconds: float) -> void:
	_reaction_animation = animation
	_reaction_time = seconds


func _emote(kind: Emote.Kind) -> void:
	var emote: Emote = Emote.new()
	emote.kind = kind
	emote.position = Vector2(4, -78)
	add_child(emote)
