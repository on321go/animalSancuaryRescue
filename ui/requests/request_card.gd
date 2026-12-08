class_name RequestCard
extends Control
## The card for wishes and adoptions. From a notice board it shows what all
## three adopters are wishing for beside the animals that are ready. From an
## adopter it shows their wishes beside the animals in the wagon; tapping
## one shows how good the match would be. From there the undo button takes
## it back as if nothing had happened; the tick, or a tap anywhere else,
## closes the card and only then is the animal adopted.

const PANEL_SIZE: Vector2 = Vector2(1040, 630)
const TILE_SIZE: Vector2 = Vector2(150, 222)
## As many as ride in the wagon with the big cart. More than six are drawn
## smaller so the row still fits the card.
const MAX_TILES: int = 8

var _panel: Control
var _back: IconButton
var _tiles: Array[BaseButton] = []
var _adopter_ids: Array[String] = []
var _animal_uids: Array[String] = []
## True when opened from an adopter who can take an animal now.
var _choosing: bool = false
## True when opened from a notice board, which shows how many homes are found.
var _board: bool = false
## Filled once an animal is chosen: Matchmaking.grade() plus uid, adopter_id
## and the wishes that were asked for. Nothing in GameState changes until
## the card closes, which is what lets the undo button take it back.
var _result: Dictionary = {}
var _undo: IconButton
var _keep: IconButton
var _result_visual: Node2D
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)  # Also blocks taps on the world behind the card.
	dim.gui_input.connect(_on_dim_input)
	_panel = Control.new()
	_panel.custom_minimum_size = PANEL_SIZE
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_back = IconButton.new()
	_back.icon = &"back"
	_back.custom_minimum_size = Vector2(96, 96)
	_back.size = Vector2(96, 96)
	_back.position = Vector2(14, 14)
	_back.pressed.connect(_close)
	_panel.add_child(_back)
	_undo = _result_button(&"undo", Vector2(22, PANEL_SIZE.y - 132), _undo_choice)
	_keep = _result_button(&"tick", Vector2(PANEL_SIZE.x - 132, PANEL_SIZE.y - 132), _close)
	visible = false
	Events.board_requested.connect(_open_board)
	Events.adopter_visited.connect(_open_adopter)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_panel.position = ((size - PANEL_SIZE) / 2.0).round()
	_panel.queue_redraw()


func _open_board() -> void:
	# Only the townsfolk who are still looking for a pet.
	_adopter_ids = []
	for adopter_id: String in GameState.ADOPTER_IDS:
		if GameState.requests.has(adopter_id):
			_adopter_ids.append(adopter_id)
	_choosing = false
	_board = true
	# In town, the animals in the wagon; at home, everyone who is ready.
	var uids: Array[String] = GameState.travelling.duplicate()
	if uids.is_empty():
		for record: Dictionary in GameState.animals_with_status(&"ready"):
			uids.append(record.uid)
	_open(uids)


func _open_adopter(adopter_id: StringName) -> void:
	_adopter_ids = [String(adopter_id)]
	_board = false
	_choosing = GameState.requests.has(String(adopter_id))
	_open(GameState.travelling.duplicate())


func _result_button(icon: StringName, at: Vector2, pressed_do: Callable) -> IconButton:
	var button: IconButton = IconButton.new()
	button.icon = icon
	button.custom_minimum_size = Vector2(110, 110)
	button.size = Vector2(110, 110)
	button.position = at
	button.visible = false
	button.pressed.connect(pressed_do)
	_panel.add_child(button)
	return button


## The result screen's buttons, or the choosing screen's back button.
func _show_result_buttons(showing: bool) -> void:
	_undo.visible = showing
	_keep.visible = showing
	_back.visible = not showing


func _open(uids: Array[String]) -> void:
	_settle()
	_show_result_buttons(false)
	_animal_uids = uids.slice(0, MAX_TILES)
	_build_tiles()
	_set_player_input(false)
	visible = true


## Make the adoption on the result screen real. Until now it was only shown.
func _settle() -> void:
	if not _result.is_empty():
		GameState.adopt(_result.uid, _result.adopter_id)
	_result = {}


## Take the choice back: the animal, the wishes and the tokens are as they
## were, because nothing had been changed yet.
func _undo_choice() -> void:
	if _result.is_empty():
		return
	_result = {}
	_show_result_buttons(false)
	_build_tiles()


func _close() -> void:
	_settle()
	_show_result_buttons(false)
	visible = false
	_clear_tiles()
	_set_player_input(true)


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _clear_tiles() -> void:
	for tile: BaseButton in _tiles:
		tile.queue_free()
	_tiles.clear()
	if is_instance_valid(_result_visual):
		_result_visual.queue_free()
	_result_visual = null


func _build_tiles() -> void:
	_clear_tiles()
	var count: int = _animal_uids.size()
	var gap: float = 16.0
	var total: float = count * TILE_SIZE.x + (count - 1) * gap
	var fit: float = minf(1.0, (PANEL_SIZE.x - 40.0) / maxf(total, 1.0))
	for i: int in count:
		var tile: BaseButton = BaseButton.new()
		tile.focus_mode = Control.FOCUS_NONE
		tile.custom_minimum_size = TILE_SIZE
		tile.size = TILE_SIZE
		tile.scale = Vector2(fit, fit)
		tile.position = Vector2(
			(PANEL_SIZE.x - total * fit) / 2.0 + i * (TILE_SIZE.x + gap) * fit,
			PANEL_SIZE.y - TILE_SIZE.y * fit - 26.0
		)
		tile.disabled = not _choosing
		tile.mouse_filter = Control.MOUSE_FILTER_STOP if _choosing else Control.MOUSE_FILTER_IGNORE
		tile.draw.connect(_draw_tile.bind(tile, _animal_uids[i]))
		tile.pressed.connect(_adopt.bind(_animal_uids[i]))
		# The pixel pictures stand taller, so their feet go lower in the tile.
		var feet: float = 146.0
		tile.add_child(_animal_visual(_animal_uids[i], Vector2(TILE_SIZE.x / 2.0, feet), 1.0))
		_panel.add_child(tile)
		_tiles.append(tile)


func _animal_visual(uid: String, at: Vector2, scale_by: float) -> Node2D:
	var record: Dictionary = GameState.animals[uid]
	var species: SpeciesData = GameState.species_by_id(record.species_id)
	var visual: Node2D = species.visual_scene.instantiate()
	visual.position = at
	visual.scale = Vector2.ONE * species.visual_scale * 1.5 * scale_by
	visual.call(&"set_species", species)
	GameState.dress(visual, record)
	visual.call(&"set_healing", 1.0)
	visual.call(&"play", &"idle")
	return visual


func _adopt(uid: String) -> void:
	if not _choosing or not _result.is_empty():
		return
	var adopter_id: String = _adopter_ids[0]
	if not GameState.requests.has(adopter_id) or not GameState.animals.has(uid):
		return
	var wishes: Array = GameState.requests[adopter_id].wishes
	var result: Dictionary = Matchmaking.grade(GameState.animals[uid], wishes)
	result.uid = uid
	result.adopter_id = adopter_id
	result.wishes = wishes
	_result = result
	_clear_tiles()
	_result_visual = _animal_visual(uid, Vector2(PANEL_SIZE.x / 2.0 + 110.0, 400), 1.5)
	_result_visual.call(&"play", &"happy")
	_panel.add_child(_result_visual)
	_show_result_buttons(true)


## On the result screen, a tap anywhere off the buttons closes the card.
func _on_dim_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if not _result.is_empty() and click and click.pressed:
		_close()


# --- Drawing ----------------------------------------------------------------


func _draw_panel() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, PANEL_SIZE))
	if not _result.is_empty():
		_draw_result()
		return
	var columns: int = _adopter_ids.size()
	if columns == 0:
		# Nobody is looking today: every wish has been met.
		Emote.draw_heart(_panel, Vector2(PANEL_SIZE.x / 2.0, 196), 64.0, Color("ff6f8f"))
	if columns > 4:
		# The whole town: two rows, smaller, so everyone's wishes fit.
		var across: int = ceili(columns / 2.0)
		for i: int in columns:
			# Clear of the back button in the corner.
			_draw_adopter_small(_adopter_ids[i], Vector2(200.0 + (i % across) * (PANEL_SIZE.x - 360.0) / maxf(across - 1, 1.0), 104 + (i / across) * 176))
	else:
		for i: int in columns:
			var cx: float = PANEL_SIZE.x * (i + 0.5) / columns
			if columns == 1:
				cx = PANEL_SIZE.x / 2.0
			_draw_adopter(_adopter_ids[i], Vector2(cx, 196), 1.5 if columns > 1 else 1.8)
	# A shelf under the adopters, then the animals.
	_panel.draw_line(Vector2(40, 372), Vector2(PANEL_SIZE.x - 40, 372), Color("eadfc8"), 3.0, true)
	if _board:
		# How many homes are found, written across the middle of the shelf.
		var font: Font = get_theme_default_font()
		var width: float = font.get_string_size(_homes_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		_panel.draw_rect(Rect2(PANEL_SIZE.x / 2.0 - width / 2.0 - 14.0, 362, width + 28.0, 20), Color("fffaf0"))
		_centred(font, _homes_text(), Vector2(PANEL_SIZE.x / 2.0, 378), 18, Color("8a7a6c"))
	if _animal_uids.is_empty():
		_draw_empty_wagon(Vector2(PANEL_SIZE.x / 2.0, 500))


## An adopter with their wishes underneath, centred on `at` (their feet).
func _draw_adopter(adopter_id: String, at: Vector2, scale_by: float) -> void:
	var adopter: AdopterData = GameState.adopter_by_id(adopter_id)
	Adopter.draw_person(_panel, at, scale_by, adopter, _time, true)
	var font: Font = get_theme_default_font()
	_centred(font, adopter.display_name, at + Vector2(0, 30), 20, Color("5a4a42"))
	var request: Dictionary = GameState.requests.get(adopter_id, {})
	if request.is_empty():
		Emote.draw_heart(_panel, at + Vector2(0, 86), 34.0, Color("ff6f8f"))
		return
	var wishes: Array = request.wishes
	for i: int in wishes.size():
		var icon_at: Vector2 = at + Vector2((i - (wishes.size() - 1) / 2.0) * 92.0, 88)
		TraitIcons.draw(_panel, wishes[i].axis, wishes[i].value, icon_at, 1.0)
		_centred(font, TraitIcons.label(wishes[i].value), icon_at + Vector2(0, 52), 16, Color("8a7a6c"))


## The same in less room: no words under the wishes.
func _draw_adopter_small(adopter_id: String, at: Vector2) -> void:
	var adopter: AdopterData = GameState.adopter_by_id(adopter_id)
	Adopter.draw_person(_panel, at, 1.0, adopter, _time, true)
	_centred(get_theme_default_font(), adopter.display_name, at + Vector2(0, 24), 17, Color("5a4a42"))
	var request: Dictionary = GameState.requests.get(adopter_id, {})
	if request.is_empty():
		Emote.draw_heart(_panel, at + Vector2(0, 56), 22.0, Color("ff6f8f"))
		return
	var wishes: Array = request.wishes
	for i: int in wishes.size():
		TraitIcons.draw(_panel, wishes[i].axis, wishes[i].value, at + Vector2((i - (wishes.size() - 1) / 2.0) * 60.0, 60), 0.64)


func _draw_tile(tile: BaseButton, uid: String) -> void:
	var record: Dictionary = GameState.animals.get(uid, {})
	if record.is_empty():
		return
	var pressed_now: bool = tile.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color("f6eedb")
	style.set_corner_radius_all(22)
	if _choosing:
		style.border_color = Color("e2c98f")
		style.set_border_width_all(3)
		style.shadow_color = Color(0, 0, 0, 0.12)
		style.shadow_size = 4
		style.shadow_offset = Vector2(0, 3)
	tile.draw_style_box(style, Rect2(Vector2.ZERO, TILE_SIZE))
	var wishes: Array = []
	if _choosing:
		wishes = GameState.requests.get(_adopter_ids[0], {}).get("wishes", [])
	# The two traits: a picture if it is known, a question mark if not.
	for i: int in Matchmaking.AXES.size():
		var axis: String = Matchmaking.AXES[i]
		var at: Vector2 = Vector2(TILE_SIZE.x / 2.0 + (i - 0.5) * 62.0, TILE_SIZE.y - 40.0)
		if Matchmaking.is_known(record, axis):
			TraitIcons.draw(tile, axis, record.traits[axis], at, 0.78)
			if _wished(wishes, axis, record.traits[axis]):
				TraitIcons.draw_tick(tile, at + Vector2(20, -20), 0.9)
		else:
			TraitIcons.draw_unknown(tile, at, 0.78)
	var font: Font = get_theme_default_font()
	var pet_name: String = String(record.get("nickname", ""))
	var name_width: float = font.get_string_size(pet_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	tile.draw_string(
		font, Vector2((TILE_SIZE.x - name_width) / 2.0, 26), pet_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17,
		Color("8a7a6c")
	)
	if _wished(wishes, "species", record.species_id):
		TraitIcons.draw_tick(tile, Vector2(TILE_SIZE.x - 26.0, 28.0), 1.0)


func _wished(wishes: Array, axis: String, value: String) -> bool:
	for wish: Dictionary in wishes:
		if wish.axis == axis and wish.value == value:
			return true
	return false


## Nobody to show: an empty wagon seat with a question mark.
func _draw_empty_wagon(c: Vector2) -> void:
	_panel.draw_rect(Rect2(c + Vector2(-60, -30), Vector2(120, 40)), Color("d7ecf1"))
	_panel.draw_rect(Rect2(c + Vector2(-60, -30), Vector2(120, 8)), Color("b8dbe4"))
	for x: float in [-38.0, 38.0]:
		_panel.draw_circle(c + Vector2(x, 14), 16.0, Color("b9b4ac"))
		_panel.draw_circle(c + Vector2(x, 14), 7.0, Color("e6e1d8"))
	TraitIcons.draw_unknown(_panel, c + Vector2(0, -62), 0.8)


## How many homes are found. The result screen counts the home it shows,
## which is only real once the card closes.
func _homes_text() -> String:
	return GameState.homes_line(0 if _result.is_empty() else 1)


func _draw_result() -> void:
	var font: Font = get_theme_default_font()
	var mid: float = PANEL_SIZE.x / 2.0
	_centred(font, _homes_text(), Vector2(mid, 186), 26, Color("5a4a42"))
	# One, two or three hearts: Good, Great, Perfect.
	var hearts: int = int(_result.grade) + 1
	for i: int in 3:
		var at: Vector2 = Vector2(mid + (i - 1) * 110.0, 96)
		var filled: bool = i < hearts
		var pop: float = clampf(_time * 3.0 - i * 0.6, 0.0, 1.0) if filled else 1.0
		var beat: float = 1.0 + (0.06 * sin(_time * 5.0 + i) if filled else 0.0)
		Emote.draw_heart(_panel, at, 64.0 * pop * beat, Color("ff6f8f") if filled else Color("eadfd0"))
	var adopter: AdopterData = GameState.adopter_by_id(_result.adopter_id)
	Adopter.draw_person(_panel, Vector2(mid - 110.0, 400), 2.2, adopter, _time, true)
	# What was wished for, each with a tick if it came true.
	var record: Dictionary = GameState.animals[_result.uid]
	var wishes: Array = _result.wishes
	for i: int in wishes.size():
		var at: Vector2 = Vector2(mid + (i - (wishes.size() - 1) / 2.0) * 96.0, 470)
		TraitIcons.draw(_panel, wishes[i].axis, wishes[i].value, at, 1.0)
		if Matchmaking.wish_met(record, wishes[i]):
			TraitIcons.draw_tick(_panel, at + Vector2(24, -24), 1.1)
			if (_result.surprises as Array).has(wishes[i].axis):
				# A hidden trait turned out to fit: sparkles.
				for k: int in 5:
					var spark: Vector2 = at + Vector2.RIGHT.rotated(_time * 2.0 + TAU * k / 5.0) * 42.0
					_panel.draw_circle(spark, 3.5 + sin(_time * 7.0 + k) * 1.5, Color("ffd23f"))
		_centred(font, TraitIcons.label(wishes[i].value), at + Vector2(0, 52), 16, Color("8a7a6c"))
	# The reward.
	var reward: String = "+%d" % int(_result.tokens)
	var width: float = font.get_string_size(reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var start: float = mid - (width + 52.0) / 2.0
	TraitIcons.draw_token(_panel, Vector2(start + 20.0, 572), 1.2)
	_panel.draw_string(font, Vector2(start + 52.0, 586), reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color("5a4a42"))


func _centred(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_panel.draw_string(font, at + Vector2(-width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
