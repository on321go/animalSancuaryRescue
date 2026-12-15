class_name BagCard
extends Control
## The bag's card, the home of the menus. Two tabs along its top choose a
## page. The satchel: what is in the bag, a grid of slots; things of one kind
## stack in a slot, and a full stack spills into the next free slot. The
## badge: the Journey page, with the level, the phase, the homes found and
## phase 1's checklist.

const PANEL_SIZE: Vector2 = Vector2(600, 470)
const SLOT: float = 150.0
const COLUMNS: int = 3

const TAB: float = 72.0
## The farm pocket under the slots, once carrots are counted: how much
## taller it makes the card. Carrots on its first row, the crops that are
## sold on its second.
const POCKET: float = 142.0
const POCKET_ROW: float = 64.0
## The rows under the Journey page: where the first is, how far apart they
## are, and how much taller the card is than its rows.
const LIST_TOP: float = 482.0
const LIST_ROW: float = 38.0
const LIST_EDGE: float = 14.0

var _panel: Control
## Which page shows: &"bag" or &"journey". The bag shows first at each opening.
var _page: StringName = &"bag"
var _tabs: Dictionary[StringName, BaseButton] = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click and click.pressed:
			close()
	)
	add_child(dim)
	_panel = Control.new()
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	var back: IconButton = IconButton.new()
	back.icon = &"back"
	back.custom_minimum_size = Vector2(88, 88)
	back.size = Vector2(88, 88)
	back.position = Vector2(14, 10)
	back.pressed.connect(close)
	_panel.add_child(back)
	var pages: Array[StringName] = [&"bag", &"journey"]
	for i: int in pages.size():
		var tab: BaseButton = BaseButton.new()
		tab.focus_mode = Control.FOCUS_NONE
		tab.size = Vector2(TAB, TAB)
		tab.position = Vector2(PANEL_SIZE.x - 18.0 - (pages.size() - i) * (TAB + 8.0) + 8.0, 22)
		tab.pressed.connect(show_page.bind(pages[i]))
		tab.draw.connect(_draw_tab.bind(tab, pages[i]))
		_panel.add_child(tab)
		_tabs[pages[i]] = tab
	Events.journey_requested.connect(func() -> void:
		open()
		show_page(&"journey")
	)
	visible = false


func open() -> void:
	_page = &"bag"
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


func show_page(page: StringName) -> void:
	_page = page


func _process(_delta: float) -> void:
	if visible:
		_panel.size = _extent()
		_panel.position = ((size - _panel.size) / 2.0).round()
		_panel.queue_redraw()
		for tab: BaseButton in _tabs.values():
			tab.queue_redraw()


## The card's size: taller on the bag's page while the farm pocket shows,
## and on the Journey page for the checklist.
func _extent() -> Vector2:
	if _page == &"journey":
		return PANEL_SIZE + Vector2(0, LIST_EDGE + journey_rows().size() * LIST_ROW)
	return PANEL_SIZE + Vector2(0, POCKET if GameState.carrots >= 0 else 0.0)


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _draw_panel() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, _extent()))
	var font: Font = get_theme_default_font()
	var title: String = "Journey" if _page == &"journey" else "Bag"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	if _page == &"journey":
		_draw_journey(font)
		return
	var stacks: Array[Array] = GameState.bag_stacks()
	var left: float = (PANEL_SIZE.x - COLUMNS * SLOT - (COLUMNS - 1) * 14.0) / 2.0
	for i: int in GameState.BAG_SLOTS:
		var cell: Rect2 = Rect2(
			left + (i % COLUMNS) * (SLOT + 14.0), 104.0 + (i / COLUMNS) * (SLOT + 14.0), SLOT, SLOT
		)
		var box: StyleBoxFlat = StyleBoxFlat.new()
		box.bg_color = Color("f6eedb") if i < stacks.size() else Color("f4f0e6")
		box.set_corner_radius_all(22)
		if i < stacks.size():
			box.border_color = Color("e2c98f")
			box.set_border_width_all(3)
		_panel.draw_style_box(box, cell)
		if i >= stacks.size():
			continue
		var item: StringName = stacks[i][0]
		var count: int = stacks[i][1]
		ItemIcons.draw(_panel, item, cell.get_center() + Vector2(0, -14), 1.7)
		_panel.draw_string(font, cell.position + Vector2(14, SLOT - 14), ItemIcons.label(item), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("8a7a6c"))
		# The count, bottom right; a full stack is marked.
		var text: String = str(count)
		var text_width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var full: bool = count >= GameState.BAG_STACK
		var badge: Vector2 = cell.end - Vector2(30, 30)
		_panel.draw_circle(badge, 21.0, Color("e8674f") if full else Color("5a4a42"))
		_panel.draw_string(font, badge + Vector2(-text_width / 2.0, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	if GameState.carrots >= 0:
		var pocket: Rect2 = Rect2(left, 104.0 + 2.0 * (SLOT + 14.0), COLUMNS * SLOT + (COLUMNS - 1) * 14.0, POCKET_ROW)
		_draw_pocket(font, pocket)
		_draw_crops(font, Rect2(pocket.position + Vector2(0, POCKET_ROW + 8.0), Vector2(pocket.size.x, POCKET_ROW - 8.0)))


## The carrot pocket: the stock out of what it holds. It takes no slot. Amber
## when the stock is down to its floor, like the carrot button.
func _draw_pocket(font: Font, pocket: Rect2) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("f6eedb")
	box.border_color = Color("e2c98f")
	box.set_border_width_all(3)
	box.set_corner_radius_all(22)
	_panel.draw_style_box(box, pocket)
	var mid: float = pocket.get_center().y
	ItemIcons.draw(_panel, &"carrot", Vector2(pocket.position.x + 40.0, mid))
	_panel.draw_string(font, Vector2(pocket.position.x + 72.0, mid + 8.0), ItemIcons.label(&"carrot"), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("8a7a6c"))
	var text: String = pocket_line()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	var low: bool = GameState.carrots <= GameState.CARROTS_FLOOR
	_panel.draw_string(font, Vector2(pocket.end.x - 24.0 - width, mid + 11.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("e0902a") if low else Color("5a4a42"))


## The farm pocket's second row: each crop the shopkeeper buys, out of what
## the pocket holds of it. They take no slot either.
func _draw_crops(font: Font, row: Rect2) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("f6eedb")
	box.border_color = Color("e2c98f")
	box.set_border_width_all(3)
	box.set_corner_radius_all(22)
	_panel.draw_style_box(box, row)
	var sold: Array = GameState.CROP_PRICE.keys()
	var part: float = row.size.x / sold.size()
	for i: int in sold.size():
		var x: float = row.position.x + i * part
		ItemIcons.draw(_panel, sold[i], Vector2(x + 36.0, row.get_center().y))
		_panel.draw_string(font, Vector2(x + 64.0, row.get_center().y + 9.0), crop_line(sold[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("5a4a42"))


## What the pocket says of a crop: '6 of 20'.
func crop_line(crop: StringName) -> String:
	return "%d of %d" % [GameState.crop_count(crop), GameState.CROP_MAX]


## What the pocket says: '35 of 60'.
func pocket_line() -> String:
	return "%d of %d" % [GameState.carrots, GameState.CARROTS_MAX]


## A tab: a satchel for the bag, the badge for the Journey page. The one
## whose page shows is ringed.
func _draw_tab(tab: BaseButton, page: StringName) -> void:
	var c: Vector2 = tab.size / 2.0
	var chosen: bool = page == _page
	tab.draw_circle(c, TAB / 2.0, Color("ffe2a8") if chosen else Color("f4f0e6"))
	if chosen:
		tab.draw_arc(c, TAB / 2.0 - 1.5, 0.0, TAU, 40, Color("e2a53f"), 3.0, true)
	if page == &"journey":
		Badge.draw(tab, c, 1, 0)
		return
	var leather: Color = Color("b98556")
	tab.draw_arc(c + Vector2(0, -6), 13.0, PI, TAU, 14, leather.darkened(0.2), 4.0, true)
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = leather
	body.set_corner_radius_all(7)
	tab.draw_style_box(body, Rect2(c + Vector2(-17, -8), Vector2(34, 26)))
	var flap: StyleBoxFlat = StyleBoxFlat.new()
	flap.bg_color = leather.darkened(0.14)
	flap.set_corner_radius_all(7)
	tab.draw_style_box(flap, Rect2(c + Vector2(-17, -8), Vector2(34, 13)))
	tab.draw_circle(c + Vector2(0, 6), 3.0, Color("ffd23f"))


## The Journey page: the badge, the level, the phase and the points.
func _draw_journey(font: Font) -> void:
	var mid: float = PANEL_SIZE.x / 2.0
	Badge.draw(_panel, Vector2(mid, 196), 4, GameState.level)
	var level: String = "Level %d" % GameState.level
	_centred(font, level, Vector2(mid, 322), 30, Color("5a4a42"))
	var phase: String = "Phase %d" % GameState.phase
	if GameState.farm_open():
		phase += " · The farm is open"
	phase += " · Health %d" % GameState.max_health()
	_centred(font, phase, Vector2(mid, 356), 20, Color("8a7a6c"))
	# A bar of the points towards the next level, and what the class has
	# coming (Design Bible: 'Powers by level and the level points (step C)').
	var bar: Rect2 = Rect2(mid - 180.0, 378, 360, 18)
	var trough: StyleBoxFlat = StyleBoxFlat.new()
	trough.bg_color = Color("eadfc8")
	trough.set_corner_radius_all(9)
	_panel.draw_style_box(trough, bar)
	var got: int = GameState.POINTS_PER_LEVEL - GameState.points_to_next()
	if got > 0:
		var fill: StyleBoxFlat = StyleBoxFlat.new()
		fill.bg_color = Color("ff6f8f")
		fill.set_corner_radius_all(9)
		_panel.draw_style_box(fill, Rect2(bar.position, Vector2(maxf(18.0, bar.size.x * got / GameState.POINTS_PER_LEVEL), bar.size.y)))
	var coming: String = GameState.next_power_line()
	_centred(font, GameState.points_line(), Vector2(mid, 422 if coming != "" else 432), 24, Color("5a4a42"))
	if coming != "":
		_centred(font, coming, Vector2(mid, 444), 17, Color("8a7a6c"))
	_panel.draw_line(Vector2(mid - 230.0, 452), Vector2(mid + 230.0, 452), Color("eadfc8"), 2.0)
	var rows: Array[Array] = journey_rows()
	for i: int in rows.size():
		var at: Vector2 = list_row(i)
		if rows[i][0]:
			TraitIcons.draw_tick(_panel, at, 1.1)
		else:
			_panel.draw_arc(at, 12.0, 0.0, TAU, 28, Color("d8ccb4"), 3.0, true)
		_panel.draw_string(font, at + Vector2(26, 8), rows[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("5a4a42"))
		var count: String = rows[i][2]
		var width: float = font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_panel.draw_string(font, Vector2(mid + 230.0 - width, at.y + 7.0), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8a7a6c"))


## The page's rows, each [ticked, what it says, its count or ""]. In phase 1,
## its checklist. After it, phase 1 as one ticked row (with how many of its
## list were done, if not all: a save from before the list) and phase 2's
## list: attacks defended, counted, the class learned, the dens found,
## counted, and the dens cleared of undead, counted.
func journey_rows() -> Array[Array]:
	var rows: Array[Array] = []
	if GameState.phase > 1:
		var all: int = GameState.CHECKLIST.size()
		var done: int = GameState.ticked.size()
		rows.append([true, "Phase 1 complete", "" if done >= all else "%d of %d" % [done, all]])
		var defended: int = mini(GameState.attacks_defended, GameState.ATTACKS_GOAL)
		rows.append([defended >= GameState.ATTACKS_GOAL, GameState.PHASE_2_LABELS[0], "%d of %d attacks" % [defended, GameState.ATTACKS_GOAL]])
		var learned: bool = GameState.learned_class != &""
		rows.append([learned, GameState.PHASE_2_LABELS[1], GameState.class_title() if learned else "At the elder's farm"])
		for i: int in range(2, GameState.PHASE_2_LABELS.size()):
			# The dens: counted as they are found, ticked with both.
			var found: int = GameState.dens_found.size()
			var dens: int = GameState.DEN_NAMES.size()
			# And cleared of undead: counted the same way.
			if i == 3:
				found = GameState.dens_cleared()
			rows.append([found >= dens, GameState.PHASE_2_LABELS[i], "" if found >= dens else "%d of %d" % [found, dens]] if i <= 3 else [false, GameState.PHASE_2_LABELS[i], "Soon"])
		return rows
	for item: StringName in GameState.CHECKLIST:
		rows.append([GameState.is_ticked(item), GameState.CHECKLIST_LABELS[item], GameState.list_count(item)])
	return rows


## The middle of a row's tick, on the card.
func list_row(i: int) -> Vector2:
	return Vector2(PANEL_SIZE.x / 2.0 - 218.0, LIST_TOP + i * LIST_ROW)


func _centred(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_panel.draw_string(font, at + Vector2(-width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
