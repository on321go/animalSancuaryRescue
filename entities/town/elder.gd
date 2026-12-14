class_name Elder
extends Interactable
## The elder, who teaches a class (Design Bible: 'The elder, who teaches a
## class' and 'The elder's homestead'). She stands at her farm in Sherman
## Mills, outside the west gate of her training ground (Island.ELDER_CELL),
## once phase 2 has opened (ClassCard puts her there). Tapping her
## opens the card where the Hunter's or the Mage's class is learned, or
## changed, for nothing. A mark floats over her until a class is learned
## and her training is done (ElderTraining), while a training waits, and
## while a power that came with a level is hers to show.
## Until Joey makes her own picture she is drawn with the shopkeeper's.

## Whose picture she is drawn with (art/town/pixel/<id>.png).
const WHO: StringName = &"elder"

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
	if GameState.learned_class != &"" and (GameState.trained or (ElderTraining.begun and not ElderTraining.waiting)) and not ElderTraining.owes_power():
		return
	# Something to learn here, or a training to take or go on with: a mark
	# over her head.
	var at: Vector2 = Vector2(0, -Adopter.person_height(WHO) - 34.0 + roundf(sin(_time * 2.4) * 3.0))
	draw_circle(at, 19.0, Color("5a4a42"))
	draw_circle(at, 16.0, Color("f6c945"))
	draw_rect(Rect2(at + Vector2(-3, -10), Vector2(6, 12)), Color("5a4a42"))
	draw_rect(Rect2(at + Vector2(-3, 5), Vector2(6, 5)), Color("5a4a42"))
