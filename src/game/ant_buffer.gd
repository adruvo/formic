class_name AntBuffer
extends RefCounted
## Turns the ants of a ColonySim into MultiMesh instance data. Only ants that moved since
## the last call are written, the shader glides them in between. Runs on the thread that
## steps the sim.

## The clock of the glide starts over after so many ticks: the graphics card keeps these
## numbers as half floats, which cannot tell one tick from the next beyond 2048.
const CLOCK: int = 1024
const STRIDE: int = 16
## Flags of the shader: 1 carries food, 2 is inspected, 4 its food is a toadstool, from 8 on
## the rule the ant follows.
const RULE_FLAG: int = 8
const CASTE_SCALE: PackedFloat32Array = [1.0, 1.4]
## From so many ants on several threads write at once, on a computer that has them. Every phase
## has its own ants, so they never touch the same number.
const SHARED_FROM: int = 600
const SHARED_CORES: int = 6

var data: PackedFloat32Array = PackedFloat32Array()
var worker_color: Color = Palette.ANT
var soldier_color: Color = Palette.SOLDIER
## Index of the inspected ant, -1 for none.
var selected: int = -1
## Body size, smaller when a colony can grow huge.
var body_scale: float = 1.0

var _last_tick: int = -1
var _last_selected: int = -1
var _cores: int = OS.get_processor_count()
## Size of every ant without the part that depends on its caste.
var _bulk: PackedFloat32Array = PackedFloat32Array()


func reset(sim: ColonySim) -> void:
	data = PackedFloat32Array()
	data.resize(sim.capacity * STRIDE)
	_bulk.resize(sim.capacity)
	for index: int in sim.capacity:
		data[index * STRIDE + 15] = fmod(float(index) * 0.618, 1.0)
		_bulk[index] = body_scale * (0.9 + 0.2 * data[index * STRIDE + 15])
	_last_tick = -1
	_last_selected = -1
	selected = -1


## Number of a rule of a caste for the shader, which compares it with the rule that the map
## points out. 0 means no ant at all.
static func rule_number(caste: int, rule: int) -> int:
	return caste * ColonySim.HIT_STRIDE + rule + 1


func write(sim: ColonySim) -> void:
	var tick: int = sim.tick
	if _last_selected != selected:
		for index: int in [_last_selected, selected]:
			if index >= 0 and index < sim.count:
				var picked: int = 2 if index == selected else 0
				var rule: int = rule_number(sim.caste[index], sim.rule_of[index]) * RULE_FLAG
				var load_flags: int = sim.carrying[index] * (1 + 4 * sim.tainted[index])
				data[index * STRIDE + 14] = float(rule + picked + load_flags)
		_last_selected = selected
	if tick == _last_tick:
		return
	var from: int = maxi(_last_tick + 1, tick - ColonySim.PHASES + 1)
	var phases: int = tick - from + 1
	if phases > 1 and sim.count >= SHARED_FROM and _cores >= SHARED_CORES:
		var work: Callable = func(step: int) -> void: _write_phase(sim, from + step)
		var task: int = WorkerThreadPool.add_group_task(work, phases, phases, true, "ants")
		WorkerThreadPool.wait_for_group_task_completion(task)
	else:
		for past: int in range(from, tick + 1):
			_write_phase(sim, past)
	_last_tick = tick


## Written flat for the same reason as AntLoop.
func _write_phase(sim: ColonySim, tick: int) -> void:
	var buffer: PackedFloat32Array = data
	var bulk: PackedFloat32Array = _bulk
	var scales: PackedFloat32Array = CASTE_SCALE
	var picked: int = selected
	var x: PackedFloat32Array = sim.x
	var y: PackedFloat32Array = sim.y
	var previous_x: PackedFloat32Array = sim.previous_x
	var previous_y: PackedFloat32Array = sim.previous_y
	var heading: PackedFloat32Array = sim.heading
	var alive: PackedByteArray = sim.alive
	var caste: PackedByteArray = sim.caste
	var carrying: PackedByteArray = sim.carrying
	var tainted: PackedByteArray = sim.tainted
	var rule_of: PackedByteArray = sim.rule_of
	var stamp: float = float(tick % CLOCK)
	for index: int in range(tick % ColonySim.PHASES, sim.count, ColonySim.PHASES):
		var at: int = index * STRIDE
		if alive[index] == 0:
			buffer[at + 11] = 0.0
			continue
		var kind: int = caste[index]
		var size: float = scales[kind] * bulk[index]
		var angle: float = heading[index]
		var ax: float = x[index]
		var ay: float = y[index]
		var dx: float = ax - previous_x[index]
		var dy: float = ay - previous_y[index]
		var cosine: float = cos(angle) * size
		var sine: float = sin(angle) * size
		buffer[at] = cosine
		buffer[at + 1] = -sine
		buffer[at + 3] = ax
		buffer[at + 4] = sine
		buffer[at + 5] = cosine
		buffer[at + 7] = ay
		if buffer[at + 11] == 0.0:
			var color: Color = worker_color if kind == RuleSet.WORKER else soldier_color
			buffer[at + 8] = color.r
			buffer[at + 9] = color.g
			buffer[at + 10] = color.b
			buffer[at + 11] = 1.0
		buffer[at + 12] = sqrt(dx * dx + dy * dy) / size
		buffer[at + 13] = stamp
		# rule_number() written out, a call per ant is too slow.
		var flags: int = (kind * ColonySim.HIT_STRIDE + rule_of[index] + 1) * RULE_FLAG
		flags += carrying[index] * (1 + 4 * tainted[index])
		buffer[at + 14] = float(flags + (2 if index == picked else 0))
