class_name ScenarioScore
extends RefCounted
## Star rating of a finished scenario: one star for the goal, one for being fast (or for a full
## larder where the time is given), one for a small program. A leaf on top for a win that cost
## next to no ants.

const MAX_STARS: int = 3


static func time_star(def: ScenarioDef, seconds: float, stock: int = 0) -> bool:
	if def.par_stock > 0:
		return stock >= def.par_stock
	return seconds <= float(def.par_time)


static func cards_star(def: ScenarioDef, cards: int) -> bool:
	return cards <= def.par_cards


## Only where ants can get lost at all.
static func offers_leaf(def: ScenarioDef) -> bool:
	return (
		not def.is_sandbox
		and (
			not def.enemies.is_empty()
			or not def.stream_rects.is_empty()
			or def.hunger
			or def.chill > 0.0
			or def.weather_period() > 0
		)
	)


static func leaf(def: ScenarioDef, won: bool, losses: int) -> bool:
	return won and offers_leaf(def) and losses <= def.par_losses


static func stars(def: ScenarioDef, won: bool, seconds: float, cards: int, stock: int = 0) -> int:
	if not won:
		return 0
	var total: int = 1
	if time_star(def, seconds, stock):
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
