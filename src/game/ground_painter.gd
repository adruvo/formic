class_name GroundPainter
extends SubViewport
## Paints the ground of one map into a texture, once: soil, moss and rocks with a shader,
## then roots, leaves, twigs, pebbles, grass and mushrooms with draw calls. The world view
## only shows the result, so the litter costs nothing per frame.

const BAKE_SHADER: Shader = preload("res://assets/shaders/ground_bake.gdshader")
const PIXELS_PER_CELL: int = 24
const NEST_CLEARING: float = 7.5
const FOOD_CLEARING: float = 2.5

var map: WorldMap
var def: ScenarioDef
var biome: Biome

var _litter: Node2D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


static func create(world_map: WorldMap, scenario: ScenarioDef, terrain: Texture2D) -> GroundPainter:
	var painter: GroundPainter = GroundPainter.new()
	painter.map = world_map
	painter.def = scenario
	painter.biome = Biome.by_id(scenario.biome)
	painter.size = Vector2i(WorldMap.W, WorldMap.H) * PIXELS_PER_CELL
	painter.disable_3d = true
	painter.render_target_update_mode = SubViewport.UPDATE_ONCE
	painter._build(terrain)
	return painter


func _build(terrain: Texture2D) -> void:
	var soil: ColorRect = ColorRect.new()
	soil.size = Vector2(size)
	var bake: ShaderMaterial = ShaderMaterial.new()
	bake.shader = BAKE_SHADER
	bake.set_shader_parameter("terrain", terrain)
	bake.set_shader_parameter("nest", _center_of(map.nest) / Vector2(WorldMap.W, WorldMap.H))
	bake.set_shader_parameter("seed", float(def.seed_value % 97))
	for pair: Array in [
		["soil_dark", biome.soil_dark],
		["soil_light", biome.soil_light],
		["rock_color", biome.rock],
		["moss_color", biome.moss]
	]:
		var key: String = pair[0]
		var color: Color = pair[1]
		bake.set_shader_parameter(key, Vector3(color.r, color.g, color.b))
	bake.set_shader_parameter("moss_amount", biome.moss_amount)
	bake.set_shader_parameter("moisture", biome.moisture)
	soil.material = bake
	add_child(soil)
	_litter = Node2D.new()
	_litter.scale = Vector2.ONE * float(PIXELS_PER_CELL)
	_litter.draw.connect(_draw_litter)
	add_child(_litter)


func _draw_litter() -> void:
	_rng.seed = def.seed_value * 7919 + 3
	for place: Vector3i in def.warm:
		_compost(place)
	for index: int in biome.root_count:
		_root()
	for index: int in biome.pebble_count:
		_pebble()
	for index: int in biome.twig_count:
		_twig()
	for index: int in biome.leaf_count:
		_leaf()
	for index: int in biome.grass_count:
		_grass()
	for index: int in biome.mushroom_count:
		_mushroom()


func _center_of(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)


## A heap of rotting leaves, darker than the ground around it.
func _compost(place: Vector3i) -> void:
	var middle: Vector2 = _center_of(Vector2i(place.x, place.y))
	for ring: int in 5:
		var wide: float = float(place.z) * (1.15 - 0.17 * float(ring))
		var tone: Color = Color("3a2214").lerp(Color("6b4020"), float(ring) / 4.0)
		var rim: PackedVector2Array = PackedVector2Array()
		for corner: int in 28:
			var way: Vector2 = Vector2.from_angle(TAU * float(corner) / 28.0)
			rim.append(middle + way * wide * _rng.randf_range(0.9, 1.06))
		_litter.draw_colored_polygon(rim, tone if ring > 0 else Color(0.0, 0.0, 0.0, 0.35))
	for piece: int in place.z * 14:
		var spot: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * float(place.z)
		_leaf_at(middle + spot * sqrt(_rng.randf()), _rng.randf_range(0.5, 1.1))


## A random open spot away from the nest and the food, or (-1, -1) after a few tries.
func _spot(margin: float) -> Vector2:
	for attempt: int in 12:
		var at: Vector2 = Vector2(
			_rng.randf_range(2.0, float(WorldMap.W) - 2.0),
			_rng.randf_range(2.0, float(WorldMap.H) - 2.0)
		)
		if at.distance_to(_center_of(map.nest)) < NEST_CLEARING + margin:
			continue
		var free: bool = true
		for pile: Vector3i in def.food + def.poison + def.warm:
			var gap: float = at.distance_to(_center_of(Vector2i(pile.x, pile.y)))
			free = free and gap > float(pile.z) + FOOD_CLEARING + margin
		if free:
			return at
	return Vector2(-1.0, -1.0)


func _on_rock(at: Vector2) -> bool:
	var kind: int = map.terrain[WorldMap.cell_of(int(at.x), int(at.y))]
	return kind != WorldMap.OPEN and kind != WorldMap.FLOODPLAIN


func _soil(brightness: float) -> Color:
	return biome.soil_dark.lerp(biome.soil_light, brightness)


## A root that creeps in from the border, thick at the start and thin at the end.
func _root() -> void:
	var from_side: bool = _rng.randf() < 0.5
	var at: Vector2 = Vector2(
		_rng.randf_range(8.0, 88.0), 1.0 if _rng.randf() < 0.5 else float(WorldMap.H) - 1.0
	)
	if from_side:
		at = Vector2(
			1.0 if _rng.randf() < 0.5 else float(WorldMap.W) - 1.0, _rng.randf_range(6.0, 54.0)
		)
	var middle: Vector2 = Vector2(WorldMap.W, WorldMap.H) * 0.5
	var angle: float = (middle - at).angle() + _rng.randf_range(-0.8, 0.8)
	_creep(at, angle, _rng.randf_range(0.5, 0.95), _rng.randi_range(14, 26), 2)


func _creep(start: Vector2, start_angle: float, width: float, steps: int, forks: int) -> void:
	var at: Vector2 = start
	var angle: float = start_angle
	var points: PackedVector2Array = PackedVector2Array([at])
	for step: int in steps:
		angle += _rng.randf_range(-0.34, 0.34)
		at += Vector2.from_angle(angle) * 1.3
		if at.distance_to(_center_of(map.nest)) < NEST_CLEARING:
			break
		if at.x < 0.0 or at.y < 0.0 or at.x > float(WorldMap.W) or at.y > float(WorldMap.H):
			break
		points.append(at)
		if forks > 0 and step > 4 and _rng.randf() < 0.16:
			forks -= 1
			var turn: float = 0.7 if _rng.randf() < 0.5 else -0.7
			_creep(at, angle + turn, width * 0.6, steps - step, 0)
	if points.size() < 3:
		return
	var bark: Color = _soil(0.75).lerp(Color("8a6a48"), 0.4)
	for layer: Array in [
		[Vector2(0.22, 0.3), 1.25, Color(0.0, 0.0, 0.0, 0.34)],
		[Vector2.ZERO, 1.0, bark.darkened(0.28)],
		[Vector2(-0.09, -0.12), 0.5, bark.lightened(0.08)]
	]:
		var offset: Vector2 = layer[0]
		var share: float = layer[1]
		var color: Color = layer[2]
		for index: int in points.size() - 1:
			var taper: float = 1.0 - float(index) / float(points.size())
			var thick: float = width * share * (0.2 + 0.8 * taper)
			_litter.draw_line(points[index] + offset, points[index + 1] + offset, color, thick)
			_litter.draw_circle(points[index + 1] + offset, thick * 0.5, color)


func _leaf() -> void:
	var at: Vector2 = _spot(2.0)
	if at.x >= 0.0:
		_leaf_at(at, _rng.randf_range(1.5, 3.3))


func _leaf_at(at: Vector2, length: float) -> void:
	var wide: float = length * _rng.randf_range(0.26, 0.42)
	var angle: float = _rng.randf() * TAU
	var tint: Color = biome.leaves[_rng.randi() % biome.leaves.size()]
	tint = tint.darkened(_rng.randf_range(0.12, 0.42))
	var upper: PackedVector2Array = PackedVector2Array()
	var lower: PackedVector2Array = PackedVector2Array()
	var bend: float = _rng.randf_range(-0.25, 0.25)
	var lobes: float = _rng.randf_range(0.0, 0.16)
	for step: int in 13:
		var t: float = float(step) / 12.0
		var swell: float = sin(PI * pow(t, 0.8)) * (1.0 + lobes * sin(t * 26.0))
		var spine: Vector2 = Vector2((t - 0.5) * 2.0 * length, bend * sin(PI * t) * length)
		upper.append(at + (spine + Vector2(0.0, -swell * wide)).rotated(angle))
		lower.append(at + (spine + Vector2(0.0, swell * wide)).rotated(angle))
	var outline: PackedVector2Array = upper.duplicate()
	for step: int in range(11, 0, -1):
		outline.append(lower[step])
	var shade: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		shade.append(point + Vector2(0.28, 0.4))
	_litter.draw_colored_polygon(shade, Color(0.0, 0.0, 0.0, 0.3))
	_litter.draw_colored_polygon(outline, tint)
	var half: PackedVector2Array = upper.duplicate()
	for step: int in range(11, 0, -1):
		half.append((upper[step] + lower[step]) * 0.5)
	_litter.draw_colored_polygon(half, tint.lightened(0.09))
	var vein: Color = tint.lightened(0.24)
	for step: int in 12:
		var here: Vector2 = (upper[step] + lower[step]) * 0.5
		var next: Vector2 = (upper[step + 1] + lower[step + 1]) * 0.5
		_litter.draw_line(here, next, vein, 0.11)
		if step > 1 and step < 10 and step % 2 == 0:
			_litter.draw_line(here, here.lerp(upper[step + 2], 0.8), Color(vein, 0.6), 0.07)
			_litter.draw_line(here, here.lerp(lower[step + 2], 0.8), Color(vein, 0.6), 0.07)


func _twig() -> void:
	var at: Vector2 = _spot(1.0)
	if at.x < 0.0:
		return
	var angle: float = _rng.randf() * TAU
	var along: Vector2 = Vector2.from_angle(angle) * _rng.randf_range(1.2, 3.0)
	var bark: Color = _soil(0.5).darkened(0.25)
	var fork: Vector2 = at + along * 0.3
	var tip: Vector2 = fork + along.rotated(0.7) * 0.45
	for layer: Array in [
		[Vector2(0.14, 0.2), Color(0.0, 0.0, 0.0, 0.3), 0.3],
		[Vector2.ZERO, bark, 0.26],
		[Vector2(-0.04, -0.06), bark.lightened(0.22), 0.1]
	]:
		var offset: Vector2 = layer[0]
		var color: Color = layer[1]
		var thick: float = layer[2]
		_litter.draw_line(at - along + offset, at + along + offset, color, thick)
		_litter.draw_line(fork + offset, tip + offset, color, thick * 0.7)


func _pebble() -> void:
	var at: Vector2 = _spot(0.0)
	if at.x < 0.0 or _on_rock(at):
		return
	var radius: float = 0.1 + 0.3 * pow(_rng.randf(), 2.5)
	var stone: Color = biome.rock.lerp(_soil(1.0), _rng.randf() * 0.6)
	stone = stone.darkened(_rng.randf_range(0.05, 0.35))
	_litter.draw_set_transform(at, _rng.randf() * TAU, Vector2(1.0, _rng.randf_range(0.6, 0.95)))
	_litter.draw_circle(Vector2(0.06, 0.06), radius * 1.18, Color(0.0, 0.0, 0.0, 0.32))
	_litter.draw_circle(Vector2.ZERO, radius, stone)
	_litter.draw_set_transform(at - Vector2(radius, radius) * 0.25, 0.0, Vector2.ONE)
	_litter.draw_circle(Vector2.ZERO, radius * 0.45, stone.lightened(0.18))
	_litter.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Tufts of grass, mostly along the rocks at the rim.
func _grass() -> void:
	var at: Vector2 = _spot(1.0)
	if at.x < 0.0:
		return
	if _rng.randf() < 0.6:
		at.y = 3.6 if _rng.randf() < 0.5 else float(WorldMap.H) - 3.4
	var green: Color = biome.moss.lerp(biome.light, 0.12)
	for blade: int in _rng.randi_range(4, 8):
		var angle: float = -PI * 0.5 + _rng.randf_range(-0.95, 0.95)
		var length: float = _rng.randf_range(0.7, 1.9)
		var root: Vector2 = at + Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.2, 0.2))
		var tip: Vector2 = root + Vector2.from_angle(angle) * length
		var side: Vector2 = Vector2.from_angle(angle + PI * 0.5) * 0.11
		_litter.draw_line(
			root + Vector2(0.1, 0.1), tip + Vector2(0.3, 0.35), Color(0.0, 0.0, 0.0, 0.2), 0.12
		)
		_litter.draw_colored_polygon(
			PackedVector2Array([root - side, root + side, tip]),
			green.darkened(_rng.randf_range(0.1, 0.5))
		)


func _mushroom() -> void:
	var at: Vector2 = _spot(1.0)
	if at.x < 0.0:
		return
	var base: Color = Color("37a58c") if biome.id == "hollow" else Color("b5633c")
	var cap: Color = base.lerp(biome.light, _rng.randf() * 0.35).darkened(0.15)
	for index: int in _rng.randi_range(2, 4):
		var spot: Vector2 = at + Vector2(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-1.0, 1.0))
		var radius: float = _rng.randf_range(0.35, 0.85)
		_litter.draw_circle(spot + Vector2(0.25, 0.35), radius * 1.05, Color(0.0, 0.0, 0.0, 0.32))
		_litter.draw_circle(spot, radius, cap.darkened(0.25))
		_litter.draw_circle(spot - Vector2(0.06, 0.08), radius * 0.86, cap)
		for dot: int in 5:
			var around: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * radius * 0.55
			_litter.draw_circle(spot + around, radius * 0.11, Color(1.0, 0.95, 0.85, 0.6))
