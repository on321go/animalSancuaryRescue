class_name TrustPanel
extends Control
## The trust encounter controls: a meter and three picture buttons.
## Shown while the player is next to an animal they are befriending.
## Tapping the world outside the panel walks away, which ends the encounter.
## The animal decides when the buttons can be used (Animal.can_act()).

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
	Events.trust_changed.connect(_on_trust_changed)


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


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(_animal):
		return
	for button: ActionButton in _buttons:
		button.cooldown = _animal.cooldown_ratio(button.action)
		var locked: bool = not _animal.can_use(button.action)
		if button.disabled != locked:
			button.disabled = locked
			button.queue_redraw()


func _on_encounter_started(animal: Animal) -> void:
	_animal = animal
	if _meter_tween:
		_meter_tween.kill()
	_meter.value = animal.trust_encounter.trust / TrustEncounter.MAX_TRUST
	_update_hint()
	visible = true


func _on_encounter_ended(animal: Animal) -> void:
	if animal == _animal:
		_animal = null
		visible = false


func _on_action_pressed(button: ActionButton) -> void:
	if is_instance_valid(_animal) and _animal.can_use(button.action):
		_animal.perform_action(button.action)


func _on_trust_changed(animal_uid: String, trust: float) -> void:
	if not is_instance_valid(_animal) or _animal.uid != animal_uid:
		return
	if _meter_tween:
		_meter_tween.kill()
	_meter_tween = create_tween()
	_meter_tween.tween_property(_meter, "value", trust / TrustEncounter.MAX_TRUST, 0.35)
	_update_hint()


## After an unsure reaction, ring the action this animal likes best.
func _update_hint() -> void:
	var encounter: TrustEncounter = _animal.trust_encounter
	for button: ActionButton in _buttons:
		button.hinting = (
			encounter.last_reaction == TrustEncounter.Reaction.UNSURE
			and button.action == encounter.preferred
		)
