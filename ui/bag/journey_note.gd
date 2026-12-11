class_name JourneyNote
extends Control
## A small note at the top of the screen when one of phase 1's checklist is
## ticked: a green tick and what was done. It takes no taps and goes by
## itself. Two ticked together show one after the other.

const SHOWN: float = 3.5
const FADE: float = 0.35
const HEIGHT: float = 56.0
const TOP: float = 16.0

## What the note up now says, or "" with none up.
var text: String = ""
## The note up now is a warning (its words came with a '!' in front): it has
## an exclamation mark where the tick would be.
var alert: bool = false
var _left: float = 0.0
var _next: Array[String] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.list_ticked.connect(func(item: StringName) -> void:
		_next.append(GameState.CHECKLIST_LABELS[item])
	)
	Events.journey_noted.connect(func(words: String) -> void: _next.append(words))


## Where the note is drawn while one is up.
func note_rect() -> Rect2:
	var font: Font = get_theme_default_font()
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 84.0
	return Rect2(((size.x - width) / 2.0), TOP, width, HEIGHT).abs()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			text = ""
		queue_redraw()
	elif not _next.is_empty():
		text = _next.pop_front()
		alert = text.begins_with("!")
		text = text.trim_prefix("!")
		_left = SHOWN
		queue_redraw()


func _draw() -> void:
	if text == "":
		return
	var seen: float = clampf(minf(_left, SHOWN - _left) / FADE, 0.0, 1.0)
	var box: Rect2 = note_rect()
	box.position = box.position.round()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fffaf0", seen)
	style.border_color = Color("e2c98f", seen)
	style.set_border_width_all(3)
	style.set_corner_radius_all(28)
	draw_style_box(style, box)
	if seen < 1.0:
		return
	var mark: Vector2 = box.position + Vector2(32, HEIGHT / 2.0)
	if alert:
		draw_circle(mark, 15.0, Color("8a5a34"))
		draw_rect(Rect2(mark + Vector2(-2.5, -9.0), Vector2(5.0, 11.0)), Color("fffaf0"))
		draw_rect(Rect2(mark + Vector2(-2.5, 5.0), Vector2(5.0, 5.0)), Color("fffaf0"))
	else:
		TraitIcons.draw_tick(self, mark, 1.2)
	draw_string(get_theme_default_font(), box.position + Vector2(58, HEIGHT / 2.0 + 9.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("5a4a42"))
