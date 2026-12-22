class_name FoeLayer
extends SwarmMesh
## Rivals of the colony: beetles, raiders, spiders with their webs, antlions, red nests and
## stag beetles. Remembers when each was hit, so a fight can be seen, and lets the dead fade.

const SHADER: Shader = preload("res://assets/shaders/foe.gdshader")
const QUAD: float = 2.1
## Size of each kind of EnemySwarm, the last one is the web of a spider.
const SCALES: PackedFloat32Array = [3.6, 1.9, 4.1, 3.0, 5.6, 4.8, 6.4]
const WEB: int = 6
const FLASH_SECONDS: float = 0.16
const FADE_SECONDS: float = 2.2

var _material: ShaderMaterial
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _hp: PackedInt32Array = PackedInt32Array()
var _flash: PackedFloat32Array = PackedFloat32Array()
var _fade: PackedFloat32Array = PackedFloat32Array()
var _webs: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	_material = SwarmMesh.shader_material(SHADER)
	setup(_material, QUAD)


func reset() -> void:
	_hp.clear()
	_flash.clear()
	_fade.clear()
	_webs.clear()
	multimesh.visible_instance_count = 0


func set_parameters(now: float, still: float, far: float) -> void:
	_material.set_shader_parameter("now", now)
	_material.set_shader_parameter("still", still)
	_material.set_shader_parameter("far", far)


func write(sim: ColonySim, delta: float) -> void:
	var foes: EnemySwarm = sim.enemies
	for index: int in range(_hp.size(), foes.count):
		_hp.append(foes.hp[index])
		_flash.append(0.0)
		_fade.append(1.0)
		if foes.kind[index] == EnemySwarm.SPIDER:
			_webs.append(Vector2(foes.x[index], foes.y[index]))
	var total: int = foes.count + _webs.size()
	if multimesh.instance_count < total:
		multimesh.instance_count = total + 16
		_buffer.resize(multimesh.instance_count * STRIDE)
	multimesh.visible_instance_count = total
	if total == 0:
		return
	for index: int in _webs.size():
		SwarmMesh.put(_buffer, index, _webs[index], 0.0, SCALES[WEB])
		SwarmMesh.tint(_buffer, index, Color.WHITE)
		SwarmMesh.custom(_buffer, index, Vector4(0.0, 0.0, float(WEB), float(index) * 0.7))
	@warning_ignore("integer_division")
	var moved_at: float = float(
		sim.tick / ColonySim.ENEMY_EVERY_TICKS * ColonySim.ENEMY_EVERY_TICKS
	)
	for index: int in foes.count:
		_write_one(foes, index, _webs.size() + index, moved_at, delta)
	multimesh.buffer = _buffer


func _write_one(foes: EnemySwarm, index: int, at: int, moved_at: float, delta: float) -> void:
	var kind: int = foes.kind[index]
	if foes.hp[index] < _hp[index]:
		_hp[index] = foes.hp[index]
		_flash[index] = 1.0
	_flash[index] = move_toward(_flash[index], 0.0, delta / FLASH_SECONDS)
	var alive: bool = foes.alive[index] != 0
	if not alive:
		_fade[index] = move_toward(_fade[index], 0.0, delta / FADE_SECONDS)
	var health: float = clampf(float(foes.hp[index]) / float(EnemySwarm.MAX_HP[kind]), 0.02, 1.0)
	var turned: float = foes.heading[index]
	# A nest and a pit do not turn, the light on them stays right.
	if kind == EnemySwarm.HILL or kind == EnemySwarm.ANTLION:
		turned = 0.0
	var here: Vector2 = Vector2(foes.x[index], foes.y[index])
	var step: Vector2 = here - Vector2(foes.previous_x[index], foes.previous_y[index])
	SwarmMesh.put(_buffer, at, here, turned, SCALES[kind])
	SwarmMesh.tint(
		_buffer,
		at,
		Color(health if alive else 0.0, _flash[index], 0.0, minf(_fade[index] * 2.0, 1))
	)
	SwarmMesh.custom(
		_buffer,
		at,
		Vector4(step.length() / SCALES[kind], moved_at, float(kind), fmod(float(index) * 0.37, 1.0))
	)
