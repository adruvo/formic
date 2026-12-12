class_name WorldView
extends Control
## Draws a ColonySim: ground and trails with shaders, ants, enemies and food as
## MultiMeshes. Reads the simulation, never changes it.

const GROUND_SHADER: Shader = preload("res://assets/shaders/ground.gdshader")
const TRAIL_SHADER: Shader = preload("res://assets/shaders/trails.gdshader")
const ANT_SHADER: Shader = preload("res://assets/shaders/ant.gdshader")
const FOOD_SHADER: Shader = preload("res://assets/shaders/food.gdshader")
const STRIDE: int = 16
const ANT_QUAD: float = 2.0
const CASTE_SCALE: PackedFloat32Array = [1.0, 1.4]
const ENEMY_SCALE: PackedFloat32Array = [3.4, 1.25]
const EFFECT_SECONDS: float = 0.6
const FOOD_REFRESH_SECONDS: float = 0.12
const FRAME: float = 10.0

var sim: ColonySim
## Index of the ant the player inspects, -1 for none.
var selected: int = -1
## Fraction of the current tick that has passed, for smooth motion.
var tick_alpha: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
var worker_color: Color = Palette.ANT

var _ground: ColorRect
var _trails: ColorRect
var _food: MultiMeshInstance2D
var _ants: MultiMeshInstance2D
var _foes: MultiMeshInstance2D
var _overlay: Control
var _ground_material: ShaderMaterial
var _trail_material: ShaderMaterial
var _ant_material: ShaderMaterial
var _scent_texture: ImageTexture
var _buffer: PackedFloat32Array = PackedFloat32Array()
var _foe_buffer: PackedFloat32Array = PackedFloat32Array()
var _last_tick: int = -1
var _last_selected: int = -1
var _food_version: int = -1
var _food_timer: float = 0.0
var _flood: float = 0.0
var _storm: float = 0.0
var _time: float = 0.0
## Flat [kind, x, y, age] groups.
var _effects: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_ground = ColorRect.new()
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground_material = ShaderMaterial.new()
	_ground_material.shader = GROUND_SHADER
	_ground.material = _ground_material
	add_child(_ground)
	_trails = ColorRect.new()
	_trails.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail_material = ShaderMaterial.new()
	_trail_material.shader = TRAIL_SHADER
	_trails.material = _trail_material
	add_child(_trails)
	var food_material: ShaderMaterial = ShaderMaterial.new()
	food_material.shader = FOOD_SHADER
	_food = _make_swarm(food_material, 1.5)
	_ant_material = ShaderMaterial.new()
	_ant_material.shader = ANT_SHADER
	_ant_material.set_shader_parameter("food_color", Palette.FOOD)
	_foes = _make_swarm(_ant_material, ANT_QUAD)
	_ants = _make_swarm(_ant_material, ANT_QUAD)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	resized.connect(_layout)
	if sim != null:
		set_sim(sim)


func set_sim(value: ColonySim) -> void:
	sim = value
	selected = -1
	_last_tick = -1
	_food_version = -1
	_effects.clear()
	if not is_node_ready():
		return
	var image: Image = Image.create_empty(WorldMap.W, WorldMap.H, false, Image.FORMAT_RGB8)
	for cell: int in WorldMap.CELLS:
		var kind: int = sim.map.terrain[cell]
		var color: Color = Color(0.0, 0.0, 0.0)
		if kind == WorldMap.ROCK:
			color.r = 1.0
		elif kind == WorldMap.FLOODPLAIN:
			color.g = 1.0
		@warning_ignore("integer_division")
		image.set_pixel(cell % WorldMap.W, cell / WorldMap.W, color)
	_ground_material.set_shader_parameter("terrain", ImageTexture.create_from_image(image))
	var nest: Vector2 = (
		(Vector2(sim.map.nest) + Vector2(0.5, 0.5)) / Vector2(WorldMap.W, WorldMap.H)
	)
	_ground_material.set_shader_parameter("nest", nest)
	_scent_texture = ImageTexture.create_from_image(_scent_image())
	_trail_material.set_shader_parameter("scents", _scent_texture)
	for channel: int in 3:
		_trail_material.set_shader_parameter("color_" + "abc"[channel], Palette.trail(channel))
	_buffer = PackedFloat32Array()
	_buffer.resize(sim.capacity * STRIDE)
	for index: int in sim.capacity:
		_buffer[index * STRIDE + 15] = fmod(float(index) * 0.618, 1.0)
	_ants.multimesh.instance_count = sim.capacity
	_ants.multimesh.visible_instance_count = 0
	_layout()


## World position (in cells) under a point of this control.
func to_world(local_point: Vector2) -> Vector2:
	var area: Rect2 = world_rect()
	return (local_point - area.position) / area.size * Vector2(WorldMap.W, WorldMap.H)


func from_world(world_point: Vector2) -> Vector2:
	var area: Rect2 = world_rect()
	return area.position + world_point / Vector2(WorldMap.W, WorldMap.H) * area.size


func world_rect() -> Rect2:
	var ratio: float = float(WorldMap.W) / float(WorldMap.H)
	var inner: Vector2 = (size - Vector2(FRAME, FRAME) * 2.0).max(Vector2.ONE)
	var fitted: Vector2 = inner
	if inner.x / inner.y > ratio:
		fitted.x = inner.y * ratio
	else:
		fitted.y = inner.x / ratio
	return Rect2((size - fitted) * 0.5, fitted)


## Shows what happened in the simulation: flat [kind, x, y] groups from take_events().
func add_effects(events: PackedFloat32Array) -> void:
	for start: int in range(0, events.size() - 2, 3):
		var kind: int = int(events[start])
		if kind == ColonySim.EVENT_PICKUP or _effects.size() > 400:
			continue
		_effects.append_array(
			PackedFloat32Array([events[start], events[start + 1], events[start + 2], 0.0])
		)


func _process(delta: float) -> void:
	if sim == null:
		return
	_time += delta
	_flood = move_toward(_flood, 1.0 if sim.map.flooded else 0.0, delta * 1.5)
	_storm = move_toward(_storm, 1.0 if sim.storm else 0.0, delta * 0.8)
	_ground_material.set_shader_parameter("flood", _flood)
	_ground_material.set_shader_parameter("storm", _storm)
	_ant_material.set_shader_parameter("now", float(sim.tick) + tick_alpha)
	var still: float = 1.0 if Juice.reduced_motion else 0.0
	_ant_material.set_shader_parameter("still", still)
	_trail_material.set_shader_parameter("still", still)
	_trail_material.set_shader_parameter("strength", sim.field.scale)
	_scent_texture.update(_scent_image())
	_write_ants()
	_write_foes()
	_food_timer -= delta
	if _food_version != sim.map.food_version and _food_timer <= 0.0:
		_food_timer = FOOD_REFRESH_SECONDS
		_write_food()
	for start: int in range(_effects.size() - 4, -1, -4):
		_effects[start + 3] += delta / EFFECT_SECONDS
		if _effects[start + 3] >= 1.0:
			for step: int in 4:
				_effects.remove_at(start)
	_place_swarms()
	_overlay.queue_redraw()


func _draw() -> void:
	var area: Rect2 = world_rect()
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Palette.BACKGROUND_DEEP
	frame.border_color = Palette.OUTLINE
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(22)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	frame.shadow_size = 18
	draw_style_box(frame, area.grow(FRAME - 3.0))


func _make_swarm(material_value: ShaderMaterial, quad: float) -> MultiMeshInstance2D:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(quad, quad)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
	node.multimesh = multimesh
	node.material = material_value
	add_child(node)
	return node


func _layout() -> void:
	var area: Rect2 = world_rect()
	for rect: ColorRect in [_ground, _trails]:
		rect.position = area.position
		rect.size = area.size
	_place_swarms()
	queue_redraw()


func _place_swarms() -> void:
	var area: Rect2 = world_rect()
	var unit: float = area.size.x / float(WorldMap.W)
	for node: MultiMeshInstance2D in [_food, _ants, _foes]:
		node.position = area.position + shake_offset
		node.scale = Vector2(unit, unit)
	_ground.position = area.position + shake_offset
	_trails.position = area.position + shake_offset


func _scent_image() -> Image:
	return Image.create_from_data(
		WorldMap.W, WorldMap.H, false, Image.FORMAT_RGBF, sim.field.data.to_byte_array()
	)


func _write_ants() -> void:
	var count: int = sim.count
	var tick: int = sim.tick
	if _last_selected != selected:
		for index: int in [_last_selected, selected]:
			if index >= 0 and index < count:
				_write_ant(index, tick)
		_last_selected = selected
	if tick != _last_tick:
		if _last_tick < 0 or tick - _last_tick >= ColonySim.PHASES:
			for index: int in count:
				_write_ant(index, tick)
		else:
			for past: int in range(_last_tick + 1, tick + 1):
				for index: int in range(past % ColonySim.PHASES, count, ColonySim.PHASES):
					_write_ant(index, past)
		_last_tick = tick
	_ants.multimesh.visible_instance_count = count
	if count > 0:
		_ants.multimesh.buffer = _buffer


func _write_ant(index: int, tick: int) -> void:
	var at: int = index * STRIDE
	if sim.alive[index] == 0:
		_buffer[at + 11] = 0.0
		return
	var caste: int = sim.caste[index]
	var scale_value: float = CASTE_SCALE[caste]
	var angle: float = sim.heading[index]
	var dx: float = sim.x[index] - sim.previous_x[index]
	var dy: float = sim.y[index] - sim.previous_y[index]
	var cosine: float = cos(angle) * scale_value
	var sine: float = sin(angle) * scale_value
	_buffer[at] = cosine
	_buffer[at + 1] = -sine
	_buffer[at + 3] = sim.x[index]
	_buffer[at + 4] = sine
	_buffer[at + 5] = cosine
	_buffer[at + 7] = sim.y[index]
	var color: Color = worker_color if caste == RuleSet.WORKER else Palette.SOLDIER
	_buffer[at + 8] = color.r
	_buffer[at + 9] = color.g
	_buffer[at + 10] = color.b
	_buffer[at + 11] = 1.0
	_buffer[at + 12] = sqrt(dx * dx + dy * dy) / scale_value
	_buffer[at + 13] = float(tick)
	_buffer[at + 14] = float(sim.carrying[index]) + (2.0 if index == selected else 0.0)


func _write_foes() -> void:
	var foes: EnemySwarm = sim.enemies
	var count: int = foes.count
	if _foes.multimesh.instance_count < count:
		_foes.multimesh.instance_count = maxi(count, 16)
		_foe_buffer.resize(_foes.multimesh.instance_count * STRIDE)
	_foes.multimesh.visible_instance_count = count
	if count == 0:
		return
	@warning_ignore("integer_division")
	var moved_at: float = float(
		sim.tick / ColonySim.ENEMY_EVERY_TICKS * ColonySim.ENEMY_EVERY_TICKS
	)
	var color: Color = Palette.ENEMY
	for index: int in count:
		var at: int = index * STRIDE
		var kind: int = foes.kind[index]
		var scale_value: float = ENEMY_SCALE[kind]
		var angle: float = foes.heading[index]
		var dx: float = foes.x[index] - foes.previous_x[index]
		var dy: float = foes.y[index] - foes.previous_y[index]
		_foe_buffer[at] = cos(angle) * scale_value
		_foe_buffer[at + 1] = -sin(angle) * scale_value
		_foe_buffer[at + 3] = foes.x[index]
		_foe_buffer[at + 4] = sin(angle) * scale_value
		_foe_buffer[at + 5] = cos(angle) * scale_value
		_foe_buffer[at + 7] = foes.y[index]
		_foe_buffer[at + 8] = color.r
		_foe_buffer[at + 9] = color.g
		_foe_buffer[at + 10] = color.b
		_foe_buffer[at + 11] = float(foes.alive[index])
		_foe_buffer[at + 12] = sqrt(dx * dx + dy * dy) / scale_value
		_foe_buffer[at + 13] = moved_at
		_foe_buffer[at + 14] = 4.0 if kind == EnemySwarm.BEETLE else 0.0
		_foe_buffer[at + 15] = float(index) * 0.37
	_foes.multimesh.buffer = _foe_buffer


func _write_food() -> void:
	_food_version = sim.map.food_version
	var cells: PackedInt32Array = PackedInt32Array()
	var food: PackedInt32Array = sim.map.food
	for cell: int in WorldMap.CELLS:
		if food[cell] > 0:
			cells.append(cell)
	var multimesh: MultiMesh = _food.multimesh
	if multimesh.instance_count < cells.size():
		multimesh.instance_count = cells.size() + 64
	multimesh.visible_instance_count = cells.size()
	if cells.is_empty():
		return
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(multimesh.instance_count * STRIDE)
	var full: float = float(maxi(sim.def.food_per_cell, 1))
	var color: Color = Palette.FOOD
	for index: int in cells.size():
		var cell: int = cells[index]
		var at: int = index * STRIDE
		buffer[at] = 1.0
		buffer[at + 3] = float(cell % WorldMap.W) + 0.5
		buffer[at + 5] = 1.0
		@warning_ignore("integer_division")
		buffer[at + 7] = float(cell / WorldMap.W) + 0.5
		buffer[at + 8] = color.r
		buffer[at + 9] = color.g
		buffer[at + 10] = color.b
		buffer[at + 11] = 1.0
		buffer[at + 12] = clampf(float(food[cell]) / full, 0.05, 1.0)
		buffer[at + 13] = fmod(float(cell) * 0.137, 1.0)
	multimesh.buffer = buffer


func _draw_overlay() -> void:
	if sim == null:
		return
	var area: Rect2 = world_rect()
	var unit: float = area.size.x / float(WorldMap.W)
	for start: int in range(0, _effects.size() - 3, 4):
		var kind: int = int(_effects[start])
		var at: Vector2 = (
			from_world(Vector2(_effects[start + 1], _effects[start + 2])) + shake_offset
		)
		var age: float = _effects[start + 3]
		var fade: float = 1.0 - age
		if kind == ColonySim.EVENT_DELIVER:
			_overlay.draw_arc(
				at,
				(0.6 + age * 1.6) * unit,
				0.0,
				TAU,
				20,
				Color(Palette.FOOD, fade * 0.8),
				2.0,
				true
			)
		elif kind == ColonySim.EVENT_ANT_DIED:
			_overlay.draw_circle(
				at, (0.5 + age) * unit, Color(Palette.negative(), fade * 0.7), true, -1.0, true
			)
		elif kind == ColonySim.EVENT_ENEMY_DIED:
			_overlay.draw_arc(
				at, (1.0 + age * 5.0) * unit, 0.0, TAU, 32, Color(Palette.ENEMY, fade), 5.0, true
			)
			_overlay.draw_circle(
				at, (2.5 - age * 2.0) * unit, Color(1.0, 1.0, 1.0, fade * 0.5), true, -1.0, true
			)
		elif kind == ColonySim.EVENT_HATCH or kind == ColonySim.EVENT_STOLEN:
			var tint: Color = (
				Palette.ACCENT if kind == ColonySim.EVENT_HATCH else Palette.negative()
			)
			_overlay.draw_arc(
				at, (2.5 + age * 3.0) * unit, 0.0, TAU, 32, Color(tint, fade * 0.8), 3.0, true
			)
		elif kind == ColonySim.EVENT_ENEMY_ARRIVED:
			_overlay.draw_arc(
				at, (6.0 - age * 4.0) * unit, 0.0, TAU, 32, Color(Palette.ENEMY, fade), 4.0, true
			)
	if _storm > 0.01 and not Juice.reduced_motion:
		var rain: Color = Color(0.7, 0.85, 1.0, 0.28 * _storm)
		for drop: int in 70:
			var seed_value: float = float(drop) * 12.9898
			var px: float = fmod(sin(seed_value) * 43758.5453, 1.0)
			var py: float = fmod(
				absf(cos(seed_value * 1.7)) * 7.3 + _time * (1.6 + absf(px) * 0.6), 1.0
			)
			var from: Vector2 = area.position + Vector2(absf(px), py) * area.size
			_overlay.draw_line(from, from + Vector2(-5.0, 22.0), rain, 2.0)
