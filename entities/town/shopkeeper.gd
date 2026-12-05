class_name Shopkeeper
extends Interactable
## The shopkeeper of Morgan Town's shop: the old man in the green cardigan.
## He stands behind the counter (the room puts his picture there); this spot
## is on the counter's front, so the player walks up to the counter and taps
## across it. Tapping him opens the
## store, where mushrooms buy furniture for the player's home.

const WHO: StringName = &"elder"

var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -110)
	pick_radius = 84.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position + Vector2(0, -40), 0.5)
	Events.store_opened.emit()


func _draw() -> void:
	super._draw()
	# A mushroom above him: this is where they are spent.
	ItemIcons.draw(self, &"mushroom", Vector2(0, -196 + sin(_time * 2.0) * 3.0), 0.8)
