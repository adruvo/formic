class_name WorldEffects
extends Control
## Short lived marks over the map: fights, alarms, moments, rain and snow. The small ones that
## come by the dozen are left to MarkSwarm.

const SECONDS: float = 0.6
## Marks that only the view makes: a red nest falls in, something happened for the first time,
## the scenario is won.
const MARK_COLLAPSE: int = 101
const MARK_FIRST: int = 102
const MARK_VICTORY: int = 103
const LONG_SECONDS: float = 1.5
const MAX_VALUES: int = 400
## More deliveries in one frame than this would melt into one blob over the nest.
const MAX_DELIVERIES: int = 2
const MAX_IDLE: int = 5
## Question marks keep this many cells between each other.
const IDLE_GAP: float = 2.4
const IDLE_FONT_SIZE: int = 30
const IDLE_RADIUS: float = 17.0

var view: WorldView
## Draws the marks that come by the dozen.
var small: MarkSwarm
var storm: float = 0.0
var snow: float = 0.0

var _time: float = 0.0
var _was_busy: bool = false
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
	small.clear()


## Finds a few ants for which no rule is true.
func mark_idle(sim: ColonySim) -> void:
	_idle.clear()
	var waiting: int = 0
	for index: int in sim.count:
		if sim.alive[index] == 0 or sim.rule_of[index] != ColonySim.NO_RULE:
			continue
		waiting += 1
		var at: Vector2 = Vector2(sim.x[index], sim.y[index])
		var free: bool = true
		for other: Vector2 in _idle:
			free = free and at.distance_to(other) > IDLE_GAP
		if free:
			_idle.append(at)
			if _idle.size() >= MAX_IDLE:
				return
	# An ant or two that have just hatched ask nothing.
	if waiting < IdleReason.FEWEST:
		_idle.clear()


## Flat [kind, x, y] groups from ColonySim.take_events().
func add(events: PackedFloat32Array) -> void:
	var deliveries: int = 0
	for start: int in range(0, events.size() - 2, 3):
		var kind: int = int(events[start])
		if kind == ColonySim.EVENT_DELIVER:
			deliveries += 1
			if deliveries > MAX_DELIVERIES:
				continue
		var at: Vector2 = Vector2(events[start + 1], events[start + 2])
		if small.add(kind, at) or _marks.size() > MAX_VALUES:
			continue
		_marks.append_array(PackedFloat32Array([events[start], at.x, at.y, 0.0]))


## A big mark at a place of the map.
func celebrate(kind: int, place: Vector2) -> void:
	_marks.append_array(PackedFloat32Array([float(kind), place.x, place.y, 0.0]))


func advance(delta: float) -> void:
	_time += delta
	var kept: PackedFloat32Array = PackedFloat32Array()
	for start: int in range(0, _marks.size() - 3, 4):
		var lasts: float = LONG_SECONDS if _marks[start] > 100.0 else SECONDS
		var age: float = _marks[start + 3] + delta / lasts
		if age < 1.0:
			kept.append(_marks[start])
			kept.append(_marks[start + 1])
			kept.append(_marks[start + 2])
			kept.append(age)
	_marks = kept
	small.advance(delta, view.unit())
	var busy: bool = not _marks.is_empty() or not _idle.is_empty()
	busy = busy or storm > 0.01 or snow > 0.01
	# An empty layer stays as it is, once it has been wiped.
	if busy or _was_busy:
		queue_redraw()
	_was_busy = busy


func _draw() -> void:
	var unit: float = view.unit()
	for start: int in range(0, _marks.size() - 3, 4):
		var at: Vector2 = view.map_to_window(Vector2(_marks[start + 1], _marks[start + 2]))
		_mark(int(_marks[start]), at, _marks[start + 3], unit)
	_draw_idle(unit)
	if storm > 0.01 and not Juice.reduced_motion:
		_rain()
	if snow > 0.01 and not Juice.reduced_motion and not Juice.simple_effects:
		_snow()


func _draw_idle(unit: float) -> void:
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	var wide: float = IDLE_RADIUS * 2.0
	for index: int in _idle.size():
		var bob: float = 0.0 if Juice.reduced_motion else sin(_time * 4.0 + float(index)) * 3.0
		var at: Vector2 = view.map_to_window(_idle[index]) + Vector2(0.0, bob - unit - 10.0)
		draw_circle(at, IDLE_RADIUS + 3.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
		draw_circle(at, IDLE_RADIUS, Palette.WAITING, true, -1.0, true)
		var corner: Vector2 = at + Vector2(-IDLE_RADIUS, 11.0)
		draw_string(font, corner, "?", middle, wide, IDLE_FONT_SIZE, Palette.CARD_INK)


func _mark(kind: int, at: Vector2, age: float, unit: float) -> void:
	var fade: float = 1.0 - age
	match kind:
		ColonySim.EVENT_ENEMY_DIED:
			_ring(at, (1.0 + age * 5.0) * unit, Color(Palette.ENEMY, fade), 5.0)
			var flash: Color = Color(1.0, 1.0, 1.0, fade * 0.5)
			draw_circle(at, (2.5 - age * 2.0) * unit, flash, true, -1.0, true)
		ColonySim.EVENT_SPOILED:
			_ring(at, (1.0 + age * 5.5) * unit, Color("c23bd0", fade), 6.0)
			_burst(at, age, unit * 5.0, 9, Color("e0402a"), 0.32 * unit)
		MARK_COLLAPSE:
			_collapse(at, age, unit)
		MARK_FIRST:
			_ring(at, (1.5 + sqrt(age) * 6.0) * unit, Color(Palette.SPOTLIGHT, fade * 0.8), 5.0)
			_burst(at, age, unit * 7.0, 12, Palette.FOOD, 0.3 * unit)
		MARK_VICTORY:
			_ring(at, (2.0 + sqrt(age) * 22.0) * unit, Color(Palette.ACCENT_BRIGHT, fade), 9.0)
			_ring(at, (2.0 + sqrt(age) * 13.0) * unit, Color(Palette.SPOTLIGHT, fade * 0.7), 5.0)
			_burst(at, age, unit * 19.0, 34, Palette.FOOD, 0.42 * unit)
			_burst(at, age, unit * 13.0, 21, Palette.ACCENT, 0.36 * unit)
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


## Crumbs that fly up from a place and fall again. Still they only fade, in a ring.
func _burst(
	at: Vector2, age: float, reach: float, count: int, color: Color, size_value: float
) -> void:
	var way_out: float = 0.55 if Juice.reduced_motion else 1.0 - pow(1.0 - age, 2.6)
	for piece: int in count:
		var salt: float = absf(fmod(sin(float(piece) * 12.9898 + 1.0) * 43758.5453, 1.0))
		var way: Vector2 = Vector2.from_angle(float(piece) * 2.39996 + salt)
		var spot: Vector2 = way * reach * way_out * (0.45 + 0.55 * salt)
		if not Juice.reduced_motion:
			spot.y -= sin(age * PI) * reach * 0.35 * (1.0 - salt)
		var shown: Color = Color(color.lightened(salt * 0.35), minf((1.0 - age) * 2.2, 1.0))
		draw_circle(
			at + spot, size_value * (0.6 + salt) * (1.0 - age * 0.5), shown, true, -1.0, true
		)


## The mound of the rivals falls in: a flash, dust that rolls outwards, clods in the air.
func _collapse(at: Vector2, age: float, unit: float) -> void:
	var fade: float = 1.0 - age
	var flash: float = clampf(1.0 - age * 5.0, 0.0, 1.0)
	if not Juice.reduced_motion:
		draw_circle(at, 7.0 * unit, Color(1.0, 0.85, 0.6, flash * 0.55), true, -1.0, true)
	for puff: int in 16:
		var way: Vector2 = Vector2.from_angle(float(puff) * TAU / 16.0 + 0.2)
		var spot: Vector2 = at + way * (2.5 + sqrt(age) * 7.0) * unit
		var wide: float = (1.6 + age * 2.4 + 0.5 * sin(float(puff) * 2.1)) * unit
		draw_circle(spot, wide, Color(0.50, 0.33, 0.22, fade * 0.34), true, -1.0, true)
	_ring(at, (2.0 + sqrt(age) * 12.0) * unit, Color(Palette.ENEMY, fade), 8.0)
	_burst(at, age, unit * 11.0, 22, Color("6d3320"), 0.5 * unit)
	_burst(at, age, unit * 9.0, 9, Palette.ENEMY, 0.34 * unit)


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


func _snow() -> void:
	var flake: Color = Color(0.92, 0.97, 1.0, 0.62 * snow)
	for drop: int in 70:
		var salt: float = absf(fmod(sin(float(drop) * 12.9898) * 43758.5453, 1.0))
		var fall: float = fmod(
			absf(cos(float(drop) * 7.13)) * 9.1 + _time * (0.07 + salt * 0.09), 1.0
		)
		var sway: float = sin(_time * (0.5 + salt) + float(drop)) * 0.015
		draw_circle(Vector2(salt + sway, fall) * size, 1.6 + salt * 2.6, flake)
