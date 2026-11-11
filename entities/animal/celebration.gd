class_name Celebration
extends Node2D
## A burst of hearts and stars for the moment an animal becomes a friend.

const SECONDS: float = 1.3
const PIECES: int = 14

var _time: float = 0.0
var _seed: float = 0.0


func _ready() -> void:
	z_index = 20
	_seed = randf() * TAU


func _process(delta: float) -> void:
	_time += delta
	if _time >= SECONDS:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = _time / SECONDS
	var reach: float = 1.0 - pow(1.0 - t, 3.0)
	var fade: float = clampf((1.0 - t) * 2.5, 0.0, 1.0)
	# A ring that opens out, then the pieces flying from the middle.
	draw_arc(Vector2(0, -30), 20.0 + 90.0 * reach, 0.0, TAU, 48, Color(1.0, 0.86, 0.3, 0.7 * fade), 5.0, true)
	for i: int in PIECES:
		var angle: float = _seed + TAU * i / PIECES
		var distance: float = (70.0 + 34.0 * (i % 3)) * reach
		var at: Vector2 = Vector2(0, -30) + Vector2.RIGHT.rotated(angle) * distance + Vector2(0, 40.0 * t * t)
		if i % 2 == 0:
			Emote.draw_heart(self, at, 18.0 * (1.0 - t * 0.3), Color(1.0, 0.44, 0.56, fade))
		else:
			var points: PackedVector2Array = PackedVector2Array()
			for k: int in 10:
				var r: float = 10.0 if k % 2 == 0 else 4.5
				points.append(at + Vector2.UP.rotated(TAU * k / 10.0 + _time * 3.0) * r)
			draw_colored_polygon(points, Color(1.0, 0.79, 0.25, fade))
