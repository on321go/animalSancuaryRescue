class_name StorybookLook
extends CanvasLayer
## The storybook look, a trial (4 Dec 2026). One sheet over the world and
## under the HUD whose shader adds ink outlines, soft shading and paper grain
## to whatever is drawn beneath it. Shown only while GameState.look is
## "storybook"; hidden, it costs nothing. Removing this file, its shader and
## the two lines in main.gd removes the look.

const SHADER: Shader = preload("res://shaders/storybook.gdshader")

var _paint: ShaderMaterial


func _ready() -> void:
	var sheet: ColorRect = ColorRect.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	sheet.material = _paint
	add_child(sheet)
	Events.helpers_changed.connect(_show_if_chosen)
	_show_if_chosen()


func _show_if_chosen() -> void:
	visible = GameState.look == &"storybook"


func _process(_delta: float) -> void:
	if not visible:
		return
	var view: Viewport = get_viewport()
	var shown: Vector2 = view.get_visible_rect().size
	var to_world: Transform2D = view.get_canvas_transform().affine_inverse()
	_paint.set_shader_parameter(&"world_origin", to_world.origin)
	_paint.set_shader_parameter(&"world_span", to_world.basis_xform(shown))
	_paint.set_shader_parameter(&"unit", float(get_window().size.y) / maxf(1.0, shown.y))
	var light: Color = DayClock.light()
	_paint.set_shader_parameter(&"daylight", maxf(light.r, maxf(light.g, light.b)))
