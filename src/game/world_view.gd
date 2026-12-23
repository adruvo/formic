class_name WorldView
extends Control
## Draws a ColonySim inside a window that can zoom and pan: the baked ground with clay and
## water, trails, the nest, and ants, rivals, bridges and food as MultiMeshes. Reads the
## simulation, never changes it.

const GROUND_SHADER: Shader = preload("res://assets/shaders/ground.gdshader")
const TRAIL_SHADER: Shader = preload("res://assets/shaders/trails.gdshader")
const ANT_SHADER: Shader = preload("res://assets/shaders/ant.gdshader")
const ANT_BOLD_SHADER: Shader = preload("res://assets/shaders/ant_bold.gdshader")
const FOOD_SHADER: Shader = preload("res://assets/shaders/food.gdshader")
const STRIDE: int = AntBuffer.STRIDE
const ANT_QUAD: float = 2.1
## Body size for small colonies and for colonies of thousands.
const BIG_ANTS: float = 1.5
const SMALL_ANTS: float = 1.1
const FOOD_REFRESH_SECONDS: float = 0.12
const STOCKPILE: int = 46
const FRAME: float = 6.0
## Ticks between two uploads of the scents, normally and with simple effects.
const SCENT_TICKS: int = 2
const SCENT_TICKS_SIMPLE: int = 8
const ENDLESS_RIME: float = 0.3
## Ants looked at to find a place for the note, and cells around the nest it leaves free.
const NOTE_ANTS: int = 200
const NEST_REACH: float = 4.0

var sim: ColonySim
var camera: MapCamera = MapCamera.new(Vector2(WorldMap.W, WorldMap.H))
var ants: AntBuffer = AntBuffer.new()
## Off when the owner calls refresh() itself (it steps the sim on another thread).
var auto_refresh: bool = true
## Fraction of the current tick that has passed, for smooth motion.
var tick_alpha: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
## How fast the colony runs: 0 stopped, 1, 4 or 16.
var speed: float = 1.0
var worker_color: Color = Palette.ANT
var soldier_color: Color = Palette.SOLDIER
## Index of the ant the player inspects, -1 for none.
var selected: int:
	get:
		return ants.selected
	set(value):
		ants.selected = value

var _window: Control
var _layer: Node2D
var _painter: GroundPainter
var _food: SwarmMesh
var _ants: SwarmMesh
var _bridge: SwarmMesh
var _foes: FoeLayer
var _nest: NestView
var _air: AmbienceLayer
var _effects: WorldEffects
var _thought: ThoughtBubble
var _note: AntNote
var _ground_material: ShaderMaterial
var _trail_material: ShaderMaterial
## The same ants close up and from afar: only one of them draws at a time.
var _ant_materials: Array[ShaderMaterial] = []
var _scent_texture: ImageTexture
var _terrain_texture: ImageTexture
var _terrain_version: int = -1
var _food_version: int = -1
var _shown_stock: int = -1
var _food_timer: float = 0.0
var _flood: float = 0.0
var _storm: CalmFade = CalmFade.new(0.8)
var _frost: CalmFade = CalmFade.new(1.2)
## Food that comes in, and the glow of the nest that follows it.
var _busy: float = 0.0
var _bustle: CalmFade = CalmFade.new(1.6)
var _delivered: int = 0
## Ticks whose ants and scents are on the graphics card.
var _ants_tick: int = -1
var _scent_tick: int = -1
var _shown_selected: int = -1


func _ready() -> void:
	_window = Control.new()
	_window.name = "Window"
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	# The layer's unit is one cell of the map.
	_layer = Node2D.new()
	_window.add_child(_layer)
	_ground_material = SwarmMesh.shader_material(GROUND_SHADER)
	_add_map_rect(_ground_material)
	_trail_material = SwarmMesh.shader_material(TRAIL_SHADER)
	_add_map_rect(_trail_material)
	_nest = NestView.new()
	_layer.add_child(_nest)
	_food = _make_swarm(SwarmMesh.shader_material(FOOD_SHADER), 1.9)
	for shader: Shader in [ANT_SHADER, ANT_BOLD_SHADER]:
		_ant_materials.append(SwarmMesh.shader_material(shader))
	_tell_ants("food_color", Palette.FOOD)
	_tell_ants("spot_color", Palette.SPOTLIGHT)
	_bridge = _make_swarm(_ant_materials[0], ANT_QUAD)
	_foes = FoeLayer.new()
	_layer.add_child(_foes)
	_ants = _make_swarm(_ant_materials[0], ANT_QUAD)
	_air = AmbienceLayer.new()
	_layer.add_child(_air)
	_effects = WorldEffects.new()
	_effects.view = self
	_effects.small = MarkSwarm.new()
	_layer.add_child(_effects.small)
	_window.add_child(_effects)
	_thought = ThoughtBubble.new()
	_window.add_child(_thought)
	_note = AntNote.new()
	_window.add_child(_note)
	resized.connect(_layout)
	if sim != null:
		set_sim(sim)


func set_sim(value: ColonySim) -> void:
	var same_map: bool = sim != null and sim.def == value.def and _painter != null
	sim = value
	_food_version = -1
	_ants_tick = -1
	_scent_tick = -1
	_delivered = 0
	ants.worker_color = worker_color
	ants.soldier_color = soldier_color
	ants.body_scale = SMALL_ANTS if sim.capacity > 400 else BIG_ANTS
	ants.reset(sim)
	if not is_node_ready():
		return
	_effects.clear()
	_foes.reset()
	if not same_map:
		_paint_ground()
	elif _terrain_version != sim.map.terrain_version:
		_update_terrain()
	_nest.reset(sim, _painter.biome)
	_scent_texture = ImageTexture.create_from_image(_scent_image())
	_trail_material.set_shader_parameter("scents", _scent_texture)
	for channel: int in 3:
		_trail_material.set_shader_parameter("color_" + "abc"[channel], Palette.trail(channel))
	_ants.multimesh.instance_count = sim.capacity
	_ants.multimesh.visible_instance_count = 0
	_layout()


## Rectangle of the map window inside this control.
func window_rect() -> Rect2:
	var area: Rect2 = camera.window(size - Vector2(FRAME, FRAME) * 2.0)
	area.position += Vector2(FRAME, FRAME)
	return area


func window_size() -> Vector2:
	return window_rect().size


## Pixels per cell at the current zoom.
func unit() -> float:
	return camera.unit(window_size())


## 0 when ants are big on the screen, 1 when they are a few pixels long.
func far_away() -> float:
	return clampf(remap(unit() * ants.body_scale, 46.0, 27.0, 0.0, 1.0), 0.0, 1.0)


## World position (in cells) under a point of this control.
func to_world(local_point: Vector2) -> Vector2:
	var area: Rect2 = window_rect()
	return camera.to_map(local_point - area.position, area.size)


func from_world(world_point: Vector2) -> Vector2:
	return window_rect().position + map_to_window(world_point)


func map_to_window(world_point: Vector2) -> Vector2:
	return camera.from_map(world_point, window_size())


## Shows what happened in the simulation: flat [kind, x, y] groups from take_events().
func add_effects(events: PackedFloat32Array) -> void:
	_effects.add(events)


## A big mark for a moment worth it, see WorldEffects.
func celebrate(kind: int, place: Vector2) -> void:
	_effects.celebrate(kind, place)


## Makes the ants of the rule in the spotlight glow and the others step back.
func point_out(light: RuleSpotlight) -> void:
	var on: bool = light.rule >= 0 and light.ants > 0
	var number: int = AntBuffer.rule_number(light.caste, light.rule) if on else 0
	_tell_ants("spot_rule", number)
	_tell_ants("spot", light.strength if on else 0.0)


## Puts a sign over some ants without a rule, or over those whose rule leads nowhere.
func mark_ants(trouble: RuleTrouble, anyone_idle: bool) -> void:
	_effects.mark_ants(sim, trouble, anyone_idle)


## Fills the ant buffer. Called on the thread that steps the sim.
func write_ants() -> void:
	ants.write(sim)


func _process(delta: float) -> void:
	if auto_refresh and sim != null:
		write_ants()
		refresh(delta)


## Shows which rule the inspected ant follows, index -1 for none.
func show_thought(index: int, rule: int, action: int) -> void:
	if index < 0:
		_thought.visible = false
		return
	var at: Vector2 = map_to_window(Vector2(sim.x[index], sim.y[index]))
	_thought.show_rule(rule, action, at, unit() * 0.8, _window.size)


## Opens the note near the ants it is about, null closes it. Called every frame. signs: what
## hangs over the map and must stay readable, in the coordinates of this control.
func show_note(notice: AntNotice, signs: Array[Rect2], delta: float) -> void:
	_stay_with_ant(notice)
	_note.tell(notice)
	var told: AntNotice = _note.notice
	if told == null:
		return
	var target: Vector2 = map_to_window(told.place)
	if not told.ants.is_empty() and told.ants[0] >= 0 and told.ants[0] < sim.count:
		target = map_to_window(Vector2(sim.x[told.ants[0]], sim.y[told.ants[0]]))
	if _note.looks_for_place():
		_note.move_to(_place_for_note(target, signs))
	_note.follow(target, unit() * 0.8, delta)


## Where the note hides the fewest of the ants it talks about.
func _place_for_note(target: Vector2, signs: Array[Rect2]) -> Vector2:
	var own: PackedVector2Array = PackedVector2Array()
	var others: PackedVector2Array = PackedVector2Array()
	var idle: bool = _note.notice.idle
	var members: PackedInt32Array = _note.notice.ants
	for index: int in members:
		if index >= 0 and index < sim.count:
			own.append(map_to_window(Vector2(sim.x[index], sim.y[index])))
	@warning_ignore("integer_division")
	for index: int in range(0, sim.count, maxi(sim.count / NOTE_ANTS, 1)):
		if sim.alive[index] == 0:
			continue
		var at: Vector2 = map_to_window(Vector2(sim.x[index], sim.y[index]))
		if idle and sim.rule_of[index] == ColonySim.NO_RULE:
			own.append(at)
		else:
			others.append(at)
	var corner: Vector2 = window_rect().position
	var hidden: Array[Rect2] = []
	for sign: Rect2 in signs:
		hidden.append(Rect2(sign.position - corner, sign.size))
	var reach: Vector2 = Vector2.ONE * unit() * NEST_REACH
	var nest: Rect2 = Rect2(
		map_to_window(Vector2(sim.map.nest) + Vector2.ONE * 0.5) - reach, reach * 2.0
	)
	return NotePlace.find(
		_note.size, _window.size, target, own, others, hidden, nest, _note.rest_area()
	)


## The note stays with its ant as long as that one has the same trouble, or it would hop while
## it is read.
func _stay_with_ant(notice: AntNotice) -> void:
	var told: AntNotice = _note.notice
	if notice == null or told == null or not _note.is_open() or told.ants.is_empty():
		return
	var ant: int = told.ants[0]
	if notice.ants.is_empty() or notice.ants[0] == ant or notice.idle != told.idle:
		return
	if ant < 0 or ant >= sim.count or sim.alive[ant] == 0:
		return
	var same: bool = sim.rule_of[ant] == sim.rule_of[notice.ants[0]]
	if same and sim.caste[ant] == sim.caste[notice.ants[0]] and notice.keeps_ant:
		notice.ants[0] = ant


func note() -> AntNote:
	return _note


## Uploads the state of the sim. Nothing else may step it meanwhile.
func refresh(delta: float) -> void:
	_flood = move_toward(_flood, 1.0 if sim.map.flooded else 0.0, delta * 1.5)
	_storm.update(1.0 if sim.storm else 0.0, delta, speed)
	# Where winter never ends, the rime never quite leaves.
	var rime: float = ENDLESS_RIME if sim.def.chill > 0.0 else 0.0
	_frost.update(1.0 if sim.freezing else rime, delta, speed)
	if _terrain_version != sim.map.terrain_version:
		_update_terrain()
	var fresh: int = sim.delivered - _delivered
	_delivered = sim.delivered
	_busy = clampf(_busy * exp(-delta * 1.6) + float(fresh) * 0.07, 0.0, 1.0)
	_bustle.update(_busy, delta, speed)
	var still: float = 1.0 if Juice.reduced_motion else 0.0
	_ground_material.set_shader_parameter("flood", _flood)
	_ground_material.set_shader_parameter("storm", _storm.value)
	_ground_material.set_shader_parameter("bustle", _bustle.value)
	_ground_material.set_shader_parameter("still", still)
	_ground_material.set_shader_parameter("simple", Juice.simple_effects)
	_ground_material.set_shader_parameter("frost", _frost.value)
	var far: float = far_away()
	var now: float = float(sim.tick % AntBuffer.CLOCK) + tick_alpha
	_tell_ants("now", now)
	_tell_ants("still", still)
	_tell_ants("far", far)
	var bold: bool = Juice.simple_effects or far >= 1.0
	_ants.material = _ant_materials[1 if bold else 0]
	_bridge.material = _ants.material
	_foes.set_parameters(now, still, far)
	_trail_material.set_shader_parameter("still", still)
	_trail_material.set_shader_parameter("strength", sim.field.scale)
	_trail_material.set_shader_parameter("simple", 1.0 if Juice.simple_effects else 0.0)
	_nest.update(sim, _bustle.value, delta, still)
	_air.update(_storm.value, delta, still)
	_upload()
	_foes.write(sim, delta)
	_food_timer -= delta
	if _food_timer <= 0.0 and (_food_version != sim.map.food_version or _shown_stock != sim.stock):
		_food_timer = FOOD_REFRESH_SECONDS
		_write_food()
	camera.update(delta)
	if Juice.reduced_motion:
		camera.snap()
	_place_layer()
	_effects.storm = 0.0 if sim.def.frost_period > 0 else _storm.value
	_effects.snow = _frost.value if sim.def.frost_period > 0 or sim.def.chill > 0.0 else 0.0
	_effects.follow_ants(sim, delta)
	_effects.advance(delta)


## Ants and scents change only with a tick, and the scents so slowly that every second one is
## enough. Frames in between glide the ants in the shader and send nothing.
func _upload() -> void:
	var gap: int = SCENT_TICKS_SIMPLE if Juice.simple_effects else SCENT_TICKS
	if _scent_tick < 0 or absi(sim.tick - _scent_tick) >= gap:
		_scent_tick = sim.tick
		_scent_texture.update(_scent_image())
	if sim.tick == _ants_tick and ants.selected == _shown_selected:
		return
	_ants_tick = sim.tick
	_shown_selected = ants.selected
	_ants.multimesh.visible_instance_count = sim.count
	if sim.count > 0:
		_ants.multimesh.buffer = ants.data


func _draw() -> void:
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Palette.BACKGROUND_DEEP
	frame.border_color = Materials.SIGN.darkened(0.25)
	frame.set_border_width_all(6)
	frame.set_corner_radius_all(12)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	frame.shadow_size = 18
	draw_style_box(frame, window_rect().grow(6.0))


func _tell_ants(parameter: StringName, value: Variant) -> void:
	for one: ShaderMaterial in _ant_materials:
		one.set_shader_parameter(parameter, value)


func _add_map_rect(material_value: ShaderMaterial) -> void:
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material_value
	rect.size = Vector2(WorldMap.W, WorldMap.H)
	_layer.add_child(rect)


func _make_swarm(material_value: ShaderMaterial, quad: float) -> SwarmMesh:
	var node: SwarmMesh = SwarmMesh.new()
	node.setup(material_value, quad)
	_layer.add_child(node)
	return node


func _paint_ground() -> void:
	var terrain: ImageTexture = ImageTexture.create_from_image(_terrain_image())
	if _painter != null:
		_painter.queue_free()
	_painter = GroundPainter.create(sim.map, sim.def, terrain)
	add_child(_painter)
	_terrain_texture = ImageTexture.create_from_image(_terrain_image())
	_ground_material.set_shader_parameter("baked", _painter.get_texture())
	_ground_material.set_shader_parameter("terrain", _terrain_texture)
	_ground_material.set_shader_parameter("light", _painter.biome.light)
	_ground_material.set_shader_parameter("clay_color", _painter.biome.clay)
	var heap: Vector3 = Vector3(sim.def.warm[0]) if not sim.def.warm.is_empty() else Vector3.ZERO
	_ground_material.set_shader_parameter("warm", heap)
	_ground_material.set_shader_parameter("snow", 1.0 if sim.def.chill > 0.0 else 0.0)
	var clay: bool = not sim.def.clay_rects.is_empty()
	_ground_material.set_shader_parameter("has_clay", 1.0 if clay else 0.0)
	var wet: bool = sim.def.flood_period > 0 or not sim.def.stream_rects.is_empty()
	_ground_material.set_shader_parameter("has_water", wet)
	var nest: Vector2 = Vector2(sim.map.nest) + Vector2(0.5, 0.5)
	_ground_material.set_shader_parameter("nest", nest / Vector2(WorldMap.W, WorldMap.H))
	_air.reset(_painter.biome)
	_write_bridge()
	_terrain_version = sim.map.terrain_version


## What lies on each cell: r rock, g flood plain, b clay, a stream.
func _terrain_image() -> Image:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(WorldMap.CELLS * 4)
	for cell: int in WorldMap.CELLS:
		var kind: int = sim.map.terrain[cell]
		if kind == WorldMap.ROCK:
			bytes[cell * 4] = 255
		elif kind == WorldMap.FLOODPLAIN:
			bytes[cell * 4 + 1] = 255
		elif kind == WorldMap.CLAY:
			bytes[cell * 4 + 2] = 255
		elif kind == WorldMap.STREAM or kind == WorldMap.BRIDGE:
			bytes[cell * 4 + 3] = 255
	return Image.create_from_data(WorldMap.W, WorldMap.H, false, Image.FORMAT_RGBA8, bytes)


## Ants dug clay away or lay down in the water.
func _update_terrain() -> void:
	_terrain_version = sim.map.terrain_version
	_terrain_texture.update(_terrain_image())
	_write_bridge()


## The ants of a bridge hold on to each other, two on every cell.
func _write_bridge() -> void:
	var cells: PackedInt32Array = PackedInt32Array()
	for cell: int in WorldMap.CELLS:
		if sim.map.terrain[cell] == WorldMap.BRIDGE:
			cells.append(cell)
	_bridge.reserve(cells.size() * 2)
	if cells.is_empty():
		return
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(_bridge.multimesh.instance_count * STRIDE)
	for index: int in cells.size() * 2:
		@warning_ignore("integer_division")
		var cell: int = cells[index / 2]
		var side: float = 0.24 if index % 2 == 0 else -0.24
		@warning_ignore("integer_division")
		var at: Vector2 = Vector2(cell % WorldMap.W, cell / WorldMap.W) + Vector2(0.5, 0.5)
		var twist: float = fmod(float(cell * 7 + index) * 0.618, 1.0)
		at += Vector2(side, (twist - 0.5) * 0.3)
		var angle: float = (PI if index % 2 == 0 else 0.0) + (twist - 0.5) * 0.9
		SwarmMesh.put(buffer, index, at, angle, ants.body_scale * 0.95)
		SwarmMesh.tint(buffer, index, worker_color.darkened(0.12))
		SwarmMesh.custom(buffer, index, Vector4(0.0, 0.0, 0.0, twist))
	_bridge.multimesh.buffer = buffer
	_bridge.multimesh.visible_instance_count = cells.size() * 2


func _layout() -> void:
	var area: Rect2 = window_rect()
	_window.position = area.position
	_window.size = area.size
	_place_layer()
	queue_redraw()


func _place_layer() -> void:
	var area: Rect2 = camera.map_rect(window_size())
	_layer.position = area.position + shake_offset
	_layer.scale = Vector2.ONE * unit()


func _scent_image() -> Image:
	return Image.create_from_data(
		WorldMap.W, WorldMap.H, false, Image.FORMAT_RGBF, sim.field.data.to_byte_array()
	)


func _write_food() -> void:
	_food_version = sim.map.food_version
	_shown_stock = sim.stock
	var cells: PackedInt32Array = PackedInt32Array()
	var food: PackedInt32Array = sim.map.food
	for cell: int in WorldMap.CELLS:
		if food[cell] > 0:
			cells.append(cell)
	var heap: int = _stockpile_size()
	var total: int = cells.size() + heap
	var multimesh: MultiMesh = _food.multimesh
	if multimesh.instance_count < total:
		multimesh.instance_count = total + 64
	multimesh.visible_instance_count = total
	if total == 0:
		return
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(multimesh.instance_count * STRIDE)
	var full: float = float(maxi(sim.def.food_per_cell, 1))
	for index: int in cells.size():
		var cell: int = cells[index]
		@warning_ignore("integer_division")
		var at: Vector2 = Vector2(cell % WorldMap.W, cell / WorldMap.W) + Vector2(0.5, 0.5)
		var fill: float = clampf(float(food[cell]) / full, 0.05, 1.0)
		_put_food(buffer, index, at, 1.0, fill, cell, sim.map.poison[cell])
	# What the colony has stored is piled up around the entrance.
	var nest: Vector2 = Vector2(sim.map.nest) + Vector2(0.5, 0.5)
	for index: int in heap:
		var angle: float = float(index) * 2.39996
		var radius: float = 2.3 + 1.5 * sqrt(float(index) / float(STOCKPILE))
		var at: Vector2 = nest + Vector2.from_angle(angle) * radius
		_put_food(buffer, cells.size() + index, at, 0.6, 0.35, index * 31)
	multimesh.buffer = buffer


func _stockpile_size() -> int:
	if sim.stock <= 0:
		return 0
	var full: float = float(sim.def.goal_food) if sim.def.goal_food > 0 else 900.0
	return clampi(ceili(float(sim.stock) / full * float(STOCKPILE)), 1, STOCKPILE)


func _put_food(
	buffer: PackedFloat32Array,
	index: int,
	at: Vector2,
	scale_value: float,
	fill: float,
	salt: int,
	bad: int = 0
) -> void:
	var start: int = index * STRIDE
	buffer[start] = scale_value
	buffer[start + 3] = at.x
	buffer[start + 5] = scale_value
	buffer[start + 7] = at.y
	buffer[start + 8] = Palette.FOOD.r
	buffer[start + 9] = Palette.FOOD.g
	buffer[start + 10] = Palette.FOOD.b
	buffer[start + 11] = 1.0
	buffer[start + 12] = fill
	buffer[start + 13] = fmod(float(salt) * 0.137, 1.0)
	buffer[start + 14] = float(bad)
