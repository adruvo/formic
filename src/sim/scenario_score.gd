class_name ScenarioScore
extends RefCounted
## Star rating of a finished scenario: one star for the goal, one for being fast, one for
## a small program.

const MAX_STARS: int = 3


static func time_star(def: ScenarioDef, seconds: float) -> bool:
	return seconds <= float(def.par_time)


static func cards_star(def: ScenarioDef, cards: int) -> bool:
	return cards <= def.par_cards


static func stars(def: ScenarioDef, won: bool, seconds: float, cards: int) -> int:
	if not won:
		return 0
	var total: int = 1
	if time_star(def, seconds):
		total += 1
	if cards_star(def, cards):
		total += 1
	return total


## Leaderboard of the smallest winning program of a scenario.
static func board_name(def: ScenarioDef) -> String:
	return "fewest_cards_" + def.id


## Leaderboards keep the highest number, so fewer cards must give a higher score.
static func board_score(cards: int) -> int:
	return maxi(1000 - cards, 0)


static func cards_from_board_score(score: int) -> int:
	return 1000 - score
