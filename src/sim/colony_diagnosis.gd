class_name ColonyDiagnosis
extends RefCounted
## Explains in one concrete line why a colony is failing. Looks at what happened in the run
## (food picked up, delivered, how the ants died, which rules ran) and at the program, and
## names the first problem that explains the result.

## Translation key, always set.
var key: String = "DIAG_SLOW"
## Values for the placeholders of the text.
var values: Dictionary = {}


static func of(sim: ColonySim) -> ColonyDiagnosis:
	var result: ColonyDiagnosis = ColonyDiagnosis.new()
	result.key = result._find(sim)
	return result


func _find(sim: ColonySim) -> String:
	var rules: RuleSet = sim.rules
	if _active_rules(rules, RuleSet.WORKER) == 0:
		return "DIAG_NO_RULES"
	var found: String = ""
	if (
		sim.lose_reason == ColonySim.LoseReason.LOSSES
		or sim.lose_reason == ColonySim.LoseReason.EXTINCT
	):
		found = _deaths(sim)
	if found.is_empty() and sim.spoiled * ColonySim.SPOILS > sim.stock:
		values = {"count": sim.spoiled}
		found = "DIAG_SPOILED"
	if found.is_empty():
		found = _hidden_rule(rules)
	if found.is_empty() and sim.map.has_work and sim.delivered < sim.def.goal_food:
		found = _barrier(sim)
	if found.is_empty():
		found = _food_chain(sim)
	if found.is_empty() and sim.def.goal_hill and sim.enemies.hills_left() > 0:
		values = {"count": sim.enemies.hills_left()}
		found = "DIAG_HILL_LEFT" if _uses(rules, Cards.A_ATTACK) else "DIAG_NO_ATTACK"
	if found.is_empty() and sim.def.goal_kills > sim.kills:
		found = _fight(sim)
	if found.is_empty():
		found = _trails(sim)
	return found if not found.is_empty() else _leftovers(sim)


## Too many ants died: name the most common cause and what is missing against it.
func _deaths(sim: ColonySim) -> String:
	var rules: RuleSet = sim.rules
	var by: PackedInt32Array = sim.deaths_by
	var worst: int = maxi(maxi(by[0], by[1]), maxi(by[2], by[3]))
	if worst == 0:
		return ""
	values = {"count": worst}
	if worst == by[ColonySim.DeathCause.FROZEN]:
		return "DIAG_FROZEN" if not _uses(rules, Cards.C_STORM) else "DIAG_FROZEN_LATE"
	if worst == by[ColonySim.DeathCause.DROWNED]:
		return "DIAG_DROWNED" if not _uses(rules, Cards.C_STORM) else "DIAG_DROWNED_LATE"
	if worst == by[ColonySim.DeathCause.STARVED]:
		return "DIAG_STARVED" if not _uses(rules, Cards.C_HUNGRY) else "DIAG_STARVED_LATE"
	# Never ask for a card that the scenario does not offer.
	var run: String = "DIAG_BITTEN" if sim.def.cards.has(Cards.A_FLEE) else "DIAG_BITTEN_AWAY"
	if not _uses(rules, Cards.A_FLEE) and not _uses(rules, Cards.A_ATTACK):
		var fights: bool = sim.def.uses_soldiers and sim.def.cards.has(Cards.A_ATTACK)
		return "DIAG_NO_ATTACK" if fights and run != "DIAG_BITTEN" else run
	if sim.def.uses_soldiers and not _caste_uses(rules, RuleSet.SOLDIER, Cards.A_ATTACK):
		return "DIAG_NO_ATTACK"
	return run if not _uses(rules, Cards.A_FLEE) else "DIAG_BITTEN_STILL"


## A rule without conditions always runs, so nothing below it ever does.
func _hidden_rule(rules: RuleSet) -> String:
	var always: int = rules.first_always(RuleSet.WORKER)
	if always < 0:
		return ""
	for below: int in range(always + 1, RuleSet.MAX_RULES):
		if rules.rule_is_active(RuleSet.WORKER, below):
			values = {"rule": always + 1, "below": below + 1}
			return "DIAG_HIDDEN_RULE"
	return ""


## Follows the food: found, picked up, carried home, dropped in the nest.
func _food_chain(sim: ColonySim) -> String:
	if sim.def.goal_food <= 0 or sim.stock >= sim.def.goal_food:
		return ""
	var rules: RuleSet = sim.rules
	if not _uses(rules, Cards.A_GRAB):
		return "DIAG_NO_GRAB"
	if sim.picked == 0:
		return "DIAG_IDLE" if _idle_share(sim) > 0.5 else "DIAG_NEVER_FOUND"
	if not _uses(rules, Cards.A_DROP):
		return "DIAG_NO_DROP"
	if sim.dropped > sim.delivered:
		values = {"count": sim.dropped}
		return "DIAG_DROPPED_EARLY"
	if not _uses(rules, Cards.A_GO_HOME) and sim.def.cards.has(Cards.A_GO_HOME):
		return "DIAG_NO_HOME"
	if sim.delivered * 4 < sim.picked and sim.delivered < 10:
		return "DIAG_CARRY_STUCK"
	return "DIAG_IDLE" if _idle_share(sim) > 0.4 else ""


## Clay or water nobody works on.
func _barrier(sim: ColonySim) -> String:
	var rules: RuleSet = sim.rules
	if sim.def.cards.has(Cards.A_DIG) and not sim.def.clay_rects.is_empty() and sim.map.dug == 0:
		return "DIAG_NO_DIG" if not _uses(rules, Cards.A_DIG) else "DIAG_DIG_IDLE"
	if sim.def.cards.has(Cards.A_BRIDGE) and not sim.def.stream_rects.is_empty():
		if sim.bridged == 0:
			return "DIAG_NO_BRIDGE" if not _uses(rules, Cards.A_BRIDGE) else "DIAG_BRIDGE_IDLE"
	return ""


func _fight(sim: ColonySim) -> String:
	values = {"count": sim.kills, "goal": sim.def.goal_kills}
	if not _uses(sim.rules, Cards.A_ATTACK):
		return "DIAG_NO_ATTACK"
	return "DIAG_FOES_LEFT"


func _trails(sim: ColonySim) -> String:
	var rules: RuleSet = sim.rules
	for channel: int in 3:
		values = {"trail": "ABC"[channel]}
		var lays: bool = _uses(rules, Cards.M_LAY_A + channel)
		var follows: bool = _uses(rules, Cards.A_FOLLOW_A + channel)
		if lays and not follows:
			return "DIAG_TRAIL_UNUSED"
		if follows and not lays:
			var strange: bool = channel == 0 and not sim.def.scents.is_empty()
			return "DIAG_WRONG_TRAIL" if strange else "DIAG_TRAIL_MISSING"
	values = {}
	if sim.def.cards.has(Cards.M_LAY_A) and not _uses(rules, Cards.M_LAY_A):
		return "DIAG_NO_TRAIL"
	return ""


func _leftovers(sim: ColonySim) -> String:
	values = {"count": sim.stolen}
	if sim.stolen * 5 > sim.def.goal_food and sim.stolen > 5:
		return "DIAG_STOLEN"
	var scouting: bool = _uses(sim.rules, Cards.C_CHANCE) or _uses(sim.rules, Cards.C_SCOUT)
	if sim.def.regrow_seconds > 0 and not scouting and sim.def.cards.has(Cards.C_CHANCE):
		return "DIAG_NO_SCOUTS"
	values = {"stock": sim.stock, "goal": sim.def.goal_food}
	return "DIAG_CLOSE" if sim.food_goal_progress() >= 0.6 else "DIAG_SLOW"


func _active_rules(rules: RuleSet, caste: int) -> int:
	var count: int = 0
	for rule: int in RuleSet.MAX_RULES:
		if rules.rule_is_active(caste, rule):
			count += 1
	return count


## True when an active rule of any caste uses the card.
func _uses(rules: RuleSet, card: int) -> bool:
	return _caste_uses(rules, RuleSet.WORKER, card) or _caste_uses(rules, RuleSet.SOLDIER, card)


func _caste_uses(rules: RuleSet, caste: int, card: int) -> bool:
	for rule: int in RuleSet.MAX_RULES:
		if not rules.rule_is_active(caste, rule):
			continue
		for slot: int in RuleSet.STRIDE:
			if rules.card_at(caste, rule, slot) == card:
				return true
	return false


## Share of worker updates in which no rule matched.
func _idle_share(sim: ColonySim) -> float:
	var hits: PackedInt32Array = sim.total_rule_hits()
	var total: int = 0
	for rule: int in ColonySim.HIT_STRIDE:
		total += hits[rule]
	return float(hits[RuleSet.MAX_RULES]) / float(maxi(total, 1))
