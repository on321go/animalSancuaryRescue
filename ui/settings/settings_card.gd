class_name SettingsCard
extends Control
## Settings, opened from the gear button: how much help the player gets
## finding animals (the bush always shakes; paw prints and rings are two extra
## helpers that can be switched on for an easier game), and, under Controls,
## the joystick in place of tap to move.

const PANEL_SIZE: Vector2 = Vector2(760, 624)
const ROW_SIZE: Vector2 = Vector2(660, 92)
const TEST_SIZE: Vector2 = Vector2(150, 64)
const TEST_MUSHROOMS: int = 30
const TEST_POINTS: int = 5
const TEST_RAIN_SIZE: Vector2 = Vector2(88, 64)
const TEST_HALF_SIZE: Vector2 = Vector2(88, 30)
const ROWS: Array[Array] = [
	[&"", "The bush shakes", "Always on"],
	[&"tracks", "Paw prints", "Faint tracks that hint at the way"],
	[&"rings", "Rings", "White rings round a shaking bush"],
	[&"joystick", "Joystick", "A stick under your left thumb. Off: tap to move"],
]
## The joystick's row stands lower, under a heading of its own.
const CONTROLS_GAP: float = 58.0

var _panel: Control
var _time: float = 0.0
## The den a debug build's 'Dens' button goes to next.
var _den_next: StringName = &"bear"


func _ready() -> void:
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
	var back: IconButton = IconButton.new()
	back.icon = &"back"
	back.custom_minimum_size = Vector2(88, 88)
	back.size = Vector2(88, 88)
	back.position = Vector2(14, 10)
	back.pressed.connect(close)
	_panel.add_child(back)
	for i: int in ROWS.size():
		var row: BaseButton = BaseButton.new()
		row.focus_mode = Control.FOCUS_NONE
		row.position = Vector2((PANEL_SIZE.x - ROW_SIZE.x) / 2.0, 110.0 + i * (ROW_SIZE.y + 14.0))
		if ROWS[i][0] == &"joystick":
			row.position.y += CONTROLS_GAP
		row.size = ROW_SIZE
		row.disabled = ROWS[i][0] == &""
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE if row.disabled else Control.MOUSE_FILTER_STOP
		row.draw.connect(_draw_row.bind(row, i))
		row.pressed.connect(_toggle.bind(ROWS[i][0]))
		_panel.add_child(row)
	# For testing only, and only in a debug build (run from Godot or Xcode;
	# never in a build sent to the App Store): mushrooms without the picking.
	if OS.is_debug_build():
		var gift: BaseButton = BaseButton.new()
		gift.name = "TestMushrooms"
		gift.focus_mode = Control.FOCUS_NONE
		gift.size = TEST_SIZE
		gift.position = Vector2(PANEL_SIZE.x - TEST_SIZE.x - 24, 22)
		gift.draw.connect(_draw_test.bind(gift))
		gift.pressed.connect(_give_test_mushrooms)
		_panel.add_child(gift)
		# And rain, switched on or off at once.
		var rain: BaseButton = BaseButton.new()
		rain.name = "TestRain"
		rain.focus_mode = Control.FOCUS_NONE
		# Rain's and the storm's buttons share one place, one over the other.
		rain.size = TEST_HALF_SIZE
		rain.position = Vector2(108, 22)
		rain.draw.connect(_draw_test_rain.bind(rain))
		rain.pressed.connect(func() -> void: Weather.turn(not Weather.raining))
		_panel.add_child(rain)
		# And a storm: its warning, then the storm a minute on, whatever the
		# phase.
		var storm: BaseButton = BaseButton.new()
		storm.name = "TestStorm"
		storm.focus_mode = Control.FOCUS_NONE
		storm.size = TEST_HALF_SIZE
		storm.position = Vector2(108, 22 + TEST_HALF_SIZE.y + 4)
		storm.draw.connect(_draw_test_storm.bind(storm))
		storm.pressed.connect(func() -> void:
			close()
			Weather.call_storm()
		)
		_panel.add_child(storm)
		# And a bear: the warning, then the visit, whatever the phase.
		var bear: BaseButton = BaseButton.new()
		bear.name = "TestBear"
		bear.focus_mode = Control.FOCUS_NONE
		# The bear's and the wolf's buttons share one place, one over the other.
		bear.size = TEST_HALF_SIZE
		bear.position = Vector2(108 + TEST_RAIN_SIZE.x + 10, 22)
		bear.draw.connect(_draw_test_bear.bind(bear))
		bear.pressed.connect(func() -> void:
			close()
			GameState.call_bear()
		)
		_panel.add_child(bear)
		# And a wolf: the howl, then the visit, whatever the time of day. It
		# needs a coop, as a wolf always does.
		var wolf: BaseButton = BaseButton.new()
		wolf.name = "TestWolf"
		wolf.focus_mode = Control.FOCUS_NONE
		wolf.size = TEST_HALF_SIZE
		wolf.position = Vector2(108 + TEST_RAIN_SIZE.x + 10, 22 + TEST_HALF_SIZE.y + 4)
		wolf.draw.connect(_draw_test_wolf.bind(wolf))
		wolf.pressed.connect(func() -> void:
			close()
			GameState.call_wolf()
		)
		_panel.add_child(wolf)
		# And a pal: a healed animal kept at once, while a spot is free, so
		# the Call button can be tried without a rescue.
		var pal: BaseButton = BaseButton.new()
		pal.name = "TestPal"
		pal.focus_mode = Control.FOCUS_NONE
		pal.size = TEST_HALF_SIZE
		pal.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 2.0, 22)
		pal.draw.connect(_draw_test_pal.bind(pal))
		pal.pressed.connect(func() -> void:
			GameState.give_test_pal()
			pal.queue_redraw()
		)
		_panel.add_child(pal)
		# And the attack test: the bow, the power's button and three practice
		# dummies outside the sanctuary's gate. Not saved; off at each start.
		var attack: BaseButton = BaseButton.new()
		attack.name = "TestAttack"
		attack.focus_mode = Control.FOCUS_NONE
		attack.size = TEST_HALF_SIZE
		attack.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 2.0, 22 + TEST_HALF_SIZE.y + 4)
		attack.draw.connect(func() -> void: _draw_test_half(attack, "Attack: " + ("on" if AttackTest.on else "off"), Color("f6dcd2") if AttackTest.on else Color("f4e3c8")))
		attack.pressed.connect(func() -> void:
			AttackTest.on = not AttackTest.on
			attack.queue_redraw()
		)
		_panel.add_child(attack)
		# And the class, without a walk to the elder: none, Hunter, Mage, Warrior, round
		# and round. It sets the real value, which is saved with the game.
		var hunter: BaseButton = BaseButton.new()
		hunter.name = "TestClass"
		hunter.focus_mode = Control.FOCUS_NONE
		hunter.size = TEST_HALF_SIZE
		hunter.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 3.0, 22)
		hunter.draw.connect(func() -> void: _draw_test_half(hunter, "Class: " + ("none" if GameState.learned_class == &"" else GameState.class_title()), Color("f4e3c8") if GameState.learned_class == &"" else (Color("e6dcf6") if GameState.learned_class == PlayerAttack.MAGE else Color("f9d8b8") if GameState.learned_class == PlayerAttack.WARRIOR else Color("dfeed8"))))
		hunter.pressed.connect(func() -> void:
			var round_and_round: Array[StringName] = [&"", PlayerAttack.HUNTER, PlayerAttack.MAGE, PlayerAttack.WARRIOR]
			GameState.learned_class = round_and_round[(round_and_round.find(GameState.learned_class) + 1) % round_and_round.size()]
			hunter.queue_redraw()
		)
		_panel.add_child(hunter)
		# And every power of the class, whatever has been learned: the
		# elder's training and the levels are passed over. Not saved.
		var powers: BaseButton = BaseButton.new()
		powers.name = "TestPowers"
		powers.focus_mode = Control.FOCUS_NONE
		powers.size = TEST_HALF_SIZE
		powers.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 3.0, 22 + TEST_HALF_SIZE.y + 4)
		powers.draw.connect(func() -> void: _draw_test_half(powers, "Powers: " + ("all" if AttackTest.all_powers else "mine"), Color("f6dcd2") if AttackTest.all_powers else Color("f4e3c8")))
		powers.pressed.connect(func() -> void:
			AttackTest.all_powers = not AttackTest.all_powers
			powers.queue_redraw()
		)
		_panel.add_child(powers)
		# And points, five at a tap, by the way a visit turned away gives
		# them: a level reached is celebrated and brings its power. Saved,
		# as the class is.
		var more: BaseButton = BaseButton.new()
		more.name = "TestPoints"
		more.focus_mode = Control.FOCUS_NONE
		more.size = TEST_HALF_SIZE
		more.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 4.0 - 4.0, 22)
		more.draw.connect(func() -> void: _draw_test_half(more, "+5 points", Color("f4e3c8")))
		more.pressed.connect(func() -> void:
			close()
			GameState.add_points(TEST_POINTS)
		)
		_panel.add_child(more)
		# And the dens: the first tap marks the map as the elder does, later
		# taps put the player down near the Bear Cave, then near the Wolf Den.
		var dens: BaseButton = BaseButton.new()
		dens.name = "TestDens"
		dens.focus_mode = Control.FOCUS_NONE
		dens.size = TEST_HALF_SIZE
		dens.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 4.0 - 4.0, 22 + TEST_HALF_SIZE.y + 4)
		dens.draw.connect(func() -> void: _draw_test_half(dens, "Dens: " + ("mark" if not GameState.dens_marked else ("cave" if _den_next == &"bear" else "den")), Color("f4e3c8")))
		dens.pressed.connect(func() -> void:
			close()
			if not GameState.dens_marked:
				GameState.mark_dens()
				return
			var island: Island = get_tree().get_first_node_in_group(&"island") as Island
			if island:
				island.go_near_den(_den_next)
			_den_next = &"wolf" if _den_next == &"bear" else &"bear"
		)
		_panel.add_child(dens)
		# And the undead at the dens (Design Bible: 'Undead targets'): the
		# first tap troubles both dens (marking the map if need be), the next
		# clears them as defeating the last one does, the next brings the
		# undead back as two mornings do.
		var undead: BaseButton = BaseButton.new()
		undead.name = "TestUndead"
		undead.focus_mode = Control.FOCUS_NONE
		undead.size = TEST_HALF_SIZE
		undead.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 4.0 - 4.0, 22 + (TEST_HALF_SIZE.y + 4) * 2.0)
		undead.draw.connect(func() -> void: _draw_test_half(undead, "Undead: " + String(UNDEAD_WORDS[undead_next()]), Color("e6dcf0")))
		undead.pressed.connect(func() -> void:
			close()
			match undead_next():
				"trouble":
					GameState.mark_dens()
				"clear":
					for which: StringName in GameState.DEN_NAMES:
						GameState.clear_den(which)
				"back":
					for which: StringName in GameState.DEN_NAMES:
						GameState.den_cleared_on[which] = GameState.day - GameState.DEN_BACK_DAYS
		)
		_panel.add_child(undead)
		# And the dens as dungeons (Design Bible: 'The dens as dungeons'):
		# into the nearer den's entry room, on to its boss room, and out.
		# Under 'Straw'.
		var inside: BaseButton = BaseButton.new()
		inside.name = "TestInside"
		inside.focus_mode = Control.FOCUS_NONE
		inside.size = TEST_HALF_SIZE
		inside.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 3.0, 22 + (TEST_HALF_SIZE.y + 4) * 3.0)
		inside.draw.connect(func() -> void:
			var where: Island = get_tree().get_first_node_in_group(&"island") as Island
			var next: String = "in"
			if where != null and where.in_den():
				next = "out" if where.den_room.spot == DenRoom.BOSS else "boss"
			_draw_test_half(inside, "Inside: " + next, Color("e6dcf0")))
		inside.pressed.connect(func() -> void:
			close()
			var where: Island = get_tree().get_first_node_in_group(&"island") as Island
			if where != null:
				where.go_in_den()
		)
		_panel.add_child(inside)
		# And the undead's chain (Undead.chain): whether one that notices her
		# warns the ones near it. Under 'Undead'; not saved.
		var chain: BaseButton = BaseButton.new()
		chain.name = "TestChain"
		chain.focus_mode = Control.FOCUS_NONE
		chain.size = TEST_HALF_SIZE
		chain.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 4.0 - 4.0, 22 + (TEST_HALF_SIZE.y + 4) * 3.0)
		chain.draw.connect(func() -> void: _draw_test_half(chain, "Chain: " + ("on" if Undead.chain else "off"), Color("e6dcf0")))
		chain.pressed.connect(func() -> void:
			Undead.chain = not Undead.chain
			chain.queue_redraw()
		)
		_panel.add_child(chain)
		# And her pool of health (Design Bible: 'The health pool'): a swipe's
		# worth taken, then knocked out, then full again. Beside 'Undead'.
		var health: BaseButton = BaseButton.new()
		health.name = "TestHealth"
		health.focus_mode = Control.FOCUS_NONE
		health.size = TEST_HALF_SIZE
		health.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 5.0 - 4.0, 22 + (TEST_HALF_SIZE.y + 4) * 2.0)
		health.draw.connect(func() -> void: _draw_test_half(health, "Health: " + HEALTH_WORDS[_health_next], Color("dff0df")))
		health.pressed.connect(func() -> void:
			close()
			var who: Node = get_tree().get_first_node_in_group(&"player")
			var pool: PlayerHealth = who.get_node_or_null(^"Health") as PlayerHealth if who != null else null
			if pool == null:
				return
			pool._mercy = 0.0
			match HEALTH_WORDS[_health_next]:
				"hit":
					pool.hurt(HEALTH_HIT)
				"out":
					pool.hurt(pool.top())
				"full":
					pool.fill()
			_health_next = (_health_next + 1) % HEALTH_WORDS.size()
		)
		_panel.add_child(health)
		# And the training ground's straw fighting back (PracticeDummy.fights),
		# to try her health without a walk to the dens. Not saved.
		var dummies: BaseButton = BaseButton.new()
		dummies.name = "TestDummies"
		dummies.focus_mode = Control.FOCUS_NONE
		dummies.size = TEST_HALF_SIZE
		dummies.position = Vector2(108 + (TEST_RAIN_SIZE.x + 10) * 3.0, 22 + (TEST_HALF_SIZE.y + 4) * 2.0)
		dummies.draw.connect(func() -> void: _draw_test_half(dummies, "Straw: " + ("fights" if PracticeDummy.fights else "calm"), Color("f6dcd2") if PracticeDummy.fights else Color("f4e3c8")))
		dummies.pressed.connect(func() -> void:
			PracticeDummy.fights = not PracticeDummy.fights
			dummies.queue_redraw()
		)
		_panel.add_child(dummies)
	visible = false


## What a debug build's 'Health' button does next, in turn, and what its
## 'hit' takes.
const HEALTH_WORDS: Array[String] = ["hit", "out", "full"]
const HEALTH_HIT: int = 5
var _health_next: int = 0


## What the 'Undead' button reads for each thing it does next: short, to
## fit it.
const UNDEAD_WORDS: Dictionary[String, String] = {"trouble": "on", "clear": "off", "back": "back"}

## What a debug build's 'Undead' button does next.
static func undead_next() -> String:
	if not GameState.dens_marked:
		return "trouble"
	for which: StringName in GameState.DEN_NAMES:
		if GameState.den_troubled(which):
			return "clear"
	return "back"


func open() -> void:
	visible = true
	_set_player_input(false)


func close() -> void:
	visible = false
	_set_player_input(true)


func _toggle(helper: StringName) -> void:
	GameState.set_helper(helper, not GameState.helper_on(helper))


## Testing only: put mushrooms straight into the purse, as if picked.
func _give_test_mushrooms() -> void:
	GameState.give_test_mushrooms(TEST_MUSHROOMS)


func _draw_test(button: BaseButton) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("f4e3c8") if not button.button_pressed else Color("e8cfa6")
	style.set_corner_radius_all(18)
	button.draw_style_box(style, Rect2(Vector2.ZERO, TEST_SIZE))
	var font: Font = get_theme_default_font()
	button.draw_string(font, Vector2(0, 28), "Test: +%d" % TEST_MUSHROOMS, HORIZONTAL_ALIGNMENT_CENTER, TEST_SIZE.x, 18, Color("5a4a42"))
	button.draw_string(font, Vector2(0, 50), "mushrooms: %d" % GameState.mushrooms_owned(), HORIZONTAL_ALIGNMENT_CENTER, TEST_SIZE.x, 15, Color("8a7a6c"))


func _draw_test_bear(button: BaseButton) -> void:
	_draw_test_half(button, "Bear: " + ("about" if GameState.bear_about else "call"), Color("f6dcd2") if GameState.bear_about and not GameState.wolf_about else Color("f4e3c8"))


func _draw_test_wolf(button: BaseButton) -> void:
	var word: String = "about" if GameState.bear_about else ("no coop" if GameState.built_count(GameState.COOP) == 0 else "call")
	_draw_test_half(button, "Wolf: " + word, Color("dcdde8") if GameState.wolf_about else Color("f4e3c8"))


func _draw_test_pal(button: BaseButton) -> void:
	var free: int = GameState.pal_spots_free()
	_draw_test_half(button, "Pal: +1" if free > 0 else "Pals: full", Color("f4e3c8") if free > 0 else Color("e9e4d8"))


func _draw_test_half(button: BaseButton, words: String, fill: Color) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(12)
	button.draw_style_box(style, Rect2(Vector2.ZERO, TEST_HALF_SIZE))
	button.draw_string(get_theme_default_font(), Vector2(0, 21), words, HORIZONTAL_ALIGNMENT_CENTER, TEST_HALF_SIZE.x, 14, Color("5a4a42"))


func _draw_test_rain(button: BaseButton) -> void:
	_draw_test_half(button, "Rain: " + ("on" if Weather.raining else "off"), Color("dfe9f6") if Weather.raining else Color("f4e3c8"))


func _draw_test_storm(button: BaseButton) -> void:
	var word: String = "on" if Weather.storm else ("coming" if Weather.warn_left > 0.0 else "call")
	_draw_test_half(button, "Storm: " + word, Color("cfd2e4") if Weather.storm_near() else Color("f4e3c8"))


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_panel.position = ((size - PANEL_SIZE) / 2.0).round()
	_panel.queue_redraw()
	for child: Node in _panel.get_children():
		(child as Control).queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _draw_panel() -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.set_corner_radius_all(32)
	_panel.draw_style_box(style, Rect2(Vector2.ZERO, PANEL_SIZE))
	var font: Font = get_theme_default_font()
	var title: String = "Help finding animals"
	var width: float = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_panel.draw_string(font, Vector2((PANEL_SIZE.x - width) / 2.0, 68), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	_panel.draw_string(font, Vector2(0, 110.0 + 3 * (ROW_SIZE.y + 14.0) + 38.0), "Controls", HORIZONTAL_ALIGNMENT_CENTER, PANEL_SIZE.x, 34, Color("5a4a42"))


func _draw_row(row: BaseButton, index: int) -> void:
	var helper: StringName = ROWS[index][0]
	var always: bool = helper == &""
	var on: bool = always or GameState.helper_on(helper)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("f1f7e8") if on else Color("f4efe4")
	style.set_corner_radius_all(22)
	row.draw_style_box(style, Rect2(Vector2.ZERO, ROW_SIZE))
	# A picture of the helper: a bush, with whatever this row adds.
	var at: Vector2 = Vector2(58, 70)
	var shake: float = sin(_time * 30.0) * 2.5 if fmod(_time, 2.0) < 0.6 else 0.0
	if helper == &"joystick":
		# A small stick, pushed a little to one side.
		row.draw_arc(Vector2(58, 46), 30.0, 0.0, TAU, 32, Color("8a7a6c"), 5.0, true)
		row.draw_circle(Vector2(66, 40), 15.0, Color("8a7a6c"))
	elif index == 1:
		for i: int in 3:
			PawTrail.draw_print(row, SpeciesData.Footprint.PAW, Vector2(28.0 + i * 22.0, 58.0 - i * 11.0 + (i % 2) * 12.0), -0.45, 1.0, Color(0.36, 0.3, 0.2, 0.75), 1.25)
		row.draw_set_transform(Vector2.ZERO)
	else:
		var green: Color = Color("479a52")
		row.draw_set_transform(Vector2(shake, 0))
		row.draw_circle(at + Vector2(-11, -14), 15.0, green.darkened(0.08))
		row.draw_circle(at + Vector2(11, -14), 15.0, green.darkened(0.08))
		row.draw_circle(at + Vector2(0, -25), 18.0, green)
		row.draw_set_transform(Vector2.ZERO)
		if index == 2:
			var ring: float = fmod(_time, 1.4) / 1.4
			row.draw_arc(at + Vector2(0, -20), 24.0 + ring * 18.0, 0.0, TAU, 32, Color(0.45, 0.6, 0.75, 1.0 - ring), 3.0, true)
	var font: Font = get_theme_default_font()
	row.draw_string(font, Vector2(124, 42), ROWS[index][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("5a4a42"))
	row.draw_string(font, Vector2(124, 70), ROWS[index][2], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("8a7a6c"))
	if always:
		return
	# A switch: knob to the right and green when on.
	var track: Rect2 = Rect2(ROW_SIZE.x - 124, 26, 92, 42)
	var pill: StyleBoxFlat = StyleBoxFlat.new()
	pill.bg_color = Color("4fae5a") if on else Color("cfc6b6")
	pill.set_corner_radius_all(21)
	row.draw_style_box(pill, track)
	row.draw_circle(Vector2(track.end.x - 21 if on else track.position.x + 21, track.position.y + 21), 17.0, Color.WHITE)
