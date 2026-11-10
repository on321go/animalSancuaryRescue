class_name Wagon
extends Node2D
## The rescue wagon. It trails behind the player along the path they walked,
## and befriended animals hop in for the ride home.

@export var capacity: int = 1
## How far behind the player it rolls, measured along the player's path.
@export var trail_distance: float = 92.0
@export var speed: float = 360.0

var riders: Array[Animal] = []

var _player: Player
var _crumbs: PackedVector2Array = PackedVector2Array()
var _front: Node2D
var _roll: float = 0.0


func _ready() -> void:
	# Drawn after the riders, so they sit inside the wagon, not on top of it.
	_front = Node2D.new()
	_front.draw.connect(_draw_front)
	add_child(_front)


func setup(player: Player) -> void:
	_player = player
	position = player.position + Vector2(-trail_distance, 0)
	_crumbs = PackedVector2Array([position, player.position])


func has_room() -> bool:
	return riders.size() < capacity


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
	var seat: Vector2 = Vector2(-14.0 + 24.0 * (riders.size() - 1), -20)
	var tween: Tween = animal.create_tween()
	tween.tween_property(animal, "position", Vector2(seat.x, -64), 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_property(animal, "position", seat, 0.18).set_ease(Tween.EASE_IN)
	return true


func _process(delta: float) -> void:
	if _player == null:
		return
	var player_pos: Vector2 = _player.position
	if _crumbs[_crumbs.size() - 1].distance_to(player_pos) >= 6.0:
		_crumbs.append(player_pos)
	# Walk back along the crumbs to the point trail_distance behind the player.
	var remaining: float = trail_distance
	var target: Vector2 = _crumbs[0]
	var keep_from: int = 0
	for i: int in range(_crumbs.size() - 1, 0, -1):
		var segment: float = _crumbs[i].distance_to(_crumbs[i - 1])
		if segment >= remaining:
			target = _crumbs[i].move_toward(_crumbs[i - 1], remaining)
			keep_from = i - 1
			break
		remaining -= segment
	if keep_from > 0:
		_crumbs = _crumbs.slice(keep_from)
	var before: Vector2 = position
	position = position.move_toward(target, speed * delta)
	_roll += position.distance_to(before) * 0.06
	if position != before:
		queue_redraw()
		_front.queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, 4), 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, 36.0, Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO)
	# Back panel and floor of the wagon, behind the riders.
	draw_rect(Rect2(-32, -40, 64, 30), Color("b9793f"))
	# Handle towards the player.
	if _player:
		var pull: Vector2 = (_player.position - position).limit_length(46.0)
		draw_line(Vector2(0, -14), Vector2(0, -14) + pull * 0.8, Color("6e4a2a"), 5.0, true)


func _draw_front() -> void:
	_front.draw_rect(Rect2(-34, -26, 68, 20), Color("d08a4a"))
	_front.draw_rect(Rect2(-34, -26, 68, 5), Color("e2a565"))
	for x: float in [-22.0, 22.0]:
		_front.draw_circle(Vector2(x, -4), 11.0, Color("4a3a30"))
		_front.draw_circle(Vector2(x, -4), 5.0, Color("c9b79c"))
		var spoke: Vector2 = Vector2.RIGHT.rotated(_roll) * 9.0
		_front.draw_line(Vector2(x, -4) - spoke, Vector2(x, -4) + spoke, Color("4a3a30"), 2.0)
