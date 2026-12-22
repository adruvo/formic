class_name ScenarioDef
extends RefCounted
## Everything that describes one scenario: the map, the colony, the goal, the cards the
## player may use and the cards already on the board. Filled in by Scenarios.

const ENEMY_BEETLE: int = 0
const ENEMY_RAIDER: int = 1
const ENEMY_SPIDER: int = 2
const ENEMY_ANTLION: int = 3
const ENEMY_HILL: int = 4
const ENEMY_STAG: int = 5

var id: String = ""
var index: int = 0
var title_key: String = ""
var brief_key: String = ""
var seed_value: int = 1
## Looks of the ground, see Biome.
var biome: String = "loam"

var nest: Vector2i = Vector2i(16, 30)
var rock_rects: Array[Rect2i] = []
## (center x, center y, radius)
var rock_circles: Array[Vector3i] = []
var flood_rects: Array[Rect2i] = []
## Clay walls that ants can dig through, streams they can bridge with their bodies.
var clay_rects: Array[Rect2i] = []
var stream_rects: Array[Rect2i] = []
var pebbles: int = 0
## (center x, center y, radius)
var food: Array[Vector3i] = []
var food_per_cell: int = 6

var workers: int = 40
var soldiers: int = 0
var max_ants: int = 60
## Food delivered per new worker, 0 = the colony does not grow.
var brood_cost: int = 0
var start_stock: int = 0
var hunger: bool = false
## How long an ant lasts without a meal when hunger is on.
var energy_seconds: int = 90
## Seconds between floods and how long one lasts, 0 = no rain.
var flood_period: int = 0
var flood_duration: int = 0
## The same for a cold snap, which kills ants outside the nest. A scenario has either
## floods or frost.
var frost_period: int = 0
var frost_duration: int = 0
## (second, kind, x, y)
var enemies: Array[Vector4i] = []
## Seconds between two raiders that leave a rival nest.
var hill_seconds: int = 12
var stock_low_limit: int = 20
## Sandbox: seconds between new food piles, 0 = food never comes back.
var regrow_seconds: int = 0

## Win when the stock reaches goal_food and goal_kills enemies are dead.
var goal_food: int = 0
var goal_kills: int = 0
## Win only after every rival nest has fallen.
var goal_hill: bool = false
## Lose when this many seconds have passed. 0 = no limit (sandbox).
var time_limit: int = 180
## Lose when more ants than this have died. 0 = losses do not matter.
var max_deaths: int = 0
var par_time: int = 90
var par_cards: int = 10
## The leaf: most ants a careful colony loses (dead ones and those in a bridge).
var par_losses: int = 0
## Most cards the board may hold, 0 = as many as fit.
var card_limit: int = 0
## Chapter of the campaign, set by Scenarios.
var chapter: int = 0

## Cards in the tray.
var cards: PackedInt32Array = PackedInt32Array()
## Cards shown as new when the scenario is won.
var unlocks: PackedInt32Array = PackedInt32Array()
## Flat [caste, rule, slot, card] groups: on the board at the start, cannot be moved.
var preset_locked: PackedInt32Array = PackedInt32Array()
## The same, but the player may move them.
var preset_free: PackedInt32Array = PackedInt32Array()
## Cards a reference player adds to win. Used by the balance test and the autoplay.
var solution: PackedInt32Array = PackedInt32Array()
## True when the solution replaces the free cards of the board instead of adding to them.
var solution_clears: bool = false
## Flat [caste, rule, slot] groups: cards the solution also wins without, the tricks a
## player can find after the win. The balance test plays it.
var spare: PackedInt32Array = PackedInt32Array()
## HintLadder.Level the help starts at: 1 says it in words, 3 shows card and slot at once.
var hint_level: int = 1
var uses_soldiers: bool = false
var is_sandbox: bool = false


## Seconds from one bad weather to the next, 0 = always fine.
func weather_period() -> int:
	return maxi(flood_period, frost_period)


func weather_duration() -> int:
	return flood_duration if flood_period > 0 else frost_duration


## The board as the player first sees it.
func starting_rules() -> RuleSet:
	var rules: RuleSet = RuleSet.new()
	rules.limit = card_limit
	rules.apply_list(preset_locked, true)
	rules.apply_list(preset_free, false)
	return rules


## The board after the reference solution was added.
func solved_rules() -> RuleSet:
	var rules: RuleSet = starting_rules()
	if solution_clears:
		rules.clear_unlocked()
	rules.apply_list(solution, false)
	return rules


## The smallest board that is known to win.
func lean_rules() -> RuleSet:
	var rules: RuleSet = solved_rules()
	for start: int in range(0, spare.size() - 2, 3):
		rules.remove(spare[start], spare[start + 1], spare[start + 2])
	return rules


## The board starts without a single card: the player invents the program.
func is_open_board() -> bool:
	return preset_locked.is_empty() and preset_free.is_empty()


## Numbers for the placeholders of the brief.
func brief_values() -> Dictionary:
	return {
		"goal": goal_food,
		"kills": goal_kills,
		"losses": max_deaths,
		"cards": card_limit,
		"food": goal_food,
	}


## The tutorial line shown while a step of the solution is still open.
func hint_key() -> String:
	return "TUTOR_" + id.to_upper()
