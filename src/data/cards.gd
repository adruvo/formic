class_name Cards
extends RefCounted
## Every rule card of the game: ids, kinds and translation keys.
## Ids are stable: they are stored in saves and in shared colony codes. Never renumber.

enum Kind { CONDITION, ACTION, MARKER }

const NONE: int = 0

const C_CARRYING: int = 1
const C_NOT_CARRYING: int = 2
const C_SEES_FOOD: int = 3
const C_AT_NEST: int = 4
const C_SMELLS_A: int = 5
const C_SMELLS_B: int = 6
const C_SMELLS_C: int = 7
const C_SEES_ENEMY: int = 8
const C_HUNGRY: int = 9
const C_CHANCE: int = 10
const C_STOCK_LOW: int = 11
const C_STORM: int = 12
const C_FAR: int = 13
const C_SCOUT: int = 14
const C_HURT: int = 15
const C_BARRIER: int = 16

const A_WANDER: int = 20
const A_GRAB: int = 21
const A_DROP: int = 22
const A_GO_HOME: int = 23
const A_FOLLOW_A: int = 24
const A_FOLLOW_B: int = 25
const A_FOLLOW_C: int = 26
const A_ATTACK: int = 27
const A_FLEE: int = 28
const A_DIG: int = 29
const A_BRIDGE: int = 30

const M_LAY_A: int = 40
const M_LAY_B: int = 41
const M_LAY_C: int = 42

## Card id to the middle part of its translation keys (CARD_<KEY>, CARD_<KEY>_TIP).
const KEYS: Dictionary[int, String] = {
	C_CARRYING: "CARRYING",
	C_NOT_CARRYING: "NOT_CARRYING",
	C_SEES_FOOD: "SEES_FOOD",
	C_AT_NEST: "AT_NEST",
	C_SMELLS_A: "SMELLS_A",
	C_SMELLS_B: "SMELLS_B",
	C_SMELLS_C: "SMELLS_C",
	C_SEES_ENEMY: "SEES_ENEMY",
	C_HUNGRY: "HUNGRY",
	C_CHANCE: "CHANCE",
	C_STOCK_LOW: "STOCK_LOW",
	C_STORM: "STORM",
	C_FAR: "FAR",
	C_SCOUT: "SCOUT",
	C_HURT: "HURT",
	C_BARRIER: "BARRIER",
	A_WANDER: "WANDER",
	A_GRAB: "GRAB",
	A_DROP: "DROP",
	A_GO_HOME: "GO_HOME",
	A_FOLLOW_A: "FOLLOW_A",
	A_FOLLOW_B: "FOLLOW_B",
	A_FOLLOW_C: "FOLLOW_C",
	A_ATTACK: "ATTACK",
	A_FLEE: "FLEE",
	A_DIG: "DIG",
	A_BRIDGE: "BRIDGE",
	M_LAY_A: "LAY_A",
	M_LAY_B: "LAY_B",
	M_LAY_C: "LAY_C",
}


static func is_valid(card: int) -> bool:
	return KEYS.has(card)


## Card with one of the KEYS, NONE when there is none.
static func by_key(key: String) -> int:
	for card: int in KEYS:
		if KEYS[card] == key:
			return card
	return NONE


static func kind(card: int) -> Kind:
	if card >= M_LAY_A:
		return Kind.MARKER
	if card >= A_WANDER:
		return Kind.ACTION
	return Kind.CONDITION


static func all_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	for card: int in KEYS:
		ids.append(card)
	return ids


static func name_key(card: int) -> String:
	return "CARD_" + KEYS.get(card, "NONE")


static func tip_key(card: int) -> String:
	return "CARD_" + KEYS.get(card, "NONE") + "_TIP"


## Trail channel (0 = A, 1 = B, 2 = C) a card works with, -1 for cards without one.
static func channel(card: int) -> int:
	if card >= C_SMELLS_A and card <= C_SMELLS_C:
		return card - C_SMELLS_A
	if card >= A_FOLLOW_A and card <= A_FOLLOW_C:
		return card - A_FOLLOW_A
	if card >= M_LAY_A and card <= M_LAY_C:
		return card - M_LAY_A
	return -1
