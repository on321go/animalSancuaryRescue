class_name HomeSpot
extends Interactable
## The tappable things of the player's home: the for-sale sign and the front
## door outside in Morgan Town, and the way out and the bed inside.

enum Kind { SIGN, DOOR, EXIT, BED }

var kind: Kind = Kind.SIGN
var island: Island

var _time: float = 0.0


static func make(what: Kind, where: Island) -> HomeSpot:
	var spot: HomeSpot = HomeSpot.new()
	spot.kind = what
	spot.island = where
	match what:
		Kind.SIGN:
			spot.pick_offset = Vector2(0, -44)
			spot.pick_radius = 56.0
		Kind.DOOR:
			spot.pick_offset = Vector2(0, -70)
			spot.pick_radius = 60.0
		Kind.EXIT:
			spot.pick_offset = Vector2(0, -20)
			spot.pick_radius = 64.0
		Kind.BED:
			spot.pick_offset = Vector2(0, -50)
			spot.pick_radius = 70.0
	return spot


func _ready() -> void:
	Events.home_bought.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_interact(by: Player) -> void:
	by.reach(position, 0.4)
	match kind:
		Kind.SIGN:
			if not GameState.home_owned:
				Events.home_sign_opened.emit()
		Kind.DOOR:
			if GameState.home_owned:
				island.enter_home()
			else:
				Events.home_sign_opened.emit()
		Kind.EXIT:
			island.leave_home()
		Kind.BED:
			GameState.wake_in_home = true
			Events.sleep_requested.emit()


func _draw() -> void:
	super._draw()
	var bob: float = sin(_time * 2.0) * 3.0
	match kind:
		Kind.SIGN:
			if GameState.home_owned:
				return
			# A post with a board: a little house and what it costs in mushrooms.
			draw_rect(Rect2(-3, -44, 6, 46), Color("8a5a34"))
			draw_rect(Rect2(-34, -86, 68, 46), Color("f4e3c1"))
			draw_rect(Rect2(-34, -86, 68, 46), Color("8a5a34"), false, 3.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-24, -66), Vector2(-13, -77), Vector2(-2, -66)]), Color("e8674f"))
			draw_rect(Rect2(-21, -66, 16, 12), Color("e8674f"))
			ItemIcons.draw(self, &"mushroom", Vector2(8, -68), 0.42)
			draw_string(ThemeDB.fallback_font, Vector2(1, -47), str(GameState.HOME_PRICE), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("5a4a42"))
		Kind.DOOR:
			if GameState.home_owned:
				# A little house above the door: this one is yours.
				IconButton.draw_house(self, Vector2(0, -128 + bob), 0.4)
		Kind.EXIT:
			pass
		Kind.BED:
			# A moon above the bed, as above the sanctuary cottage's door.
			IconButton.draw_moon(self, Vector2(0, -178 + bob), 0.5)
