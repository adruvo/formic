class_name WorldMap
extends RefCounted
## The ground of one scenario on a fixed grid: rocks, flood plains, food and the
## precomputed way home for every cell. Built from a ScenarioDef.

const W: int = 96
const H: int = 60
const CELLS: int = W * H
const OPEN: int = 0
const ROCK: int = 1
const FLOODPLAIN: int = 2
## Ants can dig a clay cell away.
const CLAY: int = 3
## Flowing water: one ant that joins the bridge makes one cell passable.
const STREAM: int = 4
const BRIDGE: int = 5
## Strokes a clay cell takes.
const CLAY_STROKES: int = 34
## Cells between two bridges over the same stream.
const BRIDGE_SPACING: int = 9
## Cells this close to the nest (in steps) count as "at the nest".
const NEST_RADIUS: int = 2
const SIGHT: int = 3
const FAR: int = 1000000
## Rock rim around the map. Ants sense two cells ahead, so it must be this thick.
const BORDER: int = 3

var terrain: PackedByteArray = PackedByteArray()
var food: PackedInt32Array = PackedInt32Array()
## Nearest food cell an ant standing here can see, -1 when none.
var food_near: PackedInt32Array = PackedInt32Array()
var food_total: int = 0
## 1 where the food is a toadstool.
var poison: PackedByteArray = PackedByteArray()
## 1 on warm ground that shelters from frost.
var warm: PackedByteArray = PackedByteArray()
## Nearest clay or stream cell an ant can see, -1 when none.
var work_near: PackedInt32Array = PackedInt32Array()
var has_work: bool = false
## Goes up when clay is dug away or a bridge grows, the view repaints the ground then.
var terrain_version: int = 0
var dug: int = 0
## Goes up when any food cell changes, the view redraws the crumbs then.
var food_version: int = 0
var nest: Vector2i = Vector2i(48, 30)
var flooded: bool = false

## The arrays the simulation reads right now (dry or flooded variant).
var blocked: PackedByteArray = PackedByteArray()
var home_dist: PackedInt32Array = PackedInt32Array()
var home_angle: PackedFloat32Array = PackedFloat32Array()
## What an ant knows about its distance from the nest, as facts of AntLoop: home, far or none.
var place: PackedInt32Array = PackedInt32Array()

var _blocked_dry: PackedByteArray = PackedByteArray()
var _blocked_wet: PackedByteArray = PackedByteArray()
var _dist_dry: PackedInt32Array = PackedInt32Array()
var _dist_wet: PackedInt32Array = PackedInt32Array()
var _place_dry: PackedInt32Array = PackedInt32Array()
var _place_wet: PackedInt32Array = PackedInt32Array()
var _angle_dry: PackedFloat32Array = PackedFloat32Array()
var _angle_wet: PackedFloat32Array = PackedFloat32Array()
var _has_floodplain: bool = false
var _anchor_dry: PackedInt32Array = PackedInt32Array()
var _strokes: Dictionary[int, int] = {}
## Next cell of every unfinished bridge and the direction it grows in.
var _bridge_heads: Dictionary[int, int] = {}
## 1 where no bridge may start.
var _closed: PackedByteArray = PackedByteArray()
## Cells in the order the last flood fill reached them, nearest to the nest first.
var _last_order: PackedInt32Array = PackedInt32Array()
var _last_anchor: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	terrain.resize(CELLS)
	food.resize(CELLS)
	poison.resize(CELLS)
	warm.resize(CELLS)
	food_near.resize(CELLS)
	food_near.fill(-1)
	_closed.resize(CELLS)
	work_near.resize(CELLS)
	work_near.fill(-1)


static func build(def: ScenarioDef, rng: SimRng) -> WorldMap:
	var map: WorldMap = WorldMap.new()
	map.nest = def.nest
	for rect: Rect2i in def.flood_rects:
		map.fill_rect(rect, FLOODPLAIN)
	for rect: Rect2i in def.stream_rects:
		map.fill_rect(rect, STREAM)
	for rect: Rect2i in def.clay_rects:
		map.fill_rect(rect, CLAY)
	for rect: Rect2i in def.rock_rects:
		map.fill_rect(rect, ROCK)
	for circle: Vector3i in def.rock_circles:
		map.fill_circle(circle, ROCK)
	map._scatter_pebbles(def, rng)
	map._wall_border()
	map._clear_around_nest()
	for pile: Vector3i in def.food:
		map.add_pile(pile, def.food_per_cell)
	for pile: Vector3i in def.poison:
		map.add_pile(pile, def.food_per_cell)
		map._mark(map.poison, pile)
	for place: Vector3i in def.warm:
		map._mark(map.warm, place)
	map.finish()
	return map


static func cell_of(x: int, y: int) -> int:
	return y * W + x


static func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H


func fill_rect(rect: Rect2i, kind: int) -> void:
	for y: int in range(maxi(rect.position.y, 0), mini(rect.end.y, H)):
		for x: int in range(maxi(rect.position.x, 0), mini(rect.end.x, W)):
			terrain[y * W + x] = kind


## circle is (center x, center y, radius).
func fill_circle(circle: Vector3i, kind: int) -> void:
	var radius: int = circle.z
	for y: int in range(circle.y - radius, circle.y + radius + 1):
		for x: int in range(circle.x - radius, circle.x + radius + 1):
			if not inside(x, y):
				continue
			var dx: int = x - circle.x
			var dy: int = y - circle.y
			if dx * dx + dy * dy <= radius * radius:
				terrain[y * W + x] = kind


## pile is (center x, center y, radius). Food only lands on open ground.
func add_pile(pile: Vector3i, per_cell: int) -> void:
	var radius: int = pile.z
	for y: int in range(pile.y - radius, pile.y + radius + 1):
		for x: int in range(pile.x - radius, pile.x + radius + 1):
			if not inside(x, y) or terrain[y * W + x] != OPEN:
				continue
			var dx: int = x - pile.x
			var dy: int = y - pile.y
			if dx * dx + dy * dy <= radius * radius:
				food[y * W + x] += per_cell
				food_total += per_cell


func _mark(mask: PackedByteArray, circle: Vector3i) -> void:
	for cell: int in cells_around(circle.x, circle.y, circle.z):
		mask[cell] = 1


## Cells of a filled circle inside the map.
static func cells_around(center_x: int, center_y: int, radius: int) -> PackedInt32Array:
	var cells: PackedInt32Array = PackedInt32Array()
	for y: int in range(maxi(center_y - radius, 0), mini(center_y + radius + 1, H)):
		for x: int in range(maxi(center_x - radius, 0), mini(center_x + radius + 1, W)):
			var dx: int = x - center_x
			var dy: int = y - center_y
			if dx * dx + dy * dy <= radius * radius:
				cells.append(y * W + x)
	return cells


## Call after editing terrain or food by hand: rebuilds everything that is derived.
func finish() -> void:
	_blocked_dry.resize(CELLS)
	_blocked_wet.resize(CELLS)
	_has_floodplain = false
	for cell: int in CELLS:
		var kind: int = terrain[cell]
		_blocked_dry[cell] = 1 if kind == ROCK or kind == CLAY or kind == STREAM else 0
		_blocked_wet[cell] = 1 if kind != OPEN and kind != BRIDGE else 0
		if kind == FLOODPLAIN:
			_has_floodplain = true
	_find_ways()
	set_flooded(flooded)
	_find_work()
	finish_food()


func _find_ways() -> void:
	_dist_dry = _distances(_blocked_dry)
	_angle_dry = _angles(_blocked_dry, _dist_dry)
	_anchor_dry = _last_anchor
	if _has_floodplain:
		_dist_wet = _distances(_blocked_wet)
		_angle_wet = _angles(_blocked_wet, _dist_wet)
		_patch_wet_angles()
	else:
		_dist_wet = _dist_dry
		_angle_wet = _angle_dry
	_place_dry = AntLoop.places(_dist_dry)
	_place_wet = AntLoop.places(_dist_wet) if _has_floodplain else _place_dry


func _find_work() -> void:
	work_near.fill(-1)
	has_work = false
	for cell: int in CELLS:
		if terrain[cell] == CLAY or terrain[cell] == STREAM:
			has_work = true
			_stamp(work_near, cell)


## One stroke at a clay cell. Returns true when the cell gave way.
func dig(cell: int) -> bool:
	if terrain[cell] != CLAY:
		return false
	var left: int = _strokes.get(cell, CLAY_STROKES) - 1
	_strokes[cell] = left
	if left > 0:
		return false
	dug += 1
	_open(cell, OPEN)
	return true


## An ant lies down in a stream cell and carries the one beside it as well, so a bridge is
## two cells wide. A bridge grows straight on from its end, and no second one starts close
## to it. Returns false when there is nothing to build.
func build_bridge(cell: int) -> bool:
	if not _is_site(cell) or terrain[cell] != STREAM:
		return false
	var forward: int = _bridge_heads.get(cell, 0)
	if forward == 0:
		forward = _forward_from_shore(cell)
		_close_stream_around(cell)
	_bridge_heads.erase(cell)
	_open(cell, BRIDGE)
	var side: int = W if absi(forward) == 1 else 1
	for beside: int in [cell + side, cell - side]:
		if terrain[beside] == STREAM:
			_open(beside, BRIDGE)
			break
	var next: int = cell + forward
	if terrain[next] == STREAM:
		_bridge_heads[next] = forward
		_closed[next] = 0
		_stamp(work_near, next)
	return true


## A stream cell offers no work while a bridge is being built or stands close by.
func _is_site(cell: int) -> bool:
	return terrain[cell] == CLAY or (terrain[cell] == STREAM and _closed[cell] == 0)


func _forward_from_shore(cell: int) -> int:
	var best: int = 1
	var best_dist: int = FAR
	for offset: int in [-1, 1, -W, W]:
		if _dist_dry[cell + offset] < best_dist and terrain[cell + offset] != STREAM:
			best_dist = _dist_dry[cell + offset]
			best = -offset
	return best


func _close_stream_around(cell: int) -> void:
	@warning_ignore("integer_division")
	var cy: int = cell / W
	var cx: int = cell % W
	var reach: int = BRIDGE_SPACING + SIGHT
	for y: int in range(maxi(cy - BRIDGE_SPACING, 0), mini(cy + BRIDGE_SPACING + 1, H)):
		for x: int in range(maxi(cx - BRIDGE_SPACING, 0), mini(cx + BRIDGE_SPACING + 1, W)):
			_closed[y * W + x] = 1
	for y: int in range(maxi(cy - reach, 0), mini(cy + reach + 1, H)):
		for x: int in range(maxi(cx - reach, 0), mini(cx + reach + 1, W)):
			if work_near[y * W + x] >= 0:
				work_near[y * W + x] = _nearest_work(x, y)


## A blocked cell became passable: everything derived from the terrain follows.
func _open(cell: int, kind: int) -> void:
	terrain[cell] = kind
	terrain_version += 1
	_blocked_dry[cell] = 0
	_blocked_wet[cell] = 0
	@warning_ignore("integer_division")
	var cy: int = cell / W
	var cx: int = cell % W
	for y: int in range(maxi(cy - SIGHT, 0), mini(cy + SIGHT + 1, H)):
		for x: int in range(maxi(cx - SIGHT, 0), mini(cx + SIGHT + 1, W)):
			if work_near[y * W + x] == cell:
				work_near[y * W + x] = _nearest_work(x, y)
	if _has_floodplain:
		_find_ways()
		set_flooded(flooded)
	else:
		_relax(cell)


## Shorter ways home through a cell that just opened. Only the cells that get closer to
## the nest are touched, so digging costs next to nothing.
func _relax(cell: int) -> void:
	var best: int = FAR
	for offset: int in [-1, 1, -W, W]:
		best = mini(best, _dist_dry[cell + offset])
	if best >= FAR:
		return
	_dist_dry[cell] = best + 1
	var queue: PackedInt32Array = [cell]
	var head: int = 0
	while head < queue.size():
		var from: int = queue[head]
		head += 1
		var next_dist: int = _dist_dry[from] + 1
		for offset: int in [-1, 1, -W, W]:
			var other: int = from + offset
			if _blocked_dry[other] == 0 and _dist_dry[other] > next_dist:
				_dist_dry[other] = next_dist
				queue.append(other)
	for changed: int in queue:
		var next: int = _best_step(changed, _blocked_dry, _dist_dry)
		var far: int = _anchor_dry[next]
		var anchor: int = far if _clear_line(changed, far, _blocked_dry) else next
		_anchor_dry[changed] = anchor
		_angle_dry[changed] = _angle_to(changed, anchor)
		_place_dry[changed] = AntLoop.place_of(_dist_dry[changed])


func _angle_to(cell: int, anchor: int) -> float:
	@warning_ignore("integer_division")
	var dy: int = anchor / W - cell / W
	return atan2(float(dy), float(anchor % W - cell % W))


func _nearest_work(cx: int, cy: int) -> int:
	var best: int = -1
	var best_gap: int = FAR
	for y: int in range(maxi(cy - SIGHT, 0), mini(cy + SIGHT + 1, H)):
		for x: int in range(maxi(cx - SIGHT, 0), mini(cx + SIGHT + 1, W)):
			var cell: int = y * W + x
			if not _is_site(cell):
				continue
			var gap: int = (x - cx) * (x - cx) + (y - cy) * (y - cy)
			if gap < best_gap:
				best_gap = gap
				best = cell
	return best


## Rebuilds what ants see of the food after piles were added by hand.
func finish_food() -> void:
	food_near.fill(-1)
	for cell: int in CELLS:
		if food[cell] > 0:
			_stamp(food_near, cell)
	food_version += 1


func has_floodplain() -> bool:
	return _has_floodplain


## Switches between the dry and the flooded world. Returns true when it changed.
func set_flooded(value: bool) -> bool:
	var changed: bool = value != flooded
	flooded = value
	blocked = _blocked_wet if flooded else _blocked_dry
	home_dist = _dist_wet if flooded else _dist_dry
	place = _place_wet if flooded else _place_dry
	home_angle = _angle_wet if flooded else _angle_dry
	return changed


## While a storm is coming the way home already avoids the ground that will flood.
func set_storm(value: bool) -> void:
	if not flooded:
		home_angle = _angle_wet if value else _angle_dry


func is_blocked(x: int, y: int) -> bool:
	return not inside(x, y) or blocked[y * W + x] != 0


func at_nest(cell: int) -> bool:
	return home_dist[cell] <= NEST_RADIUS


## Takes one food from a cell. Returns false when the cell is empty.
func take_food(cell: int) -> bool:
	if food[cell] <= 0:
		return false
	# Toadstools grow back as fast as anybody picks them.
	if poison[cell] != 0:
		return true
	food[cell] -= 1
	food_total -= 1
	food_version += 1
	if food[cell] == 0:
		_forget_food(cell)
	return true


## Puts one food on the ground (an ant dropped it outside the nest).
func add_food(cell: int) -> void:
	food[cell] += 1
	food_total += 1
	food_version += 1
	if food[cell] == 1:
		_stamp(food_near, cell)


func _scatter_pebbles(def: ScenarioDef, rng: SimRng) -> void:
	for index: int in def.pebbles:
		var x: int = rng.range_int(BORDER, W - BORDER - 1)
		var y: int = rng.range_int(BORDER, H - BORDER - 1)
		var radius: int = rng.range_int(1, 2)
		var near_food: bool = false
		for pile: Vector3i in def.food:
			var reach: int = pile.z + radius + 3
			if absi(pile.x - x) <= reach and absi(pile.y - y) <= reach:
				near_food = true
		if near_food or absi(def.nest.x - x) + absi(def.nest.y - y) < 10:
			continue
		fill_circle(Vector3i(x, y, radius), ROCK)


func _wall_border() -> void:
	for y: int in H:
		for x: int in W:
			if x < BORDER or y < BORDER or x >= W - BORDER or y >= H - BORDER:
				terrain[y * W + x] = ROCK


func _clear_around_nest() -> void:
	for y: int in range(nest.y - 3, nest.y + 4):
		for x: int in range(nest.x - 3, nest.x + 4):
			if x >= BORDER and y >= BORDER and x < W - BORDER and y < H - BORDER:
				terrain[y * W + x] = OPEN


## Steps to the nest for every cell (four directions), FAR when it cannot be reached.
func _distances(walls: PackedByteArray) -> PackedInt32Array:
	var dist: PackedInt32Array = PackedInt32Array()
	dist.resize(CELLS)
	dist.fill(FAR)
	var queue: PackedInt32Array = PackedInt32Array()
	queue.resize(CELLS)
	var head: int = 0
	var tail: int = 0
	var start: int = nest.y * W + nest.x
	dist[start] = 0
	queue[tail] = start
	tail += 1
	while head < tail:
		var cell: int = queue[head]
		head += 1
		var next_dist: int = dist[cell] + 1
		for offset: int in [-1, 1, -W, W]:
			var other: int = cell + offset
			if other < 0 or other >= CELLS:
				continue
			if walls[other] != 0 or dist[other] <= next_dist:
				continue
			dist[other] = next_dist
			queue[tail] = other
			tail += 1
	_last_order = queue.slice(0, tail)
	return dist


## Direction home for every cell. Each cell aims at the farthest point of the shortest way
## that it can see in a straight line (its anchor), so paths are straight in the open and
## bend only around rocks.
func _angles(walls: PackedByteArray, dist: PackedInt32Array) -> PackedFloat32Array:
	var angles: PackedFloat32Array = PackedFloat32Array()
	angles.resize(CELLS)
	var start: int = nest.y * W + nest.x
	var anchor: PackedInt32Array = PackedInt32Array()
	anchor.resize(CELLS)
	anchor.fill(start)
	for cell: int in _last_order:
		if cell != start:
			var next: int = _best_step(cell, walls, dist)
			anchor[cell] = anchor[next] if _clear_line(cell, anchor[next], walls) else next
	for cell: int in CELLS:
		angles[cell] = _angle_to(cell, anchor[cell])
	_last_anchor = anchor
	return angles


## Neighbor that is closest to the nest. Diagonal steps never cut a corner.
func _best_step(cell: int, walls: PackedByteArray, dist: PackedInt32Array) -> int:
	var best: int = cell
	var best_cost: float = float(dist[cell])
	for dy: int in [-W, 0, W]:
		for dx: int in [-1, 0, 1]:
			var other: int = cell + dy + dx
			if other < 0 or other >= CELLS or other == cell or walls[other] != 0:
				continue
			var diagonal: bool = dx != 0 and dy != 0
			if diagonal and (mini(cell + dx, cell + dy) < 0 or maxi(cell + dx, cell + dy) >= CELLS):
				continue
			if diagonal and (walls[cell + dx] != 0 or walls[cell + dy] != 0):
				continue
			# A diagonal step saves two straight steps, so it may cost a bit more.
			var cost: float = float(dist[other]) + (0.4 if diagonal else 0.0)
			if cost < best_cost:
				best_cost = cost
				best = other
	return best


## True when the straight line between two cells, two thirds of a cell wide, hits no wall.
func _clear_line(from: int, to: int, walls: PackedByteArray) -> bool:
	@warning_ignore("integer_division")
	var y: float = float(from / W) + 0.5
	var x: float = float(from % W) + 0.5
	@warning_ignore("integer_division")
	var dy: float = float(to / W) + 0.5 - y
	var dx: float = float(to % W) + 0.5 - x
	var length: float = sqrt(dx * dx + dy * dy)
	if length < 1.5:
		return true
	var step_x: float = dx / length * 0.8
	var step_y: float = dy / length * 0.8
	var side_x: float = -dy / length * 0.34
	var side_y: float = dx / length * 0.34
	for step: int in int(length / 0.8):
		x += step_x
		y += step_y
		if walls[int(y + side_y) * W + int(x + side_x)] != 0:
			return false
		if walls[int(y - side_y) * W + int(x - side_x)] != 0:
			return false
	return true


## The flooded way home for cells that are cut off from the nest: ants on the flood plain
## keep walking out the dry way, ants beyond it wait at the shore instead of walking in.
func _patch_wet_angles() -> void:
	for y: int in range(BORDER, H - BORDER):
		for x: int in range(BORDER, W - BORDER):
			var cell: int = y * W + x
			if _dist_wet[cell] < FAR or terrain[cell] == ROCK:
				continue
			var angle: float = _angle_dry[cell]
			if terrain[cell] == OPEN:
				var next_x: int = x + roundi(cos(angle))
				var next_y: int = y + roundi(sin(angle))
				if terrain[next_y * W + next_x] == FLOODPLAIN:
					angle += PI
			_angle_wet[cell] = angle


## Tells every cell in sight of source_cell that it is there, unless something is closer.
func _stamp(near: PackedInt32Array, source_cell: int) -> void:
	@warning_ignore("integer_division")
	var fy: int = source_cell / W
	var fx: int = source_cell % W
	for y: int in range(maxi(fy - SIGHT, 0), mini(fy + SIGHT + 1, H)):
		for x: int in range(maxi(fx - SIGHT, 0), mini(fx + SIGHT + 1, W)):
			var cell: int = y * W + x
			var seen: int = near[cell]
			if seen < 0 or _gap(cell, source_cell) < _gap(cell, seen):
				near[cell] = source_cell


func _forget_food(food_cell: int) -> void:
	@warning_ignore("integer_division")
	var fy: int = food_cell / W
	var fx: int = food_cell % W
	for y: int in range(maxi(fy - SIGHT, 0), mini(fy + SIGHT + 1, H)):
		for x: int in range(maxi(fx - SIGHT, 0), mini(fx + SIGHT + 1, W)):
			var cell: int = y * W + x
			if food_near[cell] == food_cell:
				food_near[cell] = _nearest_food(x, y)


func _nearest_food(cx: int, cy: int) -> int:
	var best: int = -1
	var best_gap: int = FAR
	for y: int in range(maxi(cy - SIGHT, 0), mini(cy + SIGHT + 1, H)):
		for x: int in range(maxi(cx - SIGHT, 0), mini(cx + SIGHT + 1, W)):
			var cell: int = y * W + x
			if food[cell] <= 0:
				continue
			var gap: int = (x - cx) * (x - cx) + (y - cy) * (y - cy)
			if gap < best_gap:
				best_gap = gap
				best = cell
	return best


func _gap(cell_a: int, cell_b: int) -> int:
	@warning_ignore("integer_division")
	var dy: int = cell_a / W - cell_b / W
	var dx: int = cell_a % W - cell_b % W
	return dx * dx + dy * dy
