class_name IdleWatch
extends RefCounted
## Decides when the player hears about ants that stand still. While most of the colony waits
## for a rule and no food comes in, the note stays open. A smaller group is told once for every
## board, for as long as it takes to read it; afterwards only the question marks stay. An
## inspected ant without a rule explains itself as long as it is picked. Standing still can be
## the plan, so nothing here nags.

## Real seconds a reason has to last while the colony runs, and seconds it is shown.
const PATIENCE: float = 1.3
const READING: float = 9.0
## Share of the colony from which on standing still brings the work to an end.
const MOST: float = 0.5
## So long without a crumb brought home means that nothing gets done.
const QUIET: float = 5.0

## What the largest group waits for, null when everybody has something to do.
var reason: IdleReason
## True while the note over the ants is open.
var telling: bool = false

## True while ants stand still and the colony gets nothing done: no time to be polite.
var stuck: bool = false

var _seen: Dictionary[int, bool] = {}
var _version: int = -1
var _lasted: float = 0.0
var _left: float = 0.0
var _delivered: int = 0
## Seconds since food came in.
var _quiet: float = 0.0


func reset() -> void:
	reason = null
	telling = false
	stuck = false
	_delivered = 0
	_quiet = 0.0
	_seen.clear()
	_version = -1
	_lasted = 0.0
	_left = 0.0


## Looks at the colony again. seconds: since the last look, while the colony was running.
## anyone_idle false: no ant was without a rule since then, so there is nobody to look for.
func look(sim: ColonySim, rows: int, seconds: float, anyone_idle: bool = true) -> void:
	if sim.rules.version != _version:
		_version = sim.rules.version
		_seen.clear()
		_lasted = 0.0
		_left = 0.0
	var before: int = reason.key() if reason != null else 0
	reason = IdleReason.find(sim, rows) if anyone_idle else null
	if reason == null or reason.key() != before:
		_lasted = 0.0
		_left = 0.0
	else:
		_lasted += seconds
	_quiet = _quiet + seconds if sim.delivered == _delivered else 0.0
	_delivered = sim.delivered
	if reason != null:
		reason.meant = sim.delivered > 0 and _quiet < QUIET
	stuck = reason != null and _is_most(sim) and _quiet >= QUIET
	if reason != null and _lasted >= PATIENCE and not _seen.has(reason.key()):
		_seen[reason.key()] = true
		_left = READING
	elif stuck and _seen.has(reason.key()):
		_left = READING
	telling = _left > 0.0


func _is_most(sim: ColonySim) -> bool:
	return float(reason.count) >= float(sim.alive_count) * MOST


## Real time passes. A paused colony keeps its note.
func advance(delta: float, running: bool) -> void:
	if running:
		_left = maxf(_left - delta, 0.0)
	telling = _left > 0.0
