class_name BerryBush
extends Interactable
## A bush with ripe berries. Tap it to walk over and pick them: they go in
## the bag as a special treat for wild animals. Each bush is picked once a trip.

const SPOTS: Array[Vector2] = [Vector2(-16, -22), Vector2(12, -16), Vector2(2, -40), Vector2(-6, -8)]

var picked: bool = false

var _time: float = 0.0
## Counts up from 0 after picking, for the berries flying off.
var _pop: float = -1.0


func _process(delta: float) -> void:
	_time += delta
	if _pop >= 0.0:
		_pop += delta
		if _pop > 0.7:
			_pop = -1.0
			set_process(false)
	queue_redraw()


func _on_interact(by: Player) -> void:
	if picked:
		return
	by.reach(position)
	# No room in the bag: the berries stay on the bush for another time.
	if not GameState.add_item(&"berry"):
		return
	picked = true
	_pop = 0.0
	remove_from_group(&"interactable")


## One shiny berry. Shared with the action button and food on the ground.
static func draw_berry(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	if radius <= 0.5:
		return
	canvas.draw_circle(at, radius, Color("c8364b"))
	canvas.draw_circle(at + Vector2(-radius, -radius) * 0.3, radius * 0.3, Color("f2a0ac"))


func _draw() -> void:
	super._draw()
	var pixels: bool = PixelLook.on()
	if not pixels:
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 28.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	if pixels:
		# The pixel scene (a trial): a picture with berries on, or without.
		PixelLook.draw(self, &"bush_0" if picked else &"berry_bush", Vector2.ZERO)
	else:
		var green: Color = Color("5aa860")
		draw_circle(Vector2(-14, -18), 20.0, green.darkened(0.08))
		draw_circle(Vector2(14, -18), 20.0, green.darkened(0.08))
		draw_circle(Vector2(0, -32), 24.0, green)
	if not picked:
		# Ripe berries twinkle so the bush reads as different without colour alone.
		for i: int in SPOTS.size():
			if not pixels:
				draw_berry(self, SPOTS[i], 6.5 + sin(_time * 3.0 + i * 1.7) * 0.8)
		var twinkle: float = fmod(_time, 1.8) / 1.8
		var at: Vector2 = SPOTS[int(_time / 1.8) % SPOTS.size()] + Vector2(5, -6)
		var arm: float = sin(twinkle * PI) * 7.0
		draw_line(at - Vector2(arm, 0), at + Vector2(arm, 0), Color(1, 1, 1, 0.9), 2.0, true)
		draw_line(at - Vector2(0, arm), at + Vector2(0, arm), Color(1, 1, 1, 0.9), 2.0, true)
	elif _pop >= 0.0:
		# The picked berries hop up and fade.
		var t: float = _pop / 0.7
		for i: int in SPOTS.size():
			var rise: Vector2 = Vector2((i - 1.5) * 10.0 * t, -60.0 * t + 40.0 * t * t)
			draw_berry(self, SPOTS[i] + rise, 6.5 * (1.0 - t * 0.6))
