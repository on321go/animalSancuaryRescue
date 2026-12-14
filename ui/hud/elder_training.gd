class_name ElderTraining
extends Control
## The elder's training session and her words (Design Bible: 'The training
## and her words (step B)'). Learning a class at her card starts it. She
## speaks on a card at the bottom of the screen, her picture beside a line
## or two, and a tap goes on; while the player tries something a one-line
## prompt stands at the top. Three parts: Call at the stand-in animal (only
## with pals), the automatic attack, the class's first power (a tap, then an
## aimed one). Then what she has to tell, and the dens marked on the map
## (GameState.mark_dens).
##
## Outside her fence, or while a bear or a wolf is about or a storm is near,
## the session waits: the prompt is put away, and back inside it goes on
## from the step that was left. The steps done are kept while the game is
## open and are not saved; what is saved is that it was finished
## (GameState.trained), by the whole session or by 'Not now', which still
## plays what she has to tell.

enum Kind { SAY, CALL, AUTO, TAP, AIM, MARK }

const PANEL_HEIGHT: float = 176.0
const PANEL_WIDTH: float = 940.0
const PANEL_UP: float = 22.0
const TEXT_SIZE: int = 24
const PROMPT_TOP: float = 82.0
const PROMPT_HEIGHT: float = 52.0
## Shots of the automatic attack that count as having tried it.
const AUTO_SHOTS: int = 3
## A moment between something tried and her next card, to see it land.
const AFTER_TRY: float = 0.9
const OFFER: String = "You know your class already. Shall I show you how it is done?"
## Her offer when a power has come with a level (Design Bible: 'Powers by
## level and the level points (step C)'), and what she says of each.
const POWER_OFFER: String = "A new power has come to you. Shall I show you?"
const POWER_WORDS: Dictionary[StringName, String] = {
	&"trap": "Throw your Shock trap where a big animal will walk. It holds it still for a moment and gives it a start. It is never hurt.",
	&"dog": "A dog has come to stay at your side. Tap its button and it runs at a big animal and barks it back. It never bites.",
	&"wind": "Wind blows a big animal back the way it came. It lands on its feet.",
	&"blink": "Blink takes you a few steps away in a wink. Use it when something is too close.",
	&"stomp": "Stomp shakes the ground around you. A big animal close by stops still for a moment. It is never hurt.",
	&"sweep": "Sweep spins you right round. Near a big animal your sword stays at your hip, and the rush of air makes it hop back.",
}
const POWER_PROMPTS: Dictionary[StringName, String] = {
	&"trap": "Tap the Shock trap", &"dog": "Tap your dog", &"wind": "Tap Wind", &"blink": "Tap Blink",
	&"stomp": "Tap Stomp", &"sweep": "Tap Sweep",
}
## The powers that are round her, with nothing to aim: held, the button
## shows how far one reaches.
const ROUND_POWERS: Array[StringName] = [&"stomp", &"sweep"]
## Her words for each class's weapon and first power (Design Bible: 'The
## training and her words (step B)', 'The Warrior on the test ground'):
## the weapon, where to stand, its prompt, what it is for, the first power,
## its prompt, and what that power does to a big animal.
const CLASS_WORDS: Dictionary[StringName, Array] = {
	&"hunter": [
		"Now your bow. It looses by itself when a straw dummy is near. Go and stand by one.",
		"Stand near a straw dummy",
		"Good. Your bow is for straw, and for evil things. Never for an animal.",
		"Last, your Whistling arrow. Tap its button and it flies to what is nearest.",
		"Tap the Whistling arrow",
		"A whistle like that startles a big animal and it backs away. It lands beside it, never on it.",
	],
	&"mage": [
		"Now your staff. It casts by itself when a straw dummy is near. Go and stand by one.",
		"Stand near a straw dummy",
		"Good. Your staff is for straw, and for evil things. Never for an animal.",
		"Last, Ice. Tap its button and it flies to what is nearest.",
		"Tap Ice",
		"Ice holds a big animal still for a moment. Then it melts, and the animal is fine.",
	],
	&"warrior": [
		"Now your sword. It swings by itself when a straw dummy is close. Go and stand right by one.",
		"Stand right next to a straw dummy",
		"Good. Your sword is for straw, and for evil things. Never for an animal.",
		"Last, Charge. Tap its button and you rush at what is nearest.",
		"Tap Charge",
		"A rush like that makes a big animal back away. You stop short of it, always.",
	],
}
const GO_IN: String = "Go into the training ground"

## True while a session has begun and is not finished: her mark is put away
## while it runs (Elder), and her card is the class card again (ClassCard).
static var begun: bool = false
## True while the session is waiting for the player to come back.
static var waiting: bool = false

## The steps of the session that is running: [Kind, words, anywhere], and
## for a TAP or an AIM of a power that is not the first, that power.
var steps: Array[Array] = []
var at: int = 0
## True while a card of hers is up, and while the offer is.
var showing: bool = false
var offering: bool = false
## The prompt standing at the top, or "".
var prompt: String = ""
var train_button: BaseButton
var skip_button: BaseButton

var _time: float = 0.0
## The session ends by marking the save trained.
var _marks_trained: bool = false
var _entered: bool = false
var _pause: float = 0.0
var _from: int = -1
var _from_attack: PlayerAttack
var _for_class: StringName = &""
## The powers that came with a level and are in the session running: its
## end marks them shown (GameState.powers_shown).
var _shows: Array[StringName] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	train_button = _offer_button("Train", "OfferTrain")
	train_button.pressed.connect(func() -> void:
		var power: bool = owes_power()
		_end_offer()
		if power:
			start_powers(true)
		else:
			start(true, true, true)
	)
	skip_button = _offer_button("Not now", "OfferNotNow")
	skip_button.pressed.connect(func() -> void:
		var power: bool = owes_power()
		_end_offer()
		if power:
			start_powers(false)
		else:
			start(false, true, true)
	)
	Events.class_learned.connect(_on_class_learned)
	Events.elder_visited.connect(_on_elder_visited)
	Events.training_asked.connect(func() -> void: start(true, false, false))
	Events.morning_started.connect(func(_day: int) -> void: _put_away())
	begun = false
	waiting = false


func _exit_tree() -> void:
	begun = false
	waiting = false


func _offer_button(words: String, called: String) -> BaseButton:
	var made: BaseButton = BaseButton.new()
	made.name = called
	made.focus_mode = Control.FOCUS_NONE
	made.size = Vector2(170, 54)
	made.visible = false
	made.draw.connect(func() -> void:
		var face: StyleBoxFlat = StyleBoxFlat.new()
		face.bg_color = Color("f6c945") if called == "OfferTrain" else Color("f4e3c8")
		face.border_color = Color("e2c98f")
		face.set_border_width_all(3)
		face.set_corner_radius_all(18)
		made.draw_style_box(face, Rect2(Vector2.ZERO, made.size))
		var font: Font = get_theme_default_font()
		var across: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		made.draw_string(font, Vector2((made.size.x - across) / 2.0, 35), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("5a4a42"))
	)
	add_child(made)
	return made


## True when a tap on her should open the offer and not her class card: a
## class learned, never trained, and no session begun.
static func takes_visit() -> bool:
	return (GameState.learned_class != &"" and not GameState.trained and not begun) or owes_power()


## A power has come with a level and she has not shown it: her mark is back,
## and a tap on her brings her offer of it.
static func owes_power() -> bool:
	return GameState.learned_class != &"" and GameState.trained and not begun and not GameState.powers_to_show().is_empty()


## The cards and prompts for a power that came with a level: what she says
## of it, and with `practice` a tap and an aim to try.
static func power_steps(power: StringName, practice: bool, grown: bool) -> Array[Array]:
	var made: Array[Array] = []
	made.append([Kind.SAY, ("You have grown. " if grown else "") + String(POWER_WORDS[power]), grown])
	if practice:
		made.append([Kind.TAP, POWER_PROMPTS[power], false, power])
		if power == PlayerAttack.DOG:
			# The drag is the way the animal is to be driven.
			made.append([Kind.SAY, "Now hold the button, drag the way you want the animal to go, and let go.", false])
			made.append([Kind.AIM, "Hold, drag the way you want it to go, let go", false, power])
		elif ROUND_POWERS.has(power):
			made.append([Kind.SAY, "Now hold the button to see how far it reaches. Slide off it and let go.", false])
			made.append([Kind.AIM, "Hold, slide off, let go", false, power])
		else:
			made.append([Kind.SAY, "Now hold the button, drag to aim, and let go.", false])
			made.append([Kind.AIM, "Hold, aim, let go", false, power])
	return made


## The first power of the class learned.
static func first_power() -> StringName:
	if GameState.CLASS_POWERS.has(GameState.learned_class):
		return (GameState.CLASS_POWERS[GameState.learned_class] as Array)[0]
	return PlayerAttack.ARROW


## The steps of a session. `practice`: the parts to try. `call`: Call among
## them (with pals). `story`: what she has to tell, and the dens' mark.
static func session(practice: bool, call: bool, story: bool, opening: bool) -> Array[Array]:
	var words: Array = CLASS_WORDS.get(GameState.learned_class, CLASS_WORDS[PlayerAttack.HUNTER])
	var pals: bool = not GameState.pals().is_empty()
	var made: Array[Array] = []
	if practice:
		if opening:
			made.append([Kind.SAY, "A %s! Good. Come into my training ground and I will show you how it is done." % (GameState.class_title() if GameState.learned_class != &"" else "Hunter"), true])
		if call and pals:
			made.append([Kind.SAY, "First, your pals. See the animal at the far end? It is only pretend. Walk up to it and press Call.", true])
			made.append([Kind.CALL, "Walk up to the pretend animal and press Call", false])
			made.append([Kind.SAY, "See them run in and make a racket? A noise like that sends a bear or a wolf home. Nobody is hurt.", false])
		made.append([Kind.SAY, words[0], true])
		made.append([Kind.AUTO, words[1], false])
		made.append([Kind.SAY, words[2], false])
		made.append([Kind.SAY, words[3], false])
		made.append([Kind.TAP, words[4], false])
		made.append([Kind.SAY, "Now hold the button, drag to aim, and let go.", false])
		made.append([Kind.AIM, "Hold, aim, let go", false])
		made.append([Kind.SAY, words[5], false])
		# The powers her level has brought, each tried the same way.
		for power: StringName in GameState.level_powers():
			made.append_array(power_steps(power, true, false))
		if call and not pals:
			made.append([Kind.SAY, "When you have a pal of your own, come back and I will show you Call.", false])
	if story:
		made.append([Kind.SAY, "Now listen. There have been strange attacks in the forest, and the animals are scared.", true])
		made.append([Kind.SAY, "Your powers are never to hurt an animal. They only scare the big ones away.", true])
		made.append([Kind.SAY, "But if you meet something evil, use them. Protect yourself, the animals and the town.", true])
		made.append([Kind.MARK, "", true])
		made.append([Kind.SAY, "Something is not right in Kind Woods. I have marked your map where the wolves and the bears live. Go and look when you are ready.", true])
		if practice:
			made.append([Kind.SAY, "More powers will come as you grow. Come back and practise any time.", true])
	return made


## Begin a session. `practice`: with the parts to try (else only what she
## has to tell). `story`: with what she has to tell. `marks`: its end marks
## the save trained.
func start(practice: bool, story: bool, marks: bool, call: bool = true, opening: bool = true) -> void:
	_put_away()
	steps = session(practice, call, story, opening and marks)
	at = 0
	_marks_trained = marks
	_entered = false
	_pause = 0.0
	_from = -1
	_for_class = GameState.learned_class
	_shows = GameState.level_powers() if practice else ([] as Array[StringName])
	begun = not steps.is_empty()


## Begin with the powers that have come with a level and she has not shown:
## her words on each, and with `practice` each tried. Its end marks them
## shown, practised or not.
func start_powers(practice: bool) -> void:
	_put_away()
	_shows = GameState.powers_to_show()
	steps = []
	for i: int in _shows.size():
		steps.append_array(power_steps(_shows[i], practice, i == 0))
	if practice:
		steps.append([Kind.SAY, "Good. Come back and practise any time.", false])
	at = 0
	_marks_trained = false
	_entered = false
	_pause = 0.0
	_from = -1
	_for_class = GameState.learned_class
	begun = not steps.is_empty()


func _on_class_learned(_which: StringName) -> void:
	if GameState.trained:
		# A change of class: the attack and the power of the new one.
		start(true, false, false, false, false)
	else:
		start(true, true, true)


func _on_elder_visited() -> void:
	if not takes_visit() or showing:
		return
	offering = true
	showing = true
	train_button.visible = true
	skip_button.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_set_player_input(false)
	queue_redraw()


func _end_offer() -> void:
	offering = false
	showing = false
	train_button.visible = false
	skip_button.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_player_input(true)


## A card of hers that is up is put away, the session kept.
func _put_away() -> void:
	if offering:
		_end_offer()
	if showing:
		showing = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_player_input(true)
	prompt = ""
	queue_redraw()


func _finish() -> void:
	steps = []
	at = 0
	begun = false
	waiting = false
	prompt = ""
	if _marks_trained:
		GameState.finish_training()
	GameState.mark_powers_shown(_shows)
	_shows = []
	queue_redraw()


func panel_rect() -> Rect2:
	var width: float = minf(PANEL_WIDTH, size.x - 48.0)
	return Rect2(roundf((size.x - width) / 2.0), size.y - PANEL_HEIGHT - PANEL_UP, width, PANEL_HEIGHT)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if showing and not offering and click and click.pressed:
		accept_event()
		next()


## The card up is put away and the session goes on.
func next() -> void:
	if not showing or offering:
		return
	showing = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_player_input(true)
	at += 1
	_from = -1
	_pause = 0.0
	queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _warning_up() -> bool:
	for sibling: Node in get_parent().get_children():
		var warning: BearWarning = sibling as BearWarning
		if warning and warning.showing:
			return true
	return false


func _attack(player: Player) -> PlayerAttack:
	return player.get_node_or_null(^"Attack") as PlayerAttack if player else null


## The power the step at hand has the player try.
func _step_power() -> StringName:
	return steps[at][3] if at < steps.size() and steps[at].size() > 3 else first_power()


## How many times the thing the step asks for has been done, ever.
func _count(kind: Kind, attack: PlayerAttack) -> int:
	match kind:
		Kind.CALL:
			return Pal.noises
		Kind.AUTO:
			return attack.auto_shots if attack else 0
		Kind.TAP:
			return int(attack.taps.get(_step_power(), 0)) if attack else 0
		Kind.AIM:
			return int(attack.aims.get(_step_power(), 0)) if attack else 0
	return 0


func _process(delta: float) -> void:
	_time += delta
	if offering:
		var panel: Rect2 = panel_rect()
		train_button.position = panel.position + Vector2(panel.size.x - 378.0, panel.size.y - 70.0)
		skip_button.position = panel.position + Vector2(panel.size.x - 194.0, panel.size.y - 70.0)
		queue_redraw()
		return
	if showing:
		if GameState.bear_about or Weather.storm_near():
			# A warning has come up over her: her card waits its turn, and the
			# player is left as the warning holds her.
			showing = false
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not _warning_up():
				_set_player_input(true)
		queue_redraw()
		return
	if steps.is_empty():
		return
	# The class was taken away, or changed behind her back (the debug button).
	if GameState.learned_class != _for_class:
		steps = []
		begun = false
		waiting = false
		prompt = ""
		queue_redraw()
		return
	if at >= steps.size():
		_finish()
		return
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	var island: Island = get_tree().get_first_node_in_group(&"island") as Island
	var inside: bool = player != null and AttackTest.at_ground(island, player.position)
	_entered = _entered or inside
	var danger: bool = GameState.bear_about or Weather.storm_near()
	var free: bool = player != null and island != null and player.input_enabled and not player.is_driving() and not island.indoors() and not danger
	var step: Array = steps[at]
	var kind: Kind = step[0]
	var was: String = prompt
	prompt = ""
	waiting = false
	if kind == Kind.MARK:
		GameState.mark_dens()
		at += 1
		return
	if kind == Kind.SAY:
		if free and (inside or step[2] or not _entered):
			_pause += delta
			var after_try: bool = at > 0 and steps[at - 1][0] != Kind.SAY and steps[at - 1][0] != Kind.MARK
			if _pause >= (AFTER_TRY if after_try else 0.0):
				showing = true
				mouse_filter = Control.MOUSE_FILTER_STOP
				_set_player_input(false)
		else:
			waiting = _entered
			_pause = 0.0
	else:
		# Something to try: only inside her fence, with nothing else going on.
		if kind == Kind.CALL and GameState.pals().is_empty():
			at += 2
			return
		if not free or not inside:
			waiting = _entered or danger
			prompt = GO_IN if not _entered and free else ""
			_from = -1
		else:
			prompt = step[1]
			var attack: PlayerAttack = _attack(player)
			var count: int = _count(kind, attack)
			if _from < 0 or attack != _from_attack:
				_from = count
				_from_attack = attack
			if count - _from >= (AUTO_SHOTS if kind == Kind.AUTO else 1):
				at += 1
				_from = -1
				_pause = 0.0
				prompt = ""
	if prompt != was or showing:
		queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	if prompt != "" and not showing:
		var across: float = font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
		var pill: Rect2 = Rect2(roundf((size.x - across) / 2.0 - 28.0), PROMPT_TOP, roundf(across + 56.0), PROMPT_HEIGHT)
		var back: StyleBoxFlat = StyleBoxFlat.new()
		back.bg_color = Color("fffaf0", 0.96)
		back.border_color = Color("f6c945")
		back.set_border_width_all(4)
		back.set_corner_radius_all(26)
		draw_style_box(back, pill)
		draw_string(font, pill.position + Vector2(28.0, 35.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, Color("5a4a42"))
	if not showing:
		return
	var panel: Rect2 = panel_rect()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0")
	style.border_color = Color("e2c98f")
	style.set_border_width_all(4)
	style.set_corner_radius_all(28)
	draw_style_box(style, panel)
	# Her picture, from the waist up, in a frame of its own.
	var frame: Rect2 = Rect2(panel.position + Vector2(20, 20), Vector2(136, PANEL_HEIGHT - 40.0))
	var behind: StyleBoxFlat = StyleBoxFlat.new()
	behind.bg_color = Color("dfeed8")
	behind.border_color = Color("7fb069")
	behind.set_border_width_all(3)
	behind.set_corner_radius_all(18)
	draw_style_box(behind, frame)
	Adopter.draw_picture(self, frame.position + Vector2(frame.size.x / 2.0, frame.size.y - 6.0), 2.0, Elder.WHO, _time, true)
	var words: String = (POWER_OFFER if owes_power() else OFFER) if offering else String(steps[at][1])
	var left: float = 176.0
	draw_string(font, panel.position + Vector2(left, 40.0), "The elder", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("8a7a6c"))
	draw_multiline_string(font, panel.position + Vector2(left, 74.0), words, HORIZONTAL_ALIGNMENT_LEFT, panel.size.x - left - 30.0, TEXT_SIZE, 3, Color("5a4a42"))
	if not offering:
		# A small mark that bobs: tap to go on.
		var tip: Vector2 = panel.position + Vector2(panel.size.x - 40.0, panel.size.y - 30.0 + roundf(sin(_time * 4.0) * 3.0))
		draw_primitive(PackedVector2Array([tip + Vector2(-10, -7), tip + Vector2(10, -7), tip + Vector2(0, 7)]), PackedColorArray([Color("f6c945"), Color("f6c945"), Color("f6c945")]), PackedVector2Array())
