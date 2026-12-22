class_name RuleLists
extends RefCounted
## Builds flat [caste, rule, slot, card] lists for the scenario table.

const W: int = RuleSet.WORKER
const S: int = RuleSet.SOLDIER


## One rule as a flat list, empty slots are left out.
static func rule(
	caste: int, row: int, when_a: int, when_b: int, action: int, marker: int = Cards.NONE
) -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	var slots: PackedInt32Array = [when_a, when_b, action, marker]
	for slot: int in RuleSet.STRIDE:
		if slots[slot] != Cards.NONE:
			list.append_array(PackedInt32Array([caste, row, slot, slots[slot]]))
	return list


## A whole program as text, one rule on each line, for example "sees_food not_carrying grab".
## The words are the keys of the cards, a rule takes them in any order.
static func program(caste: int, text: String) -> PackedInt32Array:
	var list: PackedInt32Array = PackedInt32Array()
	var row: int = -1
	for line: String in text.replace("/", "\n").split("\n"):
		if line.strip_edges().is_empty():
			continue
		row += 1
		var next_condition: int = RuleSet.SLOT_CONDITION_A
		for word: String in line.strip_edges().split(" ", false):
			var card: int = Cards.by_key(word.strip_edges().to_upper())
			var slot: int = next_condition
			if Cards.kind(card) == Cards.Kind.ACTION:
				slot = RuleSet.SLOT_ACTION
			elif Cards.kind(card) == Cards.Kind.MARKER:
				slot = RuleSet.SLOT_MARKER
			else:
				next_condition += 1
			list.append_array(PackedInt32Array([caste, row, slot, card]))
	return list


## The same rules, a few rows further down.
static func below(rows: int, list: PackedInt32Array) -> PackedInt32Array:
	var moved: PackedInt32Array = list.duplicate()
	for start: int in range(0, moved.size() - 3, 4):
		moved[start + 1] += rows
	return moved


## The cards of a tray except one.
static func without(cards: PackedInt32Array, card: int) -> PackedInt32Array:
	var list: PackedInt32Array = cards.duplicate()
	list.erase(card)
	return list


static func grab(row: int) -> PackedInt32Array:
	return rule(W, row, Cards.C_SEES_FOOD, Cards.C_NOT_CARRYING, Cards.A_GRAB)


static func drop(row: int) -> PackedInt32Array:
	return rule(W, row, Cards.C_CARRYING, Cards.C_AT_NEST, Cards.A_DROP)


## Carry food home and leave trail A.
static func homeward(row: int) -> PackedInt32Array:
	return rule(W, row, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME, Cards.M_LAY_A)


## The complete forager program starting at a rule index.
static func forager(first: int, trail: bool) -> PackedInt32Array:
	var marker: int = Cards.M_LAY_A if trail else Cards.NONE
	return (
		grab(first)
		+ drop(first + 1)
		+ rule(W, first + 2, Cards.C_CARRYING, Cards.NONE, Cards.A_GO_HOME, marker)
		+ rule(W, first + 3, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ rule(W, first + 4, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)


## Soldiers that fight what they see and patrol the food trail.
static func guard() -> PackedInt32Array:
	return (
		rule(S, 0, Cards.C_SEES_ENEMY, Cards.NONE, Cards.A_ATTACK)
		+ rule(S, 2, Cards.C_SMELLS_A, Cards.NONE, Cards.A_FOLLOW_A)
		+ rule(S, 3, Cards.NONE, Cards.NONE, Cards.A_WANDER)
	)


## The cards every later scenario offers, plus the ones named.
static func campaign_cards(extra: PackedInt32Array) -> PackedInt32Array:
	var list: PackedInt32Array = [
		Cards.C_CARRYING,
		Cards.C_NOT_CARRYING,
		Cards.C_SEES_FOOD,
		Cards.C_AT_NEST,
		Cards.C_SMELLS_A,
		Cards.A_WANDER,
		Cards.A_GRAB,
		Cards.A_DROP,
		Cards.A_GO_HOME,
		Cards.A_FOLLOW_A,
		Cards.M_LAY_A,
	]
	list.append_array(extra)
	list.sort()
	return list


## The cards of scenarios with soldiers: everything about enemies and the second trail.
static func war_cards(extra: PackedInt32Array) -> PackedInt32Array:
	var list: PackedInt32Array = [
		Cards.C_SEES_ENEMY,
		Cards.A_ATTACK,
		Cards.A_FLEE,
		Cards.C_SMELLS_B,
		Cards.A_FOLLOW_B,
		Cards.M_LAY_B,
	]
	return campaign_cards(list + extra)


## Enemies that arrive in groups, every group from the next corner of the map.
static func waves(kind: int, first: int, every: int, groups: int, size: int) -> Array[Vector4i]:
	var corners: Array[Vector2i] = [
		Vector2i(6, 6), Vector2i(88, 52), Vector2i(88, 6), Vector2i(6, 52)
	]
	var list: Array[Vector4i] = []
	for group: int in groups:
		var corner: Vector2i = corners[group % corners.size()]
		for member: int in size:
			list.append(Vector4i(first + group * every + member, kind, corner.x, corner.y))
	return list


## Enemies around the edge of the map, for places that ants should stay away from.
static func ring(kind: int, count: int, reach: float) -> Array[Vector4i]:
	var list: Array[Vector4i] = []
	for index: int in count:
		var angle: float = TAU * (float(index) + 0.5) / float(count)
		var x: int = clampi(48 + roundi(cos(angle) * reach * 1.6), 7, 88)
		var y: int = clampi(30 + roundi(sin(angle) * reach), 6, 53)
		list.append(Vector4i(0, kind, x, y))
	return list
