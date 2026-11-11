class_name AnimalCard
extends Control
## A close-up card about one animal: its name, species, what is known of its
## traits, and what it needs to get healthy. It opens just after an animal is
## befriended (with a dice to pick another name), and again at the sanctuary
## whenever the player says hello.

const PANEL_SIZE: Vector2 = Vector2(880, 560)
## Seconds between trust filling and the card opening, for the celebration.
const CELEBRATION_SECONDS: float = 1.2

var _panel: Control
var _dice: BaseButton
var _ok: BaseButton
var _visual: Node2D
## The animal's identity: { coat, traits, revealed, nickname } and, for a
## resident, the rest of its record. A live reference, so a new name sticks.
var _who: Dictionary = {}
var _species: SpeciesData
## True for the card shown at befriending.
var _new_friend: bool = false
var _waiting: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0


func _ready() -> void:
	_rng.randomize()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = Control.new()
	_panel.size = PANEL_SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_dice = _button(Vector2(PANEL_SIZE.x - 124, 44), Vector2(84, 84), _draw_dice)
	_dice.pressed.connect(_rename)
	_ok = _button(Vector2(PANEL_SIZE.x - 136, PANEL_SIZE.y - 136), Vector2(104, 104), _draw_ok)
	_ok.pressed.connect(_close)
	visible = false
	Events.trust_filled.connect(_on_trust_filled)
	Events.animal_card_requested.connect(_on_card_requested)


func _button(at: Vector2, extent: Vector2, drawer: Callable) -> BaseButton:
	var button: BaseButton = BaseButton.new()
	button.focus_mode = Control.FOCUS_NONE
	button.position = at
	button.size = extent
	button.draw.connect(drawer.bind(button))
	_panel.add_child(button)
	return button


## A wild animal has just become a friend: celebrate, then show its card.
func _on_trust_filled(animal_uid: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"animal"):
		var animal: Animal = node as Animal
		if animal and animal.uid == animal_uid:
			var entry: Dictionary = {"who": animal.identity, "species": animal.species, "new": true}
			get_tree().create_timer(CELEBRATION_SECONDS).timeout.connect(_enqueue.bind(entry))
			return


func _on_card_requested(animal_uid: String) -> void:
	if not GameState.animals.has(animal_uid):
		return
	var record: Dictionary = GameState.animals[animal_uid]
	_enqueue({"who": record, "species": GameState.species_by_id(record.species_id), "new": false})


func _enqueue(entry: Dictionary) -> void:
	_waiting.append(entry)
	if not visible:
		_show_next()


func _show_next() -> void:
	if is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null
	if _waiting.is_empty():
		visible = false
		_set_player_input(true)
		return
	var entry: Dictionary = _waiting.pop_front()
	_who = entry.who
	_species = entry.species
	_new_friend = entry.new
	_time = 0.0
	_dice.visible = _new_friend
	_visual = _species.visual_scene.instantiate()
	_visual.position = Vector2(232, 430)
	_visual.scale = Vector2.ONE * _species.visual_scale * 4.4
	_visual.call(&"set_species", _species)
	GameState.dress(_visual, _who)
	_visual.call(&"set_healing", _healing())
	_visual.call(&"play", &"happy" if _new_friend else &"idle")
	_panel.add_child(_visual)
	_set_player_input(false)
	visible = true


func _close() -> void:
	_show_next()


func _rename() -> void:
	_who.nickname = AnimalNames.pick(_rng, String(_who.get("nickname", "")))
	_time = 0.0


func _healing() -> float:
	return clampf(float(_who.get("care_days_done", 0)) / float(_species.care_days), 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_panel.position = ((size - PANEL_SIZE) / 2.0).round()
	_panel.queue_redraw()
	_dice.queue_redraw()
	_ok.queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


# --- Drawing ----------------------------------------------------------------


func _draw_panel() -> void:
	if _species == null:
		return
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, PANEL_SIZE))
	var font: Font = get_theme_default_font()
	var ink: Color = Color("5a4a42")
	var soft: Color = Color("8a7a6c")
	# The portrait.
	_panel.draw_circle(Vector2(232, 290), 186.0, Color("e8f4e1") if _healing() >= 1.0 else Color("e6eef2"))
	_panel.draw_set_transform(Vector2(232, 436), 0.0, Vector2(1.0, 0.3))
	_panel.draw_circle(Vector2.ZERO, 120.0, Color(0, 0, 0, 0.1))
	_panel.draw_set_transform(Vector2.ZERO)
	if _new_friend:
		# New friend: hearts drifting up round the portrait.
		for i: int in 6:
			var rise: float = fposmod(_time * 0.35 + i / 6.0, 1.0)
			var x: float = 70.0 + 65.0 * i + sin(_time * 2.0 + i) * 8.0
			Emote.draw_heart(_panel, Vector2(x, 470.0 - rise * 380.0), 22.0, Color(1.0, 0.44, 0.56, 0.75 * sin(rise * PI)))
	# Name, with a little bounce when it changes.
	var left: float = 470.0
	var bounce: float = 1.0 + 0.12 * clampf(1.0 - _time * 4.0, 0.0, 1.0)
	_panel.draw_string(
		font, Vector2(left, 100), String(_who.get("nickname", "")), HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(52 * bounce), ink
	)
	# Species.
	TraitIcons.draw(_panel, "species", String(_species.id), Vector2(left + 28, 160), 0.85)
	_panel.draw_string(font, Vector2(left + 66, 170), _species.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, soft)
	# Traits: a picture if known, a question mark if not found out yet.
	for i: int in Matchmaking.AXES.size():
		var axis: String = Matchmaking.AXES[i]
		var at: Vector2 = Vector2(left + 44 + i * 130.0, 268)
		if Matchmaking.is_known(_who, axis):
			TraitIcons.draw(_panel, axis, _who.traits[axis], at, 1.25)
			_centred(font, TraitIcons.label(_who.traits[axis]), at + Vector2(0, 62), 20, soft)
		else:
			TraitIcons.draw_unknown(_panel, at, 1.25)
	# Healing: one sun per care day, lit when done, then a heart for ready.
	var days: int = _species.care_days
	var done: int = int(_who.get("care_days_done", 0))
	for i: int in days:
		var sun: Vector2 = Vector2(left + 24 + i * 52.0, 392)
		if i < done:
			IconButton.draw_sun(_panel, sun, 0.5)
		else:
			_panel.draw_circle(sun, 13.0, Color("e6ddc9"))
			_panel.draw_arc(sun, 13.0, 0.0, TAU, 24, Color("cdbf9f"), 2.0, true)
	var arrow: Vector2 = Vector2(left + 24 + days * 52.0, 392)
	_panel.draw_line(arrow + Vector2(-12, 0), arrow + Vector2(10, 0), Color("cdbf9f"), 4.0, true)
	_panel.draw_line(arrow + Vector2(10, 0), arrow + Vector2(2, -8), Color("cdbf9f"), 4.0, true)
	_panel.draw_line(arrow + Vector2(10, 0), arrow + Vector2(2, 8), Color("cdbf9f"), 4.0, true)
	Emote.draw_heart(_panel, arrow + Vector2(44, -6), 30.0, Color("ff6f8f") if done >= days else Color("f1c7d1"))
	# The care it will ask for.
	var needs: Array[String] = ["hungry", "lonely", "dirty"]
	for i: int in needs.size():
		var at: Vector2 = Vector2(left + 26 + i * 64.0, 474)
		_panel.draw_circle(at, 26.0, Color.WHITE)
		_panel.draw_arc(at, 26.0, 0.0, TAU, 32, Color("e2d6bd"), 2.0, true)
		NeedIcons.draw(_panel, needs[i], at)


func _draw_dice(button: BaseButton) -> void:
	var pressed_now: bool = button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color.WHITE
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.shadow_color = Color(0, 0, 0, 0.14)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	button.draw_style_box(style, Rect2(Vector2(8, 8), button.size - Vector2(16, 16)))
	var c: Vector2 = button.size / 2.0
	for pip: Vector2 in [Vector2(-15, -15), Vector2(15, -15), Vector2(0, 0), Vector2(-15, 15), Vector2(15, 15)]:
		button.draw_circle(c + pip, 5.5, Color("e8574f"))


func _draw_ok(button: BaseButton) -> void:
	var pressed_now: bool = button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var c: Vector2 = button.size / 2.0
	button.draw_circle(c + Vector2(0, 4), 46.0, Color(0, 0, 0, 0.15))
	if pressed_now:
		c += Vector2(0, 3)
	button.draw_circle(c, 46.0, Color("3f9a4c") if pressed_now else Color("4fae5a"))
	button.draw_polyline(
		PackedVector2Array([c + Vector2(-20, 0), c + Vector2(-5, 16), c + Vector2(22, -16)]),
		Color.WHITE, 10.0, true
	)


func _centred(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_panel.draw_string(font, at + Vector2(-width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
