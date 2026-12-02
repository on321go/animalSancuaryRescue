class_name Pal
extends Interactable
## An animal the player has kept as their own instead of finding it a home.
## It lives in the pal space at the sanctuary and has no healing needs:
## tapping it says hello and opens its card. From the card it can be told to
## come along, and then it trots after the player on foot until it is told to
## stay home again. A pal is company only: it never helps find animals.

enum Mode { HOME, ALONG, GOING_HOME }

## Where each pal walks relative to the player, in cells, so three do not
## pile up on one spot.
const PLACES: Array[Vector2] = [Vector2(-1.2, 0.7), Vector2(1.2, 0.8), Vector2(0.0, 1.5)]
## Further than this from the player on foot, it stops walking and turns up
## beside them instead (after a wagon ride or a sign).
const LOST_CELLS: float = 18.0
## Sent home from further than this, it trots off and is simply home.
const WALK_HOME_CELLS: float = 16.0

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
	if along:
		mode = Mode.ALONG
		_think = 0.0
		_emote(Emote.Kind.BIG_HEART)
	else:
		_emote(Emote.Kind.HEART)
		_head_home()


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


func _on_interact(by: Player) -> void:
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
	_busy = false
	_set_moving(false, true)


func _process(delta: float) -> void:
	if _busy:
		return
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


## Trot after the player, to this pal's own place beside them.
func _process_along(delta: float) -> void:
	var player: Player = _biome.player
	if player == null:
		return
	_think -= delta
	if _think <= 0.0:
		_think = 0.3
		var away: float = position.distance_to(player.position)
		if away > LOST_CELLS * Biome.CELL:
			# Left behind by the wagon or a sign: wait, and turn up beside
			# the player once they are on foot again.
			_stop()
			if not player.is_driving():
				_turn_up_beside_player()
		else:
			var place: Vector2i = _place_cell(player)
			if place != _goal_cell and position.distance_to(_biome.cell_to_world(place)) > Biome.CELL * 0.9:
				_goal_cell = place
				_path = _biome.find_path(position, _biome.cell_to_world(place))
				if _path.size() > 1:
					_path.remove_at(0)
				_path_index = 0
			_speed = catch_up_speed if away > Biome.CELL * 4.0 else follow_speed
	_set_moving(_advance(delta))


## This pal's own walkable cell beside the player.
func _place_cell(player: Player) -> Vector2i:
	var place: Vector2 = PLACES[int(record.get("pal_spot", 0)) % PLACES.size()]
	return _biome.nearest_walkable(_biome.world_to_cell(player.position + place * Biome.CELL))


func _turn_up_beside_player() -> void:
	_stop()
	position = _biome.cell_to_world(_place_cell(_biome.player))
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


func _emote(kind: Emote.Kind) -> void:
	var emote: Emote = Emote.new()
	emote.kind = kind
	emote.position = Vector2(4, -78.0 * species.visual_scale - 62.0)
	add_child(emote)
