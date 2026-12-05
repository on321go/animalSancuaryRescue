class_name PixelThings
extends RefCounted
## Where each piece sits in art/world/pixel/things.png. Written by
## tools/make_pixel_world.py: change that, not this.

const SHEET: String = "res://art/world/pixel/things.png"
const REGIONS: Dictionary[StringName, Rect2] = {
	&"berry_bush": Rect2(99, 161, 60, 84),
	&"bush_0": Rect2(83, 279, 76, 64),
	&"bush_1": Rect2(161, 279, 60, 64),
	&"bush_2": Rect2(289, 279, 58, 58),
	&"flower_0": Rect2(206, 351, 24, 26),
	&"flower_1": Rect2(398, 351, 14, 16),
	&"flower_2": Rect2(348, 351, 20, 18),
	&"flower_3": Rect2(414, 351, 22, 16),
	&"flower_4": Rect2(232, 351, 30, 26),
	&"flower_5": Rect2(264, 351, 28, 22),
	&"flower_6": Rect2(294, 351, 24, 22),
	&"flower_7": Rect2(320, 351, 26, 22),
	&"flower_bush_0": Rect2(161, 161, 86, 82),
	&"flower_bush_1": Rect2(1, 279, 80, 70),
	&"flower_bush_2": Rect2(249, 161, 94, 76),
	&"flower_bush_3": Rect2(345, 161, 96, 76),
	&"log": Rect2(1, 351, 76, 44),
	&"mushroom": Rect2(143, 351, 27, 29),
	&"pine_0": Rect2(127, 1, 126, 156),
	&"pine_1": Rect2(1, 161, 96, 116),
	&"rock_0": Rect2(223, 279, 64, 64),
	&"rock_1": Rect2(411, 279, 60, 54),
	&"stump": Rect2(349, 279, 60, 56),
	&"tree_0": Rect2(1, 1, 124, 158),
	&"tree_1": Rect2(255, 1, 122, 152),
	&"tree_2": Rect2(379, 1, 106, 128),
	&"tuft_0": Rect2(172, 351, 32, 26),
	&"tuft_1": Rect2(79, 351, 62, 32),
	&"tuft_2": Rect2(370, 351, 26, 16),
}
