class_name NestView
extends ColorRect
## The mound of the colony. It grows while ants hatch and food comes in.

const SHADER: Shader = preload("res://assets/shaders/nest.gdshader")
const SPAN: float = 18.0
const GROW_SPEED: float = 0.25

var _material: ShaderMaterial = SwarmMesh.shader_material(SHADER)
var _growth: float = 0.0


func _init() -> void:
	material = _material
	size = Vector2(SPAN, SPAN)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func reset(sim: ColonySim, biome: Biome) -> void:
	position = Vector2(sim.map.nest) + Vector2(0.5, 0.5) - size * 0.5
	_growth = growth_of(sim)
	_material.set_shader_parameter("soil_dark", biome.soil_dark)
	_material.set_shader_parameter("soil_light", biome.soil_light.lightened(0.08))
	_material.set_shader_parameter("glow_color", Color("ffa53d").lerp(biome.light, 0.35))
	_material.set_shader_parameter("seed", float(sim.def.seed_value % 17))


func update(sim: ColonySim, bustle: float, delta: float, still: float) -> void:
	_growth = move_toward(_growth, growth_of(sim), delta * GROW_SPEED)
	_material.set_shader_parameter("growth", _growth)
	_material.set_shader_parameter("bustle", bustle)
	_material.set_shader_parameter("still", still)
	_material.set_shader_parameter("layers", 1 if Juice.simple_effects else 3)
	_material.set_shader_parameter("cold", 1.0 if sim.alive_count == 0 else 0.0)


## 0..1: how big the colony is, and how much of its goal it has stored.
static func growth_of(sim: ColonySim) -> float:
	var crowd: float = clampf(sqrt(float(sim.alive_count) / 900.0), 0.0, 1.0)
	var stored: float = sim.food_goal_progress() if sim.def.goal_food > 0 else crowd
	return clampf(crowd * 0.6 + stored * 0.5, 0.0, 1.0)
