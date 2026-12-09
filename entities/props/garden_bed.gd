class_name GardenBed
extends Interactable
## A garden bed's crop and the taps on it. The bed itself (a wooden frame
## with soil) is the built piece this is a child of, drawn by draw_bed().
## A tap on an empty bed opens the row of crops to choose from, and so does
## a tap on a growing one; a ready one is harvested and plants itself again
## with the same crop. What grows and how far along is GameState's business.

## One drawn pixel of the frame, in the game's pixels: the packs' size.
const DOT: float = 2.0
const PICTURES: String = "res://art/farm/pixel/%s.png"
## Where each of the six plants stands in the soil, from the bed's foot:
## the back row first, so the front row is drawn over it.
const PLANTS: Array[Vector2] = [
	Vector2(-15, -24), Vector2(1, -24), Vector2(17, -24), Vector2(-17, -8), Vector2(-1, -8), Vector2(15, -8),
]
## Where the bigger crops stand: three tomato plants, two pumpkins.
const SPOTS: Dictionary[StringName, Array] = {
	&"tomato": [Vector2(-17, -13), Vector2(17, -13), Vector2(0, -7)],
	&"pumpkin": [Vector2(-14, -12), Vector2(14, -6)],
}
const INK: Dictionary[String, Color] = {
	"k": Color("4a3226"), "w": Color("8a5a34"), "h": Color("b07a48"), "l": Color("d6a06a"), "d": Color("6b4429"),
	"s": Color("76482f"), "f": Color("5c3624"), "t": Color("8a573a"),
}

## The bed's cell at the sanctuary, from its corner.
var cell: Vector2i

var _time: float = 0.0
## 1 = just tapped while growing: the sprouts give a little shake.
var _shake: float = 0.0
## The words that float up after a harvest, and how far they have got (1 = just begun).
var _pop_text: String = ""
var _pop: float = 0.0
var _sparkling: bool = false

static var _pictures: Dictionary[StringName, Texture2D] = {}


static func make(at: Vector2i) -> GardenBed:
	var bed: GardenBed = GardenBed.new()
	bed.cell = at
	return bed


## The frame and its soil. `base` is the middle of its near edge on the
## ground; at size 1 it fills a cell.
static func draw_bed(canvas: CanvasItem, base: Vector2, s: float = 1.0) -> void:
	var d: float = DOT * s
	# In drawn pixels from the top left: outline, rim, soil, and a deeper
	# front board.
	var box: Callable = func(x: int, y: int, w: int, h: int, ink: String) -> void:
		canvas.draw_rect(Rect2(base + Vector2(x - 15, y - 23) * d, Vector2(w, h) * d), INK[ink])
	box.call(0, 0, 30, 27, "k")
	box.call(1, 1, 28, 25, "h")
	box.call(1, 1, 28, 1, "l")
	box.call(3, 3, 24, 19, "w")
	box.call(4, 4, 22, 17, "s")
	for row: int in [7, 12, 17]:
		box.call(5, row, 20, 1, "f")
		box.call(5, row + 1, 20, 1, "t")
	box.call(1, 22, 28, 4, "w")
	box.call(1, 22, 28, 1, "d")
	for post: int in [1, 27]:
		box.call(post, 22, 2, 4, "h")


func _init() -> void:
	pick_offset = Vector2(0, -20)
	pick_radius = 34.0


func _ready() -> void:
	# A planted bed is ready once the night is over.
	Events.day_ended.connect(queue_redraw.unbind(1))
	Events.morning_started.connect(queue_redraw.unbind(1))


func _on_interact(by: Player) -> void:
	match GameState.bed_state(cell):
		&"empty":
			by.reach(global_position, 0.5)
			Events.crop_row_opened.emit(self)
		&"planted":
			_shake = 1.0
			Events.crop_row_opened.emit(self)
		&"ready":
			by.reach(global_position, 0.5)
			var crop: StringName = GameState.bed_crop(cell)
			if GameState.harvest_bed(cell):
				_pop_text = "+%d" % GameState.CROP_YIELD[crop]
			else:
				# There is no room for more: the crop waits in the bed.
				_pop_text = "Full"
			_pop = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if not (_sparkling or _shake > 0.0 or _pop > 0.0):
		return
	_time += delta
	_shake = maxf(0.0, _shake - delta * 2.5)
	_pop = maxf(0.0, _pop - delta * 0.9)
	queue_redraw()


func _draw() -> void:
	super._draw()
	var state: StringName = GameState.bed_state(cell)
	_sparkling = state == &"ready"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if state == &"planted" or state == &"ready":
		var crop: StringName = GameState.bed_crop(cell)
		var picture: Texture2D = _picture(picture_of(crop, GameState.bed_stage(cell)))
		var extent: Vector2 = picture.get_size()
		var spots: Array = SPOTS.get(crop, PLANTS)
		for i: int in spots.size():
			var sway: float = roundf(sin(_time * 30.0 + i) * 2.0 * _shake)
			draw_texture(picture, (spots[i] as Vector2) + Vector2(roundf(-extent.x / 2.0) + sway, -extent.y))
	if _sparkling:
		# Three little stars that twinkle in turn over the leaves.
		for i: int in 3:
			var glint: float = maxf(0.0, sin(_time * 2.6 + i * 2.1))
			var at: Vector2 = Vector2(-20 + i * 20, -52 - (i % 2) * 8)
			var ink: Color = Color(1.0, 0.97, 0.7, glint)
			draw_rect(Rect2(at + Vector2(-DOT * 1.5, -DOT / 2.0), Vector2(DOT * 3.0, DOT)), ink)
			draw_rect(Rect2(at + Vector2(-DOT / 2.0, -DOT * 1.5), Vector2(DOT, DOT * 3.0)), ink)
	if _pop > 0.0:
		var font: Font = ThemeDB.fallback_font
		var width: float = font.get_string_size(_pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var at: Vector2 = Vector2(-width / 2.0, -62.0 - (1.0 - _pop) * 30.0)
		var fade: float = minf(1.0, _pop * 3.0)
		draw_string_outline(font, at, _pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.29, 0.2, 0.15, fade))
		draw_string(font, at, _pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.72, 0.3, fade))


## The picture for a crop at a stage. Only a crop that takes more than one
## morning has a middle stage.
static func picture_of(crop: StringName, stage: StringName) -> StringName:
	if stage == &"mid" and GameState.CROP_MORNINGS[crop] < 2:
		stage = &"sprout"
	return StringName("%s_%s" % [crop, stage])


static func _picture(piece: StringName) -> Texture2D:
	if not _pictures.has(piece):
		_pictures[piece] = load(PICTURES % piece)
	return _pictures[piece]
