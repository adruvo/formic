class_name WorldView
extends Control
## Draws a ColonySim: a baked ground, glowing trails, and ants, enemies and food as
## MultiMeshes, inside a window that can zoom and pan. Reads the simulation, never
## changes it.

const GROUND_SHADER: Shader = preload("res://assets/shaders/ground.gdshader")
const TRAIL_SHADER: Shader = preload("res://assets/shaders/trails.gdshader")
const ANT_SHADER: Shader = preload("res://assets/shaders/ant.gdshader")
const FOOD_SHADER: Shader = preload("res://assets/shaders/food.gdshader")
const STRIDE: int = AntBuffer.STRIDE
const ANT_QUAD: float = 2.1
## Body size for small colonies and for colonies of thousands.
const BIG_ANTS: float = 1.5
const SMALL_ANTS: float = 1.1
const ENEMY_SCALE: PackedFloat32Array = [3.9, 1.8]
const FOOD_REFRESH_SECONDS: float = 0.12
const STOCKPILE: int = 46
const FRAME: float = 10.0

var sim: ColonySim
var camera: MapCamera = MapCamera.new(Vector2(WorldMap.W, WorldMap.H))
var ants: AntBuffer = AntBuffer.new()
## Off when the owner calls refresh() itself (it steps the sim on another thread).
var auto_refresh: bool = true
## Fraction of the current tick that has passed, for smooth motion.
var tick_alpha: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO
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
var _food: MultiMeshInstance2D
var _ants: MultiMeshInstance2D
var _foes: MultiMeshInstance2D
var _effects: WorldEffects
var _ground_material: ShaderMaterial
var _trail_material: ShaderMaterial
var _ant_material: ShaderMaterial
var _scent_texture: ImageTexture
var _foe_buffer: PackedFloat32Array = PackedFloat32Array()
var _food_version: int = -1
var _shown_stock: int = -1
var _food_timer: float = 0.0
var _flood: float = 0.0
var _storm: float = 0.0
var _bustle: float = 0.0
var _delivered: int = 0


func _ready() -> void:
	_window = Control.new()
	_window.name = "Window"
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	# The layer's unit is one cell of the map.
	_layer = Node2D.new()
	_window.add_child(_layer)
	_ground_material = _shader_material(GROUND_SHADER)
	_add_map_rect(_ground_material)
	_trail_material = _shader_material(TRAIL_SHADER)
	_add_map_rect(_trail_material)
	_food = _make_swarm(_shader_material(FOOD_SHADER), 1.9)
	_ant_material = _shader_material(ANT_SHADER)
	_ant_material.set_shader_parameter("food_color", Palette.FOOD)
	_ant_material.set_shader_parameter("spot_color", Palette.SPOTLIGHT)
	_foes = _make_swarm(_ant_material, ANT_QUAD)
	_ants = _make_swarm(_ant_material, ANT_QUAD)
	_effects = WorldEffects.new()
	_effects.view = self
	_window.add_child(_effects)
	resized.connect(_layout)
	if sim != null:
		set_sim(sim)


func set_sim(value: ColonySim) -> void:
	var same_map: bool = sim != null and sim.def == value.def and _painter != null
	sim = value
	_food_version = -1
	_delivered = 0
	ants.worker_color = worker_color
	ants.soldier_color = soldier_color
	ants.body_scale = SMALL_ANTS if sim.capacity > 400 else BIG_ANTS
	ants.reset(sim)
	if not is_node_ready():
		return
	_effects.clear()
	if not same_map:
		_paint_ground()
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


## Makes the ants of the rule in the spotlight glow and the others step back.
func point_out(light: RuleSpotlight) -> void:
	var on: bool = light.rule >= 0 and light.ants > 0
	var number: int = AntBuffer.rule_number(light.caste, light.rule) if on else 0
	_ant_material.set_shader_parameter("spot_rule", number)
	_ant_material.set_shader_parameter("spot", light.strength if on else 0.0)


## Puts question marks over some ants that have no rule to follow.
func mark_idle_ants() -> void:
	_effects.mark_idle(sim)


## Fills the ant buffer. Called on the thread that steps the sim.
func write_ants() -> void:
	ants.write(sim)


func _process(delta: float) -> void:
	if auto_refresh and sim != null:
		write_ants()
		refresh(delta)


## Uploads the state of the sim. Nothing else may step it meanwhile.
func refresh(delta: float) -> void:
	_flood = move_toward(_flood, 1.0 if sim.map.flooded else 0.0, delta * 1.5)
	_storm = move_toward(_storm, 1.0 if sim.storm else 0.0, delta * 0.8)
	var fresh: int = sim.delivered - _delivered
	_delivered = sim.delivered
	_bustle = clampf(_bustle * exp(-delta * 1.6) + float(fresh) * 0.07, 0.0, 1.0)
	var still: float = 1.0 if Juice.reduced_motion else 0.0
	_ground_material.set_shader_parameter("flood", _flood)
	_ground_material.set_shader_parameter("storm", _storm)
	_ground_material.set_shader_parameter("bustle", _bustle)
	_ground_material.set_shader_parameter("still", still)
	_ant_material.set_shader_parameter("now", float(sim.tick) + tick_alpha)
	_ant_material.set_shader_parameter("still", still)
	_trail_material.set_shader_parameter("still", still)
	_trail_material.set_shader_parameter("strength", sim.field.scale)
	_scent_texture.update(_scent_image())
	_ants.multimesh.visible_instance_count = sim.count
	if sim.count > 0:
		_ants.multimesh.buffer = ants.data
	_write_foes()
	_food_timer -= delta
	if _food_timer <= 0.0 and (_food_version != sim.map.food_version or _shown_stock != sim.stock):
		_food_timer = FOOD_REFRESH_SECONDS
		_write_food()
	camera.update(delta)
	if Juice.reduced_motion:
		camera.snap()
	_place_layer()
	_effects.storm = _storm
	_effects.advance(delta)


func _draw() -> void:
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Palette.BACKGROUND_DEEP
	frame.border_color = Palette.OUTLINE
	frame.set_border_width_all(6)
	frame.set_corner_radius_all(12)
	frame.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	frame.shadow_size = 18
	draw_style_box(frame, window_rect().grow(6.0))


func _shader_material(shader: Shader) -> ShaderMaterial:
	var result: ShaderMaterial = ShaderMaterial.new()
	result.shader = shader
	return result


func _add_map_rect(material_value: ShaderMaterial) -> void:
	var rect: ColorRect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material_value
	rect.size = Vector2(WorldMap.W, WorldMap.H)
	_layer.add_child(rect)


func _make_swarm(material_value: ShaderMaterial, quad: float) -> MultiMeshInstance2D:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(quad, quad)
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	# Fixed bounds: the server would otherwise cull by the bounds of the first frame, and
	# computing them for every upload costs time.
	multimesh.custom_aabb = AABB(
		Vector3(0.0, 0.0, -1.0), Vector3(float(WorldMap.W), float(WorldMap.H), 2.0)
	)
	var node: MultiMeshInstance2D = MultiMeshInstance2D.new()
	node.multimesh = multimesh
	node.material = material_value
	_layer.add_child(node)
	return node


func _paint_ground() -> void:
	var image: Image = Image.create_empty(WorldMap.W, WorldMap.H, false, Image.FORMAT_RGB8)
	for cell: int in WorldMap.CELLS:
		var kind: int = sim.map.terrain[cell]
		var color: Color = Color(
			1.0 if kind == WorldMap.ROCK else 0.0, 1.0 if kind == WorldMap.FLOODPLAIN else 0.0, 0.0
		)
		@warning_ignore("integer_division")
		image.set_pixel(cell % WorldMap.W, cell / WorldMap.W, color)
	var terrain: ImageTexture = ImageTexture.create_from_image(image)
	if _painter != null:
		_painter.queue_free()
	_painter = GroundPainter.create(sim.map, sim.def, terrain)
	add_child(_painter)
	_ground_material.set_shader_parameter("baked", _painter.get_texture())
	_ground_material.set_shader_parameter("terrain", terrain)
	_ground_material.set_shader_parameter("light", _painter.biome.light)
	var nest: Vector2 = Vector2(sim.map.nest) + Vector2(0.5, 0.5)
	_ground_material.set_shader_parameter("nest", nest / Vector2(WorldMap.W, WorldMap.H))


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
		_put_food(buffer, index, at, 1.0, clampf(float(food[cell]) / full, 0.05, 1.0), cell)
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
	buffer: PackedFloat32Array, index: int, at: Vector2, scale_value: float, fill: float, salt: int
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
