class_name AmbienceLayer
extends SwarmMesh
## What floats in the air of a biome: motes, fireflies, snow, spores, dust or leaves.

const SHADER: Shader = preload("res://assets/shaders/ambience.gdshader")

var _material: ShaderMaterial = SwarmMesh.shader_material(SHADER)
var _gust: float = 0.0


func _init() -> void:
	setup(_material, 1.0)


func reset(biome: Biome) -> void:
	var amount: int = biome.air_count
	multimesh.instance_count = amount
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(amount * STRIDE)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4021
	for index: int in amount:
		SwarmMesh.put(buffer, index, Vector2.ZERO, 0.0, 1.0)
		SwarmMesh.tint(buffer, index, Color.WHITE)
		SwarmMesh.custom(buffer, index, Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	multimesh.buffer = buffer
	_material.set_shader_parameter("kind", biome.air)
	_material.set_shader_parameter("tint", biome.air_color)


func update(storm: float, delta: float, still: float) -> void:
	visible = not Juice.simple_effects
	_gust += storm * delta
	_material.set_shader_parameter("gust", _gust)
	_material.set_shader_parameter("still", still)
