class_name IdleReason
extends RefCounted
## Explains why ants stand still. An ant without a matching rule is no mystery: every rule of
## its caste asks for something that is not true right now. This finds the largest group of
## such ants that have the same reason, names what they miss, and the rule to fill or change.

## NO_RULES: the caste has no rule at all. FINISH: a rule has cards but nothing to do.
## FILL: a row is free for the missing case. CHANGE: the board is full, so a rule must give.
enum Advice { NO_RULES, FINISH, FILL, CHANGE }

## Ants looked at closely, more would not change the answer.
const SAMPLE: int = 90
## A handful of ants or a few in a hundred are no problem worth a word.
const FEWEST: int = 3
const SMALL_SHARE: float = 0.06
const CARRY_FACTS: int = AntLoop.FACT_CARRYING | AntLoop.FACT_EMPTY

var caste: int = 0
## Ants that stand still for this reason.
var count: int = 0
## One of them, close to the middle of the group.
var ant: int = -1
var carrying: bool = false
## Condition cards that are on the board and not true for these ants, from the top rule down.
var unmet: PackedInt32Array = PackedInt32Array()
var advice: Advice = Advice.FILL
## The rule to fill, finish or change.
var rule: int = 0
## Food comes in while they wait, so waiting may well be the plan of the player.
var meant: bool = false


## The biggest group, null when next to nobody stands still. rows: rules the board shows.
static func find(sim: ColonySim, rows: int = RuleSet.MAX_RULES) -> IdleReason:
	var idle: PackedInt32Array = PackedInt32Array()
	for index: int in sim.count:
		if sim.alive[index] != 0 and sim.rule_of[index] == ColonySim.NO_RULE:
			idle.append(index)
	if idle.size() < maxi(FEWEST, ceili(float(sim.alive_count) * SMALL_SHARE)):
		return null
	var step: int = maxi(ceili(float(idle.size()) / float(SAMPLE)), 1)
	var groups: Dictionary[int, PackedInt32Array] = {}
	for at: int in range(0, idle.size(), step):
		var key: int = _key(sim, idle[at])
		var members: PackedInt32Array = groups.get(key, PackedInt32Array())
		members.append(idle[at])
		groups[key] = members
	var best: PackedInt32Array = PackedInt32Array()
	for members: PackedInt32Array in groups.values():
		if members.size() > best.size():
			best = members
	if best.size() * step < FEWEST:
		return null
	var reason: IdleReason = of_ant(sim, middle_of(sim, best), rows)
	reason.count = mini(best.size() * step, idle.size())
	return reason


## Why this one ant stands still.
static func of_ant(sim: ColonySim, index: int, rows: int = RuleSet.MAX_RULES) -> IdleReason:
	var reason: IdleReason = IdleReason.new()
	reason.ant = index
	reason.count = 1
	reason.caste = sim.caste[index]
	reason.carrying = sim.carrying[index] != 0
	var facts: int = AntSenses.facts(sim, index)
	reason.unmet = _unmet(sim.rules, reason.caste, facts)
	reason._advise(sim.rules, facts, clampi(rows, 1, RuleSet.MAX_RULES))
	return reason


## The same for every ant with the same reason, so a view knows when there is a new one.
func key() -> int:
	return hash([caste, carrying, unmet, advice, rule])


## True when the card is one of those that keep a rule of these ants from running.
func blocks(of_caste: int, of_rule: int, card: int, rules: RuleSet) -> bool:
	if of_caste != caste or not unmet.has(card) or not rules.rule_is_active(caste, of_rule):
		return false
	return _is_near(rules, caste, of_rule, carrying)


static func _key(sim: ColonySim, index: int) -> int:
	var facts: int = AntSenses.facts(sim, index)
	var bits: int = 0
	for card: int in _unmet(sim.rules, sim.caste[index], facts):
		bits |= 1 << (card - 1)
	return bits * 4 + sim.caste[index] * 2 + sim.carrying[index]


## A rule for ants with food says nothing to an ant without, and the other way round.
static func _is_near(rules: RuleSet, of_caste: int, of_rule: int, loaded: bool) -> bool:
	var need: int = _needs(rules, of_caste, of_rule)
	return need & (AntLoop.FACT_EMPTY if loaded else AntLoop.FACT_CARRYING) == 0


static func _needs(rules: RuleSet, of_caste: int, of_rule: int) -> int:
	return AntLoop.facts_of(
		rules.card_at(of_caste, of_rule, RuleSet.SLOT_CONDITION_A),
		rules.card_at(of_caste, of_rule, RuleSet.SLOT_CONDITION_B)
	)


static func _unmet(rules: RuleSet, of_caste: int, facts: int) -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	for row: int in RuleSet.MAX_RULES:
		if not rules.rule_is_active(of_caste, row):
			continue
		if not _is_near(rules, of_caste, row, facts & AntLoop.FACT_CARRYING != 0):
			continue
		for slot: int in [RuleSet.SLOT_CONDITION_A, RuleSet.SLOT_CONDITION_B]:
			var card: int = rules.card_at(of_caste, row, slot)
			if card != Cards.NONE and facts & (1 << (card - 1)) == 0 and not list.has(card):
				list.append(card)
	return list


func _advise(rules: RuleSet, facts: int, rows: int) -> void:
	var last: int = -1
	var unfinished: int = -1
	for row: int in RuleSet.MAX_RULES:
		if rules.rule_is_active(caste, row):
			last = row
		elif not rules.rule_is_empty(caste, row) and unfinished < 0:
			unfinished = row
	if unfinished >= 0:
		advice = Advice.FINISH
		rule = unfinished
		return
	if last < 0:
		advice = Advice.NO_RULES
		return
	var free: int = _free_row(rules, last, rows)
	if free >= 0 and not rules.is_full():
		advice = Advice.FILL
		rule = free
		return
	advice = Advice.CHANGE
	rule = _nearest(rules, facts)


## What fits nobody yet belongs below the rules that are there, else in any gap.
func _free_row(rules: RuleSet, last: int, rows: int) -> int:
	for row: int in range(last + 1, rows):
		if rules.rule_is_empty(caste, row):
			return row
	for row: int in mini(last, rows):
		if rules.rule_is_empty(caste, row):
			return row
	return -1


## The rule that fails for the fewest conditions. One the player may not touch comes last.
func _nearest(rules: RuleSet, facts: int) -> int:
	var best: int = 0
	var fewest: int = 1000
	for row: int in RuleSet.MAX_RULES:
		if not rules.rule_is_active(caste, row):
			continue
		var missing: int = _needs(rules, caste, row) & ~facts
		var score: int = 0
		while missing != 0:
			score += 1
			missing &= missing - 1
		score += 0 if _is_near(rules, caste, row, carrying) else 10
		score += 100 if rules.rule_has_lock(caste, row) else 0
		if score < fewest:
			fewest = score
			best = row
	return best


## The member closest to where most of them stand.
static func middle_of(sim: ColonySim, members: PackedInt32Array) -> int:
	var center: Vector2 = Vector2.ZERO
	for index: int in members:
		center += Vector2(sim.x[index], sim.y[index])
	center /= float(members.size())
	var best: int = members[0]
	var gap: float = INF
	for index: int in members:
		var away: float = center.distance_squared_to(Vector2(sim.x[index], sim.y[index]))
		if away < gap:
			gap = away
			best = index
	return best
