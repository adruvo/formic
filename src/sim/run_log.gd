class_name RunLog
extends RefCounted
## How far a run was on its goal at every moment, so that the result can show when the colony
## began to work and when it stopped. Counts food, or dead foes where no food is asked for.

## Colony seconds between two points of the curve.
const EVERY: float = 2.0

## Colony seconds and the number reached, one pair for each point.
var points: PackedVector2Array = PackedVector2Array()
var goal: int = 0


## Writes down where the colony stands, at most every EVERY seconds. last: the run is over.
func note(sim: ColonySim, last: bool = false) -> void:
	goal = maxi(goal_of(sim.def), 1)
	var now: float = sim.seconds()
	if not last and not points.is_empty() and now - points[-1].x < EVERY:
		return
	points.append(Vector2(now, float(value_of(sim))))


func seconds() -> float:
	return points[-1].x if not points.is_empty() else 0.0


## The highest number of the run, at least the goal.
func top() -> float:
	var most: float = float(goal)
	for point: Vector2 in points:
		most = maxf(most, point.y)
	return most


static func value_of(sim: ColonySim) -> int:
	return sim.kills if counts_foes(sim.def) else sim.stock


static func goal_of(def: ScenarioDef) -> int:
	return def.goal_kills if counts_foes(def) else def.goal_food


static func counts_foes(def: ScenarioDef) -> bool:
	return def.goal_food <= 0 and def.goal_kills > 0
