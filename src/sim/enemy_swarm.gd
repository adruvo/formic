class_name EnemySwarm
extends RefCounted
## Beetles, rival raiders and other rivals. Packed arrays, a handful of them at most.
## Beetles patrol around the place they appeared at and bite ants that come close.
## Raiders walk to the nest and steal food from the stock until they are killed.
## Spiders wait in their web and rush at ants that come near, one bite kills a worker.
## Antlions sit at the bottom of a pit and never move. A rival nest sends out raiders until
## soldiers have torn it down. Stag beetles march on the nest like raiders, but slowly and
## in armor.

const BEETLE: int = 0
const RAIDER: int = 1
const SPIDER: int = 2
const ANTLION: int = 3
const HILL: int = 4
const STAG: int = 5
const GRID_SHIFT: int = 2
const GRID_W: int = WorldMap.W >> GRID_SHIFT
const GRID_H: int = WorldMap.H >> GRID_SHIFT
const MAX_HP: PackedInt32Array = [220, 36, 300, 90, 3400, 420]
const SPEED: PackedFloat32Array = [0.11, 0.2, 0.62, 0.0, 0.0, 0.13]
## Chance that an ant in reach is bitten in one of its updates.
const BITE_CHANCE: PackedFloat32Array = [0.3, 0.1, 0.34, 0.4, 0.05, 0.16]
## Hit points one bite takes.
const BITE: PackedInt32Array = [1, 1, 2, 2, 1, 2]
## Bigger bodies bite and are bitten from farther away (squared distances times this).
const GIRTH: PackedFloat32Array = [1.0, 1.0, 1.2, 1.2, 5.0, 1.5]
const SPIDER_SIGHT: PackedInt32Array = [2, 4, 6]
const SPIDER_LEASH: float = 9.0
const HILL_RAIDERS: int = 7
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
var girth: PackedFloat32Array = PackedFloat32Array()
## Index + 1 of an enemy near each coarse cell, 0 when none. Ants look here.
var grid: PackedInt32Array = PackedInt32Array()

## Updates without an ant near it after which a spider gets a hit point back, 0 for never.
## Where they heal, one ant after another never wears them down, a crowd does.
var heal_every: int = 0

var _anchor_x: PackedFloat32Array = PackedFloat32Array()
var _anchor_y: PackedFloat32Array = PackedFloat32Array()
var _cooldown: PackedInt32Array = PackedInt32Array()
## Flat [tick, kind, x, y] groups still to appear, in time order.
var _schedule: PackedInt32Array = PackedInt32Array()
var _next: int = 0
var _rng: SimRng
var _hill_updates: int = 1
var _raiders: int = 0


func _init(spawns: Array[Vector4i], rng_seed: int, hill_seconds: int = 12) -> void:
	_rng = SimRng.new(rng_seed)
	@warning_ignore("integer_division")
	_hill_updates = maxi(hill_seconds, 1) * TICKS_PER_SECOND / 4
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


## Rival nests that stand or still have to appear.
func hills_left() -> int:
	var left: int = 0
	for index: int in count:
		left += int(alive[index] != 0 and kind[index] == HILL)
	for at: int in range(_next, _schedule.size(), 4):
		left += int(_schedule[at + 1] == HILL)
	return left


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
	_cooldown.append(_hill_updates if enemy_kind == HILL else STEAL_EVERY_UPDATES)
	girth.append(GIRTH[enemy_kind])
	_raiders += int(enemy_kind == RAIDER)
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
	_raiders -= int(kind[index] == RAIDER)
	return true


## One enemy update. Returns how much food raiders stole from the nest.
func step(
	tick: int, map: WorldMap, stock: int, crowd: PackedInt32Array = PackedInt32Array()
) -> int:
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
		if kind[index] == HILL:
			_send_raider(index)
		elif kind[index] == SPIDER:
			_hunt(index, map, crowd)
		elif kind[index] != ANTLION and _move(index, map) and stock - stolen > 0:
			stolen += 1
	_rebuild_grid()
	return stolen


## A rival nest lets out a raider now and then, up to a limit.
func _send_raider(index: int) -> void:
	_cooldown[index] -= 1
	if _cooldown[index] > 0 or _raiders >= HILL_RAIDERS:
		return
	_cooldown[index] = _hill_updates
	add(RAIDER, x[index], y[index])


## Rushes at the closest ant it can feel, but not far from its web, else walks back to it.
func _hunt(index: int, map: WorldMap, crowd: PackedInt32Array) -> void:
	var at_x: float = x[index]
	var at_y: float = y[index]
	previous_x[index] = at_x
	previous_y[index] = at_y
	var back_x: float = _anchor_x[index] - at_x
	var back_y: float = _anchor_y[index] - at_y
	var away: float = back_x * back_x + back_y * back_y
	var prey: float = INF
	if away < SPIDER_LEASH * SPIDER_LEASH and not crowd.is_empty():
		prey = _feel(at_x, at_y, heading[index], crowd)
	if prey == INF:
		_rest(index)
		if away < 1.0:
			return
		prey = atan2(back_y, back_x)
	heading[index] = prey
	var next_x: float = at_x + cos(prey) * SPEED[SPIDER]
	var next_y: float = at_y + sin(prey) * SPEED[SPIDER]
	if map.blocked[int(next_y) * WorldMap.W + int(next_x)] == 0:
		x[index] = next_x
		y[index] = next_y


func _rest(index: int) -> void:
	if heal_every == 0 or hp[index] >= MAX_HP[SPIDER]:
		return
	_cooldown[index] -= 1
	if _cooldown[index] <= 0:
		_cooldown[index] = heal_every
		hp[index] += 1


## Direction to the nearest ants around a point, INF when there are none.
func _feel(at_x: float, at_y: float, facing: float, crowd: PackedInt32Array) -> float:
	for reach: int in SPIDER_SIGHT:
		for turn: int in 12:
			var side: float = float((turn + 1) >> 1) * (1.0 if turn & 1 == 0 else -1.0)
			var angle: float = facing + side * TAU / 12.0
			var cx: int = int(at_x + cos(angle) * float(reach))
			var cy: int = int(at_y + sin(angle) * float(reach))
			if WorldMap.inside(cx, cy) and crowd[cy * WorldMap.W + cx] > 0:
				return angle
	return INF


## Moves one enemy. Returns true when a raider steals now.
func _move(index: int, map: WorldMap) -> bool:
	var at_x: float = x[index]
	var at_y: float = y[index]
	previous_x[index] = at_x
	previous_y[index] = at_y
	var cell: int = int(at_y) * WorldMap.W + int(at_x)
	var angle: float = heading[index]
	var steals: bool = false
	if kind[index] == RAIDER or kind[index] == STAG:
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
	if kind[index] != BEETLE and map.blocked[int(next_y) * WorldMap.W + int(next_x)] != 0:
		# Who marches on the nest slides along a stone, or it would push against it for good.
		if map.blocked[int(at_y) * WorldMap.W + int(next_x)] == 0:
			next_y = at_y
		else:
			next_x = at_x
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
