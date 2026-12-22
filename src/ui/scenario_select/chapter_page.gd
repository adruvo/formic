class_name ChapterPage
extends Control
## One chapter of the colony map: its scenarios lie along a trail and little ants walk it as
## far as the player has come.

const ANTS: int = 9
const SPEED: float = 46.0
const DOT_GAP: float = 26.0

var tiles: Array[ScenarioTile] = []
## How many tiles of this page are open, the ants walk to the last of them.
var open_tiles: int = 0

var _path: PackedVector2Array = PackedVector2Array()
var _length: float = 0.0
var _open_length: float = 0.0
var _walked: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_layout)


func add_tile(tile: ScenarioTile) -> void:
	tiles.append(tile)
	add_child(tile)


## Tiles take turns high and low, so the trail winds.
func _layout() -> void:
	var tile: Vector2 = ScenarioTile.TILE_SIZE
	var count: int = tiles.size()
	var step: float = (size.x - tile.x) / float(maxi(count - 1, 1))
	# Few tiles stay together in the middle.
	step = minf(step, tile.x * 1.3)
	var left: float = (size.x - tile.x - step * float(count - 1)) * 0.5
	var low: float = maxf(minf(size.y - tile.y, tile.y * 1.18), 0.0)
	var top: float = maxf((size.y - tile.y - low) * 0.5, 0.0)
	for index: int in count:
		var y: float = top + (low if index % 2 == 1 else 0.0)
		if count == 1:
			y = (size.y - tile.y) * 0.5
		tiles[index].position = Vector2(left + step * float(index), y)
	_trace()
	queue_redraw()


func _trace() -> void:
	_path.clear()
	_length = 0.0
	_open_length = 0.0
	if tiles.size() < 2:
		return
	var curve: Curve2D = Curve2D.new()
	for index: int in tiles.size():
		var center: Vector2 = tiles[index].position + ScenarioTile.TILE_SIZE * 0.5
		var bend: Vector2 = Vector2(150.0, 90.0 if index % 2 == 0 else -90.0)
		curve.add_point(center, -bend, bend)
	curve.bake_interval = 8.0
	_path = curve.get_baked_points()
	_length = curve.get_baked_length()
	if open_tiles > 1:
		var last: int = mini(open_tiles, tiles.size()) - 1
		_open_length = curve.get_closest_offset(curve.get_point_position(last))


func _process(delta: float) -> void:
	if Juice.reduced_motion or _open_length <= 0.0 or not is_visible_in_tree():
		return
	_walked = fmod(_walked + SPEED * delta, _open_length)
	queue_redraw()


func _draw() -> void:
	if _path.size() < 2:
		return
	var at: float = 0.0
	while at < _length:
		var open: bool = at <= _open_length
		var color: Color = Palette.trail(0) if open else Palette.OUTLINE_BRIGHT
		draw_circle(_point(at), 6.0 if open else 5.0, Color(color, 0.75), true, -1.0, true)
		at += DOT_GAP
	if _open_length <= 0.0:
		return
	for ant: int in ANTS:
		var place: float = fmod(_walked + _open_length * float(ant) / float(ANTS), _open_length)
		var here: Vector2 = _point(place)
		var ahead: Vector2 = _point(minf(place + 6.0, _length))
		draw_set_transform(here, (ahead - here).angle())
		CardArt.ant(self, Vector2(2.0, 4.0), 15.0, Color(0.0, 0.0, 0.0, 0.45))
		CardArt.ant(self, Vector2.ZERO, 15.0, Palette.ANT)
	draw_set_transform(Vector2.ZERO)


func _point(distance: float) -> Vector2:
	var place: float = clampf(distance / _length, 0.0, 1.0) * float(_path.size() - 1)
	var index: int = mini(int(place), _path.size() - 2)
	return _path[index].lerp(_path[index + 1], place - float(index))
