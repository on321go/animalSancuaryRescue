class_name Obstacle
extends Node2D
## Something growing or lying in the wild that blocks the way: a bush, rock,
## tree, pine, flowering bush, log or stump. Placeholder, drawn in code. Its
## origin is its base, for Y-sorting.

enum Kind { BUSH, ROCK, TREE, PINE, FLOWER_BUSH, LOG, STUMP }

var kind: Kind = Kind.BUSH
var variation: float = 0.0
var cell: Vector2i
## True while an animal is hiding inside: the bush shakes and sends out rings.
var rustling: bool = false:
	set(value):
		rustling = value
		_time = 0.0
		set_process(value)
		queue_redraw()

var _time: float = 0.0
var _shake: float = 0.0


func _ready() -> void:
	set_process(false)
	Events.helpers_changed.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## Bushes an animal can hide in.
func is_hiding_place() -> bool:
	return kind == Kind.BUSH or kind == Kind.FLOWER_BUSH


func shake_offset() -> float:
	return _shake


## The pixel look's piece for this kind, from the sheet of bought pictures.
func _pixel_piece() -> StringName:
	match kind:
		Kind.BUSH:
			return PixelLook.pick("bush", 3, variation)
		Kind.FLOWER_BUSH:
			return PixelLook.pick("flower_bush", 4, variation)
		Kind.ROCK:
			return PixelLook.pick("rock", 2, variation)
		Kind.TREE:
			return PixelLook.pick("tree", 3, variation)
		Kind.PINE:
			return PixelLook.pick("pine", 2, variation)
		Kind.LOG:
			return &"log"
	return &"stump"


func _draw() -> void:
	var phase: float = fmod(_time, 2.2)
	var shaking: bool = rustling and phase < 0.8
	_shake = sin(_time * 30.0) * 3.0 if shaking else 0.0
	if PixelLook.on():
		# The pixel scene (a trial): the picture, shaken the same way.
		PixelLook.draw(self, _pixel_piece(), Vector2(_shake, 0))
		if shaking and GameState.helper_on(&"rings"):
			var ring: float = phase / 0.8
			for i: int in 2:
				var ring_t: float = clampf(ring - i * 0.25, 0.0, 1.0)
				if ring_t > 0.0:
					draw_arc(Vector2(0, -26), 34.0 + ring_t * 40.0, 0.0, TAU, 40, Color(1, 1, 1, (1.0 - ring_t) * 0.8), 3.0, true)
		return
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2(sin(_time * 30.0) * 3.0 if shaking else 0.0, 0))
	if shaking and GameState.helper_on(&"rings"):
		var t: float = phase / 0.8
		for i: int in 2:
			var ring_t: float = clampf(t - i * 0.25, 0.0, 1.0)
			if ring_t > 0.0:
				draw_arc(
					Vector2(0, -26), 34.0 + ring_t * 40.0, 0.0, TAU, 40,
					Color(1, 1, 1, (1.0 - ring_t) * 0.8), 3.0, true
				)
	match kind:
		Kind.BUSH, Kind.FLOWER_BUSH:
			var green: Color = Color("3f8f4a").lerp(Color("4fa35a"), variation)
			draw_circle(Vector2(-14, -18), 20.0, green.darkened(0.08))
			draw_circle(Vector2(14, -18), 20.0, green.darkened(0.08))
			draw_circle(Vector2(0, -32), 24.0, green)
			draw_circle(Vector2(-6, -38), 5.0, green.lightened(0.18))
			if kind == Kind.FLOWER_BUSH:
				var petals: Color = [Color("ff9fc0"), Color("fff1a8"), Color("c9b6ff"), Color("ffffff")][int(variation * 3.99)]
				for spot: Vector2 in [Vector2(-16, -24), Vector2(12, -14), Vector2(3, -42), Vector2(-4, -12), Vector2(17, -30)]:
					draw_circle(spot, 5.0, petals)
					draw_circle(spot, 2.0, Color("f2b01e"))
		Kind.ROCK:
			var grey: Color = Color("9aa3a8").lerp(Color("b3b9bc"), variation)
			draw_circle(Vector2(0, -16), 24.0, grey.darkened(0.1))
			draw_circle(Vector2(8, -22), 16.0, grey)
			draw_circle(Vector2(10, -28), 5.0, grey.lightened(0.2))
		Kind.TREE:
			var leaf: Color = Color("3a8a48").lerp(Color("57ad5c"), variation)
			var tall: float = 1.0 + variation * 0.25
			draw_rect(Rect2(-7, -46 * tall, 14, 46 * tall + 2), Color("8a5a34"))
			draw_circle(Vector2(-22, -58 * tall), 26.0, leaf.darkened(0.1))
			draw_circle(Vector2(22, -58 * tall), 26.0, leaf.darkened(0.1))
			draw_circle(Vector2(0, -80 * tall), 32.0, leaf)
			draw_circle(Vector2(-9, -90 * tall), 8.0, leaf.lightened(0.16))
		Kind.PINE:
			var needle: Color = Color("2f7a55").lerp(Color("3f9068"), variation)
			var height: float = 1.0 + variation * 0.3
			draw_rect(Rect2(-5, -22, 10, 24), Color("7a4f2e"))
			for tier: int in 3:
				var base_y: float = (-16.0 - tier * 30.0) * height
				var half: float = 34.0 - tier * 8.0
				draw_colored_polygon(
					PackedVector2Array([
						Vector2(-half, base_y), Vector2(half, base_y), Vector2(0, base_y - 46.0 * height),
					]),
					needle.lightened(tier * 0.05)
				)
		Kind.LOG:
			var bark: Color = Color("96673f").lerp(Color("a87748"), variation)
			draw_rect(Rect2(-30, -24, 60, 22), bark)
			draw_circle(Vector2(-30, -13), 11.0, bark)
			draw_circle(Vector2(30, -13), 11.0, Color("d9b98a"))
			draw_arc(Vector2(30, -13), 6.0, 0.0, TAU, 16, Color("b98f5e"), 2.0)
			draw_line(Vector2(-18, -19), Vector2(8, -19), bark.darkened(0.18), 2.0)
			draw_circle(Vector2(-6, -26), 4.0, Color("6fae5a"))
		Kind.STUMP:
			var wood: Color = Color("96673f").lerp(Color("a87748"), variation)
			draw_rect(Rect2(-15, -18, 30, 18), wood)
			draw_set_transform(Vector2(shake_offset(), -18), 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 15.0, Color("d9b98a"))
			draw_arc(Vector2.ZERO, 8.0, 0.0, TAU, 16, Color("b98f5e"), 2.0)
