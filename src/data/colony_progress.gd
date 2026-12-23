class_name ColonyProgress
extends RefCounted
## Typed access to the "colony" part of the save: stars, best results, the player's saved
## programs and what was bought in the hatchery. Views never touch the raw keys.
##
## Royal jelly is the currency: every star and every leaf (a win that cost next to no ants)
## gives one, purchases spend it.

const KEY: String = "colony"
const ITEM_SANDBOX: String = "sandbox"
## Item id to price in royal jelly.
const SHOP: Dictionary[String, int] = {
	"sandbox": 4,
	"skin_ember": 2,
	"skin_moss": 2,
	"skin_frost": 3,
	"skin_night": 6,
	"skin_gold": 12,
}
const SKINS: PackedStringArray = [
	"", "skin_ember", "skin_moss", "skin_frost", "skin_night", "skin_gold"
]


static func defaults() -> Dictionary:
	return {
		"stars": {},
		"best_cards": {},
		"best_time": {},
		"best_losses": {},
		"leaves": {},
		"finished": false,
		"told": 0,
		"rules": {},
		"bought": [],
		"skin": "",
		"last": "",
	}


static func stars(data: Dictionary, id: String) -> int:
	return _number(_section(data, "stars").get(id, 0))


static func best_cards(data: Dictionary, id: String) -> int:
	return _number(_section(data, "best_cards").get(id, 0))


static func best_time(data: Dictionary, id: String) -> int:
	return _number(_section(data, "best_time").get(id, 0))


## Fewest ants lost in a win, -1 when it was never won since losses are counted.
static func best_losses(data: Dictionary, id: String) -> int:
	return _number(_section(data, "best_losses").get(id, -1))


## Best time, cards and losses together, as the result shows them.
static func bests(data: Dictionary, id: String) -> Array[int]:
	return [best_time(data, id), best_cards(data, id), best_losses(data, id)]


static func has_leaf(data: Dictionary, id: String) -> bool:
	return _section(data, "leaves").has(id)


static func total_leaves(data: Dictionary) -> int:
	return _section(data, "leaves").size()


## True once the last scenario was won and the ending was shown.
static func is_finished(data: Dictionary) -> bool:
	return _colony(data).get("finished", false) == true


static func set_finished(data: Dictionary) -> void:
	var colony: Dictionary = _colony(data)
	colony["finished"] = true
	data[KEY] = colony


## Chapters whose last scenario was won, counted from the first one.
static func chapters_done(data: Dictionary) -> int:
	for chapter: int in Scenarios.CHAPTERS:
		var group: Array[ScenarioDef] = Scenarios.of_chapter(chapter)
		if stars(data, group[group.size() - 1].id) <= 0:
			return chapter
	return Scenarios.CHAPTERS


## Chapters after which the queen has already spoken.
static func told(data: Dictionary) -> int:
	return _number(_colony(data).get("told", 0))


static func set_told(data: Dictionary, chapters: int) -> void:
	var colony: Dictionary = _colony(data)
	colony["told"] = chapters
	data[KEY] = colony


static func total_stars(data: Dictionary) -> int:
	var total: int = 0
	var section: Dictionary = _section(data, "stars")
	for id: Variant in section:
		total += _number(section[id])
	return total


static func jelly(data: Dictionary) -> int:
	var spent: int = 0
	for item: String in bought(data):
		spent += SHOP.get(item, 0)
	return maxi(total_stars(data) + total_leaves(data) - spent, 0)


static func bought(data: Dictionary) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	var raw: Variant = _colony(data).get("bought", [])
	if raw is Array:
		var list: Array = raw
		for item: Variant in list:
			if item is String:
				var text: String = item
				result.append(text)
	return result


static func owns(data: Dictionary, item: String) -> bool:
	return bought(data).has(item)


static func can_buy(data: Dictionary, item: String) -> bool:
	return SHOP.has(item) and not owns(data, item) and jelly(data) >= SHOP[item]


static func buy(data: Dictionary, item: String) -> bool:
	if not can_buy(data, item):
		return false
	var list: PackedStringArray = bought(data)
	list.append(item)
	var colony: Dictionary = _colony(data)
	colony["bought"] = Array(list)
	data[KEY] = colony
	return true


static func skin(data: Dictionary) -> String:
	var raw: Variant = _colony(data).get("skin", "")
	if raw is String:
		var text: String = raw
		if text.is_empty() or owns(data, text):
			return text
	return ""


static func set_skin(data: Dictionary, item: String) -> bool:
	if not item.is_empty() and not (SKINS.has(item) and owns(data, item)):
		return false
	var colony: Dictionary = _colony(data)
	colony["skin"] = item
	data[KEY] = colony
	return true


static func last_played(data: Dictionary) -> String:
	var raw: Variant = _colony(data).get("last", "")
	if raw is String:
		var text: String = raw
		return text
	return ""


## A scenario opens when the one before it was won, and stays open once it was won itself
## (an update may put new scenarios in between).
static func is_open(data: Dictionary, index: int, ids: PackedStringArray) -> bool:
	if index <= 0:
		return true
	if index > ids.size():
		return false
	if index < ids.size() and stars(data, ids[index]) > 0:
		return true
	return stars(data, ids[index - 1]) > 0


## Index of the first scenario that is not won yet, ids.size() when all are.
static func next_index(data: Dictionary, ids: PackedStringArray) -> int:
	for index: int in ids.size():
		if stars(data, ids[index]) <= 0:
			return index
	return ids.size()


## Stores a win. losses -1 means not counted, leaf that it cost next to no ants. Returns how
## much royal jelly it earned (new stars and the leaf).
static func record_win(
	data: Dictionary,
	id: String,
	new_stars: int,
	cards: int,
	seconds: int,
	losses: int = -1,
	leaf: bool = false
) -> int:
	var colony: Dictionary = _colony(data)
	var star_map: Dictionary = _section(data, "stars")
	var cards_map: Dictionary = _section(data, "best_cards")
	var time_map: Dictionary = _section(data, "best_time")
	var before: int = _number(star_map.get(id, 0))
	if new_stars > before:
		star_map[id] = new_stars
	var old_cards: int = _number(cards_map.get(id, 0))
	if old_cards <= 0 or cards < old_cards:
		cards_map[id] = cards
	var old_time: int = _number(time_map.get(id, 0))
	if old_time <= 0 or seconds < old_time:
		time_map[id] = seconds
	colony["stars"] = star_map
	colony["best_cards"] = cards_map
	colony["best_time"] = time_map
	var gain: int = maxi(new_stars - before, 0)
	var losses_map: Dictionary = _section(data, "best_losses")
	var old_losses: int = _number(losses_map.get(id, -1))
	if losses >= 0 and (old_losses < 0 or losses < old_losses):
		losses_map[id] = losses
	var leaf_map: Dictionary = _section(data, "leaves")
	if leaf and not leaf_map.has(id):
		leaf_map[id] = true
		gain += 1
	colony["best_losses"] = losses_map
	colony["leaves"] = leaf_map
	data[KEY] = colony
	return gain


static func save_rules(data: Dictionary, id: String, rules: RuleSet) -> void:
	var colony: Dictionary = _colony(data)
	var rule_map: Dictionary = _section(data, "rules")
	rule_map[id] = rules.to_array()
	colony["rules"] = rule_map
	colony["last"] = id
	data[KEY] = colony


## Puts the saved program of a scenario onto its starting board.
static func load_rules(data: Dictionary, def: ScenarioDef) -> RuleSet:
	var rules: RuleSet = def.starting_rules()
	var raw: Variant = _section(data, "rules").get(def.id)
	if raw is Array:
		var list: Array = raw
		rules.load_array(list)
	return rules


static func has_saved_rules(data: Dictionary, id: String) -> bool:
	return _section(data, "rules").has(id)


static func _colony(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get(KEY)
	if raw is Dictionary:
		var colony: Dictionary = raw
		return colony
	return defaults()


static func _section(data: Dictionary, key: String) -> Dictionary:
	var raw: Variant = _colony(data).get(key)
	if raw is Dictionary:
		var section: Dictionary = raw
		return section
	return {}


static func _number(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return 0
