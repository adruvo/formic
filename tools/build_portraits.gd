extends SceneTree
## Renders the faces of the story into assets/portraits: the old scout in three moods, the
## queen and the red queen. All of them come out of tools/portrait.gdshader.
## Needs a real window (it renders): tools\build_portraits.cmd

const SHADER: String = "res://tools/portrait.gdshader"
const OUT: String = "res://assets/portraits"
const SIZE: int = 512
const RED: Color = Color(1.0, 0.52, 0.34)
## File name and the numbers of the shader that differ from its own.
const FACES: Dictionary[String, Dictionary] = {
	"scout_calm": {"who": 0, "mood": 0.0, "turn": Vector2(0.42, -0.06)},
	"scout_alert": {"who": 0, "mood": 0.75, "turn": Vector2(0.30, 0.10)},
	"scout_low": {"who": 0, "mood": -0.75, "turn": Vector2(0.52, -0.24)},
	"queen": {"who": 1, "mood": 0.35, "turn": Vector2(-0.40, 0.06)},
	"red_queen": {"who": 2, "mood": 0.55, "turn": Vector2(-0.30, 0.02)},
}

var _frame: int = 0
var _views: Dictionary[String, SubViewport] = {}


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 1:
		var only: PackedStringArray = OS.get_cmdline_user_args()
		for face: String in FACES:
			if only.is_empty() or only.has(face):
				_views[face] = _view(FACES[face], face == "red_queen")
	if _frame < 6:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for face: String in _views:
		var image: Image = _views[face].get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		image.save_webp("%s/%s.webp" % [OUT, face], true, 0.92)
	print("%d portraits written to %s" % [_views.size(), OUT])
	return true


func _view(numbers: Dictionary, red: bool) -> SubViewport:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(SIZE, SIZE)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load(SHADER)
	for key: String in numbers:
		material.set_shader_parameter(key, numbers[key])
	if red:
		material.set_shader_parameter("key_color", RED)
		material.set_shader_parameter("back_color", Color(0.16, 0.022, 0.010))
	var rect: ColorRect = ColorRect.new()
	rect.size = Vector2(SIZE, SIZE)
	rect.material = material
	viewport.add_child(rect)
	return viewport
