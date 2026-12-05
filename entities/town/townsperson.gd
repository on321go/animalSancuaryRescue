class_name Townsperson
extends Node2D
## Someone who lives in Morgan Town but has no home of their own yet and asks
## for nothing: they stand about the square. Their feet are at the origin.

var id: StringName

var _time: float = 0.0


static func make(who: StringName) -> Townsperson:
	var person: Townsperson = Townsperson.new()
	person.id = who
	return person


func _ready() -> void:
	add_to_group(&"townsperson")
	# Not everyone breathes in step.
	_time = float(hash(id) % 100) / 10.0


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	Adopter.draw_picture(self, Vector2.ZERO, 1.0, id, _time)
