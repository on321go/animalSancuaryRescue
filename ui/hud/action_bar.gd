class_name ActionBar
extends Control
## The things the player can do for a wild animal, always on screen while on
## foot: sit quietly, put down a carrot, hum, and offer a foraged berry.
## The player decides what is usable (Player.can_use()); this only draws it.
## While a bear is about, three buttons take their place wherever the player
## stands outdoors: Bang (the shovel), Carrot (thrown the bear's way) and
## Call (the pals charge it in turn).

var _buttons: Array[ActionButton] = []
var _row: HBoxContainer
var _bear_row: HBoxContainer
## The bear buttons, for whoever needs to find them: Bang, Carrot, then Call.
var bang_button: ActionButton
var throw_button: ActionButton
var call_button: ActionButton


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 14)
	_row.anchor_left = 0.5
	_row.anchor_right = 0.5
	_row.anchor_top = 1.0
	_row.anchor_bottom = 1.0
	_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_row.offset_top = -18.0
	_row.offset_bottom = -18.0
	add_child(_row)
	for action: TrustEncounter.Action in [
		TrustEncounter.Action.WAIT,
		TrustEncounter.Action.TREAT,
		TrustEncounter.Action.HUM,
		TrustEncounter.Action.BERRY,
	]:
		var button: ActionButton = ActionButton.new()
		button.custom_minimum_size = Vector2(108, 108)
		button.action = action
		button.pressed.connect(_on_pressed.bind(button))
		_row.add_child(button)
		_buttons.append(button)
	_bear_row = _row.duplicate(0) as HBoxContainer
	for child: Node in _bear_row.get_children():
		child.free()
	add_child(_bear_row)
	bang_button = ActionButton.new()
	bang_button.icon = &"bang"
	throw_button = ActionButton.new()
	throw_button.action = TrustEncounter.Action.TREAT
	call_button = ActionButton.new()
	call_button.icon = &"call"
	for button: ActionButton in [bang_button, throw_button, call_button]:
		button.custom_minimum_size = Vector2(108, 108)
		_bear_row.add_child(button)
	bang_button.pressed.connect(_on_bear_pressed.bind(true))
	throw_button.pressed.connect(_on_bear_pressed.bind(false))
	call_button.pressed.connect(_on_call_pressed)
	_bear_row.visible = false


func _process(_delta: float) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	_bear_row.visible = player != null and player.input_enabled and (player.bear() != null or player.wolf_time())
	if _bear_row.visible:
		_show_bear_row(player)
	_row.visible = (
		player != null
		and player.input_enabled
		and not player.is_driving()
		and player.actions_allowed()
		and not _bear_row.visible
	)
	if not _row.visible:
		return
	var animal: Animal = player.target_animal()
	for button: ActionButton in _buttons:
		button.cooldown = player.cooldown_ratio(button.action)
		if button.action == TrustEncounter.Action.BERRY:
			button.count = GameState.berries
		elif button.action == TrustEncounter.Action.TREAT:
			# Counted once the farm is open; amber when down to the last few.
			button.count = GameState.carrots
			button.low = GameState.carrots <= GameState.CARROTS_FLOOR
		var locked: bool = not player.can_use(button.action)
		if button.disabled != locked:
			button.disabled = locked
			button.queue_redraw()
		# Faded when it cannot be used: on cooldown, or no animal close enough.
		button.modulate.a = 0.5 if locked else 1.0
		# After an unsure reaction, ring the action that animal likes best.
		button.hinting = (
			animal != null
			and animal.trust_encounter.last_reaction == TrustEncounter.Reaction.UNSURE
			and button.action == animal.trust_encounter.preferred
		)


func _show_bear_row(player: Player) -> void:
	bang_button.cooldown = player.bear_cooldown_ratio(Player.BANG)
	throw_button.cooldown = player.bear_cooldown_ratio(Player.THROW)
	throw_button.count = GameState.carrots
	throw_button.low = GameState.carrots <= GameState.CARROTS_FLOOR
	# A wolf takes no carrots: the second button lays an egg down for it.
	var wolf: bool = GameState.wolf_about
	if (throw_button.icon == &"lure") != wolf:
		throw_button.icon = &"lure" if wolf else &""
	if wolf:
		throw_button.count = GameState.eggs
		throw_button.low = false
	# Call: its badge counts the player's pals, grey with none.
	call_button.cooldown = player.bear_cooldown_ratio(Player.CALL)
	call_button.count = GameState.pals().size()
	for pair: Array in [[bang_button, player.can_bang()], [throw_button, player.can_lay() if wolf else player.can_throw()], [call_button, player.can_call()]]:
		var button: ActionButton = pair[0]
		var locked: bool = not pair[1]
		if button.disabled != locked:
			button.disabled = locked
			button.queue_redraw()
		button.modulate.a = 0.5 if locked else 1.0
	# Ring Bang while the bear is close enough to hear it.
	bang_button.hinting = GameState.has_shovel and player.bear() != null and player.bear().in_reach(player.position)


func _on_bear_pressed(bang: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	if bang and player.can_bang():
		player.bang()
	elif not bang and GameState.wolf_about:
		if player.can_lay():
			player.lay_lure()
	elif not bang and player.can_throw():
		player.throw_carrot()


func _on_call_pressed() -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player and player.can_call():
		player.call_pals()


func _on_pressed(button: ActionButton) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player and player.can_use(button.action):
		player.perform_action(button.action)
