extends GdUnitTestSuite
## WorldMap, PheromoneField and EnemySwarm.


func _map(id: String, seed_value: int = 3) -> WorldMap:
	return WorldMap.build(Scenarios.by_id(id), SimRng.new(seed_value))


func test_map_has_a_rock_border_and_an_open_nest() -> void:
	var map: WorldMap = _map("crumbs")
	for x: int in WorldMap.W:
		assert_bool(map.is_blocked(x, 0)).is_true()
		assert_bool(map.is_blocked(x, WorldMap.H - 1)).is_true()
		assert_bool(map.is_blocked(x, WorldMap.BORDER - 1)).is_true()
	assert_bool(map.is_blocked(-1, 5)).is_true()
	assert_bool(map.is_blocked(5, WorldMap.H)).is_true()
	assert_bool(WorldMap.inside(-1, 0)).is_false()
	assert_bool(WorldMap.inside(WorldMap.W - 1, WorldMap.H - 1)).is_true()
	assert_bool(map.is_blocked(map.nest.x, map.nest.y)).is_false()
	var nest_cell: int = WorldMap.cell_of(map.nest.x, map.nest.y)
	assert_bool(map.at_nest(nest_cell)).is_true()
	assert_bool(map.at_nest(WorldMap.cell_of(map.nest.x + 9, map.nest.y))).is_false()
	assert_int(map.home_dist[nest_cell]).is_equal(0)
	assert_int(map.home_dist[WorldMap.cell_of(map.nest.x + 5, map.nest.y)]).is_equal(5)
	assert_int(map.home_dist[0]).is_equal(WorldMap.FAR)


func test_map_is_the_same_for_the_same_seed() -> void:
	assert_array(Array(_map("highway", 8).terrain)).is_equal(Array(_map("highway", 8).terrain))
	assert_array(Array(_map("crumbs", 8).terrain)).is_not_equal(Array(_map("crumbs", 9).terrain))


func test_home_angle_points_towards_the_nest() -> void:
	var map: WorldMap = _map("crumbs")
	var east: int = WorldMap.cell_of(map.nest.x + 6, map.nest.y)
	assert_float(absf(angle_difference(map.home_angle[east], PI))).is_less(0.9)


func test_food_can_be_taken_and_put_back() -> void:
	var map: WorldMap = _map("crumbs")
	var total: int = map.food_total
	assert_int(total).is_greater(40)
	var cell: int = -1
	for index: int in WorldMap.CELLS:
		if map.food[index] > 0:
			cell = index
			break
	var amount: int = map.food[cell]
	assert_int(map.food_near[cell]).is_equal(cell)
	for bite: int in amount:
		assert_bool(map.take_food(cell)).is_true()
	assert_bool(map.take_food(cell)).is_false()
	assert_int(map.food_total).is_equal(total - amount)
	assert_int(map.food_near[cell]).is_not_equal(cell)
	var version: int = map.food_version
	map.add_food(cell)
	assert_int(map.food[cell]).is_equal(1)
	assert_int(map.food_near[cell]).is_equal(cell)
	assert_int(map.food_version).is_greater(version)


func test_flood_blocks_the_river_bed_and_changes_the_way_home() -> void:
	var def: ScenarioDef = Scenarios.by_id("storm")
	var map: WorldMap = WorldMap.build(def, SimRng.new(1))
	assert_bool(map.has_floodplain()).is_true()
	assert_bool(_map("crumbs").has_floodplain()).is_false()
	var river: Rect2i = def.flood_rects[0]
	var middle: Vector2i = river.position + river.size / 2
	assert_bool(map.is_blocked(middle.x, middle.y)).is_false()
	var dry: float = map.home_angle[WorldMap.cell_of(middle.x, middle.y)]
	map.set_storm(true)
	map.set_storm(false)
	assert_float(map.home_angle[WorldMap.cell_of(middle.x, middle.y)]).is_equal(dry)
	assert_bool(map.set_flooded(true)).is_true()
	assert_bool(map.set_flooded(true)).is_false()
	assert_bool(map.is_blocked(middle.x, middle.y)).is_true()
	map.set_storm(false)
	assert_bool(map.is_blocked(middle.x, middle.y)).is_true()
	assert_bool(map.set_flooded(false)).is_true()
	assert_bool(map.is_blocked(middle.x, middle.y)).is_false()


func test_shapes_and_piles() -> void:
	var map: WorldMap = WorldMap.new()
	map.fill_rect(Rect2i(-5, 10, 10, 2), WorldMap.ROCK)
	map.fill_circle(Vector3i(50, 30, 3), WorldMap.FLOODPLAIN)
	map.add_pile(Vector3i(70, 30, 1), 4)
	map.finish()
	assert_int(map.terrain[WorldMap.cell_of(2, 10)]).is_equal(WorldMap.ROCK)
	assert_int(map.terrain[WorldMap.cell_of(50, 31)]).is_equal(WorldMap.FLOODPLAIN)
	assert_int(map.terrain[WorldMap.cell_of(50, 36)]).is_equal(WorldMap.OPEN)
	assert_int(map.food[WorldMap.cell_of(70, 30)]).is_equal(4)
	assert_int(map.food_total).is_greater(4)


func test_field_deposit_cap_and_clear() -> void:
	var field: PheromoneField = PheromoneField.new(8, 4)
	field.deposit(5, 1, 1.0, 10.0)
	assert_float(field.value(5, 1)).is_equal_approx(1.0, 0.0001)
	assert_float(field.value(5, 0)).is_equal(0.0)
	for again: int in 30:
		field.deposit(5, 1, 1.0, 10.0)
	assert_float(field.value(5, 1)).is_equal_approx(10.0, 0.001)
	assert_float(field.total(1)).is_equal_approx(10.0, 0.001)
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(32)
	mask[5] = 2
	field.clear_where(mask, 1)
	assert_float(field.value(5, 1)).is_greater(9.0)
	field.clear_where(mask, 2)
	assert_float(field.value(5, 1)).is_equal(0.0)
	field.deposit(6, 2, 1.0, 10.0)
	field.clear()
	assert_float(field.total(2)).is_equal(0.0)


func test_field_evaporates_spreads_and_stays_out_of_rock() -> void:
	var field: PheromoneField = PheromoneField.new(8, 6)
	var blocked: PackedByteArray = PackedByteArray()
	blocked.resize(48)
	blocked[8 * 2 + 4] = 1
	var cell: int = 8 * 2 + 3
	field.deposit(cell, 0, 8.0, 10.0)
	for tick: int in 6 * PheromoneField.CHANNELS * 4:
		field.step(blocked)
	assert_float(field.value(cell, 0)).is_less(8.0)
	assert_float(field.value(cell - 1, 0)).is_greater(0.0)
	assert_float(field.value(cell + 1, 0)).is_equal(0.0)
	assert_float(field.total(0)).is_less(8.0)
	assert_float(field.total(1)).is_equal(0.0)


func test_field_renormalize_keeps_the_values() -> void:
	var field: PheromoneField = PheromoneField.new(4, 4)
	var blocked: PackedByteArray = PackedByteArray()
	blocked.resize(16)
	field.deposit(5, 2, 5.0, 10.0)
	for tick: int in 9000:
		field.step(blocked)
		if tick % 500 == 0:
			field.deposit(5, 2, 5.0, 10.0)
	assert_float(field.scale).is_greater(PheromoneField.RENORMALIZE_BELOW * 0.9)
	var before: float = field.value(5, 2)
	field.renormalize()
	assert_float(field.scale).is_equal(1.0)
	assert_float(field.value(5, 2)).is_equal_approx(before, 0.0001)


func test_enemies_appear_on_schedule_and_die_from_hits() -> void:
	var map: WorldMap = _map("crumbs")
	var spawns: Array[Vector4i] = [
		Vector4i(2, EnemySwarm.RAIDER, 60, 30), Vector4i(0, EnemySwarm.BEETLE, 50, 30)
	]
	var swarm: EnemySwarm = EnemySwarm.new(spawns, 7)
	assert_int(swarm.total()).is_equal(2)
	assert_int(swarm.pending()).is_equal(2)
	swarm.step(0, map, 0)
	assert_int(swarm.count).is_equal(1)
	assert_int(swarm.kind[0]).is_equal(EnemySwarm.BEETLE)
	swarm.step(120, map, 0)
	assert_int(swarm.pending()).is_equal(0)
	assert_int(swarm.alive_count).is_equal(2)
	assert_bool(swarm.hit(1, EnemySwarm.MAX_HP[EnemySwarm.RAIDER] - 1)).is_false()
	assert_bool(swarm.hit(1, 1)).is_true()
	assert_bool(swarm.hit(1, 1)).is_false()
	assert_bool(swarm.hit(9, 1)).is_false()
	assert_int(swarm.alive_count).is_equal(1)


func test_beetle_patrols_and_raider_walks_to_the_nest_and_steals() -> void:
	var map: WorldMap = _map("crumbs")
	var swarm: EnemySwarm = EnemySwarm.new([], 7)
	var beetle: int = swarm.add(EnemySwarm.BEETLE, 60.5, 30.5)
	var raider: int = swarm.add(EnemySwarm.RAIDER, 50.5, 30.5)
	var stolen: int = 0
	var stolen_from_empty: int = 0
	for tick: int in 1500:
		stolen += swarm.step(tick, map, 100)
	for tick: int in 300:
		stolen_from_empty += swarm.step(tick, map, 0)
	var from_anchor: float = Vector2(swarm.x[beetle] - 60.5, swarm.y[beetle] - 30.5).length()
	assert_float(from_anchor).is_less(EnemySwarm.PATROL_RADIUS + 2.0)
	var to_nest: float = Vector2(swarm.x[raider], swarm.y[raider]).distance_to(Vector2(map.nest))
	assert_float(to_nest).is_less(4.0)
	assert_int(stolen).is_greater(0)
	assert_int(stolen_from_empty).is_equal(0)
	assert_bool(map.is_blocked(int(swarm.x[beetle]), int(swarm.y[beetle]))).is_false()
	var found: bool = false
	for cell: int in swarm.grid:
		found = found or cell == raider
	assert_bool(found).is_true()


func test_enemies_are_deterministic() -> void:
	var map: WorldMap = _map("crumbs")
	var first: EnemySwarm = EnemySwarm.new([Vector4i(0, EnemySwarm.BEETLE, 60, 30)], 5)
	var second: EnemySwarm = EnemySwarm.new([Vector4i(0, EnemySwarm.BEETLE, 60, 30)], 5)
	for tick: int in 400:
		first.step(tick, map, 0)
		second.step(tick, map, 0)
	assert_float(first.x[0]).is_equal(second.x[0])
	assert_float(first.heading[0]).is_equal(second.heading[0])
