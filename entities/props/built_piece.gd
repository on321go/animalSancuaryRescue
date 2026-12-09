class_name BuiltPiece
extends Node2D
## Something the player built at the sanctuary. Only its look; where it
## stands and what it blocks is the sanctuary's business.

var data: BuildableData
## For an upright fence: what stands beside it (see BuildIcons.draw_upright).
var joins: int = 0:
	set(value):
		if value != joins:
			joins = value
			queue_redraw()


func _draw() -> void:
	if data and data.category == &"pen":
		BuildIcons.draw_pen(self, Rect2(Vector2.ZERO, Vector2(data.footprint * Biome.CELL)))
	elif data and data.id == GameState.COOP:
		# The coop draws itself (Coop, its child): its door opens and shuts.
		pass
	elif data and data.id == BuildIcons.FENCE_V:
		BuildIcons.draw_upright(self, Vector2.ZERO, 1.0, joins)
	elif data:
		BuildIcons.draw(self, data.id, Vector2.ZERO)
