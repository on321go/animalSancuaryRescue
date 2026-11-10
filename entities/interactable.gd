class_name Interactable
extends Node2D
## Anything the player can tap to walk up to and use.
## Subclasses override _on_interact(); their origin is their base on the ground.

signal interacted(by: Player)

@export var pick_radius: float = 52.0
@export var pick_offset: Vector2 = Vector2(0, -24)

var highlighted: bool = false:
	set(value):
		highlighted = value
		queue_redraw()


func _enter_tree() -> void:
	add_to_group(&"interactable")


func _draw() -> void:
	if highlighted:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 40, Color(1, 1, 1, 0.95), 5.0, true)
		draw_set_transform(Vector2.ZERO)


func is_hit(world_pos: Vector2) -> bool:
	return (global_position + pick_offset).distance_to(world_pos) <= pick_radius


## How many cells away the player stops before interacting. 1 = right next to it.
func standoff_cells() -> int:
	return 1


## The player has started walking over.
func on_targeted() -> void:
	pass


## The player changed their mind before arriving.
func on_untargeted() -> void:
	pass


func interact(by: Player) -> void:
	highlighted = false
	_on_interact(by)
	interacted.emit(by)


func _on_interact(_by: Player) -> void:
	pass
