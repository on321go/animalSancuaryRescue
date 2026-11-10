extends Node
## Root scene. Becomes the scene router (Sanctuary / Biome / Town) in M2.1.

@onready var world: Node2D = $World


func _ready() -> void:
	Events.trip_finished.connect(_on_trip_finished)


## Until the Sanctuary exists (M2.1), going home starts a fresh expedition.
func _on_trip_finished(_rescued: int) -> void:
	GameState.expeditions += 1
	get_tree().reload_current_scene.call_deferred()
