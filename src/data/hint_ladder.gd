class_name HintLadder
extends RefCounted
## Escalating help for a scenario. Compares the player's board with the reference solution
## and finds the next missing step, then shows it in three levels: a nudge in words, the
## slot, and finally the card itself. It climbs when the player asks or is stuck for a
## while, and starts low again with every step that is done.

enum Level { NONE, NUDGE, SLOT, CARD }
## TAKE_AWAY: the known program is on the board, together with a rule that it does not have.
enum Kind { PLACE, MOVE_UP, TAKE_AWAY }

const SECONDS_PER_LEVEL: float = 40.0

var def: ScenarioDef
var level: Level = Level.NONE
## The next step. For MOVE_UP and TAKE_AWAY only caste and rule count.
var kind: Kind = Kind.PLACE
var caste: int = 0
var rule: int = 0
var slot: int = 0
var card: int = Cards.NONE
## On a board that starts empty the help says nothing by itself: the player is inventing, and
## another program than the known one may be on its way.
var quiet: bool = false
## Runs that were lost on this board.
var losses: int = 0

var _asked: bool = false
var _waited: float = 0.0


func _init(scenario: ScenarioDef) -> void:
	def = scenario
	quiet = def.is_open_board()


## Looks at the board again. Returns true when the step or the level changed.
func update(rules: RuleSet) -> bool:
	var before: Array = [level, kind, caste, rule, slot, card]
	var found: bool = _find_step(rules)
	if not found and not _find_extra(rules):
		level = Level.NONE
		_waited = 0.0
		return before[0] != level
	if level == Level.NONE or before.slice(1) != [kind, caste, rule, slot, card]:
		level = _first_level() if found else Level.CARD
		# A rule of one's own may work as well, so nobody is told before it failed.
		quiet = losses == 0 if not found else def.is_open_board()
		quiet = quiet and not _asked
		_waited = 0.0
	return before != [level, kind, caste, rule, slot, card]


## Time passes while the colony runs. Returns true when the help got more concrete.
func advance(delta: float) -> bool:
	if level == Level.NONE or level == Level.CARD or quiet:
		return false
	_waited += delta
	return _waited >= SECONDS_PER_LEVEL and ask()


## The player wants more help now. Returns false when there is nothing more to show.
func ask() -> bool:
	if level == Level.NONE:
		return false
	if quiet:
		quiet = false
		_asked = def.is_open_board()
		return true
	if level == Level.CARD:
		return false
	level = (level + 1) as Level
	_waited = 0.0
	return true


## After a loss the help starts one level higher.
func count_loss() -> bool:
	losses += 1
	if def.is_open_board():
		return false
	if kind == Kind.TAKE_AWAY and quiet:
		return ask()
	return level == Level.NUDGE and ask()


func _first_level() -> Level:
	return (
		maxi(def.hint_level, Level.SLOT if losses > 1 and not def.is_open_board() else Level.NUDGE)
		as Level
	)


func _find_step(rules: RuleSet) -> bool:
	if def.is_sandbox:
		return false
	var target: RuleSet = def.solved_rules()
	for of_caste: int in RuleSet.CASTES:
		for row: int in RuleSet.MAX_RULES:
			if target.rule_is_empty(of_caste, row):
				continue
			if _row_of(rules, target, of_caste, row) < 0:
				return _missing_card(rules, target, of_caste, row)
	for of_caste: int in RuleSet.CASTES:
		if _find_misplaced(rules, target, of_caste):
			return true
	return false


## A rule on top of the known program, the uppermost one. It may well be why nothing works.
func _find_extra(rules: RuleSet) -> bool:
	if def.is_sandbox:
		return false
	var target: RuleSet = def.solved_rules()
	for of_caste: int in RuleSet.CASTES:
		if target.is_empty_for(of_caste):
			continue
		for row: int in RuleSet.MAX_RULES:
			if not rules.rule_is_active(of_caste, row) or rules.rule_has_lock(of_caste, row):
				continue
			if _row_of(target, rules, of_caste, row) < 0:
				kind = Kind.TAKE_AWAY
				caste = of_caste
				rule = row
				slot = RuleSet.SLOT_ACTION
				card = Cards.NONE
				return true
	return false


## The row in which the board holds a whole rule of the solution, -1 when nowhere.
func _row_of(rules: RuleSet, target: RuleSet, of_caste: int, row: int) -> int:
	for candidate: int in RuleSet.MAX_RULES:
		if _same_rule(rules, candidate, target, row, of_caste):
			return candidate
	return -1


func _same_rule(a: RuleSet, row_a: int, b: RuleSet, row_b: int, of_caste: int) -> bool:
	var when_a: Array = [a.card_at(of_caste, row_a, 0), a.card_at(of_caste, row_a, 1)]
	var when_b: Array = [b.card_at(of_caste, row_b, 0), b.card_at(of_caste, row_b, 1)]
	when_a.sort()
	when_b.sort()
	return (
		when_a == when_b
		and a.card_at(of_caste, row_a, 2) == b.card_at(of_caste, row_b, 2)
		and a.card_at(of_caste, row_a, 3) == b.card_at(of_caste, row_b, 3)
	)


func _missing_card(rules: RuleSet, target: RuleSet, of_caste: int, row: int) -> bool:
	var into: int = _best_row(rules, target, of_caste, row)
	for of_slot: int in RuleSet.STRIDE:
		var wanted: int = target.card_at(of_caste, row, of_slot)
		if wanted == Cards.NONE or rules.card_at(of_caste, into, of_slot) == wanted:
			continue
		if rules.is_locked(of_caste, into, of_slot):
			continue
		kind = Kind.PLACE
		caste = of_caste
		rule = into
		slot = of_slot
		card = wanted
		return true
	return false


## The row to build a missing rule in: one that was begun, else its own, else a free one.
func _best_row(rules: RuleSet, target: RuleSet, of_caste: int, row: int) -> int:
	var best: int = row
	var best_score: int = -100
	for candidate: int in RuleSet.MAX_RULES:
		var score: int = 1 if candidate == row else 0
		for other: int in RuleSet.MAX_RULES:
			var taken: bool = not target.rule_is_empty(of_caste, other)
			if taken and _same_rule(rules, candidate, target, other, of_caste):
				score -= 50
		for of_slot: int in RuleSet.STRIDE:
			var there: int = rules.card_at(of_caste, candidate, of_slot)
			if there == Cards.NONE:
				continue
			score += 3 if there == target.card_at(of_caste, row, of_slot) else -2
			if rules.is_locked(of_caste, candidate, of_slot):
				score -= 0 if there == target.card_at(of_caste, row, of_slot) else 50
		if score > best_score:
			best_score = score
			best = candidate
	return best


## All rules are there but in the wrong order: the first one that must go up.
func _find_misplaced(rules: RuleSet, target: RuleSet, of_caste: int) -> bool:
	var rows: PackedInt32Array = PackedInt32Array()
	for row: int in RuleSet.MAX_RULES:
		if not target.rule_is_empty(of_caste, row):
			rows.append(_row_of(rules, target, of_caste, row))
	for index: int in rows.size():
		for later: int in range(index + 1, rows.size()):
			if rows[index] > rows[later]:
				kind = Kind.MOVE_UP
				caste = of_caste
				rule = rows[index]
				slot = RuleSet.SLOT_ACTION
				card = Cards.NONE
				return true
	return false
