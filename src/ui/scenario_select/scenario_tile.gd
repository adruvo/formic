class_name ScenarioTile
extends Button
## One scenario on the colony map: a window of wax into its map, its number, and below it the
## stars and the leaf earned. The pictures are made by tools/map_pictures.gd.

const TILE_SIZE: Vector2 = Vector2(140.0, 158.0)
const RADIUS: float = 56.0
const MIDDLE: Vector2 = Vector2(70.0, 62.0)
const PICTURES: String = "res://assets/maps/%s.webp"
## A closed place is seen through dust: dim, but what waits there can be made out.
const LOCKED_TINT: Color = Color(0.56, 0.50, 0.46)
const CORNERS: int = 40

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
	pivot_offset = MIDDLE


func _ready() -> void:
	_picture = picture_of(def)
	disabled = locked
	focus_mode = Control.FOCUS_ALL
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for changed: Signal in [focus_entered, mouse_entered]:
		changed.connect(_wake.bind(1.0))
	for changed: Signal in [focus_exited, mouse_exited]:
		changed.connect(_wake.bind(0.0))
	if def == null or def.is_sandbox or locked:
		return
	var row: StarRow = StarRow.new(32.0)
	row.position = Vector2(MIDDLE.x - row.custom_minimum_size.x * 0.5, 119.0)
	row.set_filled(stars)
	add_child(row)
	if ScenarioScore.offers_leaf(def) and leaf:
		var mark: LeafMark = LeafMark.new(34.0)
		mark.earned = leaf
		mark.position = Vector2(TILE_SIZE.x - 40.0, 82.0)
		mark.size = mark.custom_minimum_size
		add_child(mark)


func _draw() -> void:
	draw_circle(
		MIDDLE + Vector2(0.0, 6.0), RADIUS + 9.0, Color(0.0, 0.0, 0.0, 0.4), true, -1.0, true
	)
	var ring: Color = Materials.WAX if stars > 0 else Color("a98559")
	if locked:
		ring = Color("7a5a3e")
	if has_focus(true) or is_hovered():
		ring = Palette.SPOTLIGHT if has_focus(true) else ring.lightened(0.25)
		draw_circle(MIDDLE, RADIUS + 15.0, Color(Palette.SPOTLIGHT, 0.22), true, -1.0, true)
	draw_circle(MIDDLE, RADIUS + 8.0, ring.darkened(0.45), true, -1.0, true)
	draw_circle(MIDDLE - Vector2(0.0, 1.5), RADIUS + 6.0, ring, true, -1.0, true)
	_draw_window()
	draw_arc(MIDDLE, RADIUS, 0.0, TAU, 48, Color(0.0, 0.0, 0.0, 0.55), 4.0, true)
	draw_arc(MIDDLE, RADIUS + 5.0, PI * 1.1, PI * 1.8, 20, ring.lightened(0.4), 2.5, true)
	if locked:
		_draw_lock(MIDDLE + Vector2(0.0, RADIUS - 2.0))
	if def != null and not def.is_sandbox:
		_draw_number(MIDDLE + Vector2(-44.0, -40.0))


## A round part of the map around its nest. It comes closer when it is looked at.
func _draw_window() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var places: PackedVector2Array = PackedVector2Array()
	var cells: Vector2 = Vector2(float(WorldMap.W), float(WorldMap.H))
	var reach: float = 23.0 - 5.0 * _zoom
	var middle: Vector2 = Vector2(def.nest) if def != null else cells * 0.5
	middle = middle.lerp(cells * 0.5, 0.35)
	middle = middle.clamp(Vector2(26.0, 26.0), cells - Vector2(26.0, 26.0))
	for corner: int in CORNERS:
		var way: Vector2 = Vector2.from_angle(TAU * float(corner) / float(CORNERS))
		points.append(MIDDLE + way * RADIUS)
		places.append((middle + way * reach) / cells)
	var tint: PackedColorArray = PackedColorArray([LOCKED_TINT if locked else Color.WHITE])
	draw_polygon(points, tint, places, _picture)


func _wake(target: float) -> void:
	queue_redraw()
	if Juice.reduced_motion or locked or not is_inside_tree():
		return
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(_set_zoom, _zoom, target, 0.22).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2.ONE * (1.0 + 0.09 * target), 0.16)


func _set_zoom(value: float) -> void:
	_zoom = value
	queue_redraw()


func _draw_number(center: Vector2) -> void:
	draw_circle(center + Vector2(0.0, 2.0), 20.0, Color(0.0, 0.0, 0.0, 0.5), true, -1.0, true)
	var face: Color = Palette.ACCENT if stars > 0 else Palette.CARD_FACE
	draw_circle(center, 19.0, face.darkened(0.34) if locked else face, true, -1.0, true)
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	draw_string(
		font,
		center + Vector2(-20.0, 9.0),
		str(def.index + 1),
		HORIZONTAL_ALIGNMENT_CENTER,
		40.0,
		25,
		Palette.CARD_INK
	)


## A small seal on the lower rim, so the picture stays free.
func _draw_lock(center: Vector2) -> void:
	draw_circle(center, 29.0, Color(Palette.BACKGROUND_DEEP, 0.86), true, -1.0, true)
	var color: Color = Palette.TEXT_DIM
	draw_arc(center - Vector2(0.0, 9.0), 12.0, PI, TAU, 18, color, 5.0, true)
	var body: StyleBoxFlat = StyleBoxFlat.new()
	body.bg_color = color
	body.set_corner_radius_all(6)
	draw_style_box(body, Rect2(center - Vector2(18.0, 9.0), Vector2(36.0, 29.0)))
	draw_circle(center + Vector2(0.0, 5.0), 4.5, Palette.BACKGROUND_DEEP, true, -1.0, true)
