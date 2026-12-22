class_name Biome
extends RefCounted
## Looks of the ground a scenario plays on: soil and rock colors and how much of each kind
## of forest floor litter lies around. Plain data, drawn by GroundPainter.

enum Air { MOTES, FIREFLIES, SNOW, SPORES, DUST, LEAVES }

const DEFAULT: String = "loam"

var id: String = DEFAULT
var soil_dark: Color = Color("3a2716")
var soil_light: Color = Color("6d4c2d")
var rock: Color = Color("8b7a68")
var moss: Color = Color("5c7a2e")
var clay: Color = Color("99542f")
## Color of the light that falls through the canopy.
var light: Color = Color("ffd9a0")
var leaves: Array[Color] = []
## How many of each decoration.
var leaf_count: int = 26
var root_count: int = 4
var pebble_count: int = 260
var twig_count: int = 22
var grass_count: int = 50
var mushroom_count: int = 0
## 0..1: how much of the ground is covered in moss, and how wet it is.
var moss_amount: float = 0.35
var moisture: float = 0.25
## What floats in the air: Air, how many and in which color.
var air: int = Air.MOTES
var air_count: int = 46
var air_color: Color = Color(1.0, 0.92, 0.74, 0.4)


static func ids() -> PackedStringArray:
	return ["loam", "moss", "autumn", "sand", "river", "dusk", "frost", "hollow"]


## Biome by id, the default one when the id is unknown.
static func by_id(biome_id: String) -> Biome:
	var biome: Biome = Biome.new()
	biome.leaves = [Color("7d5a2c"), Color("8f6a35"), Color("5f6b2c"), Color("6e4524")]
	biome.id = biome_id
	match biome_id:
		"moss":
			biome.soil_dark = Color("26301a")
			biome.soil_light = Color("55602f")
			biome.rock = Color("7c8474")
			biome.moss = Color("64853a")
			biome.light = Color("e6f5a8")
			biome.leaves = [Color("4f7a35"), Color("6b8a3a"), Color("3f6236"), Color("8a8a3c")]
			biome.leaf_count = 18
			biome.root_count = 5
			biome.grass_count = 110
			biome.mushroom_count = 9
			biome.moss_amount = 0.68
			biome.moisture = 0.45
			biome.air = Air.SPORES
			biome.air_color = Color(0.9, 1.0, 0.6, 0.45)
		"autumn":
			biome.soil_dark = Color("38200f")
			biome.soil_light = Color("74451f")
			biome.rock = Color("8d7464")
			biome.moss = Color("7c7a2b")
			biome.light = Color("ffc27a")
			biome.leaves = [Color("b4531e"), Color("c97f22"), Color("8f2f1c"), Color("a86a1c")]
			biome.leaf_count = 58
			biome.twig_count = 34
			biome.moss_amount = 0.2
			biome.air = Air.LEAVES
			biome.air_count = 12
			biome.air_color = Color("c4691f")
			biome.mushroom_count = 4
		"sand":
			biome.soil_dark = Color("66492c")
			biome.soil_light = Color("a27d4e")
			biome.rock = Color("a58d72")
			biome.moss = Color("8c8a45")
			biome.light = Color("fff0c4")
			biome.leaves = [Color("8d7a45"), Color("a08a50"), Color("7a6238")]
			biome.leaf_count = 9
			biome.root_count = 2
			biome.pebble_count = 620
			biome.grass_count = 36
			biome.moss_amount = 0.08
			biome.moisture = 0.0
			biome.air = Air.DUST
			biome.air_count = 70
			biome.air_color = Color(1.0, 0.9, 0.68, 0.4)
		"river":
			biome.soil_dark = Color("1f2a2a")
			biome.soil_light = Color("4b5a4c")
			biome.rock = Color("78858a")
			biome.moss = Color("4d8a4a")
			biome.light = Color("c9f0ff")
			biome.leaves = [Color("4d6f3d"), Color("6a7c46"), Color("7a6a3c")]
			biome.leaf_count = 20
			biome.pebble_count = 420
			biome.grass_count = 120
			biome.moss_amount = 0.5
			biome.moisture = 0.8
			biome.air_color = Color(0.75, 0.95, 1.0, 0.4)
		"dusk":
			biome.soil_dark = Color("2b1f33")
			biome.soil_light = Color("5c4560")
			biome.rock = Color("857a98")
			biome.moss = Color("4d7a66")
			biome.light = Color("ffb3c8")
			biome.leaves = [Color("7a3f5a"), Color("59497c"), Color("8a5a48")]
			biome.leaf_count = 24
			biome.mushroom_count = 12
			biome.moss_amount = 0.4
			biome.moisture = 0.4
			biome.air = Air.FIREFLIES
			biome.air_count = 26
			biome.air_color = Color(0.85, 1.0, 0.45, 0.95)
		"frost":
			biome.soil_dark = Color("2c3745")
			biome.soil_light = Color("7f8f9c")
			biome.rock = Color("93a3b3")
			biome.moss = Color("7f9d95")
			biome.light = Color("e2f1ff")
			biome.leaves = [Color("6f6a5e"), Color("7d5f49"), Color("8b8f8a")]
			biome.leaf_count = 16
			biome.grass_count = 44
			biome.moss_amount = 0.22
			biome.moisture = 0.5
			biome.air = Air.SNOW
			biome.air_count = 130
			biome.air_color = Color(0.95, 0.98, 1.0, 0.8)
		"hollow":
			biome.soil_dark = Color("261613")
			biome.soil_light = Color("6b4030")
			biome.rock = Color("7d5f58")
			biome.clay = Color("8a5a63")
			biome.moss = Color("3f8f7a")
			biome.light = Color("ffb066")
			biome.leaves = [Color("5a3a2a"), Color("6e4a2f"), Color("4a3040")]
			biome.leaf_count = 10
			biome.root_count = 9
			biome.grass_count = 0
			biome.mushroom_count = 26
			biome.moss_amount = 0.3
			biome.moisture = 0.35
			biome.air = Air.SPORES
			biome.air_count = 60
			biome.air_color = Color(0.45, 1.0, 0.85, 0.55)
		DEFAULT:
			pass
		_:
			biome.id = DEFAULT
	return biome
