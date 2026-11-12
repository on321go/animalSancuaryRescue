class_name BuiltPiece
extends Node2D
## Something the player built at the sanctuary. Only its look; where it
## stands and what it blocks is the sanctuary's business.

var data: BuildableData


func _draw() -> void:
	if data and data.category == &"pen":
		BuildIcons.draw_pen(self, Rect2(Vector2.ZERO, Vector2(data.footprint * Biome.CELL)))
	elif data:
		BuildIcons.draw(self, data.id, Vector2.ZERO)
