class_name BuiltPiece
extends Node2D
## Something the player built at the sanctuary. Only its look; where it
## stands and what it blocks is the sanctuary's business.

var data: BuildableData


func _draw() -> void:
	if data:
		BuildIcons.draw(self, data.id, Vector2.ZERO)
