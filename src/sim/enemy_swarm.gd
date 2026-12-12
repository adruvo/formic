class_name EnemySwarm
extends RefCounted
## Beetles and rival raiders. Packed arrays, a handful of them at most.
## Beetles patrol around the place they appeared at and bite ants that come close.
## Raiders walk to the nest and steal food from the stock until they are killed.

const BEETLE: int = 0
const RAIDER: int = 1
const GRID_SHIFT: int = 2
const GRID_W: int = WorldMap.W >> GRID_SHIFT
const GRID_H: int = WorldMap.H >> GRID_SHIFT
const MAX_HP: PackedInt32Array = [220, 36]
const SPEED: PackedFloat32Array = [0.11, 0.2]
## Chance that an ant in reach is bitten in one of its updates.
const BITE_CHANCE: PackedFloat32Array = [0.3, 0.1]
const PATROL_RADIUS: float = 5.0
const STEAL_EVERY_UPDATES: int = 24
const TICKS_PER_SECOND: int = 60

var count: int = 0
var alive_count: int = 0
var x: PackedFloat32Array = PackedFloat32Array()
var y: PackedFloat32Array = PackedFloat32Array()
var previous_x: PackedFloat32Array = PackedFloat32Array()
var previous_y: PackedFloat32Array = PackedFloat32Array()
var heading: PackedFloat32Array = PackedFloat32Array()
var hp: PackedInt32Array = PackedInt32Array()
var kind: PackedByteArray = PackedByteArray()
var alive: PackedByteArray = PackedByteArray()
## Index + 1 of an enemy near each coarse cell, 0 when none. Ants look here.
var grid: PackedInt32Array = PackedInt32Array()

var _anchor_x: PackedFloat32Array = PackedFloat32Array()
var _anchor_y: PackedFloat32Array = PackedFloat32Array()
var _cooldown: PackedInt32Array = PackedInt32Array()
## Flat [tick, kind, x, y] groups still to appear, in time order.
var _schedule: PackedInt32Array = PackedInt32Array()
var _next: int = 0
var _rng: SimRng


func _init(spawns: Array[Vector4i], rng_seed: int) -> void:
	_rng = SimRng.new(rng_seed)
	grid.resize(GRID_W * GRID_H)
	var sorted: Array[Vector4i] = spawns.duplicate()
	sorted.sort_custom(func(a: Vector4i, b: Vector4i) -> bool: return a.x < b.x)
	for spawn: Vector4i in sorted:
		_schedule.append_array(
			PackedInt32Array([spawn.x * TICKS_PER_SECOND, spawn.y, spawn.z, spawn.w])
		)


## Enemies that have not appeared yet.
func pending() -> int:
	@warning_ignore("integer_division")
	return (_schedule.size() - _next) / 4


func total() -> int:
	@warning_ignore("integer_division")
	return _schedule.size() / 4


func add(enemy_kind: int, at_x: float, at_y: float) -> int:
	var index: int = count
	count += 1
	alive_count += 1
	x.append(at_x)
	y.append(at_y)
	previous_x.append(at_x)
	previous_y.append(at_y)
	heading.append(_rng.range_float(0.0, TAU))
	hp.append(MAX_HP[enemy_kind])
	kind.append(enemy_kind)
	alive.append(1)
	_anchor_x.append(at_x)
	_anchor_y.append(at_y)
	_cooldown.append(STEAL_EVERY_UPDATES)
	return index


## Damages an enemy. Returns true when this hit killed it.
func hit(index: int, damage: int) -> bool:
	if index < 0 or index >= count or alive[index] == 0:
		return false
	hp[index] -= damage
	if hp[index] > 0:
		return false
	alive[index] = 0
	alive_count -= 1
	return true


## One enemy update. Returns how much food raiders stole from the nest.
func step(tick: int, map: WorldMap, stock: int) -> int:
	while _next < _schedule.size() and _schedule[_next] <= tick:
		add(
			_schedule[_next + 1],
			float(_schedule[_next + 2]) + 0.5,
			float(_schedule[_next + 3]) + 0.5
		)
		_next += 4
	var stolen: int = 0
	for index: int in count:
		if alive[index] == 0:
			continue
		if _move(index, map) and stock - stolen > 0:
			stolen += 1
	_rebuild_grid()
	return stolen


## Moves one enemy. Returns true when a raider steals now.
func _move(index: int, map: WorldMap) -> bool:
	var at_x: float = x[index]
	var at_y: float = y[index]
	previous_x[index] = at_x
	previous_y[index] = at_y
	var cell: int = int(at_y) * WorldMap.W + int(at_x)
	var angle: float = heading[index]
	var steals: bool = false
	if kind[index] == RAIDER:
		if map.home_dist[cell] <= WorldMap.NEST_RADIUS:
			_cooldown[index] -= 1
			if _cooldown[index] <= 0:
				_cooldown[index] = STEAL_EVERY_UPDATES
				steals = true
			heading[index] = angle + 0.4
			return steals
		angle = map.home_angle[cell] + _rng.range_float(-0.25, 0.25)
	else:
		var dx: float = _anchor_x[index] - at_x
		var dy: float = _anchor_y[index] - at_y
		if dx * dx + dy * dy > PATROL_RADIUS * PATROL_RADIUS:
			angle = atan2(dy, dx) + _rng.range_float(-0.5, 0.5)
		else:
			angle += _rng.range_float(-0.35, 0.35)
	var speed: float = SPEED[kind[index]]
	var next_x: float = at_x + cos(angle) * speed
	var next_y: float = at_y + sin(angle) * speed
	if map.blocked[int(next_y) * WorldMap.W + int(next_x)] != 0:
		angle += PI * 0.5 + _rng.range_float(0.0, PI)
	else:
		x[index] = next_x
		y[index] = next_y
	heading[index] = angle
	return false


func _rebuild_grid() -> void:
	grid.fill(0)
	for index: int in count:
		if alive[index] == 0:
			continue
		var gx: int = int(x[index]) >> GRID_SHIFT
		var gy: int = int(y[index]) >> GRID_SHIFT
		for cy: int in range(maxi(gy - 2, 0), mini(gy + 3, GRID_H)):
			for cx: int in range(maxi(gx - 2, 0), mini(gx + 3, GRID_W)):
				var slot: int = cy * GRID_W + cx
				var other: int = grid[slot] - 1
				if other < 0 or _closer(index, other, cx, cy):
					grid[slot] = index + 1


func _closer(index: int, other: int, gx: int, gy: int) -> bool:
	var center_x: float = float((gx << GRID_SHIFT) + 2)
	var center_y: float = float((gy << GRID_SHIFT) + 2)
	var mine: float = absf(x[index] - center_x) + absf(y[index] - center_y)
	var theirs: float = absf(x[other] - center_x) + absf(y[other] - center_y)
	return mine < theirs
