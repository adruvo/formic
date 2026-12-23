class_name RunChart
extends Control
## The curve of a run on the result board: food in the nest over time, the goal as a dashed
## line, and the attempt before it as a pale line. A flat piece is a time in which the rules
## brought nothing.

const HEIGHT: float = 118.0
const LEFT: float = 14.0
const RIGHT: float = 14.0
const TOP: float = 32.0
const BOTTOM: float = 12.0
const TEXT_SIZE: int = 21
const DASH: float = 9.0

var run: RunLog
## The attempt before, null for none.
var before: RunLog
var caption: String = ""
var before_caption: String = ""


func _init() -> void:
	name = "RunChart"
	custom_minimum_size = Vector2(0.0, HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Places of the curve inside an area, for a chart that is so many seconds long and so high.
static func curve(log: RunLog, area: Rect2, seconds: float, top: float) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in log.points:
		var share: Vector2 = Vector2(point.x / maxf(seconds, 1.0), 1.0 - point.y / maxf(top, 1.0))
		line.append(area.position + share * area.size)
	return line


func _draw() -> void:
	if run == null or run.points.size() < 2:
		return
	var paper: StyleBoxFlat = StyleBoxFlat.new()
	paper.bg_color = Color(0.0, 0.0, 0.0, 0.26)
	paper.set_corner_radius_all(12)
	draw_style_box(paper, Rect2(Vector2.ZERO, size))
	var area: Rect2 = Rect2(Vector2(LEFT, TOP), size - Vector2(LEFT + RIGHT, TOP + BOTTOM))
	var seconds: float = run.seconds()
	var top: float = run.top()
	if before != null:
		seconds = maxf(seconds, before.seconds())
		top = maxf(top, before.top())
	var goal_y: float = area.position.y + area.size.y * (1.0 - float(run.goal) / top)
	var dash: Color = Color(Palette.TEXT, 0.4)
	draw_dashed_line(
		Vector2(area.position.x, goal_y), Vector2(area.end.x, goal_y), dash, 2.0, DASH, true, true
	)
	if before != null and before.points.size() > 1:
		draw_polyline(curve(before, area, seconds, top), Color(Palette.TEXT, 0.34), 3.0, true)
	var line: PackedVector2Array = curve(run, area, seconds, top)
	var under: PackedVector2Array = line.duplicate()
	under.append(Vector2(line[-1].x, area.end.y))
	under.append(Vector2(line[0].x, area.end.y))
	if not Geometry2D.triangulate_polygon(under).is_empty():
		draw_colored_polygon(under, Color(Palette.ACCENT, 0.16))
	draw_polyline(line, Palette.ACCENT, 4.0, true)
	draw_circle(line[-1], 6.0, Palette.ACCENT_BRIGHT, true, -1.0, true)
	_write(caption, HORIZONTAL_ALIGNMENT_LEFT, Palette.ACCENT)
	if before != null:
		_write(before_caption, HORIZONTAL_ALIGNMENT_RIGHT, Color(Palette.TEXT, 0.6))


func _write(text: String, side: HorizontalAlignment, color: Color) -> void:
	var font: Font = get_theme_font(&"font", &"KeycapLabel")
	draw_string(font, Vector2(LEFT, 24.0), text, side, size.x - LEFT - RIGHT, TEXT_SIZE, color)
