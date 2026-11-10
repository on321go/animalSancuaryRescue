class_name Animal
extends Interactable
## An animal in the world. Logic only: the look is the Visual child, built
## from species.visual_scene so placeholder and final art can be swapped.
##
## A wild animal is skittish. It keeps a comfort distance from the player
## that shrinks as trust grows, and only comes close, by a roundabout route,
## when the player does something it likes. If it is crowded, kept waiting
## or unsure while trust is low, it bolts to another bush and hides there
## until the player finds it again. Trust is never lost, and it grows a
## little more patient every time it bolts.

enum State { WANDER, ENCOUNTER, FOLLOW, BOLT, HIDDEN }

@export var species: SpeciesData
@export var wander_radius_cells: int = 2
@export var wander_speed: float = 70.0
@export var hop_speed: float = 185.0
@export var flee_speed: float = 210.0
@export var follow_speed: float = 250.0
## Faster than the player walks, so it always reaches its bush.
@export var bolt_speed: float = 330.0
## Seconds it will wait for the player to do something, at zero and full trust.
@export var patience_min: float = 5.0
@export var patience_max: float = 10.0
## Extra seconds of patience gained each time it has bolted.
@export var patience_per_bolt: float = 1.5
## Below this share of full trust, an unsure reaction or crowding makes it bolt.
@export var bolt_trust_ratio: float = 0.5
## After popping out of a bush it only backs away for this long, however
## close the player is, so one chase cannot turn into an endless chain.
@export var settle_seconds: float = 3.0
## A hidden animal pops out when the player comes this close to its bush.
@export var reveal_distance: float = 130.0
## Distance the animal keeps from the player, in cells, at zero and at full trust.
@export var comfort_far_cells: float = 3.2
@export var comfort_near_cells: float = 1.2
## The player stops this many cells away when tapping a wild animal.
@export var standoff_distance_cells: int = 3
## Walking further than this from the animal ends a trust encounter.
@export var leave_distance_cells: float = 6.5

var visual: Node2D
var uid: String
var trust_encounter: TrustEncounter
var befriended: bool = false
## Dashes to a new bush still owed after being found (from species.skittishness).
var bolts_left: int = 0

var _bush: Obstacle
var _bolt_count: int = 0
var _settle_time: float = 0.0
var _biome: Biome
var _home: Vector2i
var _state: State = State.WANDER
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _speed: float = 0.0
var _wait: float = 1.5
var _held: bool = false
var _follow_timer: float = 0.0
var _idle_timer: float = 0.0
var _reaction_time: float = 0.0
var _reaction_animation: StringName = &"idle"


func _ready() -> void:
	uid = "%s_%d" % [species.id, randi()]
	bolts_left = species.skittishness
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.call(&"set_species", species)
	visual.call(&"set_healing", 0.0)
	visual.call(&"play", &"idle")


func setup(biome: Biome, home_cell: Vector2i) -> void:
	_biome = biome
	_home = home_cell
	position = biome.cell_to_world(home_cell)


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


## Run to another bush and hide in it. Ends any encounter; keeps all trust.
func bolt() -> void:
	var bush: Obstacle = _biome.hiding_bush(position, _biome.player.position)
	if _state == State.ENCOUNTER:
		_end_encounter()
	_held = false
	if bush == null:
		# Nowhere to hide: just put some distance between them.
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
	tween.tween_callback(
		func() -> void:
			visible = false
			_bush.rustling = true
	)


func _leave_bush() -> void:
	var bush_pos: Vector2 = _bush.position
	_bush.rustling = false
	_bush = null
	var away: Vector2 = (bush_pos - _biome.player.position).normalized()
	_home = _biome.nearest_walkable(_biome.world_to_cell(bush_pos + away * Biome.CELL * 2.0))
	position = _biome.cell_to_world(_home)
	visible = true
	add_to_group(&"interactable")
	_state = State.WANDER
	_wait = 2.0
	pop_out_from(bush_pos + Vector2(0, -10))


func _patience() -> float:
	return (
		lerpf(patience_min, patience_max, _trust_ratio())
		+ _bolt_count * patience_per_bolt
		+ randf_range(0.0, 1.0)
	)


func _trust_ratio() -> float:
	if trust_encounter == null:
		return 0.0
	return trust_encounter.trust / TrustEncounter.MAX_TRUST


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
	_idle_timer = _patience()
	if trust_encounter == null:
		trust_encounter = TrustEncounter.new(species.temperament)
	Events.encounter_started.emit(self)


## Called by the trust panel. Returns how the animal took it.
func apply_trust_action(action: TrustEncounter.Action) -> TrustEncounter.Reaction:
	_biome.player.show_action(action, position)
	var distance: float = position.distance_to(_biome.player.position)
	var reaction: TrustEncounter.Reaction = trust_encounter.apply(action)
	var side: float = 1.0 if randf() < 0.5 else -1.0
	_idle_timer = _patience()
	if reaction == TrustEncounter.Reaction.UNSURE:
		_emote(Emote.Kind.UNSURE)
		Events.trust_changed.emit(uid, trust_encounter.trust)
		if _trust_ratio() < bolt_trust_ratio:
			bolt()
		else:
			var limit: float = (comfort_far_cells + 1.0) * Biome.CELL
			_go(_spot(minf(distance + Biome.CELL, limit), 0.0), hop_speed)
		return reaction
	else:
		var loved: bool = reaction == TrustEncounter.Reaction.LOVED
		_emote(Emote.Kind.BIG_HEART if loved else Emote.Kind.HEART)
		_react(&"happy" if loved else &"hop", 0.5)
		# Come closer, but circle round rather than walking straight in.
		var target_distance: float = minf(distance, _comfort_distance())
		_go(_spot(target_distance, side * 0.35), hop_speed, _spot(distance, side * 0.6))
	Events.trust_changed.emit(uid, trust_encounter.trust)
	if trust_encounter.is_full():
		_befriend()
	return reaction


func _befriend() -> void:
	befriended = true
	Events.trust_filled.emit(uid)
	# Leave the full meter on screen for a moment before closing the panel.
	get_tree().create_timer(1.2).timeout.connect(_end_encounter)


func _end_encounter() -> void:
	if _state != State.ENCOUNTER:
		return
	_state = State.FOLLOW if befriended else State.WANDER
	_home = _biome.world_to_cell(position)
	_wait = 2.0
	_biome.player.clear_action()
	if befriended:
		_react(&"happy", 0.8)
	Events.encounter_ended.emit(self)


func _process(delta: float) -> void:
	if _biome == null:
		return
	if _state == State.HIDDEN:
		if visible:
			return  # Still hopping into the bush.
		if _biome.player.position.distance_to(_bush.position) <= reveal_distance:
			_leave_bush()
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
	_reaction_time -= delta
	if _reaction_time > 0.0:
		visual.call(&"play", _reaction_animation)
	else:
		visual.call(&"play", &"hop" if moving else &"idle")


func _process_wander(delta: float, moving: bool) -> void:
	if _held:
		return
	var distance: float = position.distance_to(_biome.player.position)
	_settle_time -= delta
	if distance < _comfort_distance() * 0.85:
		# Too close for comfort. Trust is not affected.
		if _settle_time > 0.0:
			# Just came out of hiding: only edge away.
			if not moving:
				_home = _spot(_comfort_distance() + Biome.CELL * 0.5, randf_range(-0.5, 0.5))
				_go(_home, flee_speed)
		else:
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
	if moving or befriended:
		return
	if distance < _comfort_distance() * 0.8:
		# The player walked up too fast.
		if _trust_ratio() < bolt_trust_ratio:
			bolt()
		else:
			_go(_spot(_comfort_distance(), randf_range(-0.4, 0.4)), flee_speed)
		return
	_idle_timer -= delta
	if _idle_timer <= 0.0:
		# Kept waiting too long: lose its nerve and run for a bush.
		bolt()


## A befriended animal trots after the player. The wagon replaces this in M1.9.
func _process_follow(delta: float) -> void:
	_follow_timer -= delta
	if _follow_timer > 0.0:
		return
	_follow_timer = 0.3
	var player_pos: Vector2 = _biome.player.position
	if position.distance_to(player_pos) > Biome.CELL * 1.6:
		_go(_biome.approach_cell(player_pos, position), follow_speed)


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
