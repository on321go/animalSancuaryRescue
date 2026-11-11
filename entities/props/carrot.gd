class_name Carrot
extends Node2D
## Food left on the ground for a wild animal: a carrot, or a foraged berry.
## The animal will only come for it once the player has stepped outside the
## ring drawn around it.

## How far the player must back away before an animal dares to approach.
@export var space_radius: float = Biome.CELL * 3.0

## What it is: Action.TREAT (a carrot) or Action.BERRY.
var kind: TrustEncounter.Action = TrustEncounter.Action.TREAT
## 1 = whole, 0 = eaten. Set by the animal as it eats.
var amount: float = 1.0:
	set(value):
		amount = clampf(value, 0.0, 1.0)
		queue_redraw()
## Fades the "step back" ring in while the player is still too close.
var player_inside: bool = true:
	set(value):
		if value != player_inside:
			player_inside = value
			queue_redraw()

## Set by the biome so the ring can track the player.
var player: Node2D

var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	if player:
		player_inside = player.position.distance_to(position) < space_radius
	if player_inside:
		queue_redraw()


func _draw() -> void:
	if player_inside:
		# Dashed ring: step outside this and the animal will come.
		var segments: int = 28
		var spin: float = _time * 0.25
		var pulse: float = 0.45 + 0.25 * sin(_time * 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.8))
		for i: int in segments:
			var from: float = spin + TAU * i / segments
			draw_arc(
				Vector2.ZERO, space_radius, from, from + TAU / segments * 0.55, 6,
				Color(1, 1, 1, pulse), 4.0, true
			)
		draw_set_transform(Vector2.ZERO)
	if amount <= 0.0:
		return
	var length: float = 10.0 + 22.0 * amount
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 12.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	if kind == TrustEncounter.Action.BERRY:
		BerryBush.draw_berry(self, Vector2(-7, -8), 8.0 * sqrt(amount))
		BerryBush.draw_berry(self, Vector2(7, -7), 7.0 * sqrt(amount))
		BerryBush.draw_berry(self, Vector2(0, -15), 7.0 * sqrt(amount))
		return
	draw_colored_polygon(
		PackedVector2Array([Vector2(-8, -12), Vector2(-8, 0), Vector2(-8 + length, -5)]),
		Color("f28c38")
	)
	draw_circle(Vector2(-8, -6), 6.0, Color("f28c38"))
	draw_line(Vector2(-12, -7), Vector2(-21, -14), Color("4fa35a"), 4.0, true)
	draw_line(Vector2(-12, -6), Vector2(-23, -5), Color("4fa35a"), 4.0, true)
