class_name TokenCounter
extends Control
## Heart Tokens, top left beside the settings button. Hidden until the first
## one is earned.

var _shown: int = 0
var _bump: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown = GameState.tokens
	Events.tokens_changed.connect(_on_tokens_changed)


func _on_tokens_changed(tokens: int) -> void:
	if tokens > _shown:
		_bump = 1.0
	_shown = tokens
	queue_redraw()


func _process(delta: float) -> void:
	if _bump > 0.0:
		_bump = maxf(0.0, _bump - delta * 2.5)
		queue_redraw()


func _draw() -> void:
	if _shown <= 0:
		return
	var font: Font = get_theme_default_font()
	var text: String = str(_shown)
	var font_size: int = 30
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pill: Rect2 = Rect2(100, 22, 66 + width, 48)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.88)
	style.set_corner_radius_all(24)
	draw_style_box(style, pill)
	TraitIcons.draw_token(self, pill.position + Vector2(26, 24), 1.0 + _bump * 0.35)
	draw_string(font, pill.position + Vector2(52, 35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("5a4a42"))
