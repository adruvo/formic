class_name ColonyCode
extends RefCounted
## A whole rule program as a short text to share, for example "FORMIC-24M1-9QX0-...".
##
## The text comes from strangers, so decode() trusts nothing: length, alphabet, version,
## checksum, every rule number and the padding are checked, and it returns null instead of
## a half-read program.
##
## Layout, most significant bit first: 4 bits version, 3 bits used worker rules, 3 bits used
## soldier rules, 14 bits per rule (a mixed radix number of its four slots), 12 bits
## checksum, zero padding to full base 32 characters. Version 2, from before the cards of
## chapters 4 to 7, had 13 bits per rule and is still read.

const PREFIX: String = "FORMIC"
const VERSION: int = 3
const OLD_VERSION: int = 2
## Base 32 without the letters that look like digits (I, L, O) and U.
const ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const MAX_INPUT: int = 400
const CONDITIONS: int = 17
const ACTIONS: int = 12
const OLD_CONDITIONS: int = 13
const OLD_ACTIONS: int = 10
const MARKERS: int = 4
const RULE_BITS: int = 14
const OLD_RULE_BITS: int = 13
const CHECK_BITS: int = 12
const GROUP: int = 4


static func encode(rules: RuleSet) -> String:
	var bits: PackedByteArray = PackedByteArray()
	_push(bits, VERSION, 4)
	var used: PackedInt32Array = PackedInt32Array()
	for caste: int in RuleSet.CASTES:
		used.append(_used_rules(rules, caste))
		_push(bits, used[caste], 3)
	for caste: int in RuleSet.CASTES:
		for rule: int in used[caste]:
			_push(bits, _rule_number(rules, caste, rule), RULE_BITS)
	_push(bits, _checksum(bits), CHECK_BITS)
	while bits.size() % 5 != 0:
		bits.append(0)
	var text: String = PREFIX
	@warning_ignore("integer_division")
	for index: int in bits.size() / 5:
		if index % GROUP == 0:
			text += "-"
		text += ALPHABET[_read(bits, index * 5, 5)]
	return text


## The program in a text, null when the text is not a valid code.
static func decode(text: String) -> RuleSet:
	var bits: PackedByteArray = _bits_of(text)
	if bits.size() < 10 + CHECK_BITS:
		return null
	var version: int = _read(bits, 0, 4)
	if version != VERSION and version != OLD_VERSION:
		return null
	var old: bool = version == OLD_VERSION
	var rule_bits: int = OLD_RULE_BITS if old else RULE_BITS
	var used: PackedInt32Array = [_read(bits, 4, 3), _read(bits, 7, 3)]
	if used[0] > RuleSet.MAX_RULES or used[1] > RuleSet.MAX_RULES:
		return null
	var body: int = 10 + (used[0] + used[1]) * rule_bits
	var whole: int = body + CHECK_BITS
	if bits.size() != ceili(float(whole) / 5.0) * 5 or _read(bits, whole, bits.size() - whole) != 0:
		return null
	if _read(bits, body, CHECK_BITS) != _checksum(bits.slice(0, body)):
		return null
	var rules: RuleSet = RuleSet.new()
	var at: int = 10
	for caste: int in RuleSet.CASTES:
		for rule: int in used[caste]:
			if not _apply_number(rules, caste, rule, _read(bits, at, rule_bits), old):
				return null
			at += rule_bits
	return rules


static func _used_rules(rules: RuleSet, caste: int) -> int:
	for rule: int in range(RuleSet.MAX_RULES - 1, -1, -1):
		if not rules.rule_is_empty(caste, rule):
			return rule + 1
	return 0


static func _rule_number(rules: RuleSet, caste: int, rule: int) -> int:
	var number: int = rules.card_at(caste, rule, RuleSet.SLOT_CONDITION_A)
	number = number * CONDITIONS + rules.card_at(caste, rule, RuleSet.SLOT_CONDITION_B)
	var action: int = rules.card_at(caste, rule, RuleSet.SLOT_ACTION)
	number = number * ACTIONS + (0 if action == Cards.NONE else action - Cards.A_WANDER + 1)
	var marker: int = rules.card_at(caste, rule, RuleSet.SLOT_MARKER)
	return number * MARKERS + (0 if marker == Cards.NONE else marker - Cards.M_LAY_A + 1)


static func _apply_number(rules: RuleSet, caste: int, rule: int, number: int, old: bool) -> bool:
	var conditions: int = OLD_CONDITIONS if old else CONDITIONS
	var actions: int = OLD_ACTIONS if old else ACTIONS
	if number >= conditions * conditions * actions * MARKERS:
		return false
	var rest: int = number
	var marker: int = rest % MARKERS
	@warning_ignore("integer_division")
	rest = rest / MARKERS
	var action: int = rest % actions
	@warning_ignore("integer_division")
	rest = rest / actions
	@warning_ignore("integer_division")
	var cards: PackedInt32Array = [
		rest / conditions,
		rest % conditions,
		Cards.NONE if action == 0 else action + Cards.A_WANDER - 1,
		Cards.NONE if marker == 0 else marker + Cards.M_LAY_A - 1
	]
	for slot: int in RuleSet.STRIDE:
		if cards[slot] != Cards.NONE and not rules.place(caste, rule, slot, cards[slot]):
			return false
	return true


## The characters after the prefix as bits. Empty when there is anything odd in the text.
static func _bits_of(text: String) -> PackedByteArray:
	var bits: PackedByteArray = PackedByteArray()
	if text.length() > MAX_INPUT:
		return bits
	var clean: String = ""
	for index: int in text.length():
		var letter: String = text[index]
		if letter not in [" ", "\t", "\n", "\r", "-"]:
			clean += letter
	clean = clean.to_upper()
	if not clean.begins_with(PREFIX):
		return bits
	clean = clean.substr(PREFIX.length()).replace("O", "0").replace("I", "1").replace("L", "1")
	for index: int in clean.length():
		var value: int = ALPHABET.find(clean[index])
		if value < 0:
			return PackedByteArray()
		_push(bits, value, 5)
	return bits


static func _push(bits: PackedByteArray, value: int, count: int) -> void:
	for shift: int in range(count - 1, -1, -1):
		bits.append((value >> shift) & 1)


static func _read(bits: PackedByteArray, from: int, count: int) -> int:
	var value: int = 0
	for index: int in range(from, from + count):
		value = value * 2 + bits[index]
	return value


static func _checksum(bits: PackedByteArray) -> int:
	var sum: int = 0x5a5
	for bit: int in bits:
		sum = ((sum * 33) ^ (bit + 1)) & 0xffffff
	return (sum ^ (sum >> 12)) & 0xfff
