class_name Resident
extends Interactable
## A rescued animal living at the sanctuary. It rests in its bed while it
## heals. Care (needs, feeding, brushing) arrives in M2.3 onward.

## The saved record for this animal, owned by GameState.
var record: Dictionary

var species: SpeciesData
var visual: Node2D


func setup(animal_record: Dictionary, world_pos: Vector2) -> void:
	record = animal_record
	species = GameState.species_by_id(record.species_id)
	position = world_pos


func _ready() -> void:
	pick_offset = Vector2(0, -20)
	visual = species.visual_scene.instantiate()
	add_child(visual)
	visual.scale = Vector2.ONE * species.visual_scale
	visual.call(&"set_species", species)
	refresh()


## Match the look to the record: colour returns as care days are completed.
func refresh() -> void:
	var progress: float = float(record.care_days_done) / float(species.care_days)
	visual.call(&"set_healing", progress)
	visual.call(&"play", &"sleep" if progress < 0.34 else &"idle")


func _on_interact(_by: Player) -> void:
	# A friendly hello for now.
	var emote: Emote = Emote.new()
	emote.kind = Emote.Kind.HEART
	emote.position = Vector2(4, -78.0 * species.visual_scale - 32.0)
	add_child(emote)
	visual.call(&"play", &"happy")
	get_tree().create_timer(0.9).timeout.connect(refresh)
