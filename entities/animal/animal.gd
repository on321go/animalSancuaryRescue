class_name Animal
extends Interactable
## An animal in the world. Logic only: the look is the Visual child, built
## from species.visual_scene so placeholder and final art can be swapped.

@export var species: SpeciesData
@export var wander_radius_cells: int = 2
@export var wander_speed: float = 70.0
@export var follow_speed: float = 250.0
## Walking further than this from the animal ends a trust encounter.
@export var leave_distance: float = 180.0

var visual: Node2D
var uid: String
var trust_encounter: TrustEncounter
var befriended: bool = false

var _biome: Biome
var _home: Vector2i
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0
var _wait: float = 1.5
var _held: bool = false
var _in_encounter: bool = false
var _follow_timer: float = 0.0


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
	visual.call(&"play", &"happy")
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", target, 0.45).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.6)
	tween.tween_callback(_release)


func on_targeted() -> void:
	_held = true
	_path = PackedVector2Array()
	visual.call(&"play", &"idle")


func on_untargeted() -> void:
	if not _in_encounter:
		_release()


func _on_interact(_by: Player) -> void:
	if befriended:
		# Already a friend: say hello.
		_held = true
		visual.call(&"play", &"happy")
		_emote(Emote.Kind.HEART)
		get_tree().create_timer(0.9).timeout.connect(_release)
		return
	_held = true
	_in_encounter = true
	if trust_encounter == null:
		trust_encounter = TrustEncounter.new(species.temperament)
	Events.encounter_started.emit(self)


## Called by the trust panel. Returns how the animal took it.
func apply_trust_action(action: TrustEncounter.Action) -> TrustEncounter.Reaction:
	var reaction: TrustEncounter.Reaction = trust_encounter.apply(action)
	match reaction:
		TrustEncounter.Reaction.UNSURE:
			_emote(Emote.Kind.UNSURE)
			_step_back()
		TrustEncounter.Reaction.LIKED:
			_emote(Emote.Kind.HEART)
			visual.call(&"play", &"hop")
		TrustEncounter.Reaction.LOVED:
			_emote(Emote.Kind.BIG_HEART)
			visual.call(&"play", &"happy")
	Events.trust_changed.emit(uid, trust_encounter.trust)
	if trust_encounter.is_full():
		_befriend()
	return reaction


func _befriend() -> void:
	befriended = true
	visual.call(&"play", &"happy")
	Events.trust_filled.emit(uid)
	# Leave the full meter on screen for a moment before closing the panel.
	get_tree().create_timer(1.0).timeout.connect(_end_encounter)


func _end_encounter() -> void:
	if not _in_encounter:
		return
	_in_encounter = false
	_release()
	Events.encounter_ended.emit(self)


func _emote(kind: Emote.Kind) -> void:
	var emote: Emote = Emote.new()
	emote.kind = kind
	emote.position = Vector2(4, -78)
	add_child(emote)


func _step_back() -> void:
	var away: Vector2 = (position - _biome.player.position).normalized() * 14.0
	var tween: Tween = create_tween()
	tween.tween_property(visual, "position", away, 0.12)
	tween.tween_property(visual, "position", Vector2.ZERO, 0.3).set_delay(0.25)


func _release() -> void:
	_held = false
	_wait = 1.0
	visual.call(&"play", &"idle")


func _process(delta: float) -> void:
	if _biome == null:
		return
	if _in_encounter:
		if not befriended and position.distance_to(_biome.player.position) > leave_distance:
			_end_encounter()
		return
	if _held:
		return
	if befriended:
		_follow_player(delta)
		return
	if _path_index < _path.size():
		var target: Vector2 = _path[_path_index]
		position = position.move_toward(target, wander_speed * delta)
		if position.is_equal_approx(target):
			_path_index += 1
			if _path_index >= _path.size():
				visual.call(&"play", &"idle")
				_wait = randf_range(1.5, 4.0)
		return
	_wait -= delta
	if _wait <= 0.0:
		_pick_wander_target()


## A befriended animal trots after the player. The wagon replaces this in M1.9.
func _follow_player(delta: float) -> void:
	_follow_timer -= delta
	var player_pos: Vector2 = _biome.player.position
	if _follow_timer <= 0.0:
		_follow_timer = 0.3
		if position.distance_to(player_pos) > Biome.CELL * 1.6:
			_path = _biome.find_path(position, _biome.cell_to_world(_biome.approach_cell(player_pos, position)))
			_path_index = 0
	if _path_index < _path.size():
		var target: Vector2 = _path[_path_index]
		position = position.move_toward(target, follow_speed * delta)
		if position.is_equal_approx(target):
			_path_index += 1
		visual.call(&"play", &"hop")
	else:
		visual.call(&"play", &"idle")


func _pick_wander_target() -> void:
	var offset: Vector2i = Vector2i(
		randi_range(-wander_radius_cells, wander_radius_cells),
		randi_range(-wander_radius_cells, wander_radius_cells)
	)
	var cell: Vector2i = _home + offset
	_wait = 1.0
	if not _biome.is_walkable(cell):
		return
	_path = _biome.grid.get_point_path(_biome.world_to_cell(position), cell)
	_path_index = 0
	if _path.size() > 1:
		visual.call(&"play", &"hop")
