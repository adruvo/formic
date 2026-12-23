class_name FaceAtlas
extends SubViewport
## Pictures of things that are drawn in code and rarely change, such as cards at rest. Each is
## painted once, at the exact pixel size, and then costs one textured rectangle instead of a
## dozen polygons in every frame. Until a picture is there the caller paints directly.

const GROUP: StringName = &"face_atlas_users"
const SIDE: int = 2048
const GAP: float = 2.0

static var _current: FaceAtlas
static var _clear: CanvasItemMaterial

var _scale: float = 1.0
var _cells: Dictionary[String, Rect2] = {}
var _ready_cells: Dictionary[String, bool] = {}
var _pen: Vector2 = Vector2.ZERO
var _line_height: float = 0.0
var _waiting: bool = false
## Full or of another scale, but the canvases still show pictures from them until they redraw.
var _older: Array[FaceAtlas] = []


## Draws the picture for a key onto the canvas. false: it is not there yet, paint it yourself.
## The painter gets the canvas to draw on; margin is the room around size for shadows.
static func draw(
	canvas: CanvasItem, key: String, size: Vector2, margin: float, painter: Callable
) -> bool:
	if not canvas.is_inside_tree() or DisplayServer.get_name() == "headless":
		return false
	var screen: Transform2D = canvas.get_screen_transform()
	var turned: bool = absf(screen.x.y) > 0.001 or absf(screen.x.x - screen.y.y) > 0.001
	# A card that wobbles keeps the picture it had at rest.
	var wanted: float = _current.pixel_scale() if turned and has_atlas() else screen.x.x
	if turned and not has_atlas():
		return false
	var atlas: FaceAtlas = _atlas(canvas, wanted)
	if atlas == null:
		return false
	if not atlas._ready_cells.has(key):
		atlas._order(key, size + Vector2.ONE * margin * 2.0, margin, painter)
		return false
	var cell: Rect2 = atlas._cells[key]
	var at: Vector2 = -Vector2.ONE * margin
	if not turned:
		# On whole pixels, so the letters stay sharp.
		var corner: Vector2 = screen * at
		at += (corner.round() - corner) / wanted
	canvas.draw_texture_rect_region(atlas.get_texture(), Rect2(at, cell.size / wanted), cell)
	return true


## Draws a white picture in a color and at a size of its own, its middle at `at`. For small
## things that move. The canvas needs clear_material().
static func stamp(
	canvas: CanvasItem,
	key: String,
	size: Vector2,
	at: Vector2,
	radius: float,
	tint: Color,
	painter: Callable
) -> bool:
	if not has_atlas() or not canvas.is_inside_tree():
		return false
	if not _current._ready_cells.has(key):
		_current._order(key, size, 0.0, painter)
		return false
	var wide: Vector2 = size * radius * 2.0 / size.x
	var color: Color = Color(tint.r * tint.a, tint.g * tint.a, tint.b * tint.a, tint.a)
	var sheet: Texture2D = _current.get_texture()
	canvas.draw_texture_rect_region(
		sheet, Rect2(at - wide * 0.5, wide), _current._cells[key], color
	)
	return true


## For pictures with see-through areas: their colors are already multiplied by their alpha.
static func clear_material() -> CanvasItemMaterial:
	if _clear == null:
		_clear = CanvasItemMaterial.new()
		_clear.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	return _clear


static func has_atlas() -> bool:
	return _current != null and is_instance_valid(_current)


func pixel_scale() -> float:
	return _scale


static func _atlas(canvas: CanvasItem, wanted: float) -> FaceAtlas:
	var older: Array[FaceAtlas] = []
	if has_atlas():
		if absf(_current._scale - wanted) < 0.002 and not _current._is_full():
			return _current
		# Another scale while a card swells or the window changes: only a lasting one counts.
		if canvas is Control and (canvas as Control).scale != Vector2.ONE:
			return null
		older = _current._older
		_current._older = []
		older.append(_current)
	_current = FaceAtlas.new()
	_current._older = older
	_current._scale = wanted
	_current.size = Vector2i(SIDE, SIDE)
	_current.transparent_bg = true
	_current.disable_3d = true
	_current.oversampling_override = wanted
	_current.render_target_update_mode = SubViewport.UPDATE_DISABLED
	canvas.get_tree().root.add_child.call_deferred(_current)
	return _current


func _is_full() -> bool:
	return _pen.y + _line_height > float(SIDE) - 260.0


func _order(key: String, area: Vector2, margin: float, painter: Callable) -> void:
	if _cells.has(key):
		return
	var pixels: Vector2 = (area * _scale).ceil()
	if _pen.x + pixels.x > float(SIDE):
		_pen = Vector2(0.0, _pen.y + _line_height + GAP)
		_line_height = 0.0
	_cells[key] = Rect2(_pen, pixels)
	_line_height = maxf(_line_height, pixels.y)
	var sheet: Node2D = Node2D.new()
	sheet.position = _pen + Vector2.ONE * margin * _scale
	sheet.scale = Vector2.ONE * _scale
	sheet.draw.connect(func() -> void: painter.call(sheet))
	add_child(sheet)
	_pen.x += pixels.x + GAP
	if not _waiting:
		_waiting = true
		_print.call_deferred()


## Renders everything that was ordered in this frame at once.
func _print() -> void:
	if not is_inside_tree():
		await tree_entered
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var ordered: Array[String] = _cells.keys()
	await RenderingServer.frame_post_draw
	_waiting = false
	for key: String in ordered:
		_ready_cells[key] = true
	get_tree().call_group(GROUP, &"queue_redraw")
	_drop_older.call_deferred()
	if ordered.size() < _cells.size():
		_waiting = true
		_print()


## Everyone has been told to redraw: after the next frame nobody shows the older pictures.
func _drop_older() -> void:
	var older: Array[FaceAtlas] = _older
	_older = []
	await RenderingServer.frame_post_draw
	for atlas: FaceAtlas in older:
		atlas.queue_free()
