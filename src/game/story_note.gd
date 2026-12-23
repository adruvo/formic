class_name StoryNote
extends Speech
## What Magda says when a scenario opens, over the lower edge of the map. It never holds
## anything up: the first card, a click on it or the time to read it makes it go.

const GAP: float = 14.0
const WIDEST: float = 860.0
const FADE: float = 0.25

var _left: float = 0.0
var _going: bool = false


func _init() -> void:
	super()
	name = "StoryNote"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "STORY_SKIP"


func _ready() -> void:
	# As long as somebody needs to read it twice.
	_left = reading_time() * 2.0
	# The board of results stops the world, and then she goes.
	process_mode = Node.PROCESS_MODE_ALWAYS
	sound()
	if not Juice.reduced_motion:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, FADE).set_delay(0.4)


func _process(delta: float) -> void:
	if not get_tree().paused:
		_left -= delta
	if _left <= 0.0:
		leave()


func _gui_input(event: InputEvent) -> void:
	var pressed: bool = event is InputEventMouseButton or event is InputEventScreenTouch
	if pressed and event.is_pressed():
		accept_event()
		leave()


## Sits over the lower edge of `area`, in the coordinates of its parent.
func place(area: Rect2) -> void:
	size = Vector2(minf(area.size.x - 2.0 * GAP, WIDEST), 0.0)
	position = Vector2(area.position.x + GAP, area.end.y - size.y - GAP)


func leave() -> void:
	if _going:
		return
	_going = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Juice.reduced_motion:
		queue_free()
		return
	var tween: Tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
