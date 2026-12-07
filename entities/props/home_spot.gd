class_name HomeSpot
extends Interactable
## The tappable things of the player's home: the for-sale sign and the front
## door outside in Morgan Town, and the way out and the bed inside. And the
## shop's two doors, which work as the home's do.

enum Kind { SIGN, DOOR, EXIT, BED, SHOP_DOOR, SHOP_EXIT, ROOM_EAST, ROOM_WEST, SANCTUARY_DOOR, BARN_DOOR }

var kind: Kind = Kind.SIGN
var island: Island
## For a door in a room's side wall: the room it is in and the room beyond.
var room_from: int = 0
var room_to: int = 1

## How close the player has to be for a door to light up, in pixels.
const NEAR: float = 170.0
## Where each door's picture is, from this spot's origin.
const DOOR_BOX: Rect2 = Rect2(-68, -57, 42, 56)
const EXIT_BOX: Rect2 = Rect2(-33, -87, 66, 87)
const SHOP_DOOR_BOX: Rect2 = Rect2(-58, -104, 48, 60)
## The house door of the sanctuary's building, under its paw sign.
const SANCTUARY_BOX: Rect2 = Rect2(-43, -88, 68, 82)
## The barn's two doors, beside the house: square, and wider than tall.
const BARN_BOX: Rect2 = Rect2(-69, -96, 127, 90)
## The doors between the home's rooms, seen edge on in a side wall: this
## spot stands in the wall, at the floor's edge.
const EAST_BOX: Rect2 = Rect2(-4, -86, 22, 86)
const WEST_BOX: Rect2 = Rect2(-17, -86, 22, 86)

var _time: float = 0.0
var _near: float = 0.0


static func make(what: Kind, where: Island) -> HomeSpot:
	var spot: HomeSpot = HomeSpot.new()
	spot.kind = what
	spot.island = where
	match what:
		Kind.SIGN:
			spot.pick_offset = Vector2(0, -44)
			spot.pick_radius = 56.0
		Kind.DOOR:
			spot.pick_offset = DOOR_BOX.get_center()
			spot.pick_radius = 58.0
		Kind.EXIT:
			spot.pick_offset = EXIT_BOX.get_center()
			spot.pick_radius = 62.0
		Kind.BED:
			spot.pick_offset = Vector2(0, -50)
			spot.pick_radius = 70.0
		Kind.SHOP_DOOR:
			spot.pick_offset = SHOP_DOOR_BOX.get_center()
			spot.pick_radius = 62.0
		Kind.SHOP_EXIT:
			spot.pick_offset = EXIT_BOX.get_center()
			spot.pick_radius = 62.0
		Kind.ROOM_EAST:
			spot.pick_offset = EAST_BOX.get_center()
			spot.pick_radius = 56.0
		Kind.ROOM_WEST:
			spot.pick_offset = WEST_BOX.get_center()
			spot.pick_radius = 56.0
		Kind.SANCTUARY_DOOR:
			spot.pick_offset = SANCTUARY_BOX.get_center()
			spot.pick_radius = 62.0
		Kind.BARN_DOOR:
			spot.pick_offset = BARN_BOX.get_center()
			spot.pick_radius = 66.0
	return spot


func _ready() -> void:
	Events.home_bought.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	# A door the player can go through lights up as they come near.
	var wanted: float = 0.0
	if kind == Kind.EXIT or kind == Kind.SHOP_DOOR or kind == Kind.SHOP_EXIT or kind == Kind.SANCTUARY_DOOR or kind == Kind.BARN_DOOR or kind == Kind.ROOM_EAST or kind == Kind.ROOM_WEST or (kind == Kind.DOOR and GameState.home_owned):
		var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
		var foot: Vector2 = global_position + Vector2(_box().get_center().x, 0)
		var here: bool = island.in_home() if kind == Kind.EXIT else (island.in_shop() if kind == Kind.SHOP_EXIT else not island.indoors())
		if kind == Kind.ROOM_EAST or kind == Kind.ROOM_WEST:
			here = island.in_home() and island.home_room.current_room() == room_from
		if player and player.global_position.distance_to(foot) <= NEAR and here:
			wanted = 1.0
	_near = move_toward(_near, wanted, delta * 5.0)
	queue_redraw()


func _box() -> Rect2:
	match kind:
		Kind.DOOR:
			return DOOR_BOX
		Kind.SHOP_DOOR:
			return SHOP_DOOR_BOX
		Kind.SANCTUARY_DOOR:
			return SANCTUARY_BOX
		Kind.BARN_DOOR:
			return BARN_BOX
		Kind.ROOM_EAST:
			return EAST_BOX
		Kind.ROOM_WEST:
			return WEST_BOX
	return EXIT_BOX


## Whether this door is lit up because the player is near enough to use it.
func lit() -> bool:
	return _near > 0.5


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
			# The next morning starts in the building this bed is in.
			GameState.wake_at_sanctuary = island.home_room.room_at(position) == HomeRoom.SANCTUARY
			GameState.wake_in_home = not GameState.wake_at_sanctuary
			Events.sleep_requested.emit()
		Kind.SANCTUARY_DOOR:
			island.enter_sanctuary()
		Kind.BARN_DOOR:
			island.enter_barn()
		Kind.SHOP_DOOR:
			island.enter_shop()
		Kind.SHOP_EXIT:
			island.leave_shop()
		Kind.ROOM_EAST, Kind.ROOM_WEST:
			if GameState.owns_room(room_to):
				# Through an east door into the next room's west side, and back.
				island.go_home_room(room_to, HomeRoom.Side.WEST if kind == Kind.ROOM_EAST else HomeRoom.Side.EAST)
			else:
				Events.room_door_opened.emit(room_to)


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
				_draw_lit_door(DOOR_BOX)
		Kind.EXIT, Kind.SHOP_EXIT:
			_draw_lit_door(EXIT_BOX)
		Kind.SHOP_DOOR:
			_draw_lit_door(SHOP_DOOR_BOX)
		Kind.SANCTUARY_DOOR:
			_draw_lit_door(SANCTUARY_BOX)
		Kind.BARN_DOOR:
			_draw_lit_door(BARN_BOX, false)
		Kind.ROOM_EAST:
			_draw_price_tag(EAST_BOX, -1.0)
			_draw_lit_side(EAST_BOX, 1.0)
		Kind.ROOM_WEST:
			_draw_price_tag(WEST_BOX, 1.0)
			_draw_lit_side(WEST_BOX, -1.0)
		Kind.BED:
			# A moon above the bed, as above the sanctuary cottage's door.
			IconButton.draw_moon(self, Vector2(0, -178 + bob), 0.5)


## The door's own shape, glowing, with an arrow pointing through it: up into
## the cottage from outside, and the same way out through the room's back wall.
## A door with a flat top (`arched` false) glows as the square it is.
func _draw_lit_door(box: Rect2, arched: bool = true) -> void:
	if _near <= 0.01:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
	var radius: float = box.size.x / 2.0
	var outline: PackedVector2Array = PackedVector2Array([box.position + Vector2(0, box.size.y)])
	if arched:
		for i: int in 13:
			var angle: float = PI + PI * i / 12.0
			outline.append(box.position + Vector2(radius, radius) + Vector2(cos(angle), sin(angle)) * radius)
	else:
		outline.append(box.position)
		outline.append(box.position + Vector2(box.size.x, 0))
	outline.append(box.end)
	draw_colored_polygon(outline, Color(1.0, 0.93, 0.6, (0.18 + 0.14 * pulse) * _near))
	outline.append(outline[0])
	draw_polyline(outline, Color(1.0, 0.86, 0.35, (0.75 + 0.25 * pulse) * _near), 5.0, true)
	draw_polyline(outline, Color(1, 1, 1, 0.9 * _near), 2.0, true)
	# The arrow bobs towards the door.
	var tip: Vector2 = Vector2(box.get_center().x, box.position.y - 14.0 - pulse * 8.0)
	var arrow: PackedVector2Array = PackedVector2Array([tip, tip + Vector2(15, 18), tip + Vector2(6, 18), tip + Vector2(6, 34), tip + Vector2(-6, 34), tip + Vector2(-6, 18), tip + Vector2(-15, 18)])
	draw_colored_polygon(arrow, Color(1, 1, 1, 0.95 * _near))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("8a5a34", 0.9 * _near), 2.5, true)


## A door seen edge on in a side wall, glowing, with an arrow pointing
## through it: to the right (1) or the left (-1).
func _draw_lit_side(box: Rect2, way: float) -> void:
	if _near <= 0.01:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
	draw_rect(box, Color(1.0, 0.93, 0.6, (0.3 + 0.2 * pulse) * _near))
	draw_rect(box, Color(1.0, 0.86, 0.35, (0.75 + 0.25 * pulse) * _near), false, 5.0)
	draw_rect(box, Color(1, 1, 1, 0.9 * _near), false, 2.0)
	# The arrow stands on the floor beside the door and bobs towards it.
	var tip: Vector2 = Vector2(box.get_center().x - way * (20.0 - pulse * 8.0), box.get_center().y)
	var arrow: PackedVector2Array = PackedVector2Array([tip, tip + Vector2(-18 * way, 15), tip + Vector2(-18 * way, 6), tip + Vector2(-34 * way, 6), tip + Vector2(-34 * way, -6), tip + Vector2(-18 * way, -6), tip + Vector2(-18 * way, -15)])
	draw_colored_polygon(arrow, Color(1, 1, 1, 0.95 * _near))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color("8a5a34", 0.9 * _near), 2.5, true)


## On a shut door to a room not yet added: a tag with its price in
## mushrooms, hung on the room's side of it (`inward` is 1 or -1).
func _draw_price_tag(box: Rect2, inward: float) -> void:
	if GameState.owns_room(room_to):
		return
	var at: Vector2 = Vector2(box.get_center().x + inward * 44.0, box.position.y - 6.0 + sin(_time * 2.0) * 2.0)
	var tag: Rect2 = Rect2(at - Vector2(34, 17), Vector2(68, 34))
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color("f4e3c1")
	paper.border_color = Color("8a5a34")
	paper.set_border_width_all(3)
	paper.set_corner_radius_all(10)
	draw_style_box(paper, tag)
	ItemIcons.draw(self, &"mushroom", at + Vector2(-16, 0), 0.42)
	draw_string(ThemeDB.fallback_font, at + Vector2(-2, 7), str(GameState.room_price(room_to)), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("5a4a42"))
