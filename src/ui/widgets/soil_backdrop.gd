class_name SoilBackdrop
extends TextureRect
## Cut soil behind a screen, with the chambers of a nest in it when it is asked for. The
## shader paints into a texture once per size, so it costs nothing while the game runs.

const SHADER: Shader = preload("res://assets/shaders/nest_section.gdshader")
## The texture is smaller than the screen: soil has no fine lines.
const DETAIL: float = 0.66

var paint: ShaderMaterial = ShaderMaterial.new()

var _view: SubViewport
var _sheet: ColorRect


func _init() -> void:
	name = "Soil"
	paint.shader = SHADER
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view = SubViewport.new()
	_view.disable_3d = true
	_sheet = ColorRect.new()
	_sheet.material = paint
	_view.add_child(_sheet)
	add_child(_view)


func _ready() -> void:
	resized.connect(repaint)
	texture = _view.get_texture()
	repaint()


## Paints again, after the size or something in the picture has changed.
func repaint() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	paint.set_shader_parameter("area", size)
	_view.size = Vector2i(size * DETAIL)
	_sheet.size = Vector2(_view.size)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
