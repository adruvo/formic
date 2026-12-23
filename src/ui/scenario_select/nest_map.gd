class_name NestMap
extends Control
## The colony map: a cut through the growing nest. Every chapter is a chamber, tunnels lead
## from one to the next, and ants walk them as far as the player has come. A chamber is dug
## when its first scenario opens; the others are only damp spots in the soil. A chapter that
## is done leaves its stores on the floor of its chamber.

## Chamber of each chapter and of the sandbox: middle as a share of the width, and the row.
const PLACES: Array[Vector2] = [
	Vector2(0.255, 0.0),
	Vector2(0.745, 0.0),
	Vector2(0.72, 1.0),
	Vector2(0.28, 1.0),
	Vector2(0.27, 2.0),
	Vector2(0.735, 2.0),
	Vector2(0.835, 3.0),
	Vector2(0.105, 3.0),
]
const ROWS: float = 4.0
const SURFACE: float = 150.0
const HALF_HEIGHT: float = 88.0
## Room a scenario takes inside a chamber.
const PITCH: float = 146.0
## Free room at both ends of a chamber, where its stores pile up.
const ENDS: float = 62.0
const DIG_SECONDS: float = 1.6
const STORE_SECONDS: float = 1.8
const ANTS: int = 26
const ANT_SPEED: float = 58.0

## Chapters that were open when the player saw the map last, -1 before that.
static var seen_open: int = -1

## Scenarios of each chamber, the last one holds the sandbox.
var groups: Array = []
## Number of dug chambers among the chapters.
var open_chapters: int = 1
## Chapters that are done, so their chambers are full.
var full_chapters: int = 0
## The last full chamber fills while the player looks on, before the next one is dug.
var celebrates: bool = false

var _soil: SoilBackdrop
var _names: Array[Label] = []
var _dug: PackedFloat32Array = PackedFloat32Array()
var _stores: PackedFloat32Array = PackedFloat32Array()
var _walks: Array[Curve2D] = []
var _time: float = 0.0


func _init() -> void:
	name = "Nest"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_soil = SoilBackdrop.new()
	_soil.show_behind_parent = true
	add_child(_soil)
	for chamber: int in PLACES.size():
		var title: Label = Parts.label(self, &"SectionLabel", "")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override(&"font_color", Palette.TEXT)
		title.add_theme_color_override(&"font_outline_color", Color(0.1, 0.05, 0.02, 0.9))
		title.add_theme_constant_override(&"outline_size", 10)
		_names.append(title)
	_dug.resize(PLACES.size())
	_stores.resize(PLACES.size())
	resized.connect(layout)


## Puts the scenarios into their chambers. sandbox_open: the last chamber is dug as well.
func fill(tiles: Array, sandbox_open: bool) -> void:
	for group: Array in groups:
		for old: ScenarioTile in group:
			old.queue_free()
	groups = tiles
	for group: Array in groups:
		for tile: ScenarioTile in group:
			add_child(tile)
	for chamber: int in PLACES.size():
		var is_open: bool = chamber < open_chapters
		_names[chamber].text = Scenarios.chapter_key(chamber)
		if chamber == Scenarios.CHAPTERS:
			is_open = sandbox_open
			_names[chamber].text = "MAP_SANDBOX"
		_names[chamber].modulate.a = 1.0 if is_open else 0.82
		_dug[chamber] = 1.0 if is_open else 0.0
		_stores[chamber] = 1.0 if chamber < full_chapters else 0.0
	layout()
	var fresh: bool = seen_open >= 0 and open_chapters > seen_open
	fresh = fresh or (celebrates and open_chapters > full_chapters)
	seen_open = open_chapters
	if Juice.reduced_motion:
		return
	var tween: Tween = create_tween() if fresh or celebrates else null
	if celebrates:
		_store(tween, full_chapters - 1)
	if fresh:
		_dig(tween, open_chapters - 1)


func chamber_center(chamber: int) -> Vector2:
	var pitch: float = (size.y - SURFACE) / ROWS
	return Vector2(size.x * PLACES[chamber].x, SURFACE + pitch * (PLACES[chamber].y + 0.56))


func layout() -> void:
	if groups.is_empty() or size.x < 100.0:
		return
	var rooms: PackedVector4Array = PackedVector4Array()
	var ways: PackedVector4Array = PackedVector4Array()
	_walks.clear()
	var before: Vector2 = Vector2(size.x * 0.5, SURFACE - 50.0)
	for chamber: int in PLACES.size():
		var middle: Vector2 = chamber_center(chamber)
		var group: Array = groups[chamber]
		var half: float = float(group.size()) * PITCH * 0.5 + ENDS
		rooms.append(Vector4(middle.x, middle.y, half, HALF_HEIGHT))
		_names[chamber].size = Vector2(half * 2.0, 34.0)
		_names[chamber].position = middle - Vector2(half, HALF_HEIGHT + 36.0)
		for index: int in group.size():
			var tile: ScenarioTile = group[index]
			var x: float = (float(index) - float(group.size() - 1) * 0.5) * PITCH
			tile.position = middle + Vector2(x, 0.0) - tile.size * 0.5
		# The sandbox hangs on the fifth chamber, above it.
		var from: Vector2 = chamber_center(4) if chamber == Scenarios.CHAPTERS else before
		ways.append(Vector4(from.x, from.y, middle.x, middle.y))
		var walk: Curve2D = Curve2D.new()
		walk.add_point(from)
		walk.add_point(middle)
		_walks.append(walk)
		before = middle
	_soil.paint.set_shader_parameter("count", PLACES.size())
	_soil.paint.set_shader_parameter("surface", SURFACE)
	_soil.paint.set_shader_parameter("gate", Vector2(size.x * 0.5, SURFACE))
	_soil.paint.set_shader_parameter("chambers", rooms)
	_soil.paint.set_shader_parameter("tunnels", ways)
	_show_dug()


func _show_dug() -> void:
	_soil.paint.set_shader_parameter("dug", _dug)
	_soil.paint.set_shader_parameter("stores", _stores)
	_soil.repaint()


## The colony digs a new chamber: the tunnel first, then the room.
func _dig(tween: Tween, chamber: int) -> void:
	_dug[chamber] = 0.0
	_show_dug()
	for tile: ScenarioTile in groups[chamber]:
		tile.modulate.a = 0.0
	tween.tween_callback(_sound_of_digging)
	tween.tween_method(_set_dug.bind(chamber), 0.02, 1.0, DIG_SECONDS)
	tween.tween_callback(Audio.play_sfx.bind(&"hatch"))
	for tile: ScenarioTile in groups[chamber]:
		tween.tween_property(tile, "modulate:a", 1.0, 0.14)


func _sound_of_digging() -> void:
	for grain: int in 5:
		get_tree().create_timer(0.12 + 0.3 * float(grain)).timeout.connect(
			Audio.play_sfx.bind(&"dig", 0.16)
		)


## What the chapter brought in piles up in its chamber.
func _store(tween: Tween, chamber: int) -> void:
	_set_stores(0.0, chamber)
	tween.tween_interval(0.5)
	(
		tween
		. tween_method(_set_stores.bind(chamber), 0.0, 1.0, STORE_SECONDS)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	tween.tween_callback(Audio.play_sfx.bind(&"leaf"))


func _set_stores(value: float, chamber: int) -> void:
	_stores[chamber] = value
	_show_dug()


func _set_dug(value: float, chamber: int) -> void:
	_dug[chamber] = value
	_show_dug()


func _process(delta: float) -> void:
	if Juice.reduced_motion:
		return
	_time += delta
	queue_redraw()


## Ants in the tunnels, both ways, some with a crumb.
func _draw() -> void:
	for index: int in ANTS:
		var chamber: int = index % maxi(open_chapters, 1)
		if chamber >= _walks.size() or _dug[chamber] < 0.99:
			continue
		var walk: Curve2D = _walks[chamber]
		var length: float = walk.get_baked_length()
		var shift: float = float(index) * 0.618
		var pace: float = ANT_SPEED * (0.8 + 0.4 * fmod(shift, 1.0))
		var way: float = fmod(_time * pace + shift * length * 1.7, length * 2.0)
		var back: bool = way > length
		var here: Vector2 = walk.sample_baked(length * 2.0 - way if back else way)
		here += Vector2(sin(shift * 40.0 + way * 0.02) * 9.0, 9.0 + cos(way * 0.017 + shift) * 5.0)
		var heading: float = walk.get_point_position(0).angle_to_point(walk.get_point_position(1))
		draw_set_transform(here, heading + (PI if back else 0.0))
		draw_circle(Vector2(0.0, 3.0), 7.0, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		CardArt.ant(self, Vector2.ZERO, 11.0, Palette.ANT)
		if back:
			draw_circle(Vector2(9.0, 0.0), 4.0, Palette.FOOD, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
