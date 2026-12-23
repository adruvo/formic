class_name NotePlace
extends RefCounted
## Finds the place for a note over the map: close to the ants it is about, but never over them,
## the nest or a sign. Everything is in the coordinates of the map's window.

const EDGE: float = 8.0
## Tries across and down the window.
const COLUMNS: int = 11
const ROWS: int = 8
## What it costs to hide one of the ants it talks about, any other ant, and the nest.
const COST_OWN: float = 60.0
const COST_ANT: float = 6.0
const COST_NEST: float = 420.0
## A sign under the note cannot be read at all.
const COST_SIGN: float = 4000.0
## Cost of a hundred pixels between the note and the ant it points at.
const COST_FAR: float = 34.0
## A note that is open moves only for a place that is this much better.
const STAY: float = 220.0
## Room kept between the note and the ant it points at.
const NEAR: float = 46.0


## size: of the note. target: the ant it points at. own: all ants it is about. others: more
## ants. signs: areas it must not cover. nest: middle and reach of the mound. now: where the
## note is, an empty rect while it is closed.
static func find(
	size: Vector2,
	room: Vector2,
	target: Vector2,
	own: PackedVector2Array,
	others: PackedVector2Array,
	signs: Array[Rect2],
	nest: Rect2,
	now: Rect2 = Rect2()
) -> Vector2:
	var most: Vector2 = Vector2(
		maxf(room.x - size.x - EDGE, EDGE), maxf(room.y - size.y - EDGE, EDGE)
	)
	var best: Vector2 = Vector2(EDGE, EDGE)
	var least: float = INF
	if now.has_area():
		best = now.position.clamp(Vector2(EDGE, EDGE), most)
		least = _cost(Rect2(best, size), target, own, others, signs, nest) - STAY
	for row: int in ROWS:
		for column: int in COLUMNS:
			var share: Vector2 = Vector2(
				float(column) / float(COLUMNS - 1), float(row) / float(ROWS - 1)
			)
			var first: Vector2 = Vector2(EDGE, EDGE)
			var at: Vector2 = first + (most - first) * share
			var cost: float = _cost(Rect2(at, size), target, own, others, signs, nest)
			if cost < least:
				least = cost
				best = at
	return best


static func _cost(
	area: Rect2,
	target: Vector2,
	own: PackedVector2Array,
	others: PackedVector2Array,
	signs: Array[Rect2],
	nest: Rect2
) -> float:
	var cost: float = gap(area, target) * COST_FAR * 0.01
	if area.grow(NEAR * 0.5).has_point(target):
		cost += COST_OWN * 10.0
	for ant: Vector2 in own:
		cost += COST_OWN if area.has_point(ant) else 0.0
	for ant: Vector2 in others:
		cost += COST_ANT if area.has_point(ant) else 0.0
	for hidden: Rect2 in signs:
		cost += COST_SIGN if area.intersects(hidden) else 0.0
	var over: Rect2 = area.intersection(nest)
	return cost + COST_NEST * over.get_area() / maxf(nest.get_area(), 1.0)


## Pixels between a rectangle and a point, 0 inside.
static func gap(area: Rect2, point: Vector2) -> float:
	return point.distance_to(point.clamp(area.position, area.end))
