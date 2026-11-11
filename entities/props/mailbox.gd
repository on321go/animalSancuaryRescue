class_name Mailbox
extends Interactable
## The mailbox by the cottage. Adopted pets send postcards; the flag is up
## and a letter bobs above it when there is something to read.

var _time: float = 0.0
var _wiggle: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -36)
	pick_radius = 54.0


func _process(delta: float) -> void:
	_time += delta
	_wiggle = maxf(0.0, _wiggle - delta * 2.5)
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	_wiggle = 1.0
	if not GameState.mailbox.is_empty():
		Events.mailbox_opened.emit()


func _draw() -> void:
	super._draw()
	var has_post: bool = not GameState.mailbox.is_empty()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 18.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-4, -44, 8, 46), Color("8a5a34"))
	draw_set_transform(Vector2(0, -52), sin(_time * 30.0) * 0.08 * _wiggle)
	# The box: a rounded top on a body.
	var blue: Color = Color("5a8fd0")
	draw_rect(Rect2(-24, -10, 48, 22), blue)
	draw_circle(Vector2(-13, -10), 11.0, blue)
	draw_circle(Vector2(13, -10), 11.0, blue)
	draw_rect(Rect2(-13, -21, 26, 12), blue)
	draw_rect(Rect2(-24, 8, 48, 4), blue.darkened(0.2))
	draw_rect(Rect2(-12, -6, 24, 4), blue.darkened(0.35))
	# The flag: up when there is post.
	if has_post:
		draw_rect(Rect2(24, -30, 4, 30), Color("e8574f"))
		draw_rect(Rect2(28, -30, 14, 10), Color("e8574f"))
	else:
		draw_rect(Rect2(24, -2, 22, 4), Color("e8574f"))
	draw_set_transform(Vector2.ZERO)
	if has_post:
		# A letter with a heart, bobbing above.
		var at: Vector2 = Vector2(0, -104 + sin(_time * 2.6) * 4.0)
		draw_rect(Rect2(at + Vector2(-17, -12), Vector2(34, 24)), Color("fffaf0"))
		draw_rect(Rect2(at + Vector2(-17, -12), Vector2(34, 24)), Color("d9c9a8"), false, 2.0)
		Emote.draw_heart(self, at + Vector2(0, -3), 12.0, Color("ff6f8f"))
		if GameState.mailbox.size() > 1:
			draw_circle(at + Vector2(19, -13), 9.0, Color("e8574f"))
			var font: Font = ThemeDB.fallback_font
			draw_string(font, at + Vector2(14, -8), str(GameState.mailbox.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
