class_name TrustPanel
extends Control
## The trust encounter controls: a meter and three picture buttons.
## Shown while the player is next to an animal they are befriending.
## Tapping the world outside the panel walks away, which ends the encounter.

const REACTION_PAUSE: float = 0.9

var _animal: Animal
var _meter: TrustMeter
var _buttons: Array[ActionButton] = []
var _meter_tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	visible = false
	Events.encounter_started.connect(_on_encounter_started)
	Events.encounter_ended.connect(_on_encounter_ended)


func _build() -> void:
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.82)
	style.set_corner_radius_all(28)
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override(&"panel", style)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -24.0
	panel.offset_bottom = -24.0
	add_child(panel)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	panel.add_child(column)

	_meter = TrustMeter.new()
	column.add_child(_meter)

	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 16)
	column.add_child(row)

	for action: TrustEncounter.Action in [
		TrustEncounter.Action.WAIT, TrustEncounter.Action.TREAT, TrustEncounter.Action.HUM
	]:
		var button: ActionButton = ActionButton.new()
		button.action = action
		button.pressed.connect(_on_action_pressed.bind(button))
		row.add_child(button)
		_buttons.append(button)


func _on_encounter_started(animal: Animal) -> void:
	_animal = animal
	_meter.value = animal.trust_encounter.trust / TrustEncounter.MAX_TRUST
	_set_buttons_disabled(false)
	# If its last reaction was unsure (it may have bolted), keep the hint up.
	var encounter: TrustEncounter = animal.trust_encounter
	for button: ActionButton in _buttons:
		button.hinting = (
			encounter.last_reaction == TrustEncounter.Reaction.UNSURE
			and button.action == encounter.preferred
		)
	visible = true


func _on_encounter_ended(animal: Animal) -> void:
	if animal == _animal:
		_animal = null
		visible = false


func _on_action_pressed(button: ActionButton) -> void:
	if not is_instance_valid(_animal):
		return
	var encounter: TrustEncounter = _animal.trust_encounter
	var reaction: TrustEncounter.Reaction = _animal.apply_trust_action(button.action)
	if _animal == null:
		# It bolted: the encounter is over and the panel is already hidden.
		return
	if _meter_tween:
		_meter_tween.kill()
	_meter_tween = create_tween()
	_meter_tween.tween_property(_meter, "value", encounter.trust / TrustEncounter.MAX_TRUST, 0.35)
	# After an unsure reaction, point at the action this animal likes best.
	for other: ActionButton in _buttons:
		other.hinting = (
			reaction == TrustEncounter.Reaction.UNSURE and other.action == encounter.preferred
		)
	_set_buttons_disabled(true)
	if not encounter.is_full():
		get_tree().create_timer(REACTION_PAUSE).timeout.connect(_set_buttons_disabled.bind(false))


func _set_buttons_disabled(value: bool) -> void:
	for button: ActionButton in _buttons:
		button.disabled = value
		button.queue_redraw()
