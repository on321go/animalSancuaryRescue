class_name Animal
extends Interactable
## An animal in the world. Logic only: the look is the Visual child, built
## from species.visual_scene so placeholder and final art can be swapped.
##
## A wild animal is skittish. It keeps a comfort distance from the player
## that shrinks as trust grows, backs away if crowded, and only comes
## close, by a roundabout route, when the player does something it likes.

enum State { WANDER, ENCOUNTER, FOLLOW }

@export var species: SpeciesData
@export var wander_radius_cells: int = 2
@export var wander_speed: float = 70.0
@export var hop_speed: float = 185.0
@export var flee_speed: float = 210.0
@export var follow_speed: float = 250.0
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
	tween.tween_callback(func() -> void: _held = false)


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
	if _state == State.ENCOUNTER:
		return
	_state = State.ENCOUNTER
	_stop()
	_idle_timer = randf_range(5.0, 8.0)
	if trust_encounter == null:
		trust_encounter = TrustEncounter.new(species.temperament)
	Events.encounter_started.emit(self)


## Called by the trust panel. Returns how the animal took it.
func apply_trust_action(action: TrustEncounter.Action) -> TrustEncounter.Reaction:
	_biome.player.show_action(action, position)
	var distance: float = position.distance_to(_biome.player.position)
	var reaction: TrustEncounter.Reaction = trust_encounter.apply(action)
	var side: float = 1.0 if randf() < 0.5 else -1.0
	_idle_timer = randf_range(5.0, 8.0)
	if reaction == TrustEncounter.Reaction.UNSURE:
		_emote(Emote.Kind.UNSURE)
		var limit: float = (comfort_far_cells + 1.0) * Biome.CELL
		_go(_spot(minf(distance + Biome.CELL, limit), 0.0), hop_speed)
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
	var moving: bool = _advance(delta)
	match _state:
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
	if distance < _comfort_distance() * 0.85:
		# Too close for comfort: skitter away. Trust is not affected.
		if not moving or _speed < flee_speed:
			_home = _spot(_comfort_distance() + Biome.CELL, randf_range(-0.5, 0.5))
			_go(_home, flee_speed)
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
		# The player walked up too fast: back off to a comfortable distance.
		_go(_spot(_comfort_distance(), randf_range(-0.4, 0.4)), flee_speed)
		return
	_idle_timer -= delta
	if _idle_timer <= 0.0:
		# Nothing is happening, so drift a little further off and wait.
		_idle_timer = randf_range(5.0, 8.0)
		var limit: float = (comfort_far_cells + 0.5) * Biome.CELL
		var side: float = randf_range(0.4, 0.7) * (1.0 if randf() < 0.5 else -1.0)
		_go(_spot(minf(distance + Biome.CELL * 0.7, limit), side), wander_speed * 1.3)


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
	var ratio: float = 0.0
	if trust_encounter:
		ratio = trust_encounter.trust / TrustEncounter.MAX_TRUST
	return lerpf(comfort_far_cells, comfort_near_cells, ratio) * Biome.CELL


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
