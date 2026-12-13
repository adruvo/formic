class_name WorldControls
extends Control
## Input on the map: wheel and pinch zoom, drag pans, a tap or click picks an ant, keys and
## the right stick move the view, triggers zoom. Also holds the zoom buttons.

signal picked(world_point: Vector2)

const WHEEL_STEP: float = 1.18
const DRAG_FROM: float = 12.0
const KEY_PAN: float = 900.0
const KEY_ZOOM: float = 2.6

var view: WorldView

var _pressed_at: Vector2 = Vector2.ZERO
var _pressed: bool = false
var _dragging: bool = false
var _touches: Dictionary[int, Vector2] = {}
var _zoom_out: Button
var _buttons: VBoxContainer


func _ready() -> void:
	name = "WorldControls"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	add_child(box)
	_button(box, "ZoomIn", "+").pressed.connect(_zoom_button.bind(1.5))
	_zoom_out = _button(box, "ZoomOut", "-")
	_zoom_out.pressed.connect(_zoom_button.bind(1.0 / 1.5))
	_buttons = box
	resized.connect(_place_buttons)
	_place_buttons()


## Bottom right corner of the map, which is smaller than this control on tall screens.
func _place_buttons() -> void:
	_buttons.size = _buttons.get_combined_minimum_size()
	_buttons.position = view.window_rect().end - _buttons.size - Vector2(14.0, 14.0)


func _process(delta: float) -> void:
	_zoom_out.disabled = not view.camera.is_zoomed()
	var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if direction != Vector2.ZERO:
		view.camera.pan(-direction * KEY_PAN * delta, view.window_size())
	var zoom: float = Input.get_axis(&"zoom_out", &"zoom_in")
	if zoom != 0.0:
		var middle: Vector2 = view.window_size() * 0.5
		view.camera.zoom_at(middle, view.window_size(), pow(KEY_ZOOM, zoom * delta))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		_on_button(button)
	elif event is InputEventMouseMotion and _pressed and _touches.size() < 2:
		var motion: InputEventMouseMotion = event
		if not _dragging and motion.position.distance_to(_pressed_at) > DRAG_FROM:
			_dragging = true
		if _dragging:
			view.camera.pan(motion.relative, view.window_size())
	elif event is InputEventMagnifyGesture:
		var pinch: InputEventMagnifyGesture = event
		_zoom(pinch.position, pinch.factor)
	elif event is InputEventPanGesture:
		var swipe: InputEventPanGesture = event
		view.camera.pan(-swipe.delta * 12.0, view.window_size())
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_touches[touch.index] = touch.position
			_dragging = _dragging or _touches.size() > 1
		else:
			_touches.erase(touch.index)
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		_on_touch_drag(drag)


func _on_button(button: InputEventMouseButton) -> void:
	match button.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if button.pressed:
				_zoom(button.position, WHEEL_STEP)
		MOUSE_BUTTON_WHEEL_DOWN:
			if button.pressed:
				_zoom(button.position, 1.0 / WHEEL_STEP)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if button.pressed:
				_pressed = true
				_dragging = _touches.size() > 1
				_pressed_at = button.position
				return
			if _pressed and not _dragging and button.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(view.to_world(button.position))
			_pressed = false


## Two fingers: their distance zooms, their middle pans.
func _on_touch_drag(drag: InputEventScreenDrag) -> void:
	if not _touches.has(drag.index):
		return
	var before: PackedVector2Array = PackedVector2Array(_touches.values())
	_touches[drag.index] = drag.position
	if _touches.size() != 2:
		return
	var after: PackedVector2Array = PackedVector2Array(_touches.values())
	var middle: Vector2 = (after[0] + after[1]) * 0.5
	var gap: float = maxf(before[0].distance_to(before[1]), 1.0)
	_zoom(middle, after[0].distance_to(after[1]) / gap)
	view.camera.pan(middle - (before[0] + before[1]) * 0.5, view.window_size())


func _zoom(at: Vector2, factor: float) -> void:
	view.camera.zoom_at(at - view.window_rect().position, view.window_size(), factor)


func _zoom_button(factor: float) -> void:
	_zoom(view.window_rect().get_center(), factor)


func _button(parent: Control, node_name: String, text: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.theme_type_variation = &"SmallButton"
	button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(56.0, 56.0)
	parent.add_child(button)
	return button
