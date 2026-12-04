class_name Wagon
extends Interactable
## The rescue wagon: a small solar-electric buggy. The player taps it to get
## in, drives it like walking but faster, and taps it again to park and get
## out. Befriended animals hop in when it is parked nearby.
##
## Driving uses the battery and the roof panel refills it whenever the wagon
## is standing still. A flat battery never strands the player: the wagon
## just crawls until it has had some sun.
##
## A cart can be built and hitched on behind: the small one seats three more,
## the big one five more. Which cart there is lives in GameState.

## How many animals ride in the wagon itself. A cart adds more: see seats().
@export var capacity: int = 3
## The cart's box, from the wagon's middle: how far back it starts, and how
## long it is with none, the small cart and the big cart (pixels).
const CART_HITCH: float = 54.0
const CART_LENGTHS: Array[float] = [0.0, 64.0, 104.0]
@export var drive_speed: float = 430.0
## Speed with a flat battery.
@export var limp_speed: float = 120.0
## How far a full battery goes, in cells: from one end of the island to the
## other (about 280) and most of the way back.
@export var range_cells: float = 520.0
## Seconds of standing still to charge from empty to full.
@export var recharge_seconds: float = 90.0

## Sideways travel against the way it faces before it turns round (pixels),
## and how sideways a move has to be to count (share of the distance), so
## driving straight up or down never flips it.
const TURN_AFTER: float = 12.0
const TURN_SIDEWAYS: float = 0.35

## 0 = flat, 1 = full.
var battery: float = 1.0
## Which way it faces: 1 = right, -1 = left. The cart trails behind, and the
## seats, the driver and the headlight all mirror with it.
var facing: float = 1.0
var driver: Player
var riders: Array[Animal] = []
## Who is in each seat (null = free). Wild animals just befriended, and
## Ready animals on their way to town, share the same seats.
var _seats: Array[Node2D] = []

var _front: Node2D
var _roll: float = 0.0
var _moved: bool = false
var _time: float = 0.0
var _against: float = 0.0


func _init() -> void:
	pick_offset = Vector2(0, -30)
	pick_radius = 58.0


func _ready() -> void:
	# Drawn after the riders, so they sit inside the wagon, not on top of it.
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)


## A free seat, and a place at the sanctuary for whoever takes it.
func has_room() -> bool:
	return has_free_seat() and riders.size() < GameState.room_left()


func has_free_seat() -> bool:
	return _free_seat() >= 0


## Seats in all: the wagon's own and the cart's.
func seats() -> int:
	return capacity + GameState.cart_seats()


func _free_seat() -> int:
	_seats.resize(seats())
	return _seats.find(null)


## Where the cart's box is, from the wagon's middle: behind it, whichever
## way it faces. Empty with no cart.
func cart_box() -> Rect2:
	var box: Rect2 = _cart_box_right()
	if facing < 0.0:
		box.position.x = -box.end.x
	return box


## The cart's box as drawn, with the wagon facing right.
func _cart_box_right() -> Rect2:
	var length: float = CART_LENGTHS[GameState.cart]
	return Rect2(-CART_HITCH - length, -26.0, length, 18.0)


## Where a seat is: the first ones along the cab, front to back, the rest
## along the cart.
func _seat_place(index: int) -> Vector2:
	if index < capacity:
		return Vector2(facing * lerpf(22.0, -22.0, index / maxf(1.0, capacity - 1.0)), -24)
	var box: Rect2 = _cart_box_right()
	var along: float = (index - capacity) / maxf(1.0, seats() - capacity - 1.0)
	return Vector2(facing * lerpf(box.end.x - 14.0, box.position.x + 14.0, along), -21)


## Turn to face left (-1) or right (1). Everyone seated moves to the same
## seat on the mirrored side and looks the way the wagon is going.
func face(direction_x: float) -> void:
	_against = 0.0
	if absf(direction_x) < 0.01 or signf(direction_x) == facing:
		return
	facing = signf(direction_x)
	for index: int in _seats.size():
		var node: Node2D = _seats[index]
		if node and is_instance_valid(node) and node.get_parent() == self:
			node.position = _seat_place(index)
			_look_ahead(node)
	queue_redraw()
	_front.queue_redraw()


func _look_ahead(node: Node2D) -> void:
	var visual: Variant = node.get(&"visual")
	if visual is Node and (visual as Node).has_method(&"face"):
		(visual as Node).call(&"face", facing)


## Put any animal's node in a free seat. It becomes a child of the wagon and
## rides along. `hop` plays the little jump in.
func seat(node: Node2D, hop: bool = true) -> bool:
	var index: int = _free_seat()
	if index < 0:
		return false
	_seats[index] = node
	var from: Vector2 = node.global_position
	node.get_parent().remove_child(node)
	add_child(node)
	move_child(_front, -1)
	node.global_position = from
	var place: Vector2 = _seat_place(index)
	_look_ahead(node)
	if not hop:
		node.position = place
		return true
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "position", Vector2(place.x, -70), 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position", place, 0.18).set_ease(Tween.EASE_IN)
	# If the wagon turned round mid-hop, land in the seat where it now is.
	tween.tween_callback(func() -> void:
		var now: int = _seats.find(node)
		if now >= 0 and node.get_parent() == self:
			node.position = _seat_place(now))
	return true


## Free a seat. The node stays a child of the wagon; the caller moves it on.
func unseat(node: Node2D) -> void:
	var index: int = _seats.find(node)
	if index >= 0:
		_seats[index] = null


func is_parked() -> bool:
	return driver == null


func current_speed() -> float:
	return drive_speed if battery > 0.0 else limp_speed


func _on_interact(by: Player) -> void:
	by.enter_vehicle(self)


## Called by the driver every frame with where they now are.
func driven_to(world_pos: Vector2, distance: float) -> void:
	var sideways: float = world_pos.x - position.x
	if absf(sideways) > distance * TURN_SIDEWAYS and distance > 0.01:
		if sideways * facing < 0.0:
			_against += absf(sideways)
			if _against >= TURN_AFTER:
				face(sideways)
		else:
			_against = 0.0
	position = world_pos
	if distance > 0.01:
		_moved = true
		_roll += distance * 0.06
		battery = maxf(0.0, battery - distance / (range_cells * Biome.CELL))


## Seat an animal in the wagon. Returns false if it is full.
func board(animal: Animal) -> bool:
	if not has_room():
		return false
	riders.append(animal)
	return seat(animal)


func _process(delta: float) -> void:
	_time += delta
	if not _moved:
		battery = minf(1.0, battery + delta / recharge_seconds)
	_moved = false
	queue_redraw()
	_front.queue_redraw()


func is_charging() -> bool:
	return not _moved and battery < 1.0


func _draw() -> void:
	super._draw()
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 40.0, Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO)
	if GameState.cart > 0:
		# The cart's shadow and the inside of its box, behind whoever rides.
		var box: Rect2 = _cart_box_right()
		draw_set_transform(Vector2(box.get_center().x * facing, 4), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, box.size.x * 0.55, Color(0, 0, 0, 0.16))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
		draw_rect(Rect2(box.position.x, -38, box.size.x, 22), Color("8a6238"))
	# From here on everything is drawn facing right and mirrored when it faces left.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	# Inside of the cab, behind driver and riders.
	draw_rect(Rect2(-34, -44, 68, 30), Color("3f8a9a"))
	if driver:
		draw_circle(Vector2(-12, -42), 13.0, Color("f6d2b0"))
		draw_circle(Vector2(-8, -43), 2.0, Color("3a2e2a"))
		draw_circle(Vector2(-16, -43), 2.0, Color("3a2e2a"))


func _draw_front() -> void:
	var canvas: Node2D = _front
	# Drawn facing right, and mirrored when the wagon faces left.
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	if GameState.cart > 0:
		# The cart: a wooden box on two wheels, on a bar behind the wagon.
		var box: Rect2 = _cart_box_right()
		canvas.draw_line(Vector2(-38, -14), Vector2(box.end.x, -14), Color("47606a"), 4.0)
		canvas.draw_rect(box, Color("b9895a"))
		canvas.draw_rect(Rect2(box.position, Vector2(box.size.x, 4)), Color("d3a676"))
		var plank: float = box.position.x + 20.0
		while plank < box.end.x - 4.0:
			canvas.draw_line(Vector2(plank, box.position.y + 4), Vector2(plank, box.end.y), Color("9a6b3f"), 1.5)
			plank += 20.0
		for x: float in [box.position.x + 15.0, box.end.x - 15.0]:
			canvas.draw_circle(Vector2(x, -5), 10.0, Color("3d3a3a"))
			canvas.draw_circle(Vector2(x, -5), 4.5, Color("d5d0c8"))
			var turn: Vector2 = Vector2.RIGHT.rotated(_roll) * 8.0
			canvas.draw_line(Vector2(x, -5) - turn, Vector2(x, -5) + turn, Color("3d3a3a"), 2.0)
	# Body.
	canvas.draw_rect(Rect2(-38, -30, 76, 22), Color("5fb7c9"))
	canvas.draw_rect(Rect2(-38, -30, 76, 5), Color("8fd3e0"))
	canvas.draw_circle(Vector2(33, -19), 4.0, Color("ffe27a"))
	for x: float in [-24.0, 24.0]:
		canvas.draw_circle(Vector2(x, -5), 11.0, Color("3d3a3a"))
		canvas.draw_circle(Vector2(x, -5), 5.0, Color("d5d0c8"))
		var spoke: Vector2 = Vector2.RIGHT.rotated(_roll) * 9.0
		canvas.draw_line(Vector2(x, -5) - spoke, Vector2(x, -5) + spoke, Color("3d3a3a"), 2.0)
	# Roof posts and the solar panel.
	for x: float in [-34.0, 34.0]:
		canvas.draw_line(Vector2(x, -30), Vector2(x, -66), Color("47606a"), 4.0)
	canvas.draw_rect(Rect2(-42, -74, 84, 10), Color("243b6b"))
	for i: int in range(1, 6):
		canvas.draw_line(Vector2(-42 + i * 14, -74), Vector2(-42 + i * 14, -64), Color("5b7fc4"), 1.5)
	canvas.draw_rect(Rect2(-42, -74, 84, 10), Color("5b7fc4"), false, 1.5)
	# Battery gauge above the roof: it reads the same way round either way.
	canvas.draw_set_transform(Vector2.ZERO)
	var gauge: Rect2 = Rect2(-24, -94, 48, 13)
	canvas.draw_rect(gauge.grow(2.0), Color(1, 1, 1, 0.9))
	canvas.draw_rect(Rect2(gauge.end.x + 2.0, gauge.position.y + 3.0, 3.0, 7.0), Color(1, 1, 1, 0.9))
	canvas.draw_rect(gauge, Color("39424a"))
	var level: Color = Color("6fd06a")
	if battery < 0.2:
		level = Color("e8674f")
	elif battery < 0.5:
		level = Color("f2c14a")
	canvas.draw_rect(Rect2(gauge.position, Vector2(gauge.size.x * battery, gauge.size.y)), level)
	if is_charging():
		# A little sun, pulsing, while the panel is charging.
		var sun: Vector2 = Vector2(-40, -88)
		var pulse: float = 1.0 + 0.15 * sin(_time * 5.0)
		for i: int in 8:
			var ray: Vector2 = Vector2.RIGHT.rotated(TAU * i / 8.0 + _time)
			canvas.draw_line(sun + ray * 7.0 * pulse, sun + ray * 11.0 * pulse, Color("ffd23f"), 2.0)
		canvas.draw_circle(sun, 5.5 * pulse, Color("ffd23f"))
