class_name Lure
extends Node2D
## Food laid down for a wolf: an egg from the bag, on the ground where the
## player stood. A wolf that smells it comes to eat it. One the wolf never
## ate goes back into the bag when the wolf has gone.

## A lure this near a coop, in cells, is eaten but takes nothing from the
## wolf's ring: the food has to draw it away.
const COOP_CELLS: float = 3.0

var _time: float = 0.0


func _ready() -> void:
	add_to_group(&"lure")


## True if it lies too near a coop to draw the wolf away from it.
func by_a_coop() -> bool:
	for node: Node in get_tree().get_nodes_in_group(&"coop"):
		var coop: Node2D = node as Node2D
		if coop and coop.global_position.distance_to(global_position) <= COOP_CELLS * Biome.CELL:
			return true
	return false


## The wolf has eaten it.
func eaten() -> void:
	GameState.lures_out = maxi(0, GameState.lures_out - 1)
	remove_from_group(&"lure")
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if not GameState.wolf_about and not is_queued_for_deletion():
		# The wolf has gone and never ate it: back into the bag.
		GameState.take_back_lure()
		remove_from_group(&"lure")
		queue_free()


func _draw() -> void:
	# A soft ring that breathes, so it can be found again, and the egg.
	var beat: float = 0.5 + 0.5 * sin(_time * 3.0)
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 26.0 + beat * 4.0, 0.0, TAU, 28, Color(1.0, 0.86, 0.4, 0.55 + 0.35 * beat), 4.0, true)
	draw_set_transform(Vector2.ZERO)
	Coop.draw_egg(self, Vector2(0, -10), 3.0)
