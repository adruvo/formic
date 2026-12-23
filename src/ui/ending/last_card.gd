class_name LastCard
extends Button
## A card on the table of the ending. Whatever is on it becomes the last rule of the game.

const SIDE: float = 1.25

var card: int = Cards.NONE


func _init(of: int) -> void:
	card = of
	name = "Card%d" % of
	custom_minimum_size = CardPainter.tile_size() * SIDE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	var lift: float = 1.0 if is_hovered() else 0.0
	CardPainter.card(self, get_theme_font(&"font", &"AccentLabel"), size, card, false, lift)
