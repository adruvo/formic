class_name ScenarioTile
extends Button
## One scenario on the colony map: a little map, its number and name, the stars earned.

const TILE_SIZE: Vector2 = Vector2(346.0, 256.0)
const MAP_HEIGHT: float = 162.0

var def: ScenarioDef
var stars: int = 0
var best_cards: int = 0
var locked: bool = false
var caption: String = ""


func _init() -> void:
	custom_minimum_size = TILE_SIZE


func _ready() -> void:
	disabled = locked
	focus_mode = Control.FOCUS_ALL
	var title: Label = Label.new()
	title.theme_type_variation = &"AccentLabel" if not locked else &"DimLabel"
	title.text = caption if not caption.is_empty() else def.title_key
	title.position = Vector2(18.0, MAP_HEIGHT + 8.0)
	title.size = Vector2(TILE_SIZE.x - 36.0, 44.0)
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	if def != null and not def.is_sandbox:
		var row: StarRow = StarRow.new(30.0)
		row.position = Vector2(14.0, MAP_HEIGHT + 52.0)
		row.set_filled(stars)
		add_child(row)
		if best_cards > 0:
			var best: Label = Label.new()
			best.theme_type_variation = &"DimLabel"
			best.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			best.text = tr("MAP_BEST_CARDS").format({"cards": best_cards})
			best.position = Vector2(TILE_SIZE.x - 218.0, MAP_HEIGHT + 52.0)
			best.size = Vector2(200.0, 36.0)
			best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			best.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(best)


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2(12.0, 12.0), Vector2(size.x - 24.0, MAP_HEIGHT - 12.0))
	var look: Biome = Biome.by_id(def.biome if def != null else "loam")
	draw_rect(area, look.soil_light)
	if def == null:
		_draw_mystery(area)
		return
	var unit: Vector2 = area.size / Vector2(WorldMap.W, WorldMap.H)
	for rect: Rect2i in def.flood_rects:
		draw_rect(
			Rect2(area.position + Vector2(rect.position) * unit, Vector2(rect.size) * unit),
			Color("2f6f9c")
		)
	var rock: Color = Color("7a6b5d")
	for rect: Rect2i in def.rock_rects:
		draw_rect(
			Rect2(area.position + Vector2(rect.position) * unit, Vector2(rect.size) * unit), rock
		)
	for circle: Vector3i in def.rock_circles:
		draw_circle(
			area.position + Vector2(circle.x, circle.y) * unit,
			float(circle.z) * unit.x,
			rock,
			true,
			-1.0,
			true
		)
	for pile: Vector3i in def.food:
		draw_circle(
			area.position + Vector2(pile.x, pile.y) * unit,
			float(pile.z + 1) * unit.x,
			Palette.FOOD,
			true,
			-1.0,
			true
		)
	for enemy: Vector4i in def.enemies:
		draw_circle(
			area.position + Vector2(enemy.z, enemy.w) * unit, 5.0, Palette.ENEMY, true, -1.0, true
		)
	var nest: Vector2 = area.position + Vector2(def.nest) * unit
	draw_circle(nest, 11.0, Palette.ANT, true, -1.0, true)
	draw_circle(nest, 5.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
	if locked:
		draw_rect(area, Color(Palette.BACKGROUND_DEEP, 0.72))
		_draw_lock(area.get_center())
	elif not def.is_sandbox:
		var font: Font = get_theme_font(&"font", &"HeaderLabel")
		draw_string(
			font,
			area.position + Vector2(12.0, 52.0),
			str(def.index + 1),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			52,
			Color(1.0, 1.0, 1.0, 0.9)
		)


func _draw_mystery(area: Rect2) -> void:
	for index: int in 3:
		draw_circle(
			area.get_center() + Vector2(float(index - 1) * 44.0, 0.0),
			10.0,
			Palette.OUTLINE_BRIGHT,
			true,
			-1.0,
			true
		)


func _draw_lock(center: Vector2) -> void:
	draw_arc(center - Vector2(0.0, 12.0), 16.0, PI, TAU, 16, Palette.TEXT_DIM, 6.0, true)
	draw_rect(Rect2(center - Vector2(24.0, 12.0), Vector2(48.0, 38.0)), Palette.TEXT_DIM)
