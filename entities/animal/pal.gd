class_name Pal
extends Interactable
## An animal the player has kept as their own instead of finding it a home.
## It lives in the pal space at the sanctuary and has no healing needs:
## tapping it says hello and opens its card.

## The saved record for this animal, owned by GameState.
var record: Dictionary
var species: SpeciesData
var visual: Node2D
## Where it potters about (world pixels).
var roam_rect: Rect2

var _home: Vector2
var _busy: bool = false
var _roam_tween: Tween
var _roam_wait: float = 2.0


func setup(animal_record: Dictionary, world_pos: Vector2, roam: Rect2) -> void:
	record = animal_record
	species = GameState.species_by_id(record.species_id)
	position = world_pos
	_home = world_pos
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


## Just kept: start where it stood and hop over to its spot.
func arrive_from(world_pos: Vector2) -> void:
	position = world_pos
	_busy = true
	visual.call(&"play", &"hop")
	if visual.has_method(&"face"):
		visual.call(&"face", _home.x - position.x)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", _home, maxf(0.2, position.distance_to(_home) / 220.0))
	tween.tween_callback(_rest)
	_emote(Emote.Kind.BIG_HEART)


func _on_interact(by: Player) -> void:
	if _busy:
		return
	if _roam_tween:
		_roam_tween.kill()
	_busy = true
	by.reach(position)
	_emote(Emote.Kind.HEART)
	visual.call(&"play", &"happy")
	get_tree().create_timer(0.9).timeout.connect(_rest)
	get_tree().create_timer(0.6).timeout.connect(Events.animal_card_requested.emit.bind(record.uid))


func _rest() -> void:
	_busy = false
	visual.call(&"play", &"idle")


func _process(delta: float) -> void:
	if _busy:
		return
	_roam_wait -= delta
	if _roam_wait > 0.0:
		return
	_roam_wait = randf_range(2.5, 5.0)
	var target: Vector2 = Vector2(
		randf_range(roam_rect.position.x + 24.0, roam_rect.end.x - 24.0),
		randf_range(roam_rect.position.y + 40.0, roam_rect.end.y - 16.0)
	)
	if visual.has_method(&"face"):
		visual.call(&"face", target.x - position.x)
	visual.call(&"play", &"hop")
	_roam_tween = create_tween()
	_roam_tween.tween_property(self, "position", target, position.distance_to(target) / 80.0)
	_roam_tween.tween_callback(func() -> void: visual.call(&"play", &"idle"))


func _emote(kind: Emote.Kind) -> void:
	var emote: Emote = Emote.new()
	emote.kind = kind
	emote.position = Vector2(4, -78.0 * species.visual_scale - 62.0)
	add_child(emote)
