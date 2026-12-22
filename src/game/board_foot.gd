class_name BoardFoot
extends Control
## The line under the rules: it explains the card in focus, and on an empty board it offers the
## board of the scenario before. When the board needs its height for the rules the line floats:
## a sign over the lower edge of the map that goes away once it was read.

const READING: float = 6.0
const FADE_SPEED: float = 5.0
const FLOATING: Vector2 = Vector2(760.0, 76.0)

var tip: Label = Label.new()
var last_board: Button = Button.new()

var _plate: PanelContainer
var _floating: bool = false
var _left: float = 0.0


func _init(height: float) -> void:
	name = "Foot"
	custom_minimum_size = Vector2(0.0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate = Materials.make_sign("Plate")
	_plate.visible = false
	add_child(_plate)
	_plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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


func _ready() -> void:
	set_process(_floating)


func show_card(card: int, def: ScenarioDef) -> void:
	_left = READING if card != Cards.NONE else 0.0
	if card == Cards.NONE:
		tip.text = tr("RULES_HELP")
		return
	var text: String = tr(Cards.tip_key(card)).format({"limit": def.stock_low_limit})
	tip.text = "%s: %s" % [tr(Cards.name_key(card)), text]


## Offers the board of the scenario before instead of the words.
func offer_last_board(offer: bool) -> void:
	last_board.visible = offer
	tip.visible = not offer


func set_floating(value: bool) -> void:
	_floating = value
	_plate.visible = value
	tip.offset_left = 20.0 if value else 8.0
	tip.offset_right = -20.0 if value else 0.0
	modulate.a = 0.0 if value else 1.0
	set_process(value)


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	var wanted: bool = _left > 0.0 or last_board.visible
	modulate.a = move_toward(modulate.a, 1.0 if wanted else 0.0, delta * FADE_SPEED)
	_plate.visible = not last_board.visible
