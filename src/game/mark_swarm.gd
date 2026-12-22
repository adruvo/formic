class_name MarkSwarm
extends SwarmMesh
## The small marks a busy colony makes by the dozen: crumbs brought home and picked up, ants
## that hatch or die. One draw call, and nothing is sent while they grow and fade.

enum Style { RING, CRUMB, STAIN }

const SHADER: Shader = preload("res://assets/shaders/mark.gdshader")
const ROOM: int = 96
const SECONDS: float = 0.6
## The graphics card keeps birth times as half floats, which are only fine while small.
const WRAP_SECONDS: float = 30.0
## Half the quad in cells, the widest ring must fit.
const REACH: float = 5.7

var _material: ShaderMaterial = SwarmMesh.shader_material(SHADER)
var _next: int = 0
var _time: float = 0.0


func _init() -> void:
	setup(_material, REACH * 2.0)
	_material.set_shader_parameter("life", SECONDS)
	_material.set_shader_parameter("reach", REACH)
	multimesh.instance_count = ROOM
	clear()


func clear() -> void:
	for index: int in ROOM:
		multimesh.set_instance_custom_data(index, Color(-100.0, 0.0, 0.0, 0.0))


func advance(delta: float, unit: float) -> void:
	_time += delta
	if _time > WRAP_SECONDS:
		_time = 0.0
		clear()
	_material.set_shader_parameter("now", _time)
	_material.set_shader_parameter("px", 1.0 / maxf(unit, 1.0))


## Shows one mark. False when this kind of event is not drawn here.
func add(kind: int, at: Vector2) -> bool:
	match kind:
		ColonySim.EVENT_DELIVER:
			_put_mark(at, Color(Palette.FOOD, 1.0), 0.6, 2.2, Style.CRUMB)
		ColonySim.EVENT_PICKUP:
			if not Juice.simple_effects:
				_put_mark(at, Color(Palette.ACCENT_BRIGHT, 0.7), 0.3, 1.2, Style.RING)
		ColonySim.EVENT_ANT_DIED:
			_put_mark(at, Color(Palette.negative(), 0.7), 0.5, 1.5, Style.STAIN)
		ColonySim.EVENT_HATCH:
			_put_mark(at, Color(Palette.ACCENT, 1.0), 2.5, 5.5, Style.RING)
		ColonySim.EVENT_STOLEN:
			_put_mark(at, Color(Palette.negative(), 1.0), 2.5, 5.5, Style.RING)
		_:
			return false
	return true


func _put_mark(at: Vector2, color: Color, from: float, to: float, style: Style) -> void:
	multimesh.set_instance_transform_2d(_next, Transform2D(0.0, at))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, Color(_time, from, to, float(style)))
	_next = (_next + 1) % ROOM
