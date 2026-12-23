class_name Palette
extends RefCounted
## Colors used by code (theme builder, custom drawing). Change the look of a game here,
## then run tools/build_theme.cmd to regenerate the theme resource.

const BACKGROUND_DEEP: Color = Color("0f0a06")
const BACKGROUND: Color = Color("1a120c")
const BACKGROUND_GLOW: Color = Color("4a2f17")
const SURFACE: Color = Color("4a3020")
const SURFACE_RAISED: Color = Color("644329")
const SURFACE_HOVER: Color = Color("7d5736")
const OUTLINE: Color = Color("8a6240")
const OUTLINE_BRIGHT: Color = Color("b98a5c")
const TEXT: Color = Color("f7ecd9")
const TEXT_DIM: Color = Color("e2cba8")
## Honey: what can be pressed, what is chosen. Green belongs to food and leaves alone.
const ACCENT: Color = Color("e6ab48")
const ACCENT_BRIGHT: Color = Color("f7c974")
const CARD_FACE: Color = Color("f4e7cf")
const CARD_INK: Color = Color("2b1c10")
const SOIL: Color = Color("2b1e14")
const ANT: Color = Color("f0b45c")
const SOLDIER: Color = Color("f0603a")
const ENEMY: Color = Color("c08cff")
const FOOD: Color = Color("b4e04c")
const FOOD_BRIGHT: Color = Color("cdf279")
## Marks the ants of one rule and the rule itself. Food, trails and danger never use it.
const SPOTLIGHT: Color = Color("fff3cf")
## Ants that wait for a rule, and the rule that would help them. Not a danger, a question.
const WAITING: Color = Color("ffb52e")
const ACCENT_TEXT: Color = Color("1f1203")

## Set by Settings. When on, meaning is never carried by red against green.
static var color_safe: bool = false


static func positive() -> Color:
	return Color("4cc9f0") if color_safe else Color("5fd38d")


static func negative() -> Color:
	return Color("f77f00") if color_safe else Color("ff6b6b")


static func pickup() -> Color:
	return Color("4cc9f0") if color_safe else Color("59e0c2")


## Colors of the three scent trails. The color-safe set differs in lightness, not only hue.
static func trail(channel: int) -> Color:
	if color_safe:
		return [Color("4cc9f0"), Color("f77f00"), Color("f4f1de")][clampi(channel, 0, 2)]
	return [Color("2fd8c6"), Color("f0609a"), Color("f2c03c")][clampi(channel, 0, 2)]


static func card_condition() -> Color:
	return Color("7cc4ff")


static func card_action() -> Color:
	return Color("ffb04a")


## Soldiers stand out from the workers: among the red ember ants they are the pale ones.
static func soldier(skin_item: String) -> Color:
	if skin_item == "skin_gold":
		return Color("e4553a")
	return Color("f6e3bd") if skin_item == "skin_ember" else SOLDIER


## Ant color of a hatchery skin, the plain ant color for "" and unknown names.
static func skin(item: String) -> Color:
	match item:
		"skin_ember":
			return Color("ff7a5c")
		"skin_moss":
			return Color("a6e36a")
		"skin_frost":
			return Color("9fe3ff")
		"skin_night":
			return Color("a99bff")
		"skin_gold":
			return Color("ffc21f")
	return ANT
