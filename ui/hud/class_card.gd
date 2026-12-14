class_name ClassCard
extends Control
## The card the elder opens (Design Bible: 'The elder, who teaches a
## class'): three tiles, Hunter, Mage and Warrior, each with its picture, its
## automatic attack, its first power, the two that come at levels 5 and 7
## (greyed, with a padlock, until the player's level has them: Design Bible,
## 'Powers by level and the level points (step C)'; the Hunter's dog is not
## built and reads 'Soon') and a Learn button. A tap on a tile learns that class
## (GameState.learn_class) and puts the card away; the class the player has
## is marked, and changing costs nothing. The player stands still while it
## is up. Once her training is done (ElderTraining) a 'Train again' button
## stands on it. A player with a class who was never trained gets her offer
## of the training in its place. It also keeps the elder standing at her farm (Island.ELDER_CELL)
## from the moment phase 2 opens (the island is rebuilt each morning).

const PANEL_SIZE: Vector2 = Vector2(1100, 500)
const TILE_SIZE: Vector2 = Vector2(340, 300)
const TILE_TOP: float = 104.0
## The lines of a tile from here on are powers still locked, and the level
## each comes at.
const LOCKED_FROM: int = 2
const LOCKED_LEVELS: Array[int] = [5, 7]
const TILES: Array[Dictionary] = [
	{
		"class": &"hunter", "name": "Hunter", "picture": "res://art/player/pixel/girl_shoot.png", "weapon": "res://art/combat/pixel/bow.png",
		"lines": ["A bow that fires by itself", "Whistling arrow: a startle", "Shock trap", "A dog at your side"],
	},
	{
		"class": &"mage", "name": "Mage", "picture": "res://art/player/pixel/girl_cast.png", "weapon": "res://art/combat/pixel/staff.png",
		"lines": ["A staff that casts by itself", "Ice: frozen for a moment", "Wind", "Blink"],
	},
	{
		"class": &"warrior", "name": "Warrior", "picture": "res://art/player/pixel/girl_lunge.png", "weapon": "res://art/combat/pixel/sword.png",
		# The sword's grip in her fists, and its lean.
		"grip": Vector2(122, 88), "lean": 0.2,
		"lines": ["A sword that swings by itself", "Charge: a push back", "Stomp", "Sweep"],
	},
]

var showing: bool = false
## The three tiles: the Hunter's, the Mage's, the Warrior's.
var tiles: Array[BaseButton] = []

## 'Train again': shown once the training is done.
var again: BaseButton

var _done: IconButton
## Each tile's picture and its weapon's, loaded before anything is drawn.
var _pictures: Array[Texture2D] = []
var _weapons: Array[Texture2D] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i: int in TILES.size():
		_pictures.append(load(TILES[i]["picture"]) as Texture2D)
		_weapons.append(load(TILES[i]["weapon"]) as Texture2D)
		var tile: BaseButton = BaseButton.new()
		tile.name = "Learn" + String(TILES[i]["name"])
		tile.focus_mode = Control.FOCUS_NONE
		tile.size = TILE_SIZE
		tile.visible = false
		tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tile.draw.connect(_draw_tile.bind(tile, i))
		tile.pressed.connect(_on_tile.bind(i))
		add_child(tile)
		tiles.append(tile)
	_done = IconButton.new()
	_done.icon = &"tick"
	_done.custom_minimum_size = Vector2(72, 72)
	_done.size = Vector2(72, 72)
	_done.pressed.connect(close)
	_done.visible = false
	add_child(_done)
	again = BaseButton.new()
	again.name = "TrainAgain"
	again.focus_mode = Control.FOCUS_NONE
	again.size = Vector2(190, 54)
	again.visible = false
	again.draw.connect(_draw_again)
	again.pressed.connect(func() -> void:
		close()
		Events.training_asked.emit()
	)
	add_child(again)
	Events.elder_visited.connect(open)
	Events.morning_started.connect(func(_day: int) -> void: close())


func open() -> void:
	# Never trained: her offer of the training comes first (ElderTraining).
	if ElderTraining.takes_visit():
		return
	showing = true
	_done.visible = true
	again.visible = GameState.learned_class != &"" and GameState.trained
	for tile: BaseButton in tiles:
		tile.visible = true
		tile.queue_redraw()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_set_player_input(false)
	queue_redraw()


func close() -> void:
	if not showing:
		return
	showing = false
	_done.visible = false
	again.visible = false
	for tile: BaseButton in tiles:
		tile.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_player_input(true)
	queue_redraw()


func panel_rect() -> Rect2:
	return Rect2(((size - PANEL_SIZE) / 2.0).round(), PANEL_SIZE)


func _on_tile(i: int) -> void:
	GameState.learn_class(TILES[i]["class"])
	close()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _process(_delta: float) -> void:
	_keep_elder()
	if not showing:
		return
	var panel: Rect2 = panel_rect()
	var gap: float = (PANEL_SIZE.x - TILE_SIZE.x * tiles.size()) / (tiles.size() + 1.0)
	for i: int in tiles.size():
		tiles[i].position = panel.position + Vector2(gap + (TILE_SIZE.x + gap) * i, TILE_TOP).round()
	_done.position = panel.position + Vector2(PANEL_SIZE.x / 2.0 - 36.0, PANEL_SIZE.y - 84.0)
	again.position = panel.position + Vector2(PANEL_SIZE.x - again.size.x - 40.0, PANEL_SIZE.y - 76.0)


## She stands at her farm in phase 2, and not before it.
func _keep_elder() -> void:
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	if island == null or island.sanctuary == null:
		return
	var standing: Array[Node] = get_tree().get_nodes_in_group(&"elder")
	if GameState.phase < 2:
		for node: Node in standing:
			node.queue_free()
		return
	for node: Node in standing:
		if not node.is_queued_for_deletion():
			return
	var cell: Vector2i = island.nearest_walkable(Island.ELDER_CELL)
	var elder: Elder = Elder.new()
	island.grid.set_point_solid(cell, true)
	elder.position = island.cell_to_world(cell) + Vector2(0, Biome.CELL * 0.3)
	island.entities.add_child(elder)


func _draw() -> void:
	if not showing:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.2, 0.1, 0.45))
	var panel: Rect2 = panel_rect()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.border_color = Color("e2c98f")
	style.set_border_width_all(4)
	style.set_corner_radius_all(32)
	draw_style_box(style, panel)
	var font: Font = get_theme_default_font()
	var title: String = "Learn a class" if GameState.learned_class == &"" else "Change your class"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
	draw_string(font, panel.position + Vector2((PANEL_SIZE.x - width) / 2.0, 54), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("5a4a42"))
	var under: String = "Its powers scare a bear or a wolf off. Nothing here can hurt an animal."
	width = font.get_string_size(under, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	draw_string(font, panel.position + Vector2((PANEL_SIZE.x - width) / 2.0, 86), under, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("8a7a6c"))


func _draw_tile(tile: BaseButton, i: int) -> void:
	var what: Dictionary = TILES[i]
	var mine: bool = GameState.learned_class == what["class"]
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("dfeed8") if mine else (Color("e8cfa6") if tile.button_pressed else Color("f4e3c8"))
	style.border_color = Color("7fb069") if mine else Color("e2c98f")
	style.set_border_width_all(4)
	style.set_corner_radius_all(22)
	tile.draw_style_box(style, Rect2(Vector2.ZERO, TILE_SIZE))
	var font: Font = get_theme_default_font()
	var picture: Texture2D = _pictures[i]
	var extent: Vector2 = picture.get_size() * 1.5
	tile.draw_texture_rect(picture, Rect2(Vector2(24, 150.0 - extent.y).round(), extent), false)
	# Her weapon, in her leading hand.
	var held: Vector2 = _weapons[i].get_size() * 2.0
	if what.has("grip"):
		tile.draw_set_transform(what["grip"], what["lean"], Vector2(2.0, 2.0))
		tile.draw_texture(_weapons[i], -PlayerVisual.SWORD_GRIP)
		tile.draw_set_transform(Vector2.ZERO)
	else:
		tile.draw_texture_rect(_weapons[i], Rect2(Vector2(128.0 - held.x, 150.0 - held.y).round(), held), false)
	tile.draw_string(font, Vector2(150, 56), what["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("5a4a42"))
	var lines: Array = what["lines"]
	for n: int in lines.size():
		var at: Vector2 = Vector2(24, 188.0 + 26.0 * n)
		if n <= GameState.powers_held(what["class"]) or AttackTest.all_powers:
			tile.draw_string(font, at, lines[n], HORIZONTAL_ALIGNMENT_LEFT, TILE_SIZE.x - 40.0, 19, Color("5a4a42"))
			continue
		# Locked for now: a padlock, the power greyed, and its level.
		var grey: Color = Color("a89a8c")
		tile.draw_arc(at + Vector2(7, -11), 4.5, PI, TAU, 8, grey, 2.0)
		tile.draw_rect(Rect2(at + Vector2(0, -11), Vector2(14, 11)), grey)
		tile.draw_string(font, at + Vector2(22, 0), lines[n], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, grey)
		var level: String = "Level %d" % LOCKED_LEVELS[n - LOCKED_FROM]
		if n > (GameState.CLASS_POWERS[what["class"]] as Array).size():
			level = "Soon"
		var wide: float = font.get_string_size(level, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		tile.draw_string(font, Vector2(TILE_SIZE.x - 20.0 - wide, at.y), level, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, grey)
	# Its button: Learn, or the mark that this is hers.
	var knob: Rect2 = Rect2(150, 78, 166, 50)
	var face: StyleBoxFlat = StyleBoxFlat.new()
	face.bg_color = Color("7fb069") if mine else Color("f6c945")
	face.set_corner_radius_all(18)
	tile.draw_style_box(face, knob)
	var word: String = "Your class" if mine else "Learn"
	var across: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	tile.draw_string(font, knob.position + Vector2((knob.size.x - across) / 2.0, 33), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("fffaf0") if mine else Color("5a4a42"))


func _draw_again() -> void:
	var face: StyleBoxFlat = StyleBoxFlat.new()
	face.bg_color = Color("e8cfa6") if again.button_pressed else Color("f4e3c8")
	face.border_color = Color("e2c98f")
	face.set_border_width_all(3)
	face.set_corner_radius_all(18)
	again.draw_style_box(face, Rect2(Vector2.ZERO, again.size))
	var font: Font = get_theme_default_font()
	var words: String = "Train again"
	var across: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	again.draw_string(font, Vector2((again.size.x - across) / 2.0, 35), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("5a4a42"))
