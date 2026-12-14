class_name RequestCard
extends Control
## The card for wishes and adoptions. From a notice board it shows what
## everyone still looking is wishing for beside every animal that is ready:
## those waiting in the wagon first, with a wagon badge, in a row that slides
## sideways when there are more than fit. At the sanctuary's board, with the
## wagon parked at the sanctuary and no bear or wolf about, a tap on an
## animal there sends it to the wagon and a tap on one in the wagon sends it
## back to its bed; the card stays open. From an
## adopter it shows their wishes beside the animals in the wagon; tapping
## one shows how good the match would be. From there the undo button takes
## it back as if nothing had happened; the tick, or a tap anywhere else,
## closes the card and only then is the animal adopted.

const PANEL_SIZE: Vector2 = Vector2(1040, 630)
const TILE_SIZE: Vector2 = Vector2(150, 222)
## As many as ride in the wagon with the big cart fit the card: more than six
## are drawn smaller. More than that, on a board's card, and the row slides.
const MAX_TILES: int = 8
const TILE_GAP: float = 16.0
## The window the row of animals is seen through.
const ROW: Rect2 = Rect2(20, 630 - 222 - 34, 1000, 222 + 16)
## A press on the row that moves further than this is a swipe, not a tap.
const DRAG_SLOP: float = 14.0
const SHAKE_SECONDS: float = 0.35

var _panel: Control
var _back: IconButton
var _tiles: Array[BaseButton] = []
## The row's window, and the strip of tiles that slides inside it.
var _row: Control
var _strip: Control
var _edges: Control
var _row_offset: float = 0.0
var _row_press: float = 0.0
var _row_pressing: bool = false
var _row_swiped: bool = false
## True on a board's card where a tap sends an animal to the wagon or home.
var _sending: bool = false
## The tile that shakes, with the wagon full, and for how much longer.
var _shake_uid: String = ""
var _shake_left: float = 0.0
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
	_row = Control.new()
	_row.clip_contents = true
	_row.position = ROW.position
	_row.size = ROW.size
	_row.gui_input.connect(_on_row_input)
	_panel.add_child(_row)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	_row.add_child(_strip)
	_edges = Control.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.size = ROW.size
	_edges.draw.connect(_draw_row_edges)
	_row.add_child(_edges)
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
	_shake_left = maxf(0.0, _shake_left - delta)
	_place_row()
	for tile: BaseButton in _tiles:
		tile.queue_redraw()


func _open_board() -> void:
	# Only the townsfolk who are still looking for a pet.
	_adopter_ids = []
	for adopter_id: String in GameState.ADOPTER_IDS:
		if GameState.requests.has(adopter_id):
			_adopter_ids.append(adopter_id)
	_choosing = false
	_board = true
	# Everyone who is ready: those waiting in the wagon first.
	var uids: Array[String] = GameState.travelling.duplicate()
	for record: Dictionary in GameState.animals_with_status(&"ready"):
		if not uids.has(record.uid):
			uids.append(record.uid)
	_sending = can_send()
	_open(uids)


## A tap on a board's card can send an animal to the wagon, or back to its
## bed: at the sanctuary's board, with the wagon parked at the sanctuary and
## no bear or wolf about.
func can_send() -> bool:
	if not _board or GameState.bear_about:
		return false
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	if island == null or island.sanctuary == null or island.player == null or wagon == null:
		return false
	return wagon.is_parked() and island.sanctuary.contains(wagon.position) and island.sanctuary.contains(island.player.position)


func _resident(uid: String) -> Resident:
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		var resident: Resident = node as Resident
		if resident and not resident.is_queued_for_deletion() and resident.record.uid == uid:
			return resident
	return null


## A tap on an animal on the sanctuary board's card: to the wagon, or, for
## one in the wagon, back to its bed. With every seat taken or spoken for,
## its tile shakes.
func _send(uid: String) -> void:
	var resident: Resident = _resident(uid)
	if resident == null or not can_send():
		return
	if resident.is_riding():
		resident.send_home()
		return
	if resident.is_wagon_bound():
		return
	var wagon: Wagon = get_tree().get_first_node_in_group(&"wagon") as Wagon
	var spoken_for: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		if (node as Resident).is_wagon_bound():
			spoken_for += 1
	if wagon.free_seats() - spoken_for <= 0 or not resident.send_to_wagon():
		_shake_uid = uid
		_shake_left = SHAKE_SECONDS


func _on_tile_pressed(uid: String) -> void:
	if _row_swiped:
		return
	if _choosing:
		_adopt(uid)
	elif _sending:
		_send(uid)


func _open_adopter(adopter_id: StringName) -> void:
	_adopter_ids = [String(adopter_id)]
	_board = false
	_sending = false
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
	# On the result screen a tap where the row was closes the card too.
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE if showing else Control.MOUSE_FILTER_STOP
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE if showing else Control.MOUSE_FILTER_PASS


func _open(uids: Array[String]) -> void:
	_settle()
	_show_result_buttons(false)
	_animal_uids = uids if _board else uids.slice(0, MAX_TILES)
	_row_offset = 0.0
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


## How much smaller the tiles are drawn so the row fits: never smaller than
## eight need.
func _tile_fit() -> float:
	var count: int = _animal_uids.size()
	var total: float = count * TILE_SIZE.x + (count - 1) * TILE_GAP
	var least: float = ROW.size.x / (MAX_TILES * TILE_SIZE.x + (MAX_TILES - 1) * TILE_GAP)
	return clampf(ROW.size.x / maxf(total, 1.0), least, 1.0)


## How far the row can slide: 0 when it all fits.
func _row_slack() -> float:
	return maxf(0.0, _strip.size.x - ROW.size.x)


## Put the strip where its offset says: centred when it fits, else slid.
func _place_row() -> void:
	_row_offset = clampf(_row_offset, 0.0, _row_slack())
	_strip.position.x = roundf((ROW.size.x - _strip.size.x) / 2.0 if _row_slack() == 0.0 else -_row_offset)
	var fit: float = _tile_fit()
	for i: int in _tiles.size():
		var shake: float = sin(_shake_left * 60.0) * 7.0 if _shake_left > 0.0 and _animal_uids[i] == _shake_uid else 0.0
		_tiles[i].position.x = i * (TILE_SIZE.x + TILE_GAP) * fit + shake
	_edges.queue_redraw()


func _on_row_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click and click.button_index == MOUSE_BUTTON_LEFT:
		_row_pressing = click.pressed
		if click.pressed:
			_row_press = click.global_position.x
			_row_swiped = false
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion and _row_pressing:
		if absf(motion.global_position.x - _row_press) > DRAG_SLOP:
			_row_swiped = true
		if _row_swiped:
			_row_offset -= motion.relative.x / maxf(0.01, get_global_transform().get_scale().x)
			_place_row()


## An arrow at each end where more of the row is out of sight.
func _draw_row_edges() -> void:
	var mid: float = ROW.size.y / 2.0
	for side: int in [-1, 1]:
		if (side < 0 and _row_offset <= 1.0) or (side > 0 and _row_offset >= _row_slack() - 1.0):
			continue
		var x: float = 22.0 if side < 0 else ROW.size.x - 22.0
		_edges.draw_circle(Vector2(x, mid), 20.0, Color(0.35, 0.29, 0.26, 0.85))
		_edges.draw_polyline(
			PackedVector2Array([Vector2(x - 4 * side, mid - 9), Vector2(x + 5 * side, mid), Vector2(x - 4 * side, mid + 9)]),
			Color.WHITE, 4.0, true
		)


func _build_tiles() -> void:
	_clear_tiles()
	var count: int = _animal_uids.size()
	var fit: float = _tile_fit()
	_strip.size = Vector2((count * TILE_SIZE.x + (count - 1) * TILE_GAP) * fit, ROW.size.y)
	var tappable: bool = _choosing or _sending
	for i: int in count:
		var tile: BaseButton = BaseButton.new()
		tile.focus_mode = Control.FOCUS_NONE
		tile.custom_minimum_size = TILE_SIZE
		tile.size = TILE_SIZE
		tile.scale = Vector2(fit, fit)
		tile.position = Vector2(i * (TILE_SIZE.x + TILE_GAP) * fit, ROW.size.y - TILE_SIZE.y * fit - 8.0)
		tile.disabled = not tappable
		# A finger dragged over a tile slides the row.
		tile.mouse_filter = Control.MOUSE_FILTER_PASS if tappable else Control.MOUSE_FILTER_IGNORE
		tile.draw.connect(_draw_tile.bind(tile, _animal_uids[i]))
		tile.pressed.connect(_on_tile_pressed.bind(_animal_uids[i]))
		# The pixel pictures stand taller, so their feet go lower in the tile.
		var feet: float = 146.0
		tile.add_child(_animal_visual(_animal_uids[i], Vector2(TILE_SIZE.x / 2.0, feet), 1.0))
		_strip.add_child(tile)
		_tiles.append(tile)
	_place_row()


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
	var riding: bool = GameState.travelling.has(uid)
	style.bg_color = Color("ffe2a8") if pressed_now else (Color("e3f1f4") if riding and _board else Color("f6eedb"))
	style.set_corner_radius_all(22)
	if _choosing or _sending:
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
	if _board:
		# In the wagon: its badge. On its way there: the badge coming and going.
		var resident: Resident = _resident(uid)
		if riding:
			draw_wagon_badge(tile, Vector2(26, 52), 1.0)
		elif resident and resident.is_wagon_bound():
			draw_wagon_badge(tile, Vector2(26, 52), 0.35 + 0.3 * sin(_time * 9.0))


## A little wagon on a white disc: this animal is waiting in the wagon.
static func draw_wagon_badge(on: CanvasItem, at: Vector2, strength: float) -> void:
	on.draw_circle(at, 20.0, Color(1, 1, 1, strength))
	on.draw_arc(at, 20.0, 0.0, TAU, 28, Color(0.36, 0.63, 0.71, strength), 2.5, true)
	on.draw_rect(Rect2(at + Vector2(-12, -9), Vector2(24, 12)), Color(0.36, 0.63, 0.71, strength))
	on.draw_rect(Rect2(at + Vector2(-12, -9), Vector2(24, 3)), Color(0.24, 0.47, 0.55, strength))
	for x: float in [-7.0, 7.0]:
		on.draw_circle(at + Vector2(x, 6), 5.0, Color(0.35, 0.29, 0.26, strength))
		on.draw_circle(at + Vector2(x, 6), 2.0, Color(0.9, 0.88, 0.85, strength))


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
	# From phase 2 a result counts its point towards the next level.
	if not _result.is_empty() and GameState.phase > 1:
		return GameState.result_line()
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
