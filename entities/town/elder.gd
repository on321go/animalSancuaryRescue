class_name Elder
extends Interactable
## The elder, who teaches a class (Design Bible: 'The elder, who teaches a
## class'). She stands outside the sanctuary's east gate, at the practice
## ground, once phase 2 has opened (ClassCard puts her there). Tapping her
## opens the card where the Hunter's or the Mage's class is learned, or
## changed, for nothing. A mark floats over her until a class is learned.
## Until Joey makes her own picture she is drawn with the shopkeeper's.

## Whose picture she is drawn with (art/town/pixel/<id>.png).
const WHO: StringName = &"elder"
## Where she stands, in cells from the gate (AttackTest.GATE).
const FROM_GATE: Vector2i = Vector2i(2, -2)

var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -50)
	pick_radius = 64.0


func _enter_tree() -> void:
	super._enter_tree()
	add_to_group(&"elder")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position + Vector2(0, -40), 0.5)
	Events.elder_visited.emit()


func _draw() -> void:
	super._draw()
	Adopter.draw_picture(self, Vector2.ZERO, 1.0, WHO, _time)
	if GameState.learned_class != &"":
		return
	# Something to learn here: a mark over her head.
	var at: Vector2 = Vector2(0, -Adopter.person_height(WHO) - 34.0 + roundf(sin(_time * 2.4) * 3.0))
	draw_circle(at, 19.0, Color("5a4a42"))
	draw_circle(at, 16.0, Color("f6c945"))
	draw_rect(Rect2(at + Vector2(-3, -10), Vector2(6, 12)), Color("5a4a42"))
	draw_rect(Rect2(at + Vector2(-3, 5), Vector2(6, 5)), Color("5a4a42"))
