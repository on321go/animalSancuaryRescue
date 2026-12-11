class_name Coop
extends Interactable
## A coop's own drawing, its eggs, its hens and its chicks. The built piece
## this is a child of only marks the cell. The door stands open by day and is shut at
## night. Each hen lays an egg a morning; the eggs lie in front until a tap
## takes them into the bag. How many wait is GameState's business.

const PICTURES: String = "res://art/farm/pixel/%s.png"
## One drawn pixel of an egg, in the game's pixels: the packs' size.
const DOT: float = 2.0
## An egg in big pixels: outline, shell, shine and shade.
const EGG: PackedStringArray = [
	"..kkk..",
	".kwwwk.",
	"kwhwwwk",
	"kwhwwwk",
	"kwwwwwk",
	"kwwwwsk",
	".kwssk.",
	"..kkk..",
]
const INK: Dictionary[String, Color] = {
	"k": Color("4a3226"), "w": Color("f3d3a6"), "h": Color("fff1d8"), "s": Color("d6ae7c"),
}
## Where the hens stand to go in and come out, from the coop's foot: on the
## ground in front of the ladder.
const DOOR: Vector2 = Vector2(4, 22)

## The coop's cell at the sanctuary, from its corner.
var cell: Vector2i
var hens: Array[Hen] = []
var chicks: Array[Chick] = []

var _sanctuary: Sanctuary
var _biome: Biome
var _time: float = 0.0
var _night: bool = false
var _shake: float = 0.0
## The words that float up after a tap, and how far they have got (1 = just begun).
var _pop_text: String = ""
var _pop: float = 0.0
var _sparkling: bool = false

static var _pictures: Dictionary[StringName, Texture2D] = {}


static func make(at: Vector2i, sanctuary: Sanctuary, biome: Biome) -> Coop:
	var coop: Coop = Coop.new()
	coop.cell = at
	coop._sanctuary = sanctuary
	coop._biome = biome
	return coop


## The coop with the middle of its foot on `foot`.
static func draw_coop(canvas: CanvasItem, foot: Vector2, s: float = 1.0, shut: bool = false) -> void:
	var picture: Texture2D = _picture(&"coop_shut" if shut else &"coop_open")
	var extent: Vector2 = picture.get_size() * s
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw_texture_rect(picture, Rect2(foot + Vector2(-extent.x / 2.0, -extent.y), extent), false)


## An egg centred on `c`, each of its drawn pixels `dot` across.
static func draw_egg(canvas: CanvasItem, c: Vector2, dot: float = DOT) -> void:
	var corner: Vector2 = (c - Vector2(EGG[0].length(), EGG.size()) * dot / 2.0).round()
	for y: int in EGG.size():
		for x: int in EGG[y].length():
			if EGG[y][x] != ".":
				canvas.draw_rect(Rect2(corner + Vector2(x, y) * dot, Vector2(dot, dot)), INK[EGG[y][x]])


func _init() -> void:
	pick_offset = Vector2(0, -46)
	pick_radius = 50.0


## True where this coop's picture would hide whoever stands at `at` (world
## pixels), or within `side` of there to either side or `below` in front of
## its foot.
func hides(at: Vector2, side: float, below: float) -> bool:
	var extent: Vector2 = _picture(&"coop_open").get_size()
	var from_foot: Vector2 = at - global_position
	return absf(from_foot.x) < extent.x / 2.0 + side and from_foot.y < below and from_foot.y > -extent.y - side


func _ready() -> void:
	add_to_group(&"coop")
	_night = DayClock.is_night()
	Events.day_ended.connect(queue_redraw.unbind(1))
	Events.morning_started.connect(queue_redraw.unbind(1))
	# A morning may bring chicks, or see them grown.
	Events.day_ended.connect(flock.unbind(1))
	Events.morning_started.connect(flock.unbind(1))
	flock()


## Bring the hens and chicks walking about to what the coop has: its chicks
## hatched, or grown into hens. They live among everyone walking about, not
## inside the piece.
func flock() -> void:
	while hens.size() < GameState.coop_hens(cell):
		var hen: Hen = Hen.make(global_position + DOOR + Vector2(hens.size() * 22 - 11, 0), _sanctuary)
		hens.append(hen)
		_biome.entities.add_child.call_deferred(hen)
	var wanted: int = GameState.coop_chicks(cell)
	while chicks.size() > wanted:
		var grown: Chick = chicks.pop_back()
		if is_instance_valid(grown):
			grown.queue_free()
	while chicks.size() < wanted:
		var chick: Chick = Chick.make(hens[chicks.size() % GameState.COOP_HENS], _sanctuary)
		chicks.append(chick)
		_biome.entities.add_child.call_deferred(chick)


func _exit_tree() -> void:
	for chick: Chick in chicks:
		if is_instance_valid(chick):
			chick.queue_free()
	chicks.clear()
	for hen: Hen in hens:
		if is_instance_valid(hen):
			hen.queue_free()
	hens.clear()


func eggs() -> int:
	return GameState.coop_eggs(cell)


func _on_interact(by: Player) -> void:
	var waiting: int = eggs()
	if waiting == 0:
		_shake = 1.0
		return
	by.reach(global_position, 0.5)
	var taken: int = GameState.collect_eggs(cell)
	_pop_text = "+%d" % taken if taken > 0 else "Bag full"
	_pop = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _night != DayClock.is_night():
		_night = DayClock.is_night()
		queue_redraw()
	if not (_sparkling or _shake > 0.0 or _pop > 0.0):
		return
	_time += delta
	_shake = maxf(0.0, _shake - delta * 2.5)
	_pop = maxf(0.0, _pop - delta * 0.9)
	queue_redraw()


func _draw() -> void:
	super._draw()
	var sway: float = roundf(sin(_time * 30.0) * 2.0 * _shake)
	draw_coop(self, Vector2(sway, 0), 1.0, _night)
	var waiting: int = eggs()
	_sparkling = waiting > 0
	# The eggs lie in a row on the grass in front.
	# More than six (a coop of five hens) lie in rows of five.
	var across: int = waiting if waiting <= GameState.COOP_EGGS_MAX else 5
	for i: int in waiting:
		var in_row: int = mini(across, waiting - (i / across) * across)
		draw_egg(self, Vector2((i % across - (in_row - 1) / 2.0) * 15.0, 10.0 + (i / across) * 14.0))
	if _sparkling:
		# Two little stars that twinkle in turn over them.
		for i: int in 2:
			var glint: float = maxf(0.0, sin(_time * 2.6 + i * 2.1))
			var at: Vector2 = Vector2(-18 + i * 36, -6 - i * 6)
			var ink: Color = Color(1.0, 0.97, 0.7, glint)
			draw_rect(Rect2(at + Vector2(-DOT * 1.5, -DOT / 2.0), Vector2(DOT * 3.0, DOT)), ink)
			draw_rect(Rect2(at + Vector2(-DOT / 2.0, -DOT * 1.5), Vector2(DOT, DOT * 3.0)), ink)
	if _pop > 0.0:
		var font: Font = ThemeDB.fallback_font
		var width: float = font.get_string_size(_pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var at: Vector2 = Vector2(-width / 2.0, -124.0 - (1.0 - _pop) * 30.0)
		var fade: float = minf(1.0, _pop * 3.0)
		draw_string_outline(font, at, _pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.29, 0.2, 0.15, fade))
		draw_string(font, at, _pop_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.72, 0.3, fade))


static func _picture(piece: StringName) -> Texture2D:
	if not _pictures.has(piece):
		_pictures[piece] = load(PICTURES % piece)
	return _pictures[piece]
