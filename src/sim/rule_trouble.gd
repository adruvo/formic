class_name RuleTrouble
extends RefCounted
## Finds a rule that runs and gets nobody anywhere: ants go home inside the nest, walk past the
## food they see, stroll about with full jaws, follow a trail that nobody lays, or walk into
## their death. It says what happens and which rule does it, never which card would help.
## Whether it is worth a word is up to TroubleWatch.

## HOME: at the nest, and the rule sends them to the nest. FULL: the same with food in the jaws.
## STRAY: they carry food anywhere but home. PASS: food in sight, and the rule walks by.
## EMPTY: they put food down and carry none. SPILL: food falls down away from the nest.
## NO_TRAIL: nobody lays the trail they follow. STRANGE: strangers laid it.
## DEADLY: ants die, most of them under one rule.
## The rest is said only when the colony will miss its goal at this pace, see ColonyForecast.
## HIDDEN: a rule that takes every ant stands over another one. LATE: too little food comes in.
## FOES, HILLS: they stand and nobody gets them down. BLEEDING: too many will be dead.
## LARDER: the store that has to last is empty.
enum Kind {
	HOME,
	FULL,
	STRAY,
	PASS,
	EMPTY,
	SPILL,
	NO_TRAIL,
	STRANGE,
	DEADLY,
	HIDDEN,
	LATE,
	FOES,
	HILLS,
	BLEEDING,
	LARDER,
}

## Ants looked at closely, more would not change the answer.
const SAMPLE: int = 120
## Share of the colony that has to be in the same trouble.
const SHARE: float = 0.34
## The same when the goal is out of reach anyway.
const SHARE_LATE: float = 0.2
## Staying at home can be the plan while a few others work, so nearly all
## workers have to do it.
const SHARE_HOME: float = 0.9
const FEWEST: int = 5
## Good reasons to be at home or to leave food alone.
const SHELTERED: int = (
	AntLoop.FACT_STORM | AntLoop.FACT_ENEMY | AntLoop.FACT_HUNGRY | AntLoop.FACT_HURT
)

var kind: Kind = Kind.HOME
var caste: int = 0
var rule: int = 0
## The action card of the rule.
var action: int = Cards.NONE
## What is true for these ants, as cards.
var truths: PackedInt32Array = PackedInt32Array()
## Ants in this trouble. For SPILL crumbs, for DEADLY dead ants, for LATE the food there will
## be, for FOES and HILLS those that stand, for BLEEDING the ants that will be dead.
var count: int = 0
## What the scenario asks for, or allows. Only for LATE and BLEEDING.
var goal: int = 0
## The rule that never gets its turn. Only for HIDDEN.
var below: int = 0
## The colony works, only not well enough for the goal.
var slow: bool = false
## Ants that show it, the first one in the middle of the group. For DEADLY those that
## still follow the rule.
var members: PackedInt32Array = PackedInt32Array()
## Where it happens, in cells.
var place: Vector2 = Vector2.ZERO
var share: float = 0.0


## The trouble most ants are in, null when they all get something done.
static func find(sim: ColonySim, enough: float = SHARE) -> RuleTrouble:
	var step: int = maxi(ceili(float(sim.count) / float(SAMPLE)), 1)
	var groups: Dictionary[int, PackedInt32Array] = {}
	for index: int in range(0, sim.count, step):
		if sim.alive[index] == 0 or sim.rule_of[index] >= RuleSet.MAX_RULES:
			continue
		var found: int = _of_ant(sim, index)
		if found < 0:
			continue
		var key: int = found * 16 + sim.caste[index] * 8 + sim.rule_of[index]
		var members: PackedInt32Array = groups.get(key, PackedInt32Array())
		members.append(index)
		groups[key] = members
	var best: int = -1
	for key: int in groups:
		if best < 0 or groups[key].size() > groups[best].size():
			best = key
	if best < 0:
		return null
	var ants: PackedInt32Array = groups[best]
	var part: float = float(ants.size() * step) / float(maxi(sim.alive_count, 1))
	@warning_ignore("integer_division")
	var home: bool = best / 16 == Kind.HOME
	# Where a full larder has to last, nobody has to go out.
	if home and sim.def.goal_hold:
		return null
	if home:
		@warning_ignore("integer_division")
		var of_caste: int = (best / 8) % 2
		# Soldiers at the door are a guard.
		if of_caste == RuleSet.SOLDIER:
			return null
		part = float(ants.size() * step) / float(maxi(sim.alive_of(of_caste), 1))
	if ants.size() * step < FEWEST or part < (SHARE_HOME if home else enough):
		return null
	@warning_ignore("integer_division")
	var trouble: RuleTrouble = _make(sim, (best / 16) as Kind, (best / 8) % 2, best % 8)
	trouble.count = mini(ants.size() * step, sim.alive_count)
	trouble.share = minf(part, 1.0)
	trouble._gather(sim, ants)
	return trouble


## Ants died since the counts of `before` were taken, most of them under one rule. null when
## it were no more than `enough` or no rule stands out.
static func deadly(sim: ColonySim, before: PackedInt32Array, enough: int) -> RuleTrouble:
	var total: int = 0
	var worst: int = 0
	for at: int in sim.deaths_under.size():
		var died: int = sim.deaths_under[at] - before[at]
		total += died
		if died > sim.deaths_under[worst] - before[worst]:
			worst = at
	var most: int = sim.deaths_under[worst] - before[worst]
	@warning_ignore("integer_division")
	var of_caste: int = worst / ColonySim.HIT_STRIDE
	var row: int = worst % ColonySim.HIT_STRIDE
	if total <= enough or most * 2 < total or row >= RuleSet.MAX_RULES:
		return null
	if not sim.rules.rule_is_active(of_caste, row):
		return null
	var trouble: RuleTrouble = _make(sim, Kind.DEADLY, of_caste, row)
	trouble.count = most
	trouble.share = 1.0
	trouble.place = Vector2(sim.map.nest)
	trouble._gather_followers(sim)
	return trouble


## The goal is out of reach at this pace: what stands in the way, from the plainest thing to
## the rule that keeps most ants busy.
static func behind(sim: ColonySim, forecast: ColonyForecast) -> RuleTrouble:
	var found: RuleTrouble = _in_the_way(sim, forecast)
	if found != null:
		found.slow = true
	return found


static func _in_the_way(sim: ColonySim, forecast: ColonyForecast) -> RuleTrouble:
	if forecast.misses == ColonyForecast.Goal.LOSSES:
		return _of_busiest(sim, Kind.BLEEDING, _busiest(sim.deaths_under), forecast)
	var hidden: RuleTrouble = null
	if forecast.tight or forecast.misses != ColonyForecast.Goal.NONE:
		hidden = _hidden(sim)
	if hidden != null or forecast.misses == ColonyForecast.Goal.NONE:
		return hidden
	if forecast.misses == ColonyForecast.Goal.FOOD:
		var found: RuleTrouble = find(sim, SHARE_LATE)
		if found != null:
			return found
	# Fighting is what soldiers are for.
	var fights: bool = (
		forecast.misses == ColonyForecast.Goal.FOES or forecast.misses == ColonyForecast.Goal.HILLS
	)
	var asked: int = -1
	if fights and sim.alive_of(RuleSet.SOLDIER) > 0:
		asked = RuleSet.SOLDIER
	var ants: PackedInt32Array = PackedInt32Array()
	ants.resize(RuleSet.CASTES * ColonySim.HIT_STRIDE)
	for index: int in sim.count:
		if sim.alive[index] != 0 and (asked < 0 or sim.caste[index] == asked):
			var row: int = mini(sim.rule_of[index], RuleSet.MAX_RULES)
			ants[sim.caste[index] * ColonySim.HIT_STRIDE + row] += 1
	var kind_of: Dictionary[ColonyForecast.Goal, Kind] = {
		ColonyForecast.Goal.FOOD: Kind.LATE,
		ColonyForecast.Goal.FOES: Kind.FOES,
		ColonyForecast.Goal.HILLS: Kind.HILLS,
		ColonyForecast.Goal.LARDER: Kind.LARDER,
	}
	return _of_busiest(sim, kind_of[forecast.misses], _busiest(ants), forecast)


## A rule without a condition over other rules: every ant stops there.
static func _hidden(sim: ColonySim) -> RuleTrouble:
	for of_caste: int in RuleSet.CASTES:
		var always: int = sim.rules.first_always(of_caste)
		if always < 0:
			continue
		for row: int in range(always + 1, RuleSet.MAX_RULES):
			if sim.rules.rule_is_active(of_caste, row):
				var trouble: RuleTrouble = _make(sim, Kind.HIDDEN, of_caste, always)
				trouble.below = row
				trouble._gather_followers(sim)
				return trouble
	return null


## Index of the rule with the highest number, -1 when there is none.
static func _busiest(numbers: PackedInt32Array) -> int:
	var best: int = -1
	for at: int in numbers.size():
		if at % ColonySim.HIT_STRIDE == RuleSet.MAX_RULES or numbers[at] <= 0:
			continue
		if best < 0 or numbers[at] > numbers[best]:
			best = at
	return best


static func _of_busiest(
	sim: ColonySim, of_kind: Kind, at: int, forecast: ColonyForecast
) -> RuleTrouble:
	if at < 0:
		return null
	@warning_ignore("integer_division")
	var of_caste: int = at / ColonySim.HIT_STRIDE
	var row: int = at % ColonySim.HIT_STRIDE
	if not sim.rules.rule_is_active(of_caste, row):
		return null
	var trouble: RuleTrouble = _make(sim, of_kind, of_caste, row)
	trouble.count = forecast.expected
	trouble.goal = forecast.wanted
	trouble._gather_followers(sim)
	return trouble


## Food that is put down again and again away from the nest, under the rule that does it.
static func spilled(sim: ColonySim, crumbs: int, at: Vector2) -> RuleTrouble:
	for of_caste: int in RuleSet.CASTES:
		for row: int in RuleSet.MAX_RULES:
			if sim.rules.card_at(of_caste, row, RuleSet.SLOT_ACTION) != Cards.A_DROP:
				continue
			var trouble: RuleTrouble = _make(sim, Kind.SPILL, of_caste, row)
			trouble.count = crumbs
			trouble.share = 1.0
			trouble.place = at
			return trouble
	return null


## The same for every trouble of the same kind with the same rule.
func key() -> int:
	return kind * 16 + caste * 8 + rule


## The letter of the trail the rule follows, "" when it follows none.
func trail() -> String:
	var channel: int = Cards.channel(action)
	return "ABC"[channel] if channel >= 0 else ""


static func _make(sim: ColonySim, of_kind: Kind, of_caste: int, row: int) -> RuleTrouble:
	var trouble: RuleTrouble = RuleTrouble.new()
	trouble.kind = of_kind
	trouble.caste = of_caste
	trouble.rule = row
	trouble.action = sim.rules.card_at(of_caste, row, RuleSet.SLOT_ACTION)
	match of_kind:
		Kind.HOME:
			trouble.truths = PackedInt32Array([Cards.C_AT_NEST])
		Kind.FULL:
			trouble.truths = PackedInt32Array([Cards.C_CARRYING, Cards.C_AT_NEST])
		Kind.STRAY:
			trouble.truths = PackedInt32Array([Cards.C_CARRYING])
		Kind.PASS:
			trouble.truths = PackedInt32Array([Cards.C_SEES_FOOD])
		Kind.EMPTY:
			trouble.truths = PackedInt32Array([Cards.C_NOT_CARRYING])
	return trouble


## Everybody who follows the rule right now.
func _gather_followers(sim: ColonySim) -> void:
	place = Vector2(sim.map.nest)
	var others: PackedInt32Array = PackedInt32Array()
	for index: int in sim.count:
		if sim.alive[index] != 0 and sim.rule_of[index] == rule and sim.caste[index] == caste:
			others.append(index)
	if not others.is_empty():
		_gather(sim, others)


func _gather(sim: ColonySim, ants: PackedInt32Array) -> void:
	var middle: int = IdleReason.middle_of(sim, ants)
	members = PackedInt32Array([middle])
	for index: int in ants:
		if index != middle:
			members.append(index)
	place = Vector2(sim.x[middle], sim.y[middle])


## The kind of trouble one ant is in, -1 for none.
static func _of_ant(sim: ColonySim, index: int) -> int:
	var rules: RuleSet = sim.rules
	var of_caste: int = sim.caste[index]
	var card: int = rules.card_at(of_caste, sim.rule_of[index], RuleSet.SLOT_ACTION)
	var facts: int = AntSenses.facts(sim, index)
	if facts & SHELTERED != 0:
		return -1
	var home: bool = facts & AntLoop.FACT_AT_NEST != 0
	if sim.carrying[index] != 0:
		if card == Cards.A_GO_HOME:
			return Kind.FULL if home else -1
		return Kind.STRAY if card == Cards.A_WANDER or card == Cards.A_GRAB else -1
	if card == Cards.A_DROP:
		return Kind.EMPTY
	if card == Cards.A_GO_HOME and home:
		return Kind.HOME
	if card != Cards.A_WANDER and card != Cards.A_GO_HOME and Cards.channel(card) < 0:
		return -1
	if facts & AntLoop.FACT_SEES_FOOD != 0 and _is_good_food(sim, index):
		return Kind.PASS
	if Cards.kind(card) == Cards.Kind.ACTION and Cards.channel(card) >= 0:
		return _of_follower(sim, Cards.channel(card), facts)
	return -1


static func _of_follower(sim: ColonySim, channel: int, facts: int) -> int:
	if lays(sim.rules, channel):
		return -1
	for scent: Vector4i in sim.def.scents:
		if scent.w == channel:
			return Kind.STRANGE
	return Kind.NO_TRAIL if facts & (AntLoop.FACT_SMELLS_A << channel) == 0 else -1


## True when a rule of any caste leaves this trail.
static func lays(rules: RuleSet, channel: int) -> bool:
	for of_caste: int in RuleSet.CASTES:
		for row: int in RuleSet.MAX_RULES:
			if not rules.rule_is_active(of_caste, row):
				continue
			if rules.card_at(of_caste, row, RuleSet.SLOT_MARKER) == Cards.M_LAY_A + channel:
				return true
	return false


static func _is_good_food(sim: ColonySim, index: int) -> bool:
	var cell: int = int(sim.y[index]) * WorldMap.W + int(sim.x[index])
	return sim.map.poison[sim.map.food_near[cell]] == 0
