class_name PawTrail
extends Node2D
## Tracks on the ground that hint at where an animal went. They are a clue
## for a careful observer, never a line to follow: faint, in small groups
## with gaps, and stopping short of the hiding place. Each species leaves
## its own kind. They stay all day, so they can still be read after the
## animal has been found. Only shown when the paw-print helper is on.
##
## A night animal's trail is longer and broken up: a stretch of tracks, a
## long stretch of bare ground, then more. Its prints catch the light of the
## lantern, like the eyes in the bushes, so they can be picked out in the dark.

## Pixels between one print and the next within a group.
const STEP: float = 27.0
## Pixels of bare ground between groups: shortest and longest.
const GAP: Vector2 = Vector2(110.0, 200.0)
## The trail stops this many pixels short of the hiding place.
const STOP_SHORT: float = Biome.CELL * 2.6
const FADE_SECONDS: float = 2.5
const INK: Color = Color(0.36, 0.3, 0.2)
const STRENGTH: float = 0.36
## A broken trail: pixels of tracks, then pixels of bare ground, each
## shortest and longest.
const STRETCH: Vector2 = Vector2(Biome.CELL * 4.0, Biome.CELL * 6.0)
const BREAK: Vector2 = Vector2(Biome.CELL * 4.0, Biome.CELL * 7.0)
## Prints that catch the light: their colour, how strongly they show at
## their brightest, and how far past the edge of the light they still catch it.
const SHINE: Color = Color(0.86, 0.95, 1.0)
const SHINE_STRENGTH: float = 0.7
const SHINE_STRETCH: float = 1.7

var species: SpeciesData

## Each print: { at, angle, side }.
var _prints: Array[Dictionary] = []
var _fade: float = -1.0
## Drawn unshaded over the prints, so the dark does not dim it.
var _shine: Node2D


## Lay tracks along a route of world positions that ends at the hiding place.
## `broken` leaves long bare stretches along the way.
func setup(of_species: SpeciesData, route: PackedVector2Array, broken: bool = false) -> void:
	species = of_species
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(route[0])
	var total: float = 0.0
	for i: int in range(1, route.size()):
		total += route[i].distance_to(route[i - 1])
	var hopping: bool = species.footprint == SpeciesData.Footprint.LONG_FOOT
	var along: float = rng.randf_range(10.0, 70.0)
	var side: float = 1.0
	var stretch_end: float = along + rng.randf_range(STRETCH.x, STRETCH.y)
	while along < total - STOP_SHORT:
		if broken and along > stretch_end:
			along += rng.randf_range(BREAK.x, BREAK.y)
			stretch_end = along + rng.randf_range(STRETCH.x, STRETCH.y)
			continue
		# One group: a few prints close together, a little off the line.
		var drift: float = rng.randf_range(-16.0, 16.0)
		var count: int = rng.randi_range(1, 2) if hopping else rng.randi_range(2, 3)
		for i: int in count:
			if along >= total - STOP_SHORT:
				break
			var spot: Array = _spot(route, along)
			var forward: Vector2 = spot[1]
			# A winding route can pass close by before it arrives. Leave
			# that stretch bare too.
			if (spot[0] as Vector2).distance_to(route[route.size() - 1]) < STOP_SHORT * 0.85:
				along += STEP
				continue
			_prints.append({
				"at": (spot[0] as Vector2) + forward.orthogonal() * (drift + (0.0 if hopping else 6.0 * side)),
				"angle": forward.angle() + rng.randf_range(-0.2, 0.2),
				"side": side,
			})
			side = -side
			along += STEP * (1.7 if hopping else 1.0)
		along += rng.randf_range(GAP.x, GAP.y)
	set_process(false)
	if species.nocturnal:
		_shine = Node2D.new()
		var unshaded: CanvasItemMaterial = CanvasItemMaterial.new()
		unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_shine.material = unshaded
		_shine.draw.connect(_draw_shine)
		add_child(_shine)
		set_process(true)
	visible = GameState.helper_on(&"tracks")
	Events.helpers_changed.connect(func() -> void: visible = GameState.helper_on(&"tracks"))


## The point a distance along the route, and the direction of travel there.
func _spot(route: PackedVector2Array, distance: float) -> Array:
	var walked: float = 0.0
	for i: int in range(1, route.size()):
		var leg: Vector2 = route[i] - route[i - 1]
		var length: float = leg.length()
		if distance <= walked + length and length > 0.0:
			return [route[i - 1] + leg * ((distance - walked) / length), leg / length]
		walked += length
	var last: Vector2 = route[route.size() - 1] - route[route.size() - 2]
	return [route[route.size() - 1], last.normalized()]


func print_count() -> int:
	return _prints.size()


## The animal has been found: the tracks have done their job.
func fade_out() -> void:
	_fade = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if _shine and visible:
		_shine.queue_redraw()
	if _fade < 0.0:
		return
	_fade += delta
	if _fade >= FADE_SECONDS:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fading: float = 1.0 if _fade < 0.0 else 1.0 - _fade / FADE_SECONDS
	var ink: Color = Color(INK, STRENGTH * fading)
	for print_mark: Dictionary in _prints:
		draw_print(self, species.footprint, print_mark.at, float(print_mark.angle), float(print_mark.side), ink, 1.2)
	draw_set_transform(Vector2.ZERO)


## The same prints again, pale, each as bright as the light falling on it.
func _draw_shine() -> void:
	if DayClock.darkness() <= 0.0:
		return
	var fading: float = 1.0 if _fade < 0.0 else 1.0 - _fade / FADE_SECONDS
	var glows: Array[Node] = get_tree().get_nodes_in_group(&"glow")
	for print_mark: Dictionary in _prints:
		var lit: float = 0.0
		for node: Node in glows:
			lit += (node as Glow).light_at(to_global(print_mark.at), SHINE_STRETCH)
		if lit <= 0.02:
			continue
		var ink: Color = Color(SHINE, SHINE_STRENGTH * fading * clampf(lit * 2.5, 0.0, 1.0))
		draw_print(_shine, species.footprint, print_mark.at, float(print_mark.angle), float(print_mark.side), ink, 1.2)
	_shine.draw_set_transform(Vector2.ZERO)


## One track, with its toes pointing along `angle`: the way the animal went.
## Shared with the settings card.
static func draw_print(
	canvas: CanvasItem, kind: SpeciesData.Footprint, at: Vector2, angle: float, side: float,
	ink: Color, size_by: float
) -> void:
	var s: Vector2 = Vector2.ONE * size_by
	match kind:
		SpeciesData.Footprint.LONG_FOOT:
			# A hop: two long hind feet land ahead of the two small front feet.
			for hind: float in [-1.0, 1.0]:
				canvas.draw_set_transform(at + Vector2(7, 6.5 * hind).rotated(angle) * size_by, angle + 0.16 * hind, Vector2(1.0, 0.36) * size_by)
				canvas.draw_circle(Vector2.ZERO, 8.5, ink)
			canvas.draw_set_transform(at, angle, s)
			canvas.draw_circle(Vector2(-10, -2.5), 2.6, ink)
			canvas.draw_circle(Vector2(-15.5, 2.5), 2.6, ink)
		SpeciesData.Footprint.WEBBED:
			# Three toes spread forward from the heel, with a web between
			# them. Ducks walk a little pigeon-toed.
			canvas.draw_set_transform(at, angle - 0.22 * side, s)
			var heel: Vector2 = Vector2(-5, 0)
			var tips: Array[Vector2] = [Vector2(5, -6.5), Vector2(8, 0), Vector2(5, 6.5)]
			canvas.draw_colored_polygon(
				PackedVector2Array([heel, tips[0], Vector2(4.5, -3), tips[1], Vector2(4.5, 3), tips[2]]),
				Color(ink, ink.a * 0.55)
			)
			for tip: Vector2 in tips:
				canvas.draw_line(heel, tip, ink, 1.8, true)
		_:
			# A wide pad with four toe beans in an arc ahead of it.
			canvas.draw_set_transform(at, angle, s)
			canvas.draw_circle(Vector2(-2.5, 0), 4.2, ink)
			canvas.draw_circle(Vector2(-1.5, -3.2), 3.0, ink)
			canvas.draw_circle(Vector2(-1.5, 3.2), 3.0, ink)
			for toe: Vector2 in [Vector2(4.5, -5.6), Vector2(7.6, -2.1), Vector2(7.6, 2.1), Vector2(4.5, 5.6)]:
				canvas.draw_circle(toe, 2.0, ink)
