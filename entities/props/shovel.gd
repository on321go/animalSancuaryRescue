class_name Shovel
extends Interactable
## The shovel that leans on the sanctuary's wall by the barn doors once a
## bear has been warned of. It glows; a tap takes it, and the player has it
## from then on (GameState.has_shovel). It is the barn's shovel picture, but
## not the barn's furniture piece, and it takes no bag slot.


func _init() -> void:
	pick_offset = Vector2(0, -46)
	pick_radius = 50.0


## There to be taken: warned of a bear, and not yet taken.
func is_there() -> bool:
	return GameState.bear_warned and not GameState.has_shovel


func is_hit(world_pos: Vector2) -> bool:
	return is_there() and super.is_hit(world_pos)


func _process(_delta: float) -> void:
	visible = is_there()
	if visible:
		queue_redraw()


func _on_interact(by: Player) -> void:
	if not is_there():
		return
	by.reach(position, 0.6)
	GameState.has_shovel = true
	Events.journey_noted.emit("You have the shovel")


func _draw() -> void:
	super._draw()
	# A glow that breathes, so it is seen from across the yard.
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	draw_circle(Vector2(0, -46), 46.0 + pulse * 8.0, Color(1.0, 0.86, 0.3, 0.22 + 0.16 * pulse))
	draw_arc(Vector2(0, -46), 50.0 + pulse * 8.0, 0.0, TAU, 40, Color(1.0, 0.8, 0.25, 0.75), 4.0, true)
	draw_set_transform(Vector2(6, 0), 0.16)
	PixelLook.draw(self, &"barn_shovel", Vector2.ZERO, 0.0)
	draw_set_transform(Vector2.ZERO)
