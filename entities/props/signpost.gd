class_name Signpost
extends Interactable
## A sign that takes the player somewhere. "home" ends the expedition (via
## the trip summary card); "explore" leaves the sanctuary for the meadow;
## "town" leaves it for the town; "back" goes straight home from town.
##
## The explore sign is open all day, as often as the player likes. It closes
## only while the sanctuary has no room, and then it never just refuses: it
## shows a picture of why (a full bed).

const HINT_SECONDS: float = 2.8

@export var destination: StringName = &"home"

var _hint: StringName = &""
var _hint_time: float = 0.0
var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -34)
	pick_radius = 56.0


func _on_interact(_by: Player) -> void:
	if destination == &"home":
		Events.trip_end_requested.emit()
		return
	if destination == &"town":
		Events.town_requested.emit()
		return
	if destination == &"back":
		Events.home_requested.emit()
		return
	var answer: StringName = GameState.can_explore()
	if answer == &"ok":
		Events.expedition_requested.emit()
	else:
		_hint = answer
		_hint_time = HINT_SECONDS


func _process(delta: float) -> void:
	_time += delta
	_hint_time -= delta
	if destination == &"explore":
		queue_redraw()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-4, -52, 8, 54), Color("8a5a34"))
	draw_rect(Rect2(-30, -84, 60, 40), Color("f3e2c0"))
	draw_rect(Rect2(-30, -84, 60, 40), Color("8a5a34"), false, 3.0)
	if destination == &"home" or destination == &"back":
		IconButton.draw_house(self, Vector2(0, -62), 0.55)
		return
	if destination == &"town":
		# A row of houses.
		IconButton.draw_house(self, Vector2(-13, -60), 0.36)
		IconButton.draw_house(self, Vector2(13, -60), 0.36)
		return
	var answer: StringName = GameState.can_explore()
	if answer == &"ok":
		IconButton.draw_tree(self, Vector2(0, -66), 0.6)
	else:
		# Closed for now: the tree is greyed and a badge says why.
		draw_set_transform(Vector2.ZERO)
		IconButton.draw_tree(self, Vector2(0, -66), 0.6)
		draw_rect(Rect2(-29, -83, 58, 38), Color(0.95, 0.89, 0.75, 0.72))
		_draw_reason(answer, Vector2(22, -86), 0.6)
	if _hint_time > 0.0:
		# A speech bubble with the reason, large enough to read at a glance.
		var bubble: Vector2 = Vector2(0, -128 + sin(_time * 3.0) * 2.0)
		draw_circle(bubble + Vector2(0, 3), 34.0, Color(0, 0, 0, 0.12))
		draw_circle(bubble, 34.0, Color(1, 1, 1, 0.97))
		draw_colored_polygon(
			PackedVector2Array(
				[bubble + Vector2(-8, 30), bubble + Vector2(8, 30), bubble + Vector2(0, 44)]
			),
			Color(1, 1, 1, 0.97)
		)
		_draw_reason(_hint, bubble, 1.0)


func _draw_reason(_reason: StringName, at: Vector2, scale_by: float) -> void:
	# No room at the sanctuary: every bed is taken.
	draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, 22.0 * scale_by, Color("c98f6b"))
	draw_circle(Vector2.ZERO, 15.0 * scale_by, Color("e8674f"))
	draw_set_transform(Vector2.ZERO)
