class_name HintGuide
extends RefCounted
## Puts the help of the HintLadder on the screen: the line of text, the ghost hand and the
## card and slot that keyboard and gamepad focus go to first.

var ladder: HintLadder

var _def: ScenarioDef
var _panel: RulesPanel
var _hud: GameHud
var _hand: HintHand


func _init(def: ScenarioDef, panel: RulesPanel, hud: GameHud, hand: HintHand) -> void:
	ladder = HintLadder.new(def)
	_def = def
	_panel = panel
	_hud = hud
	_hand = hand


## Looks at the board and shows the help for the next open step.
func update(rules: RuleSet) -> void:
	ladder.update(rules)
	show()


## The player wants more help: first words, then the slot, then the card.
func ask() -> void:
	if ladder.ask():
		Audio.play_ui(&"trail")
		show()
	else:
		Audio.play_ui(&"ui_error")


func advance(delta: float) -> void:
	if ladder.advance(delta):
		show()


## Runs that were lost on this board.
func losses() -> int:
	return ladder.losses


func count_loss() -> void:
	ladder.count_loss()
	show()


## True while a step towards the known solution is open.
func has_next_step() -> bool:
	return ladder.level != HintLadder.Level.NONE and not ladder.quiet


## What to do next, in words. The goal of the scenario when nothing is left to do.
func text() -> String:
	var moves: bool = ladder.kind == HintLadder.Kind.MOVE_UP
	var level: HintLadder.Level = ladder.level
	if level == HintLadder.Level.NONE or ladder.quiet:
		return tr(_def.brief_key).format(_def.brief_values())
	if ladder.kind == HintLadder.Kind.TAKE_AWAY:
		if ladder.caste != _panel.caste_shown:
			return tr("HINT_TAB_LOOK")
		return tr("HINT_EXTRA").format({"rule": ladder.rule + 1})
	if level == HintLadder.Level.NUDGE or _def.hint_level == HintLadder.Level.CARD:
		return tr(_def.hint_key())
	if ladder.caste != _panel.caste_shown:
		return tr("HINT_TAB")
	var values: Dictionary = {"rule": ladder.rule + 1}
	if level == HintLadder.Level.SLOT:
		return tr("HINT_MOVE_SLOT" if moves else "HINT_SLOT").format(values)
	values["card"] = tr(Cards.name_key(ladder.card))
	return tr("HINT_MOVE_CARD" if moves else "HINT_CARD").format(values)


func show() -> void:
	var level: HintLadder.Level = ladder.level
	_hand.point(null, null, Cards.NONE)
	_panel.hint_card = Cards.NONE
	var more: bool = level != HintLadder.Level.NONE
	more = more and (ladder.quiet or level != HintLadder.Level.CARD)
	_hud.show_text(text(), more)
	if level < HintLadder.Level.SLOT or ladder.quiet:
		return
	if ladder.caste != _panel.caste_shown:
		var tab: Button = _panel.tab_button(ladder.caste)
		_hand.point(tab, tab, Cards.NONE)
		return
	if ladder.kind == HintLadder.Kind.MOVE_UP:
		var up: Button = _panel.up_button(ladder.rule)
		_hand.point(up, up, Cards.NONE)
		return
	var target: CardTile = _panel.slot_tile(ladder.rule, ladder.slot)
	if level == HintLadder.Level.SLOT or ladder.kind == HintLadder.Kind.TAKE_AWAY:
		_hand.point(target, target, Cards.NONE)
		return
	_panel.shelf.set_open(true)
	_hand.point(_panel.tray_tile(ladder.card), target, ladder.card)
	_panel.hint_card = ladder.card
	_panel.hint_slot = Vector2i(ladder.rule, ladder.slot)
