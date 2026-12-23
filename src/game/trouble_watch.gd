class_name TroubleWatch
extends RefCounted
## Decides when the player hears about a rule that runs and gets nobody anywhere, see
## RuleTrouble. A crumb brought home, a dead foe, a dug wall or a longer bridge means that the
## program works somehow: then only its pace counts, and it is told as soon as it clearly misses
## the goal, see ColonyForecast. Ants that die are told while they die. Time is the time of the
## colony, so a wrong rule is found out at every speed; the note still stays long enough to be
## read.

const TICKS: int = ColonySim.TICKS_PER_SECOND
## So long without any progress, and so long in the same trouble.
const QUIET_TICKS: int = 7 * TICKS
const LASTING_TICKS: int = 3 * TICKS
## Real seconds: a trouble that is over in a blink is none, and a note can be read.
const PATIENCE: float = 0.8
const READING: float = 8.0
const READING_NUMBERS: float = 12.0
## Dead ants are counted over this long.
const DEADLY_TICKS: int = 12 * TICKS
## Share of the colony that has to die in that time, and never less than a few.
const DEADLY_SHARE: float = 0.16
const DEADLY_FEWEST: int = 6
## Or this part of the losses the goal allows.
const DEADLY_PART: float = 0.5
## A colony that gets something done may be winning a costly fight: it takes so much more.
const DEADLY_WORKING: float = 2.0
## A slow bleed while nothing at all gets done, as a part of the losses the goal allows. Right
## programs lose ants too before they find food, so it is a larger part.
const BLEED_PART: float = 0.75
const SPILLED: int = 8

## What goes wrong, null for nothing.
var trouble: RuleTrouble
## True while the note is open.
var telling: bool = false

var _version: int = -1
var _done: int = 0
var _quiet_since: int = 0
var _same_since: int = 0
var _lasted: float = 0.0
var _left: float = 0.0
var _dropped: int = 0
## Numbers of dead ants by rule, and when they were taken.
var _dead: PackedInt32Array = PackedInt32Array()
var _dead_tick: int = 0
## The same numbers when something got done for the last time.
var _dead_at_work: PackedInt32Array = PackedInt32Array()
var _forecast: ColonyForecast = ColonyForecast.new()
## What was said about the pace of these rules.
var _said: Dictionary[int, bool] = {}


func reset() -> void:
	trouble = null
	telling = false
	_version = -1
	_forecast.reset()
	_done = 0
	_lasted = 0.0
	_left = 0.0


## Looks at the colony again. seconds: since the last look, while the colony was running.
func look(sim: ColonySim, seconds: float) -> void:
	if sim.rules.version != _version:
		_begin(sim)
	var done: int = sim.delivered + sim.kills + sim.bridged + sim.map.dug
	if done != _done:
		_done = done
		_quiet_since = sim.tick
		_dropped = sim.dropped
		_dead_at_work = sim.deaths_under.duplicate()
	var before: int = trouble.key() if trouble != null else -1
	var found: RuleTrouble = _find(sim)
	if found == null:
		if _left <= 0.0:
			trouble = null
		return
	if found.key() != before:
		if _left > 0.0 and found.kind != RuleTrouble.Kind.DEADLY:
			return
		_same_since = sim.tick
		_lasted = 0.0
		_left = 0.0
	trouble = found
	_lasted += seconds
	var sure: bool = found.kind == RuleTrouble.Kind.DEADLY
	sure = sure or (sim.tick - _same_since >= LASTING_TICKS and _lasted >= PATIENCE)
	if sure and not found.slow:
		_left = READING
	elif sure and not _said.has(found.kind):
		# Numbers are said once. The program works somehow, so nobody has to be nagged.
		_said[found.kind] = true
		_left = READING_NUMBERS
	telling = _left > 0.0


## Real time passes. A paused colony keeps its note.
func advance(delta: float, running: bool) -> void:
	if running:
		_left = maxf(_left - delta, 0.0)
	telling = trouble != null and _left > 0.0


func _begin(sim: ColonySim) -> void:
	_version = sim.rules.version
	_said.clear()
	trouble = null
	telling = false
	_quiet_since = sim.tick
	_same_since = sim.tick
	_lasted = 0.0
	_left = 0.0
	_done = sim.delivered + sim.kills + sim.bridged + sim.map.dug
	_dropped = sim.dropped
	_dead = sim.deaths_under.duplicate()
	_dead_at_work = _dead.duplicate()
	_dead_tick = sim.tick


func _find(sim: ColonySim) -> RuleTrouble:
	var enough: int = maxi(DEADLY_FEWEST, ceili(float(sim.alive_count) * DEADLY_SHARE))
	var dying: RuleTrouble = null
	if sim.def.max_deaths > 0:
		# Said while there is still something to save.
		var allowed: float = float(sim.def.max_deaths)
		enough = mini(enough, maxi(ceili(allowed * DEADLY_PART), DEADLY_FEWEST))
		var bleed: int = maxi(ceili(allowed * BLEED_PART), DEADLY_FEWEST)
		dying = RuleTrouble.deadly(sim, _dead_at_work, bleed)
	if dying == null:
		# At 16x the looks are far apart and a count can run longer than it should.
		var long: float = maxf(float(sim.tick - _dead_tick) / float(DEADLY_TICKS), 1.0)
		if sim.tick - _quiet_since < QUIET_TICKS:
			long *= DEADLY_WORKING
		dying = RuleTrouble.deadly(sim, _dead, ceili(float(enough) * long))
	if dying != null:
		return dying
	if sim.tick - _dead_tick >= DEADLY_TICKS:
		_dead = sim.deaths_under.duplicate()
		_dead_tick = sim.tick
	_forecast.look(sim)
	if sim.tick - _quiet_since < QUIET_TICKS:
		return RuleTrouble.behind(sim, _forecast)
	if sim.dropped - _dropped >= SPILLED:
		var at: Vector2 = _loaded_place(sim)
		return RuleTrouble.spilled(sim, sim.dropped - _dropped, at)
	var found: RuleTrouble = RuleTrouble.find(sim)
	return found if found != null else RuleTrouble.behind(sim, _forecast)


## Where food is handled: at an ant that stands at some.
func _loaded_place(sim: ColonySim) -> Vector2:
	for index: int in sim.count:
		if sim.alive[index] != 0 and AntSenses.facts(sim, index) & AntLoop.FACT_SEES_FOOD != 0:
			return Vector2(sim.x[index], sim.y[index])
	return Vector2(sim.map.nest)
