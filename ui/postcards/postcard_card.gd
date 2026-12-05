class_name PostcardCard
extends Control
## Postcards from adopted pets, read one at a time from the mailbox. Each
## shows the pet with its new family outside their house, and a stamp worth
## a few Heart Tokens. A tap turns to the next one.

const CARD_SIZE: Vector2 = Vector2(820, 500)

var _card: Control
var _pet: Node2D
var _current: Dictionary = {}
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.1, 0.2, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_tap)
	add_child(dim)
	_card = Control.new()
	_card.size = CARD_SIZE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	add_child(_card)
	visible = false
	Events.mailbox_opened.connect(_open)


func _open() -> void:
	if GameState.mailbox.is_empty():
		return
	_set_player_input(false)
	visible = true
	_next()


## Take the next postcard out of the mailbox, or close if that was the last.
func _next() -> void:
	if is_instance_valid(_pet):
		_pet.queue_free()
	_pet = null
	if GameState.mailbox.is_empty():
		visible = false
		_set_player_input(true)
		return
	_current = GameState.mailbox.pop_front()
	_time = 0.0
	GameState.tokens += int(_current.tokens)
	var record: Dictionary = GameState.animals.get(_current.uid, {})
	if record.is_empty():
		return
	var species: SpeciesData = GameState.species_by_id(record.species_id)
	_pet = species.visual_scene.instantiate()
	_pet.position = Vector2(330, 392)
	_pet.scale = Vector2.ONE * species.visual_scale * 2.6
	_pet.call(&"set_species", species)
	GameState.dress(_pet, record)
	_pet.call(&"set_healing", 1.0)
	_pet.call(&"play", &"happy")
	_card.add_child(_pet)


func _on_tap(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	# A short pause first, so a double tap does not skip a card unread.
	if click and click.pressed and _time > 0.4:
		_next()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_card.position = ((size - CARD_SIZE) / 2.0).round()
	_card.queue_redraw()


func _set_player_input(enabled: bool) -> void:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player:
		player.input_enabled = enabled


func _draw_card() -> void:
	if _current.is_empty():
		return
	var adopter: AdopterData = GameState.adopter_by_id(_current.adopter_id)
	_card.draw_rect(Rect2(Vector2(6, 8), CARD_SIZE), Color(0, 0, 0, 0.18))
	_card.draw_rect(Rect2(Vector2.ZERO, CARD_SIZE), Color("fffaf0"))
	# The picture: sky, grass, their house, and the two of them out front.
	var picture: Rect2 = Rect2(24, 24, 500, CARD_SIZE.y - 48)
	_card.draw_rect(picture, Color("bfe6f5"))
	_card.draw_circle(picture.position + Vector2(410, 70), 34.0, Color("ffe27a"))
	for cloud: Vector2 in [Vector2(90, 70), Vector2(250, 110)]:
		for puff: float in [-22.0, 0.0, 22.0]:
			_card.draw_circle(picture.position + cloud + Vector2(puff, 0), 20.0, Color(1, 1, 1, 0.85))
	_card.draw_rect(Rect2(picture.position.x, picture.end.y - 150, picture.size.x, 150), Color("9ad37a"))
	var house: Rect2 = Rect2(picture.position + Vector2(40, 150), Vector2(230, 160))
	_card.draw_rect(house, adopter.house_color)
	_card.draw_colored_polygon(
		PackedVector2Array([
			house.position + Vector2(-16, 0), house.position + Vector2(house.size.x / 2.0, -80),
			house.position + Vector2(house.size.x + 16, 0),
		]),
		adopter.roof_color
	)
	_card.draw_rect(Rect2(house.position + Vector2(24, 40), Vector2(54, 46)), Color("fff4c2"))
	_card.draw_rect(Rect2(house.position + Vector2(140, 70), Vector2(50, 90)), Color("8a5a34"))
	_card.draw_rect(picture, Color("e2d6bd"), false, 3.0)
	Adopter.draw_person(_card, Vector2(430, 396), 2.3, adopter, _time, true)
	# Hearts drifting up between them.
	for i: int in 3:
		var rise: float = fposmod(_time * 0.5 + i / 3.0, 1.0)
		Emote.draw_heart(
			_card, Vector2(360 + i * 22 - 22, 300 - rise * 90.0), 20.0 * (1.0 - rise * 0.4),
			Color(1.0, 0.44, 0.56, 1.0 - rise)
		)
	# The back of a postcard down the right: a stamp and address lines.
	var mid: float = 548.0
	_card.draw_line(Vector2(mid, 40), Vector2(mid, CARD_SIZE.y - 40), Color("e2d6bd"), 2.0)
	var stamp: Rect2 = Rect2(CARD_SIZE.x - 170, 36, 132, 150)
	_card.draw_rect(stamp, Color("ffe9ef"))
	_card.draw_rect(stamp, Color("ff9db3"), false, 4.0)
	var pop: float = clampf(_time * 3.0, 0.0, 1.0)
	TraitIcons.draw_token(_card, stamp.position + Vector2(66, 56), 1.9 * pop)
	var font: Font = get_theme_default_font()
	var reward: String = "+%d" % int(_current.tokens)
	var width: float = font.get_string_size(reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_card.draw_string(font, stamp.position + Vector2(66 - width / 2.0, 136), reward, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("5a4a42"))
	for line: int in 4:
		_card.draw_line(
			Vector2(mid + 28, 250 + line * 46), Vector2(CARD_SIZE.x - 40 - (60 if line == 3 else 0), 250 + line * 46),
			Color("e2d6bd"), 3.0, true
		)
	Emote.draw_heart(_card, Vector2(CARD_SIZE.x - 70, CARD_SIZE.y - 62), 26.0, Color("ff6f8f"))
	# How many more are waiting.
	for i: int in GameState.mailbox.size():
		_card.draw_circle(Vector2(mid + 36 + i * 22, CARD_SIZE.y - 54), 7.0, Color("d9c9a8"))
