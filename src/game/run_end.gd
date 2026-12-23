class_name RunEnd
extends RefCounted
## What a finished run is worth: writes it into the save and fills the board of results.

var overlay: ResultOverlay = ResultOverlay.new()
var won: bool = false
var cards: int = 0


## guide: the hints of the scenario, it counts the loss. before: the attempt before, or null.
static func settle(sim: ColonySim, rules: RuleSet, guide: HintGuide) -> RunEnd:
	var end: RunEnd = RunEnd.new()
	var def: ScenarioDef = sim.def
	end.won = sim.outcome == ColonySim.Outcome.WON
	end.cards = rules.card_count()
	var made: ResultOverlay = end.overlay
	made.def = def
	made.won = end.won
	made.seconds = int(sim.seconds())
	made.cards = end.cards
	made.losses = sim.losses()
	made.stock = sim.stock
	made.leaf = ScenarioScore.leaf(def, end.won, made.losses)
	made.best_before = ColonyProgress.bests(Save.data, def.id)
	made.stars = ScenarioScore.stars(def, end.won, float(made.seconds), end.cards, sim.stock)
	made.lose_reason = sim.lose_reason
	made.has_next = true
	ColonyProgress.save_rules(Save.data, def.id, rules)
	if end.won:
		made.jelly_gain = ColonyProgress.record_win(
			Save.data, def.id, made.stars, made.cards, made.seconds, made.losses, made.leaf
		)
		made.says = Story.after_win(def)
	else:
		made.says = Story.after_loss(sim.lose_reason, guide.losses())
		guide.count_loss()
		var found: ColonyDiagnosis = ColonyDiagnosis.of(sim)
		made.diagnosis = made.tr(found.key).format(found.values)
		made.next_step = guide.text() if guide.has_next_step() else ""
	Save.save_game()
	return end


## Won scenarios lead on, but a chapter ends in the nest: the queen looks at the new chamber.
static func leads_to_nest(def: ScenarioDef) -> bool:
	if def.is_sandbox or def.chapter + 1 >= Scenarios.CHAPTERS:
		return false
	return ColonyProgress.told(Save.data) < ColonyProgress.chapters_done(Save.data)
