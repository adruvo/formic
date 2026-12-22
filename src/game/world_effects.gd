class_name WorldEffects
extends Control
## Short lived marks over the map: deliveries, deaths, hatching, alarms and the rain.

const SECONDS: float = 0.6
const MAX_VALUES: int = 400
## More delivery marks than this at once would melt into one blob over the nest.
const MAX_DELIVERIES: int = 7
const MAX_IDLE: int = 5
## Question marks keep this many cells between each other.
const IDLE_GAP: float = 2.4
const IDLE_FONT_SIZE: int = 38

var view: WorldView
var storm: float = 0.0

var _time: float = 0.0
## Flat [kind, x, y, age] groups.
var _marks: PackedFloat32Array = PackedFloat32Array()
## Places of ants without a rule.
var _idle: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func clear() -> void:
	_marks.clear()
	_idle.clear()


## Finds a few ants for which no rule is true.
func mark_idle(sim: ColonySim) -> void:
	_idle.clear()
	for index: int in sim.count:
		if sim.alive[index] == 0 or sim.rule_of[index] != ColonySim.NO_RULE:
			continue
		var at: Vector2 = Vector2(sim.x[index], sim.y[index])
		var free: bool = true
		for other: Vector2 in _idle:
			free = free and at.distance_to(other) > IDLE_GAP
		if free:
			_idle.append(at)
			if _idle.size() >= MAX_IDLE:
				return


## Flat [kind, x, y] groups from ColonySim.take_events().
func add(events: PackedFloat32Array) -> void:
	var deliveries: int = 0
	for start: int in range(0, _marks.size() - 3, 4):
		if int(_marks[start]) == ColonySim.EVENT_DELIVER:
			deliveries += 1
	for start: int in range(0, events.size() - 2, 3):
		if _marks.size() > MAX_VALUES:
			return
		if int(events[start]) == ColonySim.EVENT_DELIVER:
			deliveries += 1
			if deliveries > MAX_DELIVERIES:
				continue
		_marks.append_array(
			PackedFloat32Array([events[start], events[start + 1], events[start + 2], 0.0])
		)


func advance(delta: float) -> void:
	_time += delta
	var kept: PackedFloat32Array = PackedFloat32Array()
	for start: int in range(0, _marks.size() - 3, 4):
		var age: float = _marks[start + 3] + delta / SECONDS
		if age < 1.0:
			kept.append(_marks[start])
			kept.append(_marks[start + 1])
			kept.append(_marks[start + 2])
			kept.append(age)
	_marks = kept
	queue_redraw()


func _draw() -> void:
	var unit: float = view.unit()
	for start: int in range(0, _marks.size() - 3, 4):
		var at: Vector2 = view.map_to_window(Vector2(_marks[start + 1], _marks[start + 2]))
		_mark(int(_marks[start]), at, _marks[start + 3], unit)
	_draw_idle(unit)
	if storm > 0.01 and not Juice.reduced_motion:
		_rain()


func _draw_idle(unit: float) -> void:
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	var left: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
	for index: int in _idle.size():
		var bob: float = 0.0 if Juice.reduced_motion else sin(_time * 4.0 + float(index)) * 4.0
		var at: Vector2 = view.map_to_window(_idle[index]) + Vector2(-10.0, bob - unit)
		draw_string_outline(font, at, "?", left, -1.0, IDLE_FONT_SIZE, 10, Palette.BACKGROUND_DEEP)
		draw_string(font, at, "?", left, -1.0, IDLE_FONT_SIZE, Palette.SPOTLIGHT)


func _mark(kind: int, at: Vector2, age: float, unit: float) -> void:
	var fade: float = 1.0 - age
	match kind:
		ColonySim.EVENT_DELIVER:
			var rise: Vector2 = Vector2(0.0, -age * 2.2 * unit)
			draw_circle(at + rise, 0.34 * unit, Color(Palette.FOOD, fade), true, -1.0, true)
			_ring(at, (0.6 + age * 1.6) * unit, Color(Palette.FOOD, fade * 0.7), 2.0)
		ColonySim.EVENT_PICKUP:
			_ring(at, (0.3 + age * 0.9) * unit, Color(Palette.ACCENT_BRIGHT, fade * 0.5), 2.0)
		ColonySim.EVENT_ANT_DIED:
			var red: Color = Color(Palette.negative(), fade * 0.7)
			draw_circle(at, (0.5 + age) * unit, red, true, -1.0, true)
		ColonySim.EVENT_ENEMY_DIED:
			_ring(at, (1.0 + age * 5.0) * unit, Color(Palette.ENEMY, fade), 5.0)
			var flash: Color = Color(1.0, 1.0, 1.0, fade * 0.5)
			draw_circle(at, (2.5 - age * 2.0) * unit, flash, true, -1.0, true)
		ColonySim.EVENT_HATCH:
			_ring(at, (2.5 + age * 3.0) * unit, Color(Palette.ACCENT, fade * 0.8), 3.0)
		ColonySim.EVENT_STOLEN:
			_ring(at, (2.5 + age * 3.0) * unit, Color(Palette.negative(), fade * 0.8), 3.0)
		ColonySim.EVENT_DUG:
			for grain: int in 6:
				var way: Vector2 = Vector2.from_angle(float(grain) * 1.05 + at.x)
				var fly: Vector2 = way * (0.3 + age * 1.5) * unit + Vector2(0.0, age * age) * unit
				draw_circle(at + fly, 0.17 * unit * fade, Color("b06a42"), true, -1.0, true)
		ColonySim.EVENT_BRIDGE:
			_ring(at, (0.4 + age * 2.0) * unit, Color(0.8, 0.95, 1.0, fade * 0.8), 3.0)
			_ring(at, (0.2 + age * 1.2) * unit, Color(0.8, 0.95, 1.0, fade * 0.6), 2.0)
		ColonySim.EVENT_ENEMY_ARRIVED:
			_ring(at, (6.0 - age * 4.0) * unit, Color(Palette.ENEMY, fade), 4.0)


func _ring(at: Vector2, radius: float, color: Color, width: float) -> void:
	draw_arc(at, radius, 0.0, TAU, 24, color, width, true)


func _rain() -> void:
	var rain: Color = Color(0.7, 0.85, 1.0, 0.28 * storm)
	for drop: int in 110:
		var seed_value: float = float(drop) * 12.9898
		var px: float = absf(fmod(sin(seed_value) * 43758.5453, 1.0))
		var py: float = fmod(absf(cos(seed_value * 1.7)) * 7.3 + _time * (1.6 + px * 0.6), 1.0)
		var from: Vector2 = Vector2(px, py) * size
		draw_line(from, from + Vector2(-5.0, 22.0), rain, 2.0)
