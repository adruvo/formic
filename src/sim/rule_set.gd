class_name RuleSet
extends RefCounted
## The program of a colony: for every caste an ordered list of rules
## WHEN <up to two condition cards> THEN <action card> [+ trail marker card].
## The first rule whose conditions all hold wins. A rule without an action is skipped.
##
## Stored flat so the simulation can read it without objects:
## data[(caste * MAX_RULES + rule) * STRIDE + slot].

const CASTES: int = 2
const WORKER: int = 0
const SOLDIER: int = 1
const MAX_RULES: int = 6
const STRIDE: int = 4
const SLOT_CONDITION_A: int = 0
const SLOT_CONDITION_B: int = 1
const SLOT_ACTION: int = 2
const SLOT_MARKER: int = 3
const SIZE: int = CASTES * MAX_RULES * STRIDE

var data: PackedInt32Array = PackedInt32Array()
## 1 where a card was placed by the scenario and cannot be moved.
var locked: PackedByteArray = PackedByteArray()
## Goes up on every change, views use it to know when to redraw.
var version: int = 0
## Most cards the board may hold, 0 = no limit. Locked cards count.
var limit: int = 0


func _init() -> void:
	data.resize(SIZE)
	locked.resize(SIZE)


static func index_of(caste: int, rule: int, slot: int) -> int:
	return (caste * MAX_RULES + rule) * STRIDE + slot


## True when no rule of this caste holds a card.
func is_empty_for(caste: int) -> bool:
	for rule: int in MAX_RULES:
		if not rule_is_empty(caste, rule):
			return false
	return true


static func slot_kind(slot: int) -> Cards.Kind:
	if slot == SLOT_ACTION:
		return Cards.Kind.ACTION
	if slot == SLOT_MARKER:
		return Cards.Kind.MARKER
	return Cards.Kind.CONDITION


static func in_range(caste: int, rule: int, slot: int) -> bool:
	return (
		caste >= 0
		and caste < CASTES
		and rule >= 0
		and rule < MAX_RULES
		and slot >= 0
		and slot < STRIDE
	)


func card_at(caste: int, rule: int, slot: int) -> int:
	if not in_range(caste, rule, slot):
		return Cards.NONE
	return data[index_of(caste, rule, slot)]


func is_locked(caste: int, rule: int, slot: int) -> bool:
	return in_range(caste, rule, slot) and locked[index_of(caste, rule, slot)] != 0


## True when the card kind fits the slot and the slot is not locked.
func can_place(caste: int, rule: int, slot: int, card: int) -> bool:
	if not in_range(caste, rule, slot) or not Cards.is_valid(card):
		return false
	var index: int = index_of(caste, rule, slot)
	if locked[index] != 0 or (data[index] == Cards.NONE and is_full()):
		return false
	return Cards.kind(card) == slot_kind(slot)


func place(caste: int, rule: int, slot: int, card: int) -> bool:
	if not can_place(caste, rule, slot, card):
		return false
	data[index_of(caste, rule, slot)] = card
	version += 1
	return true


## Removes the card in a slot. Returns the removed card, NONE when empty or locked.
func remove(caste: int, rule: int, slot: int) -> int:
	if not in_range(caste, rule, slot):
		return Cards.NONE
	var index: int = index_of(caste, rule, slot)
	if locked[index] != 0:
		return Cards.NONE
	var card: int = data[index]
	if card != Cards.NONE:
		data[index] = Cards.NONE
		version += 1
	return card


## Scenario presets: puts a card without the kind check failing silently and may lock it.
func preset(caste: int, rule: int, slot: int, card: int, lock: bool) -> void:
	if not in_range(caste, rule, slot) or not Cards.is_valid(card):
		return
	if Cards.kind(card) != slot_kind(slot):
		return
	var index: int = index_of(caste, rule, slot)
	data[index] = card
	locked[index] = 1 if lock else 0
	version += 1


## Applies a flat list of [caste, rule, slot, card] groups.
func apply_list(list: PackedInt32Array, lock: bool) -> void:
	for start: int in range(0, list.size() - 3, 4):
		preset(list[start], list[start + 1], list[start + 2], list[start + 3], lock)


## Swaps two whole rules of a caste. Locked rules stay where they are.
func swap_rules(caste: int, rule_a: int, rule_b: int) -> bool:
	if not in_range(caste, rule_a, 0) or not in_range(caste, rule_b, 0) or rule_a == rule_b:
		return false
	if rule_has_lock(caste, rule_a) or rule_has_lock(caste, rule_b):
		return false
	for slot: int in STRIDE:
		var first: int = index_of(caste, rule_a, slot)
		var second: int = index_of(caste, rule_b, slot)
		var held: int = data[first]
		data[first] = data[second]
		data[second] = held
	version += 1
	return true


func rule_has_lock(caste: int, rule: int) -> bool:
	for slot: int in STRIDE:
		if is_locked(caste, rule, slot):
			return true
	return false


func rule_is_active(caste: int, rule: int) -> bool:
	return card_at(caste, rule, SLOT_ACTION) != Cards.NONE


## False while no ant of any caste has anything to do.
func has_active_rule() -> bool:
	for caste: int in CASTES:
		for rule: int in MAX_RULES:
			if rule_is_active(caste, rule):
				return true
	return false


## True for an action without a condition: it runs for every ant that reaches it.
func rule_is_always(caste: int, rule: int) -> bool:
	return (
		rule_is_active(caste, rule)
		and card_at(caste, rule, SLOT_CONDITION_A) == Cards.NONE
		and card_at(caste, rule, SLOT_CONDITION_B) == Cards.NONE
	)


## The first rule that always runs, -1 for none. No rule below it ever gets its turn.
func first_always(caste: int) -> int:
	for rule: int in MAX_RULES:
		if rule_is_always(caste, rule):
			return rule
	return -1


func rule_is_empty(caste: int, rule: int) -> bool:
	for slot: int in STRIDE:
		if card_at(caste, rule, slot) != Cards.NONE:
			return false
	return true


## Number of cards on the board, the score for "fewest cards".
func card_count() -> int:
	var total: int = 0
	for card: int in data:
		if card != Cards.NONE:
			total += 1
	return total


func is_full() -> bool:
	return limit > 0 and card_count() >= limit


## Takes cards off from the bottom until the board keeps its limit (old saves, codes).
func trim() -> void:
	for index: int in range(SIZE - 1, -1, -1):
		if limit <= 0 or card_count() <= limit:
			return
		if locked[index] == 0:
			data[index] = Cards.NONE
			version += 1


## Removes every card that is not locked.
func clear_unlocked() -> void:
	for index: int in SIZE:
		if locked[index] == 0:
			data[index] = Cards.NONE
	version += 1


func copy() -> RuleSet:
	var other: RuleSet = RuleSet.new()
	other.data = data.duplicate()
	other.locked = locked.duplicate()
	other.limit = limit
	return other


func equals(other: RuleSet) -> bool:
	return other != null and data == other.data


## Plain list for the save file.
func to_array() -> Array:
	return Array(data)


## Loads cards from a saved list. Unknown cards, wrong kinds and locked slots are skipped,
## so an old save can never break a scenario preset.
func load_array(list: Array) -> void:
	for index: int in mini(list.size(), SIZE):
		var raw: Variant = list[index]
		if not (raw is int or raw is float):
			continue
		var number: float = raw
		var card: int = int(number)
		if locked[index] != 0:
			continue
		var slot: int = index % STRIDE
		if card == Cards.NONE:
			data[index] = Cards.NONE
		elif Cards.is_valid(card) and Cards.kind(card) == slot_kind(slot):
			data[index] = card
	version += 1
	trim()


## Loads the program of another colony as far as this board allows it: locked slots keep
## their cards, cards outside of allowed and the rules of missing castes are left out.
## Returns how many cards did not make it.
func apply_shared(other: RuleSet, allowed: PackedInt32Array, castes: int) -> int:
	var skipped: int = 0
	for index: int in SIZE:
		var card: int = other.data[index]
		@warning_ignore("integer_division")
		var fits: bool = allowed.has(card) and index / (MAX_RULES * STRIDE) < castes
		if locked[index] != 0:
			skipped += 1 if card != Cards.NONE and card != data[index] else 0
		elif card == Cards.NONE or fits:
			data[index] = card
		else:
			data[index] = Cards.NONE
			skipped += 1
	version += 1
	var before: int = card_count()
	trim()
	return skipped + before - card_count()
