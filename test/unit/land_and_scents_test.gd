extends GdUnitTestSuite
## What the land itself does to a colony: toadstools, smells that were there before the ants,
## warm ground in a winter without end, prey, a goal of holding out, spiders that mend.

const W: int = RuleSet.WORKER


func _def() -> ScenarioDef:
	var def: ScenarioDef = ScenarioDef.new()
	def.id = "test"
	def.nest = Vector2i(20, 30)
	def.workers = 20
	def.max_ants = 20
	def.goal_food = 400
	def.time_limit = 120
	return def


func _sim(def: ScenarioDef, list: PackedInt32Array) -> ColonySim:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(list, false)
	return ColonySim.new(def, rules, 5)


func _run(sim: ColonySim, seconds: int) -> void:
	for step: int in seconds * ColonySim.TICKS_PER_SECOND:
		sim.step()


func test_toadstools_look_like_food_and_spoil_the_stock() -> void:
	var def: ScenarioDef = _def()
	def.poison = [Vector3i(28, 30, 2)]
	var sim: ColonySim = _sim(def, RuleLists.forager(0, true))
	var cell: int = WorldMap.cell_of(28, 30)
	assert_int(sim.map.poison[cell]).is_equal(1)
	assert_int(sim.map.poison[WorldMap.cell_of(34, 30)]).is_equal(0)
	var before: int = sim.map.food[cell]
	assert_bool(sim.map.take_food(cell)).is_true()
	assert_int(sim.map.food[cell]).is_equal(before)
	_run(sim, 40)
	assert_int(sim.spoiled).is_greater(0)
	assert_int(sim.delivered).is_equal(0)
	assert_int(sim.stock).is_equal(0)


func test_spoiling_never_goes_below_nothing() -> void:
	var sim: ColonySim = _sim(_def(), PackedInt32Array())
	sim.stock = ColonySim.SPOILS + 1
	sim.spoil(1.0, 2.0)
	assert_int(sim.stock).is_equal(1)
	sim.spoil(1.0, 2.0)
	assert_int(sim.stock).is_equal(0)
	assert_int(sim.spoiled).is_equal(2)
	assert_float(sim.take_events()[0]).is_equal(float(ColonySim.EVENT_SPOILED))


func test_a_smell_of_the_land_never_fades_and_is_strongest_in_the_middle() -> void:
	var def: ScenarioDef = _def()
	def.scents = [Vector4i(50, 30, 10, 2)]
	var sim: ColonySim = _sim(def, PackedInt32Array())
	_run(sim, 60)
	var at: Callable = func(x: int) -> float:
		return sim.field.data[WorldMap.cell_of(x, 30) * PheromoneField.CHANNELS + 2]
	var middle: float = at.call(50)
	var side: float = at.call(55)
	assert_float(middle).is_greater(side)
	assert_float(side).is_greater(0.0)
	assert_float(at.call(75)).is_equal_approx(0.0, 0.001)


func test_ants_that_follow_a_smell_of_the_land_gather_there() -> void:
	var def: ScenarioDef = _def()
	def.scents = [Vector4i(40, 30, 14, 0)]
	var follow: PackedInt32Array = RuleLists.program(W, "smells_a follow_a\nwander")
	var sim: ColonySim = _sim(def, follow)
	_run(sim, 60)
	var close: int = 0
	for index: int in sim.count:
		close += int(Vector2(sim.x[index], sim.y[index]).distance_to(Vector2(40, 30)) < 6.0)
	assert_int(close).is_greater(sim.count / 2)


func test_warm_ground_shelters_from_a_winter_without_end() -> void:
	var cold: ScenarioDef = _def()
	cold.chill = 0.05
	cold.scents = [Vector4i(40, 30, 14, 0)]
	var warm: ScenarioDef = _def()
	warm.chill = cold.chill
	warm.scents = cold.scents
	warm.warm = [Vector3i(48, 30, 60)]
	var follow: PackedInt32Array = RuleLists.program(W, "smells_a follow_a\nwander")
	var in_cold: ColonySim = _sim(cold, follow)
	var in_warm: ColonySim = _sim(warm, follow)
	for sim: ColonySim in [in_cold, in_warm]:
		for step: int in 3000:
			if sim.outcome == ColonySim.Outcome.RUNNING:
				sim.step()
	assert_int(in_cold.deaths).is_greater(5)
	assert_int(in_warm.deaths).is_equal(0)


func test_a_slain_rival_leaves_prey() -> void:
	var def: ScenarioDef = _def()
	def.enemies = [Vector4i(0, EnemySwarm.BEETLE, 60, 30)]
	def.prey = 5
	var sim: ColonySim = _sim(def, PackedInt32Array())
	_run(sim, 1)
	assert_int(sim.map.food_total).is_equal(0)
	sim.count_kill(0)
	assert_int(sim.map.food_total).is_equal(5)
	assert_int(sim.kills).is_equal(1)


func test_holding_out_is_won_by_the_clock_and_lost_by_the_dead() -> void:
	var def: ScenarioDef = _def()
	def.goal_food = 0
	def.goal_hold = true
	def.time_limit = 5
	var calm: ColonySim = _sim(def, PackedInt32Array())
	_run(calm, 6)
	assert_int(calm.outcome).is_equal(ColonySim.Outcome.WON)
	var hard: ScenarioDef = _def()
	hard.goal_food = 0
	hard.goal_hold = true
	hard.max_deaths = 2
	hard.time_limit = 60
	hard.chill = 0.5
	var lost: ColonySim = _sim(hard, RuleLists.program(W, "wander"))
	_run(lost, 60)
	assert_int(lost.outcome).is_equal(ColonySim.Outcome.LOST)


func test_spiders_mend_only_where_the_scenario_says_so() -> void:
	for every: int in [0, 2]:
		var def: ScenarioDef = _def()
		def.enemies = [Vector4i(0, EnemySwarm.SPIDER, 70, 30)]
		def.spiders_heal = every
		var sim: ColonySim = _sim(def, PackedInt32Array())
		_run(sim, 1)
		var full: int = EnemySwarm.MAX_HP[EnemySwarm.SPIDER]
		sim.enemies.hp[0] = full - 10
		_run(sim, 20)
		assert_int(sim.enemies.hp[0]).is_equal(full if every > 0 else full - 10)


func test_a_colony_can_raise_soldiers() -> void:
	var def: ScenarioDef = _def()
	def.brood_cost = 2
	def.brood_soldiers = true
	def.max_ants = 23
	var sim: ColonySim = _sim(def, PackedInt32Array())
	for crumb: int in 10:
		sim.deliver(1.0, 1.0)
	_run(sim, 2)
	assert_int(sim.hatched).is_equal(3)
	assert_int(sim.alive_of(RuleSet.SOLDIER)).is_equal(3)
	assert_int(sim.alive_of(RuleSet.WORKER)).is_equal(20)
