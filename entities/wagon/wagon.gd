class_name Wagon
extends Interactable
## The rescue wagon: a small solar-electric buggy. The player taps it to get
## in, drives it like walking but faster, and taps it again to park and get
## out. Befriended animals hop in when it is parked nearby.
##
## Driving uses the battery and the roof panel refills it whenever the wagon
## is standing still. A flat battery never strands the player: the wagon
## just crawls until it has had some sun.

@export var capacity: int = 2
@export var drive_speed: float = 430.0
## Speed with a flat battery.
@export var limp_speed: float = 120.0
## How far a full battery goes, in cells.
@export var range_cells: float = 70.0
## Seconds of standing still to charge from empty to full.
@export var recharge_seconds: float = 45.0

## 0 = flat, 1 = full.
var battery: float = 1.0
var driver: Player
var riders: Array[Animal] = []

var _front: Node2D
var _roll: float = 0.0
var _moved: bool = false
var _time: float = 0.0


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
	return riders.size() < capacity and riders.size() < GameState.room_left()


func is_parked() -> bool:
	return driver == null


func current_speed() -> float:
	return drive_speed if battery > 0.0 else limp_speed


func _on_interact(by: Player) -> void:
	by.enter_vehicle(self)


## Called by the driver every frame with where they now are.
func driven_to(world_pos: Vector2, distance: float) -> void:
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
	var from: Vector2 = animal.global_position
	animal.get_parent().remove_child(animal)
	add_child(animal)
	move_child(_front, -1)
	animal.global_position = from
	var seat: Vector2 = Vector2(14.0 + 22.0 * (riders.size() - 1), -24)
	var tween: Tween = animal.create_tween()
	tween.tween_property(animal, "position", Vector2(seat.x, -70), 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_property(animal, "position", seat, 0.18).set_ease(Tween.EASE_IN)
	return true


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
	# Inside of the cab, behind driver and riders.
	draw_rect(Rect2(-34, -44, 68, 30), Color("3f8a9a"))
	if driver:
		draw_circle(Vector2(-12, -42), 13.0, Color("f6d2b0"))
		draw_circle(Vector2(-8, -43), 2.0, Color("3a2e2a"))
		draw_circle(Vector2(-16, -43), 2.0, Color("3a2e2a"))


func _draw_front() -> void:
	var canvas: Node2D = _front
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
	# Battery gauge above the roof.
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
