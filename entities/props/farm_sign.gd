class_name FarmSign
extends Node2D
## A small wooden sign at the sanctuary's first field, standing once the farm
## is open: a carrot on a board. Only to look at until garden beds come.

## One drawn pixel, in the game's pixels.
const DOT: float = 3.0
const SIGN: Array[String] = [
	"..kkkkkkkkkkkkkkkkkk..",
	".kwwwwwwwwwwwwwwwwwwk.",
	"kwhhhhhhhhhhhhhhhhhhwk",
	"kwhhhhhhhhgghhhhhhhhwk",
	"kwhhhhhhhgghgghhhhhhwk",
	"kwhhhhhhhhgggghhhhhhwk",
	"kwhhhhhhhooooohhhhhhwk",
	"kwhhhhhhhoyooohhhhhhwk",
	"kwhhhhhhhhoyoohhhhhhwk",
	"kwhhhhhhhhooohhhhhhhwk",
	"kwhhhhhhhhhoohhhhhhhwk",
	"kwhhhhhhhhhohhhhhhhhwk",
	"kwhhhhhhhhhhhhhhhhhhwk",
	".kwwwwwwwwwwwwwwwwwwk.",
	"..kkkkkkkkkkkkkkkkkk..",
	".........kwwk.........",
	".........kwwk.........",
	".........kwwk.........",
	".........kwwk.........",
	".........kwwk.........",
	".........kwwk.........",
	".........kkkk.........",
]
const INK: Dictionary[String, Color] = {
	"k": Color("4a3226"), "w": Color("8a5a34"), "h": Color("f3e2bd"), "g": Color("4f9a4a"), "o": Color("ee8a2e"), "y": Color("f9b667"),
}


func _draw() -> void:
	draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)
	var top: Vector2 = Vector2(-SIGN[0].length() * DOT / 2.0, 3.0 - SIGN.size() * DOT)
	for y: int in SIGN.size():
		for x: int in SIGN[y].length():
			var mark: String = SIGN[y][x]
			if mark != ".":
				draw_rect(Rect2(top + Vector2(x, y) * DOT, Vector2(DOT, DOT)), INK[mark])
