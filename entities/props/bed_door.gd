class_name BedDoor
extends Interactable
## The cottage door. Tapping it offers to go to bed, which ends the day.

var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -30)
	pick_radius = 60.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(_by: Player) -> void:
	GameState.wake_in_home = false
	Events.sleep_requested.emit()


func _draw() -> void:
	super._draw()
	# A moon above the door, gently bobbing, marks it as the way to bed.
	IconButton.draw_moon(self, Vector2(0, -92 + sin(_time * 2.0) * 3.0), 0.5)
