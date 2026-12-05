class_name PixelLook
extends RefCounted
## The pixel scene, a trial (4 Dec 2026): helpers for drawing the bought
## pixel-art pieces in place of the code-drawn trees, bushes, rocks and
## small ground things while GameState.look is "pixel". The pieces live in
## one sheet so they go to the screen together.

static var _sheet: Texture2D


static func on() -> bool:
	return GameState.pixel_look()


static func sheet() -> Texture2D:
	if _sheet == null:
		_sheet = load(PixelThings.SHEET)
	return _sheet


static func size(piece: StringName) -> Vector2:
	return PixelThings.REGIONS[piece].size


## Draw a piece standing on `foot`: centred on it, with `sink` of the
## picture (its roots and shadow) below it.
static func draw(canvas: CanvasItem, piece: StringName, foot: Vector2, sink: float = 8.0) -> void:
	var region: Rect2 = PixelThings.REGIONS[piece]
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var corner: Vector2 = (foot + Vector2(-region.size.x / 2.0, sink - region.size.y)).round()
	canvas.draw_texture_rect_region(sheet(), Rect2(corner, region.size), region)


## One of a piece's numbered kinds, picked by a number from 0 to 1.
static func pick(base: String, kinds: int, variation: float) -> StringName:
	return StringName("%s_%d" % [base, mini(kinds - 1, int(variation * kinds))])
