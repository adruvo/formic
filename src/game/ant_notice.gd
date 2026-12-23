class_name AntNotice
extends RefCounted
## What the note over the ants says, ready to be drawn: a title, the cards that are true for
## them or asked for in vain, and one line of words. Made from an IdleReason or a RuleTrouble,
## so both speak with one voice.

enum Seal { NONE, TRUE, FALSE, ASK }

const MOST_CARDS: int = 3

## The same for the same thing to say, so an open note is not laid out again.
var id: int = 0
var title: String = ""
var words: String = ""
var cards: PackedInt32Array = PackedInt32Array()
## A Seal for every card.
var seals: PackedInt32Array = PackedInt32Array()
## The ants it is about, the first one is pointed at.
var ants: PackedInt32Array = PackedInt32Array()
## Where it happens when there is no ant to point at, in cells.
var place: Vector2 = Vector2.ZERO
## The note may stay with the ant it began with. Not when the player picked one.
var keeps_ant: bool = true
## The ants stand still, so a question mark suits them.
var idle: bool = false


## Ants that no rule fits: what is true for them, what their rules ask for in vain.
static func of_idle(why: IdleReason) -> AntNotice:
	var notice: AntNotice = AntNotice.new()
	notice.idle = true
	notice.keeps_ant = why.count > 1
	notice.id = hash([why.key(), why.count, why.meant])
	notice.ants = PackedInt32Array([why.ant])
	notice.title = notice.tr("IDLE_ONE" if why.count == 1 else "IDLE_COUNT").format(
		{"count": why.count}
	)
	var key: String = "IDLE_MEANT" if why.meant else _advice_key(why.advice)
	notice.words = notice.tr(key).format({"rule": why.rule + 1})
	if why.advice == IdleReason.Advice.NO_RULES:
		return notice
	notice._add(Cards.C_CARRYING if why.carrying else Cards.C_NOT_CARRYING, Seal.TRUE)
	for card: int in why.unmet.slice(0, MOST_CARDS):
		notice._add(card, Seal.FALSE)
	return notice


## A rule that runs and gets nobody anywhere: what is true for its ants, and what it does.
static func of_trouble(trouble: RuleTrouble) -> AntNotice:
	var notice: AntNotice = AntNotice.new()
	notice.id = hash([trouble.key(), trouble.count])
	notice.ants = trouble.members
	notice.place = trouble.place
	var key: String = "TROUBLE_" + str(RuleTrouble.Kind.find_key(trouble.kind))
	var values: Dictionary = {
		"count": trouble.count,
		"rule": trouble.rule + 1,
		"trail": trouble.trail(),
		"goal": trouble.goal,
		"below": trouble.below + 1,
		"card": notice.tr(Cards.name_key(trouble.action)),
	}
	notice.title = notice.tr(key).format(values)
	notice.words = notice.tr(key + "_WHY").format(values)
	for card: int in trouble.truths:
		notice._add(card, Seal.TRUE)
	notice._add(trouble.action, Seal.ASK)
	return notice


func _add(card: int, seal: Seal) -> void:
	cards.append(card)
	seals.append(seal)


static func _advice_key(advice: IdleReason.Advice) -> String:
	match advice:
		IdleReason.Advice.NO_RULES:
			return "IDLE_NO_RULES"
		IdleReason.Advice.FINISH:
			return "IDLE_FINISH"
		IdleReason.Advice.CHANGE:
			return "IDLE_CHANGE"
	return "IDLE_FILL"
