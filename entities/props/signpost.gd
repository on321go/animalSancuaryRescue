class_name Signpost
extends Interactable
## A fast-travel sign. Tapping it takes the player, the wagon and everyone
## with them straight to another part of the island: "home" (the sanctuary),
## "town" or "meadow". The picture on the sign shows where it goes.

@export var destination: StringName = &"home"


func _init() -> void:
	pick_offset = Vector2(0, -34)
	pick_radius = 56.0


func _on_interact(_by: Player) -> void:
	Events.fast_travel_requested.emit(destination)


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-4, -52, 8, 54), Color("8a5a34"))
	draw_rect(Rect2(-30, -84, 60, 40), Color("f3e2c0"))
	draw_rect(Rect2(-30, -84, 60, 40), Color("8a5a34"), false, 3.0)
	match destination:
		&"town":
			# A row of houses.
			IconButton.draw_house(self, Vector2(-13, -60), 0.36)
			IconButton.draw_house(self, Vector2(13, -60), 0.36)
		&"meadow":
			IconButton.draw_tree(self, Vector2(0, -66), 0.6)
		_:
			IconButton.draw_house(self, Vector2(0, -62), 0.55)
