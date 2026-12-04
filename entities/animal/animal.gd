class_name Animal
extends Interactable
## An animal in the world. Logic only: the look is the Visual child, built
## from species.visual_scene so placeholder and final art can be swapped.
##
## A wild animal is skittish, and its nerve is always running out. Out in
## the open it bolts to another bush within a few seconds and hides until
## it is found again. Something it likes (the player sitting, humming, or a
## carrot) buys a little more time and a little more trust. A carrot left on
## the ground tempts it out once the player backs away. Trust is never lost.

enum State { WANDER, FOLLOW, BOLT, HIDDEN, TO_FOOD, EATING, RIDING }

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
## Once settled, it will take a carrot from the player's hand within this range.
@export var hand_feed_cells: float = 3.5
## It notices a carrot on the ground within this range.
@export var food_notice_cells: float = 18.0
## A hidden animal pops out when the player comes this close to its bush (pixels).
@export var reveal_distance: float = 130.0

@export_group("Nerves")
## From this share of full trust it is "settled": it takes food from the
## hand and only edges away when crowded.
@export var settle_trust_ratio: float = 0.75
## Below settle_trust_ratio its nerve lasts a random time in this range.
@export var curious_min: float = 0.5
@export var curious_max: float = 3.5
## Seconds of nerve once settled. Nothing makes it stay longer than this.
@export var settled_nerve: float = 4.0
## Extra beat before the nerve timer starts after it pops out of a bush.
@export var pop_out_grace: float = 1.0
## After popping out of a bush it only edges away for this long, however
## close the player is, so one chase cannot turn into an endless chain.
@export var settle_seconds: float = 3.0
## A bush stays still this long after an animal dives in, before it rustles.
@export var rustle_delay_min: float = 2.5
@export var rustle_delay_max: float = 4.5
## How long a carrot takes to eat.
@export var eat_seconds: float = 3.5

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
var _popping: bool = false
var _bush: Obstacle
var _bolt_count: int = 0
var _settle_time: float = 0.0
var _follow_timer: float = 0.0
## The cell of whatever it is following (wagon or player) when its current
## route was worked out.
var _follow_cell: Vector2i = Vector2i(-1, -1)
## Counts down to the next bolt while it is out in the open.
var _bolt_timer: float = 0.0
var _rustle_delay: float = 0.0
var _eat_time: float = 0.0
var _reaction_time: float = 0.0
var _reaction_animation: StringName = &"idle"
## This individual's coat, traits and name, kept when it is rescued.
## See GameState.new_identity().
var identity: Dictionary
var _badge: Node2D


func _ready() -> void:
	uid = "%s_%d" % [species.id, randi()]
	bolts_left = species.skittishness
	trust_encounter = TrustEncounter.new(species.temperament)
	add_to_group(&"animal")
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.scale = Vector2.ONE * species.visual_scale
	visual.call(&"set_species", species)
	identity = GameState.new_identity(species)
	GameState.dress(visual, identity)
	visual.call(&"set_healing", 0.0)
	visual.call(&"play", &"idle")
	# Trust meter above its head.
	_badge = Node2D.new()
	_badge.position = Vector2(0, -AnimalVisualPlaceholder.top(species) - 14.0)
	_badge.z_index = 5
	_badge.draw.connect(_draw_badge)
	add_child(_badge)


func setup(biome: Biome, home_cell: Vector2i) -> void:
	_biome = biome
	_home = home_cell
	position = biome.cell_to_world(home_cell)


## Moved along with the player by a fast-travel sign.
func teleport(world_pos: Vector2) -> void:
	_stop()
	position = world_pos


# --- What the player can do to it ------------------------------------------


## Out in the open and not yet a friend: sitting and humming can reach it.
func is_wild_and_out() -> bool:
	return _state == State.WANDER and visible and not befriended and not _popping


## Wild and out of its bush, whatever it is doing. Pals keep their distance
## from it. A hidden animal never counts, so pals give nothing away.
func is_wild_in_the_open() -> bool:
	return not befriended and visible and _state != State.HIDDEN and _state != State.RIDING


## Settled and close enough to eat from the player's hand.
func will_hand_feed() -> bool:
	return (
		is_wild_and_out()
		and _is_settled()
		and position.distance_to(_biome.player.position) <= hand_feed_cells * Biome.CELL
	)


func standoff_cells() -> int:
	return 1 if befriended else standoff_distance_cells


func on_targeted() -> void:
	if _state == State.WANDER:
		# Freeze and watch the player walk over. Its nerve keeps running out.
		_held = true
		_stop()


func on_untargeted() -> void:
	_held = false


func _on_interact(_by: Player) -> void:
	_held = false
	if befriended:
		_react(&"happy", 0.9)
		_emote(Emote.Kind.HEART)


## The player sat, hummed, or offered food by hand. Returns how it took it.
func receive_action(action: TrustEncounter.Action) -> TrustEncounter.Reaction:
	var distance: float = position.distance_to(_biome.player.position)
	var reaction: TrustEncounter.Reaction = trust_encounter.apply(action)
	var side: float = 1.0 if randf() < 0.5 else -1.0
	_held = false
	_trust_changed()
	if reaction == TrustEncounter.Reaction.UNSURE:
		_emote(Emote.Kind.UNSURE)
		if _is_settled():
			var limit: float = (comfort_far_cells + 1.0) * Biome.CELL
			_go(_spot(minf(distance + Biome.CELL, limit), 0.0), hop_speed)
			_bolt_timer = _nerve_time() * 0.5
		else:
			bolt()
		return reaction

	var loved: bool = reaction == TrustEncounter.Reaction.LOVED
	_emote(Emote.Kind.BIG_HEART if loved else Emote.Kind.HEART)
	if TrustEncounter.is_food(action):
		_react(&"eat", 1.6)
	else:
		_react(&"happy" if loved else &"hop", 0.5)
	# Come closer, but circle round rather than walking straight in.
	var target_distance: float = minf(distance, _comfort_distance())
	_go(_spot(target_distance, side * 0.35), hop_speed, _spot(distance, side * 0.6))
	if trust_encounter.is_full():
		_befriend()
	else:
		# Curious for a moment, then its nerve goes again.
		_bolt_timer = _nerve_time()
	return reaction


func _befriend() -> void:
	befriended = true
	_bolt_timer = 0.0
	_state = State.FOLLOW
	_react(&"happy", 1.2)
	_badge.queue_redraw()
	# Hearts and stars for the moment; the animal card follows.
	var burst: Celebration = Celebration.new()
	burst.position = position
	get_parent().add_child(burst)
	Events.trust_filled.emit(uid)


func _trust_changed() -> void:
	_badge.queue_redraw()
	Events.trust_changed.emit(uid, trust_encounter.trust)


# --- Bolting and hiding -----------------------------------------------------


## Run to another bush and hide in it. Keeps all trust.
func bolt() -> void:
	var bush: Obstacle = _biome.hiding_bush(position, _biome.player.position)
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
	_popping = true
	_react(&"happy", 0.9)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", target, 0.5).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.4)
	tween.tween_callback(_after_pop_out)


func _after_pop_out() -> void:
	_popping = false
	_held = false
	_settle_time = settle_seconds
	if bolts_left > 0:
		bolts_left -= 1
		bolt()
	else:
		_bolt_timer = pop_out_grace + _nerve_time()


# --- Food -------------------------------------------------------------------


## The carrot on the ground, if this animal can see it and the coast is clear.
func _food_in_reach(from: Vector2) -> Carrot:
	var food: Carrot = _biome.food
	if befriended or not is_instance_valid(food) or food.is_queued_for_deletion():
		return null
	if _biome.player.position.distance_to(food.position) < food.space_radius:
		return null
	if food.position.distance_to(from) > food_notice_cells * Biome.CELL:
		return null
	return food


func _go_to_food(food: Carrot) -> void:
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
	var swing: Vector2 = (
		position
		+ to_food * 0.5
		+ to_food.orthogonal().normalized() * minf(to_food.length() * 0.35, Biome.CELL * 2.0) * side
	)
	var via: Vector2i = _biome.nearest_walkable(_biome.world_to_cell(swing))
	_go(_biome.approach_cell(food.position, position), hop_speed * 0.8, via)
	# Then right up to the carrot, nose over it, rather than a cell away.
	var last: Vector2 = _path[_path.size() - 1] if not _path.is_empty() else position
	var side_x: float = -1.0 if last.x <= food.position.x else 1.0
	_path.append(food.position + Vector2(side_x * 20.0 * species.visual_scale, 1.0))


func _finish_eating(food: Carrot) -> void:
	food.queue_free()
	_biome.food = null
	var reaction: TrustEncounter.Reaction = trust_encounter.apply(food.kind)
	_emote(Emote.Kind.BIG_HEART if reaction == TrustEncounter.Reaction.LOVED else Emote.Kind.HEART)
	_trust_changed()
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
	if _state == State.HIDDEN:
		_process_hidden(delta)
		return
	var moving: bool = _advance(delta)
	match _state:
		State.BOLT:
			if not moving:
				_hide()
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
	if _popping:
		return
	# Out in the open its nerve is always running out, even while it
	# watches the player walk over.
	if _bolt_timer <= 0.0:
		_bolt_timer = _nerve_time()
	_bolt_timer -= delta
	if _bolt_timer <= 0.0:
		bolt()
		return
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


func _process_to_food(moving: bool) -> void:
	var food: Carrot = _biome.food
	if not is_instance_valid(food) or food.is_queued_for_deletion():
		_state = State.WANDER
		return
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


## A befriended animal trots after the player and hops into the parked
## wagon once it is close enough and there is a seat.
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
		# Once it has set off for the wagon it keeps going, even if the way
		# round takes it out of range for a moment. Otherwise it would turn
		# back for the player, come into range again, and dither for ever.
		var on_its_way: bool = (
			_follow_cell == _biome.world_to_cell(wagon.position) and _path_index < _path.size()
		)
		if on_its_way or to_wagon <= board_range_cells * Biome.CELL:
			if _follow_to(wagon.position):
				return
	var player_pos: Vector2 = _biome.player.position
	if position.distance_to(player_pos) > Biome.CELL * 1.6:
		_follow_to(player_pos)


## Head for the cell beside a target. While the target stays in the same
## cell it keeps the route it already has, so it never switches between two
## ways round an obstacle. Returns false if there is no way there.
func _follow_to(target_world: Vector2) -> bool:
	var target_cell: Vector2i = _biome.world_to_cell(target_world)
	if target_cell == _follow_cell and _path_index < _path.size():
		return true
	_go(_biome.approach_cell(target_world, position), follow_speed)
	if _path.is_empty():
		# The nearest spot beside it may be a walled-in corner. Aim for the
		# target itself instead.
		_go(_biome.nearest_walkable(target_cell), follow_speed)
	if _path.is_empty():
		_follow_cell = Vector2i(-1, -1)
		return false
	_follow_cell = target_cell
	return true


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


func _is_settled() -> bool:
	return _trust_ratio() >= settle_trust_ratio


func _crowded() -> bool:
	return position.distance_to(_biome.player.position) < _comfort_distance() * 0.85


## How long its nerve holds before it bolts.
func _nerve_time() -> float:
	if _is_settled():
		return settled_nerve
	return randf_range(curious_min, curious_max)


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
		# The route starts at the middle of the cell it is standing in. Going
		# back there first makes it step backwards every time it re-plans.
		if _path.size() > 1:
			_path.remove_at(0)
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
	emote.position = Vector2(4, -AnimalVisualPlaceholder.top(species) - 32.0)
	add_child(emote)


## Small heart-capped trust bar above a wild animal's head.
func _draw_badge() -> void:
	if befriended or _state == State.RIDING:
		return
	var width: float = 46.0
	var bar: Rect2 = Rect2(-width / 2.0 + 8.0, -4.0, width, 8.0)
	_badge.draw_rect(bar.grow(2.0), Color(1, 1, 1, 0.9))
	_badge.draw_rect(bar, Color("e8dfcf"))
	_badge.draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trust_ratio(), bar.size.y)), Color("ff8fa8"))
	# A notch at the point where it settles.
	var notch_x: float = bar.position.x + bar.size.x * settle_trust_ratio
	_badge.draw_line(Vector2(notch_x, bar.position.y), Vector2(notch_x, bar.end.y), Color(1, 1, 1, 0.9), 1.5)
	Emote.draw_heart(_badge, Vector2(bar.position.x - 5.0, -2.0), 11.0, Color("ff6f8f"))
