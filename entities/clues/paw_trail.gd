class_name PawTrail
extends Node2D
## A trail of prints on the ground leading to where an animal is hiding. The
## prints get clearer towards the animal, and each species leaves its own
## kind. It fades away once the animal has been found.

## Pixels between one print and the next.
const STEP: float = 30.0
const FADE_SECONDS: float = 2.5

var species: SpeciesData

## Each print: { at, angle, side, strength }.
var _prints: Array[Dictionary] = []
var _fade: float = -1.0


## Lay prints along a route of world positions that ends at the hiding place.
func setup(of_species: SpeciesData, route: PackedVector2Array) -> void:
	species = of_species
	var total: float = 0.0
	for i: int in range(1, route.size()):
		total += route[i].distance_to(route[i - 1])
	var walked: float = 0.0
	var next_at: float = STEP * 0.5
	var side: float = 1.0
	for i: int in range(1, route.size()):
		var from: Vector2 = route[i - 1]
		var along: Vector2 = route[i] - from
		var length: float = along.length()
		# Stop short of the bush itself.
		while next_at <= walked + length and next_at < total - 40.0:
			var forward: Vector2 = along / length
			_prints.append({
				"at": from + forward * (next_at - walked) + forward.orthogonal() * 7.0 * side,
				"angle": forward.angle(),
				"side": side,
				"strength": next_at / total,
			})
			side = -side
			next_at += STEP
		walked += length
	set_process(false)


## The animal has been found: the trail has done its job.
func fade_out() -> void:
	_fade = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_fade += delta
	if _fade >= FADE_SECONDS:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fading: float = 1.0 if _fade < 0.0 else 1.0 - _fade / FADE_SECONDS
	for print_mark: Dictionary in _prints:
		var ink: Color = Color(0.29, 0.22, 0.16, (0.16 + 0.42 * float(print_mark.strength)) * fading)
		draw_set_transform(print_mark.at, float(print_mark.angle), Vector2.ONE)
		match species.footprint:
			SpeciesData.Footprint.LONG_FOOT:
				# A hopping animal: one long hind foot and a small front one.
				draw_set_transform(print_mark.at, float(print_mark.angle), Vector2(1.0, 0.45))
				draw_circle(Vector2(0, 0), 8.0, ink)
				draw_set_transform(print_mark.at, float(print_mark.angle), Vector2.ONE)
				draw_circle(Vector2(12, 0), 2.6, ink)
			SpeciesData.Footprint.WEBBED:
				# Three toes joined by a web.
				draw_colored_polygon(
					PackedVector2Array([Vector2(-6, 0), Vector2(7, -7), Vector2(9, 0), Vector2(7, 7)]), ink
				)
			_:
				# A round pad with four toes.
				draw_circle(Vector2(-2, 0), 4.6, ink)
				for toe: Vector2 in [Vector2(4, -5), Vector2(6.5, -1.8), Vector2(6.5, 1.8), Vector2(4, 5)]:
					draw_circle(toe, 1.9, ink)
	draw_set_transform(Vector2.ZERO)
