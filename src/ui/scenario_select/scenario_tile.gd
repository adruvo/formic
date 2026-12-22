class_name ScenarioTile
extends Button
## One scenario on the colony map: a framed picture of its map, its number and name, the
## stars and the leaf earned. The pictures are made by tools/map_pictures.gd.

const TILE_SIZE: Vector2 = Vector2(456.0, 340.0)
const PICTURE_HEIGHT: float = 236.0
const FRAME: float = 12.0
const PICTURES: String = "res://assets/maps/%s.webp"
## The rock border of a map is left out of the picture.
const BORDER_CELLS: float = 2.5
const LOCKED_TINT: Color = Color(0.36, 0.34, 0.33)
const WOOD: Color = Color("4a3323")

var def: ScenarioDef
var stars: int = 0
var best_cards: int = 0
var leaf: bool = false
var locked: bool = false
var caption: String = ""

var _picture: Texture2D
var _zoom: float = 0.0


## The picture of a scenario, or of the colony of the main menu when there is none.
static func picture_of(scenario: ScenarioDef) -> Texture2D:
	return load(PICTURES % (scenario.id if scenario != null else Scenarios.MENU_ID))


func _init() -> void:
	custom_minimum_size = TILE_SIZE
	size = TILE_SIZE
	pivot_offset = TILE_SIZE * 0.5


func _ready() -> void:
	_picture = picture_of(def)
	disabled = locked
	focus_mode = Control.FOCUS_ALL
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var title: Label = Parts.label(self, &"SubHeaderLabel", "")
	title.text = caption if not caption.is_empty() else def.title_key
	title.add_theme_font_size_override(&"font_size", 32)
	title.position = Vector2(20.0, PICTURE_HEIGHT + 14.0)
	title.size = Vector2(TILE_SIZE.x - 40.0, 44.0)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.clip_text = true
	if locked:
		title.modulate = Color(1.0, 1.0, 1.0, 0.5)
	for changed: Signal in [focus_entered, mouse_entered]:
		changed.connect(_wake.bind(1.0))
	for changed: Signal in [focus_exited, mouse_exited]:
		changed.connect(_wake.bind(0.0))
	if def == null or def.is_sandbox:
		return
	var row: StarRow = StarRow.new(36.0)
	row.position = Vector2(16.0, PICTURE_HEIGHT + 56.0)
	row.set_filled(stars)
	row.visible = not locked
	add_child(row)
	if ScenarioScore.offers_leaf(def) and not locked:
		var mark: LeafMark = LeafMark.new(42.0)
		mark.earned = leaf
		mark.position = Vector2(150.0, PICTURE_HEIGHT + 55.0)
		mark.size = mark.custom_minimum_size
		add_child(mark)
	if best_cards > 0:
		var best: Label = Parts.label(self, &"DimLabel", "")
		best.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		best.text = tr("MAP_BEST_CARDS").format({"cards": best_cards})
		best.position = Vector2(200.0, PICTURE_HEIGHT + 56.0)
		best.size = Vector2(TILE_SIZE.x - 220.0, 40.0)
		best.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _draw() -> void:
	var lit: bool = has_focus() or is_hovered()
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = WOOD.lightened(0.08 if lit else 0.0) if not locked else WOOD.darkened(0.45)
	frame.border_color = Palette.SPOTLIGHT if has_focus() else frame.bg_color.lightened(0.16)
	frame.set_border_width_all(4 if has_focus() else 0)
	frame.border_width_top = 4 if has_focus() else 3
	frame.set_corner_radius_all(20)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	frame.shadow_size = 16
	frame.shadow_offset = Vector2(0.0, 7.0 + 6.0 * _zoom)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	var area: Rect2 = Rect2(Vector2(FRAME, FRAME), Vector2(size.x - FRAME * 2.0, PICTURE_HEIGHT))
	draw_texture_rect_region(
		_picture, area, _visible_part(area.size), LOCKED_TINT if locked else Color.WHITE
	)
	draw_rect(area.grow(-1.0), Color(0.0, 0.0, 0.0, 0.5), false, 3.0)
	if locked:
		_draw_lock(area.get_center())
	if def != null and not def.is_sandbox:
		_draw_number(area.position)


## The largest part of the picture with the shape of the tile, without the rock border. A
## tile that is looked at comes a little closer.
func _visible_part(shape: Vector2) -> Rect2:
	var full: Vector2 = _picture.get_size()
	var border: float = full.x / float(WorldMap.W) * BORDER_CELLS
	var part: Vector2 = Vector2(full.x - border * 2.0, 0.0) * (1.0 - 0.12 * _zoom)
	part.y = part.x * shape.y / shape.x
	return Rect2((full - part) * 0.5, part)


func _wake(target: float) -> void:
	queue_redraw()
	if Juice.reduced_motion or locked or not is_inside_tree():
		return
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(_set_zoom, _zoom, target, 0.22).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2.ONE * (1.0 + 0.035 * target), 0.16)


func _set_zoom(value: float) -> void:
	_zoom = value
	queue_redraw()


func _draw_number(at: Vector2) -> void:
	var center: Vector2 = at + Vector2(32.0, 32.0)
	draw_circle(center + Vector2(0.0, 3.0), 30.0, Color(0.0, 0.0, 0.0, 0.5), true, -1.0, true)
	var done: bool = stars > 0
	var face: Color = Palette.ACCENT if done else Palette.CARD_FACE
	draw_circle(center, 28.0, face.darkened(0.55) if locked else face, true, -1.0, true)
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	draw_string(
		font,
		center + Vector2(-30.0, 13.0),
		str(def.index + 1),
		HORIZONTAL_ALIGNMENT_CENTER,
		60.0,
		36,
		Palette.CARD_INK
	)


func _draw_lock(center: Vector2) -> void:
	var color: Color = Color(Palette.TEXT_DIM, 0.95)
	draw_arc(center - Vector2(0.0, 14.0), 17.0, PI, TAU, 18, color, 6.0, true)
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = color
	body.set_corner_radius_all(8)
	draw_style_box(body, Rect2(center - Vector2(26.0, 14.0), Vector2(52.0, 41.0)))
	draw_circle(center + Vector2(0.0, 6.0), 6.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
