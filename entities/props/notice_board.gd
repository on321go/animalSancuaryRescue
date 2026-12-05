class_name NoticeBoard
extends Interactable
## The request board. Tapping it shows what every adopter in town is wishing
## for, beside the animals that are ready for a home.

var _time: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -40)
	pick_radius = 60.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	Events.board_requested.emit()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 34.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	for x: float in [-30.0, 30.0]:
		draw_rect(Rect2(x - 4, -70, 8, 72), Color("8a5a34"))
	draw_rect(Rect2(-42, -86, 84, 56), Color("c99a62"))
	draw_rect(Rect2(-42, -86, 84, 56), Color("8a5a34"), false, 3.0)
	# A little card pinned up for each adopter, in two rows, with a heart on
	# it while they have a wish.
	var ids: Array[String] = GameState.ADOPTER_IDS
	var across: int = ceili(ids.size() / 2.0)
	for i: int in ids.size():
		var card: Rect2 = Rect2(-38 + (i % across) * (76.0 / across) + 1.0, -82 + (i / across) * 25, 76.0 / across - 3.0, 22)
		draw_rect(card, Color("fffaf0"))
		draw_circle(card.position + Vector2(card.size.x / 2.0, 3), 2.0, Color("e8574f"))
		if GameState.requests.has(ids[i]):
			Emote.draw_heart(self, card.position + Vector2(card.size.x / 2.0, 13), 6.5, Color("ff6f8f"))
	# A gentle bob of a heart above it so it reads as something to tap.
	Emote.draw_heart(self, Vector2(0, -104 + sin(_time * 2.4) * 3.0), 14.0, Color("ff6f8f"))
