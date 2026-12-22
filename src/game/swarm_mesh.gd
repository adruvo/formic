class_name SwarmMesh
extends MultiMeshInstance2D
## A crowd of equal quads on the map, one unit is one cell. Base of everything the world
## view draws in numbers: ants, rivals, crumbs, bridges and motes.

const STRIDE: int = AntBuffer.STRIDE


static func shader_material(shader: Shader) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = shader
	return result


func setup(material_value: ShaderMaterial, quad: float) -> void:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(quad, quad)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	# Fixed bounds: the server would otherwise cull by the bounds of the first frame, and
	# computing them for every upload costs time.
	multimesh.custom_aabb = AABB(
		Vector3(0.0, 0.0, -1.0), Vector3(float(WorldMap.W), float(WorldMap.H), 2.0)
	)
	material = material_value


## Room for at least so many instances, all of them hidden.
func reserve(amount: int) -> void:
	if multimesh.instance_count < amount:
		multimesh.instance_count = amount
	multimesh.visible_instance_count = 0


## Writes place, turn and size of one instance.
static func put(
	buffer: PackedFloat32Array, index: int, at: Vector2, angle: float, scale_value: float
) -> void:
	var start: int = index * STRIDE
	buffer[start] = cos(angle) * scale_value
	buffer[start + 1] = -sin(angle) * scale_value
	buffer[start + 3] = at.x
	buffer[start + 4] = sin(angle) * scale_value
	buffer[start + 5] = cos(angle) * scale_value
	buffer[start + 7] = at.y


static func tint(buffer: PackedFloat32Array, index: int, color: Color) -> void:
	var start: int = index * STRIDE + 8
	buffer[start] = color.r
	buffer[start + 1] = color.g
	buffer[start + 2] = color.b
	buffer[start + 3] = color.a


static func custom(buffer: PackedFloat32Array, index: int, value: Vector4) -> void:
	var start: int = index * STRIDE + 12
	buffer[start] = value.x
	buffer[start + 1] = value.y
	buffer[start + 2] = value.z
	buffer[start + 3] = value.w
