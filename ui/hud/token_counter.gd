class_name TokenCounter
extends Control
## Heart Tokens, top left after the hearts of her health, and the purse of
## mushrooms after them, then the settings' gear. Each is hidden until the first one is earned.

var _shown: int = 0
var _bump: float = 0.0
var _mushrooms: int = 0
var _purse_bump: float = 0.0
## The settings' gear, kept after the counts (main.gd), and where the counts
## start: after the hearts (HealthHearts).
var gear: Control
var _left: float = 100.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown = GameState.tokens
	Events.tokens_changed.connect(_on_tokens_changed)
	_mushrooms = GameState.purse
	Events.purse_changed.connect(_on_purse_changed)


func _on_purse_changed(mushrooms: int) -> void:
	if mushrooms > _mushrooms:
		_purse_bump = 1.0
	_mushrooms = mushrooms
	queue_redraw()


func _on_tokens_changed(tokens: int) -> void:
	if tokens > _shown:
		_bump = 1.0
	_shown = tokens
	queue_redraw()


func _process(delta: float) -> void:
	var left: float = HealthHearts.reach(GameState.max_health()) + 14.0
	if left != _left:
		_left = left
		queue_redraw()
	if _bump > 0.0:
		_bump = maxf(0.0, _bump - delta * 2.5)
		queue_redraw()
	if _purse_bump > 0.0:
		_purse_bump = maxf(0.0, _purse_bump - delta * 2.5)
		queue_redraw()


func _draw() -> void:
	var left: float = _left
	if _shown > 0:
		left = _draw_pill(left, str(_shown), false, _bump) + 10.0
	if _mushrooms > 0:
		left = _draw_pill(left, str(_mushrooms), true, _purse_bump) + 10.0
	# The gear comes after whatever is shown.
	if gear != null:
		gear.position = Vector2(left - 6.0, 6.0)


## One count in a white pill starting at `left`; returns where it ends.
func _draw_pill(left: float, text: String, mushroom: bool, bump: float) -> float:
	var font: Font = get_theme_default_font()
	var font_size: int = 30
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pill: Rect2 = Rect2(left, 22, 66 + width, 48)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.88)
	style.set_corner_radius_all(24)
	draw_style_box(style, pill)
	if mushroom:
		ItemIcons.draw(self, &"mushroom", pill.position + Vector2(26, 24), 0.62 + bump * 0.2)
	else:
		TraitIcons.draw_token(self, pill.position + Vector2(26, 24), 1.0 + bump * 0.35)
	draw_string(font, pill.position + Vector2(52, 35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("5a4a42"))
	return pill.end.x
