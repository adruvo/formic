class_name ColonyVoice
extends RefCounted
## What the ants have to say right now: why some stand still, or what a rule makes them do in
## vain. One thing at a time. The game shows it over the ants and on the board.

var idle: IdleWatch = IdleWatch.new()
var trouble: TroubleWatch = TroubleWatch.new()

## The note over the ants, null for none.
var notice: AntNotice
## The rule and the cards the board marks, null for none, and whether the note is about them.
var why: IdleReason
var told: bool = false
## The rule that leads nowhere, null for none.
var wrong: RuleTrouble
var anyone_idle: bool = false

## Why the inspected ant stands still.
var _picked: IdleReason
## What the note was made from.
var _noticed: RefCounted


func reset() -> void:
	idle.reset()
	trouble.reset()


## Nothing works and the player may need a hint.
func is_stuck() -> bool:
	return idle.stuck or trouble.telling


## Looks at the colony again. hits: ants by rule since the last look. seconds: since then, while
## the colony was running.
func look(sim: ColonySim, rows: int, hits: PackedInt32Array, seconds: float) -> void:
	anyone_idle = _is_anyone_idle(hits)
	idle.look(sim, rows, seconds, anyone_idle)
	trouble.look(sim, seconds)
	_picked = null


## Real time passes. selected: the inspected ant or -1.
func advance(sim: ColonySim, rows: int, selected: int, delta: float, running: bool) -> void:
	idle.advance(delta, running)
	trouble.advance(delta, running)
	var reason: IdleReason = idle.reason
	told = idle.telling
	if selected >= 0:
		told = sim.rule_of[selected] == ColonySim.NO_RULE
		if told and (_picked == null or _picked.ant != selected):
			_picked = IdleReason.of_ant(sim, selected, rows)
		reason = _picked if told else reason
	wrong = trouble.trouble if trouble.telling else null
	# Ants that die come before ants that wait, else one thing at a time.
	if told and wrong != null and wrong.kind != RuleTrouble.Kind.DEADLY:
		wrong = null
	elif wrong != null:
		told = false
	# Ants that wait while the others bring food are a plan, so the board stays calm.
	why = reason if told or (idle.stuck and wrong == null) else null
	# An inspected ant has its own bubble.
	if told:
		_write(reason)
	else:
		_write(wrong if selected < 0 else null)


func _write(about: RefCounted) -> void:
	if about == _noticed:
		return
	_noticed = about
	notice = null
	if about is IdleReason:
		var reason: IdleReason = about
		notice = AntNotice.of_idle(reason)
	elif about is RuleTrouble:
		var found: RuleTrouble = about
		notice = AntNotice.of_trouble(found)


## A paused colony counts no hits, so whoever stood still is still there.
static func _is_anyone_idle(hits: PackedInt32Array) -> bool:
	var total: int = 0
	for number: int in hits:
		total += number
	for caste: int in RuleSet.CASTES:
		if hits[caste * ColonySim.HIT_STRIDE + RuleSet.MAX_RULES] > 0:
			return true
	return total == 0
