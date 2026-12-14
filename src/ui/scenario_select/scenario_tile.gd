class_name ScenarioTile
extends Button
## One scenario on the colony map: a picture of its map, its number and name, the stars
## earned. The pictures are made by tools/map_pictures.gd.

const TILE_SIZE: Vector2 = Vector2(346.0, 256.0)
const PICTURE_HEIGHT: float = 190.0
const PICTURES: String = "res://assets/maps/%s.webp"
## The rock border of a map is left out of the picture.
const BORDER_CELLS: float = 2.5
const LOCKED_TINT: Color = Color(0.34, 0.32, 0.31)

var def: ScenarioDef
var stars: int = 0
var best_cards: int = 0
var locked: bool = false
var caption: String = ""

var _picture: Texture2D


## The picture of a scenario, or of the colony of the main menu when there is none yet.
static func picture_of(scenario: ScenarioDef) -> Texture2D:
	return load(PICTURES % (scenario.id if scenario != null else Scenarios.MENU_ID))


func _init() -> void:
	custom_minimum_size = TILE_SIZE


func _ready() -> void:
	_picture = picture_of(def)
	disabled = locked
	focus_mode = Control.FOCUS_ALL
	var title: Label = _label(&"DimLabel" if locked else &"SectionLabel", 18.0)
	title.text = caption if not caption.is_empty() else def.title_key
	title.clip_text = true
	if def == null or def.is_sandbox:
		return
	var row: StarRow = StarRow.new(34.0)
	row.position = Vector2(TILE_SIZE.x - 20.0 - row.custom_minimum_size.x, 18.0)
	row.set_filled(stars)
	row.visible = not locked
	add_child(row)
	if best_cards > 0:
		var best: Label = _label(&"DimLabel", 218.0)
		best.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		best.text = tr("MAP_BEST_CARDS").format({"cards": best_cards})
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title.size.x -= 108.0


func _label(variation: StringName, left: float) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.position = Vector2(left, PICTURE_HEIGHT + 14.0)
	label.size = Vector2(TILE_SIZE.x - left - 18.0, 40.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2(10.0, 10.0), Vector2(size.x - 20.0, PICTURE_HEIGHT - 4.0))
	draw_texture_rect_region(
		_picture, area, _visible_part(area.size), LOCKED_TINT if locked else Color.WHITE
	)
	draw_rect(area, Palette.OUTLINE, false, 2.0)
	if def == null:
		_draw_mystery(area)
	elif locked:
		_draw_lock(area.get_center())
	elif not def.is_sandbox:
		_draw_number(area.position)


## The largest part of the picture with the shape of the tile, without the rock border.
func _visible_part(shape: Vector2) -> Rect2:
	var full: Vector2 = _picture.get_size()
	var border: float = full.x / float(WorldMap.W) * BORDER_CELLS
	var part: Vector2 = Vector2(full.x - border * 2.0, 0.0)
	part.y = part.x * shape.y / shape.x
	return Rect2((full - part) * 0.5, part)


func _draw_number(at: Vector2) -> void:
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	var place: Vector2 = at + Vector2(12.0, 46.0)
	var number: String = str(def.index + 1)
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	draw_string_outline(font, place, number, left, -1.0, 46, 12, Palette.BACKGROUND_DEEP)
	draw_string(font, place, number, left, -1.0, 46, Palette.TEXT)


func _draw_mystery(area: Rect2) -> void:
	for index: int in 3:
		var at: Vector2 = area.get_center() + Vector2(float(index - 1) * 44.0, 0.0)
		draw_circle(at, 10.0, Palette.OUTLINE_BRIGHT, true, -1.0, true)


func _draw_lock(center: Vector2) -> void:
	var color: Color = Color(Palette.TEXT_DIM, 0.9)
	draw_arc(center - Vector2(0.0, 9.0), 11.0, PI, TAU, 16, color, 4.0, true)
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = color
	body.set_corner_radius_all(6)
	draw_style_box(body, Rect2(center - Vector2(17.0, 9.0), Vector2(34.0, 27.0)))
