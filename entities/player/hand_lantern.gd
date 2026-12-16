class_name HandLantern
extends Node2D
## The lantern the player carries at night. It comes out by itself as it
## gets dark and lights a circle round the player.

var _glow: Glow


func _ready() -> void:
	_glow = Glow.make(Vector2(0, -30), 260.0, 0.8)
	add_child(_glow)


func _process(_delta: float) -> void:
	# Put away indoors, where the lamp is lit.
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	var out: bool = DayClock.darkness() > 0.15 and not (island and island.under_roof())
	if out != visible:
		visible = out
	queue_redraw()


func _draw() -> void:
	# A small lamp held out to one side.
	var at: Vector2 = Vector2(24, -34)
	draw_line(at + Vector2(0, -12), at + Vector2(-6, -20), Color("57483e"), 2.5, true)
	draw_rect(Rect2(at + Vector2(-7, -12), Vector2(14, 4)), Color("57483e"))
	draw_rect(Rect2(at + Vector2(-6, -8), Vector2(12, 14)), Color("ffd96b"))
	draw_rect(Rect2(at + Vector2(-6, -8), Vector2(12, 14)), Color("57483e"), false, 2.0)
	draw_rect(Rect2(at + Vector2(-7, 6), Vector2(14, 3)), Color("57483e"))
