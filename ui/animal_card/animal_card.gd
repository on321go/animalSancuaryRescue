class_name AnimalCard
extends Control
## A close-up card about one animal: its name, species, what is known of its
## traits, and what it needs to get healthy. It opens just after an animal is
## befriended (with a dice to pick another name), and again at the sanctuary
## whenever the player says hello. For an animal that is ready for a home it
## also carries the ride button: tapping the animal only ever opens this card,
## and the button sends it to the wagon (or back out again at home). Beside
## it is the pal button, which keeps the animal as the player's own instead:
## it asks "Adopt <name> yourself?" first, with a tick to confirm and a cross
## to cancel. A pal's own card has the come-along button: it sends the pal
## out with the player, or back home. Beside that are a hand to pet it and a
## berry to give it as a treat, and a small heart that is filled when the pal
## has been made happy today.

const PANEL_SIZE: Vector2 = Vector2(880, 560)
## Seconds between trust filling and the card opening, for the celebration.
const CELEBRATION_SECONDS: float = 1.2

var _panel: Control
var _dice: BaseButton
var _ok: BaseButton
var _ride: BaseButton
## Keep a ready animal as a pal: opens the question below.
var _pal: BaseButton
## "Adopt <name> yourself?" is showing, with only these two buttons.
var _asking: bool = false
var _yes: BaseButton
var _no: BaseButton
## On a pal's card: come along on outings, or stay home.
var _along: BaseButton
## On a pal's card: pet it, or give it a berry.
var _pet: BaseButton
var _treat: BaseButton
## The pal in the world this card is about, if it is one.
var _pal_node: Pal
## For an animal living at the sanctuary: choose which bed it sleeps in.
var _bed: BaseButton
## The animal in the world this card is about, if it lives at the sanctuary.
var _resident: Resident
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
	_ride = _button(Vector2(PANEL_SIZE.x - 268, PANEL_SIZE.y - 136), Vector2(120, 104), _draw_ride)
	_ride.pressed.connect(_on_ride_pressed)
	_pal = _button(Vector2(PANEL_SIZE.x - 400, PANEL_SIZE.y - 136), Vector2(120, 104), _draw_pal)
	_pal.pressed.connect(_on_pal_pressed)
	_along = _button(_ride.position, _ride.size, _draw_along)
	_along.pressed.connect(_on_along_pressed)
	_pet = _button(_pal.position, _pal.size, _draw_pet)
	_pet.pressed.connect(_on_pet_pressed)
	_treat = _button(Vector2(PANEL_SIZE.x - 532, PANEL_SIZE.y - 136), Vector2(120, 104), _draw_treat)
	_treat.pressed.connect(_on_treat_pressed)
	_yes = _button(_ok.position, _ok.size, _draw_ok)
	_yes.pressed.connect(_on_pal_confirmed)
	_no = _button(Vector2(PANEL_SIZE.x - 268, PANEL_SIZE.y - 136), Vector2(104, 104), _draw_cancel)
	_no.pressed.connect(_set_asking.bind(false))
	# Up under the dice, clear of the needs row along the bottom.
	_bed = _button(Vector2(PANEL_SIZE.x - 144, 134), Vector2(112, 92), _draw_bed)
	_bed.pressed.connect(_on_bed_pressed)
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
	# A double tap asks twice: one card per animal is plenty.
	if visible and is_same(entry.who, _who):
		return
	for waiting: Dictionary in _waiting:
		if is_same(waiting.who, entry.who):
			return
	_waiting.append(entry)
	if not visible:
		_show_next()


func _show_next() -> void:
	if is_instance_valid(_visual):
		_visual.queue_free()
	_visual = null
	if is_instance_valid(_pal_node):
		_pal_node.held = false
	_pal_node = null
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
	_resident = null if _new_friend else _find_resident(String(_who.get("uid", "")))
	_pal_node = null
	if String(_who.get("status", "")) == "pal":
		for node: Node in get_tree().get_nodes_in_group(&"pal"):
			if (node as Pal).record.uid == _who.uid and not node.is_queued_for_deletion():
				_pal_node = node as Pal
				_pal_node.held = true
	_set_asking(false)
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


func _find_resident(animal_uid: String) -> Resident:
	for node: Node in get_tree().get_nodes_in_group(&"resident"):
		var resident: Resident = node as Resident
		if resident and resident.record.uid == animal_uid:
			return resident
	return null


func _ride_possible() -> bool:
	if not is_instance_valid(_resident):
		return false
	return _resident.can_hop_out() if _resident.is_riding() else _resident.can_hop_in()


func _on_ride_pressed() -> void:
	if not _ride_possible():
		return
	_resident.toggle_ride()
	_close()


func _pal_possible() -> bool:
	return is_instance_valid(_resident) and _resident.can_become_pal() and GameState.pal_spots_free() > 0


func _on_pal_pressed() -> void:
	if _pal_possible():
		_set_asking(true)


func _on_pal_confirmed() -> void:
	if _pal_possible() and GameState.keep_as_pal(String(_who.get("uid", ""))):
		_close()
	else:
		_set_asking(false)


func _along_possible() -> bool:
	return is_instance_valid(_pal_node) and (_pal_node.is_along() or GameState.pals_along() < GameState.PALS_ALONG_MAX)


func _on_along_pressed() -> void:
	if not _along_possible():
		return
	_pal_node.set_along(not _pal_node.is_along())
	_close()


func _pet_possible() -> bool:
	return is_instance_valid(_pal_node) and _pal_node.can_be_cared_for()


func _on_pet_pressed() -> void:
	if not _pet_possible():
		return
	var pal: Pal = _pal_node
	_close()
	pal.pet()


func _treat_possible() -> bool:
	return _pet_possible() and GameState.can_treat_pal(String(_who.get("uid", "")))


func _on_treat_pressed() -> void:
	if not _treat_possible():
		return
	var pal: Pal = _pal_node
	_close()
	pal.give_treat()


## Swap the card's buttons for the question's tick and cross, or back.
func _set_asking(on: bool) -> void:
	_asking = on
	var at_home: bool = is_instance_valid(_resident)
	var ready: bool = at_home and String(_who.get("status", "")) == "ready"
	_ride.visible = ready and not on
	_pal.visible = ready and not on
	_bed.visible = at_home and not on and not _resident.is_riding() and not _resident.is_inside()
	_along.visible = is_instance_valid(_pal_node) and not on
	_pet.visible = _along.visible
	_treat.visible = _along.visible
	_ok.visible = not on
	_yes.visible = on
	_no.visible = on


## Close the card and let the player tap the bed this animal should have.
func _on_bed_pressed() -> void:
	var animal_uid: String = String(_who.get("uid", ""))
	_waiting.clear()
	_close()
	Events.bed_pick_requested.emit(animal_uid)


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
	_ride.queue_redraw()
	_pal.queue_redraw()
	_along.queue_redraw()
	_pet.queue_redraw()
	_treat.queue_redraw()
	_yes.queue_redraw()
	_no.queue_redraw()
	_bed.queue_redraw()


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
	if _asking:
		# The question takes the place of the healing row and the buttons.
		var question: String = "Adopt %s yourself?" % String(_who.get("nickname", ""))
		var font_size: int = 34
		while font_size > 20 and font.get_string_size(question, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 380.0:
			font_size -= 2
		_panel.draw_string(font, Vector2(left, 400), question, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
		_draw_pal_heart(_panel, Vector2(left + 34, 480), 1.0 + 0.06 * sin(_time * 6.0))
		return
	if String(_who.get("status", "")) == "pal":
		# A pal is past healing and needing care: it wears the pal heart, and
		# beside it a heart that is filled when it has been made happy today.
		_draw_pal_heart(_panel, Vector2(left + 34, 392), 1.0)
		var mood: Vector2 = Vector2(left + 112, 388)
		if GameState.pal_is_happy(_who):
			Emote.draw_heart(_panel, mood, 26.0 * (1.0 + 0.08 * sin(_time * 5.0)), Color("ff6f8f"))
			for i: int in 3:
				var ray: Vector2 = Vector2.UP.rotated((i - 1) * 0.7)
				_panel.draw_line(mood + Vector2(0, 4) + ray * 30.0, mood + Vector2(0, 4) + ray * 40.0, Color("ffb23e"), 4.0, true)
		else:
			Emote.draw_heart(_panel, mood, 26.0, Color("efe6d4"))
		return
	# Healing: one sun per stage, lit when done, then a heart for ready.
	var days: int = _species.care_days
	var done: int = int(_who.get("care_days_done", 0))
	for i: int in days:
		var sun: Vector2 = Vector2(left + 24 + i * 52.0, 392)
		if i < done:
			IconButton.draw_sun(_panel, sun, 0.5)
		elif i == done and CareSystem.is_mending(_who):
			# Mending: the next sun fills as the wait runs.
			Resident.draw_mending(_panel, sun, 13.0, CareSystem.mend_progress(_who, GameState.play_seconds))
		else:
			_panel.draw_circle(sun, 13.0, Color("e6ddc9"))
			_panel.draw_arc(sun, 13.0, 0.0, TAU, 24, Color("cdbf9f"), 2.0, true)
	var arrow: Vector2 = Vector2(left + 24 + days * 52.0, 392)
	_panel.draw_line(arrow + Vector2(-12, 0), arrow + Vector2(10, 0), Color("cdbf9f"), 4.0, true)
	_panel.draw_line(arrow + Vector2(10, 0), arrow + Vector2(2, -8), Color("cdbf9f"), 4.0, true)
	_panel.draw_line(arrow + Vector2(10, 0), arrow + Vector2(2, 8), Color("cdbf9f"), 4.0, true)
	Emote.draw_heart(_panel, arrow + Vector2(44, -6), 30.0, Color("ff6f8f") if done >= days else Color("f1c7d1"))
	# The care it will ask for. A ready animal is past that, and the ride
	# button takes the room.
	if _ride.visible:
		return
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


## The ride button: a wagon with an arrow in, or a house when it is aboard.
## Greyed when it cannot be used (wagon full or away, or not at home).
func _draw_bed(button: BaseButton) -> void:
	var pressed_now: bool = button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color.WHITE
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0, 0, 0, 0.14)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	button.draw_style_box(style, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))
	var c: Vector2 = button.size / 2.0 + (Vector2(0, 2) if pressed_now else Vector2.ZERO)
	_draw_arrow(button, c + Vector2(-38, -22), c + Vector2(-18, -8))
	BuildIcons.draw(button, &"bed", c + Vector2(8, -4), 1.1)


func _draw_ride(button: BaseButton) -> void:
	if not is_instance_valid(_resident):
		return
	var possible: bool = _ride_possible()
	var pressed_now: bool = possible and button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color.WHITE
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0, 0, 0, 0.14)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	button.draw_style_box(style, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))
	var c: Vector2 = button.size / 2.0 + (Vector2(0, 2) if pressed_now else Vector2.ZERO)
	if _resident.is_riding():
		# Aboard: an arrow out towards home.
		_draw_arrow(button, c + Vector2(-34, 4), c + Vector2(-8, 4))
		IconButton.draw_house(button, c + Vector2(20, 10), 0.6)
	else:
		_draw_arrow(button, c + Vector2(-40, -22), c + Vector2(-16, -6))
		var w: Vector2 = c + Vector2(10, 14)
		button.draw_rect(Rect2(w + Vector2(-30, -36), Vector2(60, 6)), Color("243b6b"))
		for x: float in [-26.0, 26.0]:
			button.draw_line(w + Vector2(x, -30), w + Vector2(x, -10), Color("47606a"), 3.0)
		button.draw_rect(Rect2(w + Vector2(-30, -12), Vector2(60, 18)), Color("5fb7c9"))
		for x: float in [-18.0, 18.0]:
			button.draw_circle(w + Vector2(x, 8), 9.0, Color("3d3a3a"))
			button.draw_circle(w + Vector2(x, 8), 4.0, Color("d5d0c8"))
	if not possible:
		# Washed out, so it reads as "not right now".
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1.0, 0.98, 0.94, 0.72)
		veil.set_corner_radius_all(24)
		button.draw_style_box(veil, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))


## The pal button: a heart with a paw print, and a dot for each spot in the
## pal space (filled when taken). Greyed when the pal space is full or the
## animal is in the wagon.
func _draw_pal(button: BaseButton) -> void:
	var possible: bool = _pal_possible()
	var pressed_now: bool = possible and button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color.WHITE
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0, 0, 0, 0.14)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	button.draw_style_box(style, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))
	var c: Vector2 = button.size / 2.0 + (Vector2(0, 2) if pressed_now else Vector2.ZERO)
	_draw_pal_heart(button, c + Vector2(0, -12), 1.0)
	var taken: int = GameState.PAL_SPOTS - GameState.pal_spots_free()
	for i: int in GameState.PAL_SPOTS:
		var dot: Vector2 = c + Vector2((i - (GameState.PAL_SPOTS - 1) / 2.0) * 14.0, 32)
		button.draw_circle(dot, 5.0, Color("ff6f8f") if i < taken else Color("e6ddc9"))
	if not possible:
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1.0, 0.98, 0.94, 0.72)
		veil.set_corner_radius_all(24)
		button.draw_style_box(veil, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))


## The come-along button on a pal's card: an arrow to a little walker with
## paw prints behind, or an arrow to a house when it is already along.
func _draw_along(button: BaseButton) -> void:
	if not is_instance_valid(_pal_node):
		return
	var possible: bool = _along_possible()
	var pressed_now: bool = possible and button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color.WHITE
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0, 0, 0, 0.14)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	button.draw_style_box(style, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))
	var c: Vector2 = button.size / 2.0 + (Vector2(0, 2) if pressed_now else Vector2.ZERO)
	if _pal_node.is_along():
		_draw_arrow(button, c + Vector2(-34, 4), c + Vector2(-8, 4))
		IconButton.draw_house(button, c + Vector2(20, 10), 0.6)
	else:
		# The walker, with two paw prints following.
		var walker: Vector2 = c + Vector2(22, 0)
		button.draw_circle(walker + Vector2(0, -20), 10.0, Color("f6d3b4"))
		button.draw_rect(Rect2(walker + Vector2(-9, -9), Vector2(18, 24)), Color("e8574f"))
		button.draw_line(walker + Vector2(-5, 15), walker + Vector2(-8, 26), Color("5a4a42"), 4.0)
		button.draw_line(walker + Vector2(5, 15), walker + Vector2(9, 26), Color("5a4a42"), 4.0)
		for print: Vector2 in [Vector2(-34, 16), Vector2(-12, 22)]:
			button.draw_circle(c + print, 5.0, Color("ff6f8f"))
			for toe: Vector2 in [Vector2(-6, -6), Vector2(0, -9), Vector2(6, -6)]:
				button.draw_circle(c + print + toe, 2.4, Color("ff6f8f"))
		_draw_arrow(button, c + Vector2(-40, -24), c + Vector2(-14, -12))
	if not possible:
		var veil: StyleBoxFlat = StyleBoxFlat.new()
		veil.bg_color = Color(1.0, 0.98, 0.94, 0.72)
		veil.set_corner_radius_all(24)
		button.draw_style_box(veil, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))


## The pet button on a pal's card: an open hand with a little heart.
func _draw_pet(button: BaseButton) -> void:
	var c: Vector2 = _care_button(button, _pet_possible())
	var skin: Color = Color("f6d3b4")
	var palm: StyleBoxFlat = StyleBoxFlat.new()
	palm.bg_color = skin
	palm.set_corner_radius_all(12)
	button.draw_style_box(palm, Rect2(c + Vector2(-20, -4), Vector2(36, 34)))
	for i: int in 4:
		var finger: Vector2 = c + Vector2(-15.5 + i * 9.0, -4)
		button.draw_line(finger, finger + Vector2(0, -16.0 - (4.0 if i == 1 or i == 2 else 0.0)), skin, 8.0, true)
		button.draw_circle(finger + Vector2(0, -16.0 - (4.0 if i == 1 or i == 2 else 0.0)), 4.0, skin)
	button.draw_line(c + Vector2(14, 14), c + Vector2(26, 2), skin, 9.0, true)
	button.draw_circle(c + Vector2(26, 2), 4.5, skin)
	Emote.draw_heart(button, c + Vector2(30, -26), 15.0, Color("ff6f8f"))
	_care_veil(button, _pet_possible())


## The treat button: berries, and how many are in the bag. Greyed when there
## are none, or when the pal is already happy today (so none is wasted).
func _draw_treat(button: BaseButton) -> void:
	var possible: bool = _treat_possible()
	var c: Vector2 = _care_button(button, possible)
	BerryBush.draw_berry(button, c + Vector2(-16, -10), 13.0)
	BerryBush.draw_berry(button, c + Vector2(6, -12), 13.0)
	BerryBush.draw_berry(button, c + Vector2(-5, 8), 13.0)
	var count: Vector2 = c + Vector2(32, 24)
	button.draw_circle(count, 15.0, Color("5a4a42"))
	var number: String = str(GameState.berries)
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	button.draw_string(font, count + Vector2(-width / 2.0, 6), number, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	_care_veil(button, possible)


## The white box behind a pet or treat button. Returns its middle.
func _care_button(button: BaseButton, possible: bool) -> Vector2:
	var pressed_now: bool = possible and button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("ffe2a8") if pressed_now else Color.WHITE
	style.border_color = Color("e2c98f")
	style.set_border_width_all(3)
	style.set_corner_radius_all(24)
	style.shadow_color = Color(0, 0, 0, 0.14)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	button.draw_style_box(style, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))
	return button.size / 2.0 + (Vector2(0, 2) if pressed_now else Vector2.ZERO)


func _care_veil(button: BaseButton, possible: bool) -> void:
	if possible:
		return
	var veil: StyleBoxFlat = StyleBoxFlat.new()
	veil.bg_color = Color(1.0, 0.98, 0.94, 0.72)
	veil.set_corner_radius_all(24)
	button.draw_style_box(veil, Rect2(Vector2(6, 6), button.size - Vector2(12, 12)))


## A heart with a paw print in it: the mark of a pal.
func _draw_pal_heart(canvas: CanvasItem, at: Vector2, grow: float) -> void:
	Emote.draw_heart(canvas, at, 34.0 * grow, Color("ff6f8f"))
	canvas.draw_circle(at + Vector2(0, 8) * grow, 6.5 * grow, Color.WHITE)
	for toe: Vector2 in [Vector2(-10, -2), Vector2(-4, -9), Vector2(4, -9), Vector2(10, -2)]:
		canvas.draw_circle(at + toe * grow, 3.2 * grow, Color.WHITE)


func _draw_arrow(canvas: CanvasItem, from: Vector2, to: Vector2) -> void:
	var colour: Color = Color("ff8a3d")
	var along: Vector2 = (to - from).normalized()
	canvas.draw_line(from, to, colour, 6.0, true)
	canvas.draw_line(to, to - along.rotated(0.6) * 13.0, colour, 6.0, true)
	canvas.draw_line(to, to - along.rotated(-0.6) * 13.0, colour, 6.0, true)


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


## The cross that answers "no" to the pal question.
func _draw_cancel(button: BaseButton) -> void:
	var pressed_now: bool = button.get_draw_mode() == BaseButton.DRAW_PRESSED
	var c: Vector2 = button.size / 2.0
	button.draw_circle(c + Vector2(0, 4), 46.0, Color(0, 0, 0, 0.15))
	if pressed_now:
		c += Vector2(0, 3)
	button.draw_circle(c, 46.0, Color("c9584f") if pressed_now else Color("e8574f"))
	button.draw_line(c + Vector2(-17, -17), c + Vector2(17, 17), Color.WHITE, 10.0, true)
	button.draw_line(c + Vector2(17, -17), c + Vector2(-17, 17), Color.WHITE, 10.0, true)


func _centred(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_panel.draw_string(font, at + Vector2(-width / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
