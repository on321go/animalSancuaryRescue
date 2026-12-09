class_name ItemIcons
extends RefCounted
## Pictures of things that go in the bag: berries, building materials and eggs.
## Shared by the things lying on the ground, the bag and (later) the shop.

const NAMES: Dictionary[StringName, String] = {
	&"berry": "Berries", &"wood": "Wood", &"stone": "Stone", &"feather": "Feathers", &"mushroom": "Mushrooms",
	&"egg": "Eggs", &"carrot": "Carrots", &"strawberry": "Strawberries", &"tomato": "Tomatoes", &"pumpkin": "Pumpkins",
}
## The order things are shown in. (Carrots and the other crops are not here:
## they have the farm pocket in the bag and take no slot.)
const ORDER: Array[StringName] = [&"berry", &"wood", &"stone", &"feather", &"egg"]
## The things that are built with, and kept in the supply shed.
const MATERIALS: Array[StringName] = [&"wood", &"stone", &"feather"]
## Everything the supply shed keeps. (Mushrooms are money: they go in the
## purse; see GameState.purse.)
const STORED: Array[StringName] = [&"wood", &"stone", &"feather"]
## The carrot, a letter a pixel: k outline, o orange, d its shade, g leaf.
const CARROT: Array[String] = [
	"...g.g.g...",
	"...ggggg...",
	"....ggg....",
	"..kkkgkkk..",
	".koooooook.",
	".kooooodok.",
	".koooooook.",
	"..koodook..",
	"..koooook..",
	"..koooook..",
	"...koodk...",
	"...koook...",
	"....kok....",
	"....kok....",
	".....k.....",
]
const CARROT_INK: Dictionary[String, Color] = {
	"k": Color("7a3b16"), "o": Color("f28c38"), "d": Color("d96f24"), "g": Color("4fa35a"),
}
## The other crops the same way: s a seed, h a shine.
const STRAWBERRY: Array[String] = [
	"....ggg....",
	"..ggggggg..",
	".kkgkgkgkk.",
	"krrrrrrrrrk",
	"krsrrrsrrrk",
	"krrrsrrrsrk",
	"krsrrrsrrrk",
	".krrrsrrrk.",
	".krsrrrsrk.",
	"..krrsrrk..",
	"...krrrk...",
	"....krk....",
	".....k.....",
]
const STRAWBERRY_INK: Dictionary[String, Color] = {
	"k": Color("7a1f2a"), "r": Color("e8435a"), "s": Color("ffe08a"), "g": Color("4fa35a"),
}
const TOMATO: Array[String] = [
	"....g.g....",
	"...ggggg...",
	"..kkgggkk..",
	".krrrgrrrk.",
	"krrhrrrrrrk",
	"krhrrrrrrrk",
	"krrrrrrrrdk",
	"krrrrrrrddk",
	".krrrrrddk.",
	"..kkrrdkk..",
	"....kkk....",
]
const TOMATO_INK: Dictionary[String, Color] = {
	"k": Color("6e1c14"), "r": Color("e23b2e"), "h": Color("ff8a70"), "d": Color("b82a22"), "g": Color("4fa35a"),
}
const PUMPKIN: Array[String] = [
	"......gg.....",
	".....gg......",
	"..kkkkgkkkk..",
	".koodoooodok.",
	"koodooooodook",
	"koodooooodook",
	"koodooooodook",
	"koodooooodook",
	"koodooooodook",
	".koodooodook.",
	"..kkkkkkkkk..",
]
const PUMPKIN_INK: Dictionary[String, Color] = {
	"k": Color("7a3b16"), "o": Color("ec8a2e"), "d": Color("c9651c"), "g": Color("4fa35a"),
}
## Each crop's picture and its colours.
const PIXELS: Dictionary[StringName, Array] = {
	&"carrot": [CARROT, CARROT_INK], &"strawberry": [STRAWBERRY, STRAWBERRY_INK],
	&"tomato": [TOMATO, TOMATO_INK], &"pumpkin": [PUMPKIN, PUMPKIN_INK],
}


## A crop centred on `c`, each of its drawn pixels `dot` across.
static func draw_pixels(canvas: CanvasItem, crop: StringName, c: Vector2, dot: float) -> void:
	var rows: Array = PIXELS[crop][0]
	var ink: Dictionary = PIXELS[crop][1]
	var corner: Vector2 = (c - Vector2((rows[0] as String).length(), rows.size()) * dot / 2.0).round()
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in row.length():
			if row[x] != ".":
				canvas.draw_rect(Rect2(corner + Vector2(x, y) * dot, Vector2(dot, dot)), ink[row[x]])


static func label(item: StringName) -> String:
	return NAMES.get(item, String(item).capitalize())


## Draw an item centred on `c`. At size 1 it is about 40 pixels across.
static func draw(canvas: CanvasItem, item: StringName, c: Vector2, s: float = 1.0) -> void:
	match item:
		&"berry":
			canvas.draw_line(c + Vector2(0, -8) * s, c + Vector2(4, -19) * s, Color("4fa35a"), 3.0 * s, true)
			BerryBush.draw_berry(canvas, c + Vector2(-8, 0) * s, 9.0 * s)
			BerryBush.draw_berry(canvas, c + Vector2(8, 0) * s, 9.0 * s)
			BerryBush.draw_berry(canvas, c + Vector2(0, 11) * s, 9.0 * s)
		&"wood":
			# A fallen branch with a twig and a leaf.
			var bark: Color = Color("96673f")
			canvas.draw_line(c + Vector2(-19, 8) * s, c + Vector2(19, -7) * s, bark, 8.0 * s, true)
			canvas.draw_line(c + Vector2(-3, 2) * s, c + Vector2(-10, -12) * s, bark, 5.0 * s, true)
			canvas.draw_circle(c + Vector2(19, -7) * s, 4.0 * s, Color("d9b98a"))
			canvas.draw_circle(c + Vector2(-12, -15) * s, 5.0 * s, Color("6fae5a"))
		&"stone":
			var grey: Color = Color("a3abb0")
			canvas.draw_circle(c + Vector2(-6, 3) * s, 12.0 * s, grey.darkened(0.08))
			canvas.draw_circle(c + Vector2(9, 6) * s, 8.0 * s, grey)
			canvas.draw_circle(c + Vector2(-9, -1) * s, 4.0 * s, grey.lightened(0.25))
		&"egg":
			Coop.draw_egg(canvas, c, 3.0 * maxf(1.0, roundf(s)))
		&"carrot", &"strawberry", &"tomato", &"pumpkin":
			# A crop in big pixels, like the egg.
			draw_pixels(canvas, item, c, 3.0 * maxf(1.0, roundf(s)))
		&"mushroom":
			# The red mushroom's pixel picture, at a whole number of times its size.
			var region: Rect2 = PixelThings.REGIONS[&"mushroom_red"]
			var extent: Vector2 = region.size * maxf(1.0, roundf(s))
			canvas.draw_texture_rect_region(PixelLook.sheet(), Rect2((c - extent / 2.0).round(), extent), region)
		&"feather":
			# A white feather with a blue tip, lying at a tilt.
			var along: Vector2 = Vector2(0.85, -0.53)
			var across: Vector2 = along.orthogonal()
			var vane: PackedVector2Array = PackedVector2Array()
			for i: int in 9:
				var t: float = i / 8.0
				vane.append(c + (along * lerpf(-14.0, 18.0, t) + across * sin(t * PI) * 8.0) * s)
			for i: int in 9:
				var t: float = 1.0 - i / 8.0
				vane.append(c + (along * lerpf(-14.0, 18.0, t) - across * sin(t * PI) * 8.0) * s)
			canvas.draw_colored_polygon(vane, Color("f6f8fb"))
			canvas.draw_circle(c + along * 13.0 * s, 5.0 * s, Color("8fbfe8"))
			canvas.draw_line(c - along * 21.0 * s, c + along * 17.0 * s, Color("c9d3dc"), 2.0 * s, true)
