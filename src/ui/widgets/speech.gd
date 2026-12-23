class_name Speech
extends PanelContainer
## Somebody speaks: the face, the name and one or two sentences on dark wood. Used over the
## map, on the board of results, on the colony map and in the ending.

const FACE: float = 132.0

var _face: TextureRect
var _name: Label
var _words: Label
var _row: HBoxContainer
var _side: VBoxContainer
var _line: StoryLine


## bare: without a plate of its own, for a place inside another panel.
func _init(bare: bool = false) -> void:
	name = "Speech"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if bare:
		add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	else:
		var plate: StyleBoxFlat = Materials.box(Materials.PLATE, Palette.OUTLINE, 14, 12.0)
		plate.border_width_bottom = 3
		plate.content_margin_right = 24.0
		add_theme_stylebox_override(&"panel", plate)
	var row: HBoxContainer = HBoxContainer.new()
	_row = row
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 20)
	add_child(row)
	row.add_child(_frame())
	_side = VBoxContainer.new()
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.alignment = BoxContainer.ALIGNMENT_CENTER
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override(&"separation", 2)
	row.add_child(_side)
	_name = Parts.label(_side, &"DimLabel", "")
	_name.add_theme_font_size_override(&"font_size", 24)
	_name.add_theme_color_override(&"font_color", Palette.WAITING)
	_words = Parts.label(_side, &"", "")
	_words.name = "Words"
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.add_theme_font_size_override(&"font_size", 28)


func say(line: StoryLine) -> void:
	_line = line
	_face.texture = line.portrait()
	_name.text = line.name_key()
	_words.text = line.key


func line() -> StoryLine:
	return _line


## Something to press beside the words.
func add_beside(control: Control) -> void:
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(control)


## Time a calm reader needs for the words, in seconds.
func reading_time() -> float:
	return 3.0 + 0.075 * float(tr(_line.key).length())


## The voice: a few dry strokes, deep for a queen. Nobody hears it twice in a row.
func sound() -> void:
	Audio.play_sfx(&"speak" if _line.who == StoryLine.Who.SCOUT else &"speak_queen", 0.06)


func _frame() -> Control:
	var frame: PanelContainer = PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var edge: StyleBoxFlat = StyleBoxFlat.new()
	edge.bg_color = Palette.BACKGROUND_DEEP
	edge.border_color = Palette.OUTLINE_BRIGHT
	edge.set_border_width_all(3)
	edge.set_corner_radius_all(4)
	edge.set_content_margin_all(3.0)
	frame.add_theme_stylebox_override(&"panel", edge)
	_face = TextureRect.new()
	_face.name = "Face"
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.custom_minimum_size = Vector2(FACE, FACE)
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.add_child(_face)
	return frame
