class_name Signpost
extends Interactable
## A sign that takes the player somewhere. "home" ends the expedition (via
## the trip summary card); "explore" leaves the sanctuary for the meadow.

@export var destination: StringName = &"home"


func _init() -> void:
	pick_offset = Vector2(0, -34)
	pick_radius = 56.0


func _on_interact(_by: Player) -> void:
	if destination == &"home":
		Events.trip_end_requested.emit()
	else:
		Events.expedition_requested.emit()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-4, -52, 8, 54), Color("8a5a34"))
	draw_rect(Rect2(-30, -84, 60, 40), Color("f3e2c0"))
	draw_rect(Rect2(-30, -84, 60, 40), Color("8a5a34"), false, 3.0)
	if destination == &"home":
		IconButton.draw_house(self, Vector2(0, -62), 0.55)
	else:
		IconButton.draw_tree(self, Vector2(0, -66), 0.6)
