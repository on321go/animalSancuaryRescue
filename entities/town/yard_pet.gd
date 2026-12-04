class_name YardPet
extends Interactable
## An adopted animal living in its family's yard. It is well and happy, and
## greets the player when tapped.

var record: Dictionary
var species: SpeciesData
var visual: Node2D

var _hop_wait: float = 0.0


func setup(animal_record: Dictionary, world_pos: Vector2) -> void:
	record = animal_record
	species = GameState.species_by_id(record.species_id)
	position = world_pos


func _ready() -> void:
	pick_offset = Vector2(0, -20)
	pick_radius = 40.0
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.scale = Vector2.ONE * species.visual_scale
	visual.call(&"set_species", species)
	GameState.dress(visual, record)
	visual.call(&"set_healing", 1.0)
	visual.call(&"play", &"idle")
	_hop_wait = randf_range(2.0, 7.0)


func _process(delta: float) -> void:
	_hop_wait -= delta
	if _hop_wait <= 0.0:
		_hop_wait = randf_range(4.0, 9.0)
		_cheer(0.6, &"hop")


func _on_interact(by: Player) -> void:
	by.reach(position)
	if visual.has_method(&"face"):
		visual.call(&"face", by.position.x - position.x)
	_cheer(0.9, &"happy")
	var emote: Emote = Emote.new()
	emote.kind = Emote.Kind.BIG_HEART
	emote.position = Vector2(4, -AnimalVisualPlaceholder.top(species) - 30.0)
	add_child(emote)


func _cheer(seconds: float, animation: StringName) -> void:
	visual.call(&"play", animation)
	get_tree().create_timer(seconds).timeout.connect(visual.call.bind(&"play", &"idle"))
