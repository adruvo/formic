class_name ColonyForecast
extends RefCounted
## Where a run ends if the colony goes on like in the last while: how much food there will be,
## how many ants will be dead, whether the foes will still stand. It names a goal that will be
## missed only when the pace has been too low for a good part of the run. Everything here was
## measured on known programs, laid early, late and card by card: see docs/plan.md for how many
## bad ones it finds and how many good ones it takes for bad.

## LARDER: the store that has to last is empty.
enum Goal { NONE, FOOD, FOES, HILLS, LOSSES, LARDER }

const TICKS: int = ColonySim.TICKS_PER_SECOND
const EVERY: int = 2 * TICKS
## The last while, as a part of the time limit, and the later half of it. The better of the two
## paces counts, because a road that has just been found speeds up.
const WINDOW: float = 0.2
const RECENT: float = 0.1
## So much of the time has to be over before anything is said.
const FROM: float = 0.5
## Below this share of the goal the pace is clearly too low. Later the forecast is better.
const SHORT: float = 0.75
const SHORT_LATER: float = 0.95
const LATER: float = 0.85
## Above this multiple of the allowed losses the colony clearly bleeds too much.
const OVER: float = 1.3
## Foes and hills fall late in many good programs.
const FIGHT_FROM: float = 0.7
## The forecast has to stay bad for this part of the time.
const LASTING: float = 0.12
## A rule that never gets its turn is a plain mistake, so less proof is needed.
const HIDDEN_FROM: float = 0.4
const HIDDEN_LASTING: float = 0.08
const EMPTY_TICKS: int = 3 * TICKS

## The goal that will be missed.
var misses: Goal = Goal.NONE
## True when the food will not be enough at this pace, long before that is certain.
var tight: bool = false
## What there will be in the end, and what the scenario wants or allows.
var expected: int = 0
var wanted: int = 0

var _notes: Array[Note] = []
var _version: int = -1
## Since when every single goal looks bad, -1 for not at all.
var _since: Dictionary[Goal, int] = {}
var _tight_since: int = -1


class Note:
	extends RefCounted
	var tick: int = 0
	var stock: int = 0
	var kills: int = 0
	var losses: int = 0
	var hills: int = 0


func reset() -> void:
	_version = -1


func look(sim: ColonySim) -> void:
	if sim.rules.version != _version:
		_version = sim.rules.version
		_notes.clear()
		_since.clear()
		_tight_since = -1
	if _notes.is_empty() or sim.tick - _notes[-1].tick >= EVERY:
		_notes.append(_note(sim))
	misses = Goal.NONE
	tight = false
	var limit: float = float(sim.def.time_limit * TICKS)
	if limit > 0.0:
		_judge(sim, limit)


func _note(sim: ColonySim) -> Note:
	var note: Note = Note.new()
	note.tick = sim.tick
	note.stock = sim.stock
	note.kills = sim.kills
	note.losses = sim.losses()
	note.hills = _hill_strength(sim)
	return note


## The first goal that is out of reach. Losses come first: they end a run early.
func _judge(sim: ColonySim, limit: float) -> void:
	var def: ScenarioDef = sim.def
	var larder: bool = def.goal_hold and sim.stock == 0
	if _lasts(Goal.LARDER, larder, sim.tick, EMPTY_TICKS):
		_name(Goal.LARDER, 0, def.goal_food)
	var before: Note = _note_before(sim.tick - int(limit * WINDOW))
	if before == null:
		return
	var now: Note = _note(sim)
	var recent: Note = _note_before(sim.tick - int(limit * RECENT))
	var part: float = float(sim.tick) / limit
	var rest: float = limit - float(sim.tick)
	var pace: float = maxf(_pace(before, now), _pace(recent, now))
	var stock: float = float(now.stock) + pace * rest
	var left: float = maxf(float(def.goal_food - now.stock), 0.0)
	var lasting: int = int(limit * LASTING)
	var grown: float = clampf((part - FROM) / (LATER - FROM), 0.0, 1.0)
	var enough: float = float(def.goal_food) * lerpf(SHORT, SHORT_LATER, grown)
	var late: bool = part >= FROM and left > 0.0 and stock < enough
	var stands: bool = part >= FIGHT_FROM and now.kills < def.goal_kills
	stands = stands and now.kills == before.kills
	var hills: bool = part >= FIGHT_FROM and def.goal_hill and now.hills > 0
	hills = hills and now.hills >= before.hills
	var dead: float = float(now.losses)
	if def.max_deaths > 0:
		# A good colony is done long before the time is up, and a fight is over at some time.
		var ends_in: float = rest
		if not def.goal_hold and pace > 0.0:
			ends_in = minf(rest, left / pace)
		var dying: float = float(now.losses - before.losses) / float(now.tick - before.tick)
		dead += minf(dying, float(now.losses) / float(now.tick)) * ends_in
	var bleeds: bool = def.max_deaths > 0 and part >= FROM and now.losses * 2 > def.max_deaths
	bleeds = bleeds and dead > float(def.max_deaths) * OVER
	# Asked one by one, so that each of them keeps its own time.
	if _lasts(Goal.HILLS, hills, sim.tick, lasting):
		_name(Goal.HILLS, sim.enemies.hills_left(), 0)
	if _lasts(Goal.FOES, stands, sim.tick, lasting):
		_name(Goal.FOES, def.goal_kills - now.kills, 0)
	if _lasts(Goal.FOOD, late, sim.tick, lasting):
		# A number that never rests is hard to read.
		_name(Goal.FOOD, maxi(roundi(stock / 5.0) * 5, 0), def.goal_food)
	if _lasts(Goal.LOSSES, bleeds, sim.tick, lasting):
		_name(Goal.LOSSES, roundi(dead / 5.0) * 5, def.max_deaths)
	if part < HIDDEN_FROM or left <= 0.0 or stock >= float(def.goal_food):
		_tight_since = -1
	elif _tight_since < 0:
		_tight_since = sim.tick
	tight = _tight_since >= 0 and sim.tick - _tight_since >= int(limit * HIDDEN_LASTING)


func _name(goal: Goal, number: int, asked: int) -> void:
	misses = goal
	expected = number
	wanted = asked


func _lasts(goal: Goal, bad: bool, tick: int, long: int) -> bool:
	if not bad:
		_since.erase(goal)
		return false
	if not _since.has(goal):
		_since[goal] = tick
	return tick - _since[goal] >= long


## The youngest note that is at least that old, null when the rules are younger.
func _note_before(tick: int) -> Note:
	for at: int in range(_notes.size() - 1, -1, -1):
		if _notes[at].tick <= tick:
			return _notes[at]
	return null


static func _pace(from: Note, to: Note) -> float:
	return float(to.stock - from.stock) / float(maxi(to.tick - from.tick, 1))


static func _hill_strength(sim: ColonySim) -> int:
	var left: int = 0
	var enemies: EnemySwarm = sim.enemies
	for index: int in enemies.count:
		if enemies.kind[index] == EnemySwarm.HILL and enemies.alive[index] != 0:
			left += enemies.hp[index]
	return left
