class_name Wagon
extends Interactable
## The rescue wagon: a small solar-electric buggy, drawn from pixel pictures. The player taps it to get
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
const CART_HITCH: float = 86.0
const CART_LENGTHS: Array[float] = [0.0, 138.0, 174.0]
## The pictures (tools/make_pixel_wagon.py): each whole, and the part of it
## that stands in front of whoever rides. They face right.
const PICTURES: String = "res://art/wagon/pixel/%s.png"
const CART_NAMES: Array[StringName] = [&"", &"cart_small", &"cart_big"]
## How far the wheels sit below the wagon's place on the ground.
const SINK: float = 4.0
## The driver sits on the front seat: where the top of the head-and-shoulders
## picture goes, and how much of the standing picture shows above the seat.
const DRIVER_AT: Vector2 = Vector2(-9, -103)
const DRIVER_SHOWS: float = 54.0
static var _pictures: Dictionary[StringName, Texture2D] = {}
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
	pick_offset = Vector2(0, -52)
	pick_radius = 84.0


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


## How many seats nobody is sitting in.
func free_seats() -> int:
	_seats.resize(seats())
	return _seats.count(null)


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
	return Rect2(-CART_HITCH - length, -62.0, length, 20.0)


## Where a seat is: the first ones in the cab, front to back (beside the
## driver, then the back seat), the rest along the cart.
func _seat_place(index: int) -> Vector2:
	if index < capacity:
		return Vector2(facing * lerpf(-24.0, -66.0, index / maxf(1.0, capacity - 1.0)), -42)
	var box: Rect2 = _cart_box_right()
	var along: float = (index - capacity) / maxf(1.0, seats() - capacity - 1.0)
	return Vector2(facing * lerpf(box.end.x - 62.0, box.position.x + 24.0, along), -40)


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


static func _picture(named: StringName) -> Texture2D:
	if not _pictures.has(named):
		_pictures[named] = load(PICTURES % named)
	return _pictures[named]


## A picture with its wheels on the ground and its right-hand end at `right`.
func _stand(canvas: CanvasItem, named: StringName, right: float) -> void:
	var picture: Texture2D = _picture(named)
	canvas.draw_texture(picture, Vector2(right - picture.get_width(), SINK - picture.get_height()))


func _draw() -> void:
	super._draw()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, 88.0, Color(0, 0, 0, 0.16))
	if GameState.cart > 0:
		var box: Rect2 = _cart_box_right()
		draw_set_transform(Vector2((box.get_center().x - 10.0) * facing, 2), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, box.size.x * 0.44, Color(0, 0, 0, 0.16))
	# From here on everything is drawn facing right and mirrored when it faces left.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	if GameState.cart > 0:
		_stand(self, CART_NAMES[GameState.cart], -CART_HITCH)
	var body: Texture2D = _picture(&"wagon")
	_stand(self, &"wagon", body.get_width() / 2.0)
	if driver:
		# The player, from the hips up, on the front seat behind the wheel.
		var who: Texture2D = PlayerVisual._pixel_picture(&"right")
		draw_texture_rect_region(who, Rect2(DRIVER_AT.x, DRIVER_AT.y, who.get_width(), DRIVER_SHOWS), Rect2(0, 0, who.get_width(), DRIVER_SHOWS))


func _draw_front() -> void:
	var canvas: Node2D = _front
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Drawn facing right, and mirrored when the wagon faces left.
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
	if GameState.cart > 0:
		_stand(canvas, StringName(String(CART_NAMES[GameState.cart]) + "_front"), -CART_HITCH)
	_stand(canvas, &"wagon_front", _picture(&"wagon").get_width() / 2.0)
	# Battery gauge above the roof: it reads the same way round either way.
	canvas.draw_set_transform(Vector2.ZERO)
	var gauge: Rect2 = Rect2(-24, -152, 48, 13)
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
		var sun: Vector2 = Vector2(-40, -146)
		var pulse: float = 1.0 + 0.15 * sin(_time * 5.0)
		for i: int in 8:
			var ray: Vector2 = Vector2.RIGHT.rotated(TAU * i / 8.0 + _time)
			canvas.draw_line(sun + ray * 7.0 * pulse, sun + ray * 11.0 * pulse, Color("ffd23f"), 2.0)
		canvas.draw_circle(sun, 5.5 * pulse, Color("ffd23f"))
