class_name BoardFoot
extends Control
## The line under the rules: it explains the card in focus, and on an empty board it offers the
## board of the scenario before.

var tip: Label = Label.new()
var last_board: Button = Button.new()


func _init(height: float) -> void:
	name = "Foot"
	custom_minimum_size = Vector2(0.0, height)
	tip.theme_type_variation = &"DimLabel"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tip.add_theme_constant_override(&"line_spacing", -2)
	tip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tip.offset_left = 8.0
	add_child(tip)
	last_board.name = "LastBoard"
	last_board.text = "RULES_LAST"
	last_board.theme_type_variation = &"SmallButton"
	last_board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(last_board)


func show_card(card: int, def: ScenarioDef) -> void:
	if card == Cards.NONE:
		tip.text = tr("RULES_HELP")
		return
	var text: String = tr(Cards.tip_key(card)).format({"limit": def.stock_low_limit})
	tip.text = "%s: %s" % [tr(Cards.name_key(card)), text]
