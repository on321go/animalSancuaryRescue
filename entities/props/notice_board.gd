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
	# Three little cards pinned up, one per adopter with a wish today.
	var ids: Array[String] = GameState.ADOPTER_IDS
	for i: int in ids.size():
		var card: Rect2 = Rect2(-36 + i * 25, -80 + (i % 2) * 4, 22, 28)
		draw_rect(card, Color("fffaf0"))
		draw_circle(card.position + Vector2(11, 3), 2.5, Color("e8574f"))
		if GameState.requests.has(ids[i]):
			Emote.draw_heart(self, card.position + Vector2(11, 14), 9.0, Color("ff6f8f"))
	# A gentle bob of a heart above it so it reads as something to tap.
	Emote.draw_heart(self, Vector2(0, -104 + sin(_time * 2.4) * 3.0), 14.0, Color("ff6f8f"))
