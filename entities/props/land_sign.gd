class_name LandSign
extends Interactable
## A "for sale" sign in the field the sanctuary can buy next. It shows the
## price in Heart Tokens; tapping it opens the card that buys the field.


func _init() -> void:
	pick_offset = Vector2(0, -40)
	pick_radius = 60.0


func _on_interact(by: Player) -> void:
	by.reach(position, 0.5)
	Events.land_sign_opened.emit()


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-4, -50, 8, 52), Color("8a5a34"))
	# The board: a patch of hedged grass above, the price below.
	draw_rect(Rect2(-40, -100, 80, 58), Color("fffaf0"))
	draw_rect(Rect2(-40, -100, 80, 58), Color("8a5a34"), false, 3.0)
	draw_rect(Rect2(-28, -94, 56, 20), Color("a6dc84"))
	draw_rect(Rect2(-28, -94, 56, 20), Color("4f9a4a"), false, 3.0)
	TraitIcons.draw_token(self, Vector2(-14, -58), 0.5)
	var price: String = str(GameState.land_price())
	draw_string(ThemeDB.fallback_font, Vector2(0, -50), price, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("5a4a42"))
