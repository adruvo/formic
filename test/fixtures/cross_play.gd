class_name CrossPlay
extends RefCounted
## What the suites share that carry programs from one scenario to another.

## The board of this scenario is what every player can build after the first chapter.
const FIRST_HOUR_ENDS: String = "order"


## Every scenario from the second chapter on.
static func later() -> Array[ScenarioDef]:
	var ends: int = Scenarios.by_id(FIRST_HOUR_ENDS).index
	return Scenarios.all().filter(func(def: ScenarioDef) -> bool: return def.index > ends)


## The program every player already has.
static func first_hour() -> RuleSet:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.forager(0, true) + RuleLists.guard(), false)
	return rules


## The same program on another board: cards that are not in the shelf there drop out.
static func carried(def: ScenarioDef, rules: RuleSet) -> RuleSet:
	var board: RuleSet = def.starting_rules()
	board.clear_unlocked()
	board.apply_shared(rules, def.cards, RuleSet.CASTES if def.uses_soldiers else 1)
	return board


## Half of the time is over and not even a tenth of the food is there.
static func is_hopeless(sim: ColonySim) -> bool:
	var half: int = sim.def.time_limit * ColonySim.TICKS_PER_SECOND / 2
	return sim.tick > half and not sim.def.goal_hold and sim.stock * 10 < sim.def.goal_food
