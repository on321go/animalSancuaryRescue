class_name BuildItemButton
extends BaseButton
## One thing in the build tray: its picture, its name and what it costs.
## Greyed when the shed cannot pay for it; ringed when it is the one picked.

var data: BuildableData
var picked: bool = false:
	set(value):
		picked = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(132, 132)
	focus_mode = Control.FOCUS_NONE
	# Lets a finger drag on a button scroll the tray it sits in.
	mouse_filter = Control.MOUSE_FILTER_PASS


func _process(_delta: float) -> void:
	if is_visible_in_tree() and data:
		modulate.a = 1.0 if BuildRules.can_afford(data.cost_materials, GameState.shed) else 0.45
		queue_redraw()


func _draw() -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color("fffaf0")
	box.set_corner_radius_all(22)
	box.border_color = Color("ffd23f") if picked else Color("e2c98f")
	box.set_border_width_all(6 if picked else 3)
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	BuildIcons.draw(self, data.id, Vector2(size.x / 2.0, 44.0 + BuildIcons.lift(data.id) * 0.8), 0.8)
	var font: Font = get_theme_default_font()
	var name_width: float = font.get_string_size(data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_string(font, Vector2((size.x - name_width) / 2.0, 92), data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("8a7a6c"))
	# The cost: a small picture and a number for each material.
	var count_of: int = data.cost_materials.size()
	var x: float = (size.x - count_of * 56.0) / 2.0
	for item: Variant in data.cost_materials:
		ItemIcons.draw(self, StringName(item), Vector2(x + 16, 112), 0.55)
		draw_string(font, Vector2(x + 32, 120), str(int(data.cost_materials[item])), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("5a4a42"))
		x += 56.0
