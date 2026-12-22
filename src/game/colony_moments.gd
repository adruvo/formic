class_name ColonyMoments
extends RefCounted
## Notices what deserves to be celebrated in a run: the first food at home, the first ant on a
## trail, a colony that has grown, a slain rival, a red nest that falls. Each of them once, only
## red nests every time. Decides nothing and changes nothing.

const FIRST_FOOD: StringName = &"MOMENT_FOOD"
const FIRST_TRAIL: StringName = &"MOMENT_TRAIL"
const GROWN: StringName = &"MOMENT_GROWN"
const RIVAL: StringName = &"MOMENT_RIVAL"
const NEST_FALLS: StringName = &"MOMENT_HILL"
## The colony has grown when it is this much bigger than at the start.
const GROWTH: float = 1.5
## So many ants on a trail at once are a road, not an accident.
const ROAD_ANTS: int = 6

## What happened since the last look, and where on the map.
var fresh: Array[StringName] = []
var place: Vector2 = Vector2.ZERO

var _seen: Dictionary[StringName, bool] = {}
var _start_size: int = 0
var _hills: int = 0


func reset(sim: ColonySim) -> void:
	fresh.clear()
	_seen.clear()
	_start_size = sim.colony_size()
	_hills = sim.enemies.hills_left()


## events: flat [kind, x, y] groups from ColonySim.take_events().
func look(sim: ColonySim, events: PackedFloat32Array) -> void:
	fresh.clear()
	for start: int in range(0, events.size() - 2, 3):
		var at: Vector2 = Vector2(events[start + 1], events[start + 2])
		match int(events[start]):
			ColonySim.EVENT_DELIVER:
				_first(FIRST_FOOD, at)
			ColonySim.EVENT_ENEMY_DIED:
				var hills: int = sim.enemies.hills_left()
				if hills < _hills:
					_hills = hills
					fresh.append(NEST_FALLS)
					place = at
				else:
					_first(RIVAL, at)
	if float(sim.colony_size()) >= float(_start_size) * GROWTH:
		_first(GROWN, Vector2(sim.map.nest) + Vector2(0.5, 0.5))


## The rules the ants followed lately, from ColonySim.take_rule_hits(), and the ant updates
## each ant had in that time.
func look_at_rules(sim: ColonySim, hits: PackedInt32Array, updates: float) -> void:
	if _seen.has(FIRST_TRAIL) or sim.delivered == 0:
		return
	var walking: int = 0
	for rule: int in RuleSet.MAX_RULES:
		if Cards.channel(sim.rules.card_at(RuleSet.WORKER, rule, RuleSet.SLOT_ACTION)) >= 0:
			walking += hits[rule]
	if float(walking) >= float(ROAD_ANTS) * maxf(updates, 1.0):
		_first(FIRST_TRAIL, Vector2(sim.map.nest) + Vector2(0.5, 0.5))


func _first(moment: StringName, at: Vector2) -> void:
	if _seen.has(moment):
		return
	_seen[moment] = true
	fresh.append(moment)
	place = at
