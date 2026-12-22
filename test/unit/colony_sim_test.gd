extends GdUnitTestSuite
## ColonySim: the ant rules, outcomes and determinism.

const W: int = RuleSet.WORKER


func _run(sim: ColonySim, ticks: int) -> void:
	for tick: int in ticks:
		sim.step()


func _open_def() -> ScenarioDef:
	var def: ScenarioDef = ScenarioDef.new()
	def.id = "test"
	def.nest = Vector2i(20, 30)
	def.food = [Vector3i(30, 30, 2)]
	def.workers = 12
	def.max_ants = 12
	def.goal_food = 5
	def.time_limit = 120
	return def


func test_same_seed_gives_the_same_colony() -> void:
	var def: ScenarioDef = Scenarios.by_id("alarm")
	var first: ColonySim = ColonySim.new(def, def.solved_rules(), 4)
	var second: ColonySim = ColonySim.new(def, def.solved_rules(), 4)
	var other: ColonySim = ColonySim.new(def, def.solved_rules(), 5)
	_run(first, 1500)
	_run(second, 1500)
	_run(other, 1500)
	assert_int(first.state_hash()).is_equal(second.state_hash())
	assert_int(first.state_hash()).is_not_equal(other.state_hash())
	assert_int(first.stock).is_equal(second.stock)


func test_ants_without_a_matching_rule_stand_still() -> void:
	var def: ScenarioDef = _open_def()
	var sim: ColonySim = ColonySim.new(def, RuleSet.new())
	_run(sim, 600)
	assert_int(sim.alive_count).is_equal(12)
	assert_int(sim.stock).is_equal(0)
	for index: int in sim.count:
		assert_int(sim.rule_of[index]).is_equal(ColonySim.NO_RULE)
		assert_float(Vector2(sim.x[index], sim.y[index]).distance_to(Vector2(20.5, 30.5))).is_less(
			3.0
		)
	var hits: PackedInt32Array = sim.take_rule_hits()
	assert_int(hits.size()).is_equal(RuleSet.CASTES * ColonySim.HIT_STRIDE)
	assert_int(hits[RuleSet.MAX_RULES]).is_greater(0)
	assert_int(sim.take_rule_hits()[RuleSet.MAX_RULES]).is_equal(0)


func test_first_matching_rule_wins() -> void:
	var def: ScenarioDef = _open_def()
	var rules: RuleSet = RuleSet.new()
	rules.place(W, 0, RuleSet.SLOT_CONDITION_A, Cards.C_CARRYING)
	rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	rules.place(W, 1, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	rules.place(W, 2, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)
	var sim: ColonySim = ColonySim.new(def, rules)
	_run(sim, 300)
	for index: int in sim.count:
		assert_int(sim.rule_of[index]).is_equal(1)
	var hits: PackedInt32Array = sim.take_rule_hits()
	assert_int(hits[0]).is_equal(0)
	assert_int(hits[1]).is_greater(0)
	assert_int(hits[2]).is_equal(0)


func test_foragers_bring_food_home_and_win() -> void:
	var def: ScenarioDef = Scenarios.by_id("crumbs")
	var sim: ColonySim = ColonySim.new(def, def.solved_rules())
	var delivered: bool = false
	var picked: bool = false
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		var events: PackedFloat32Array = sim.take_events()
		for start: int in range(0, events.size() - 2, 3):
			delivered = delivered or int(events[start]) == ColonySim.EVENT_DELIVER
			picked = picked or int(events[start]) == ColonySim.EVENT_PICKUP
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.WON)
	assert_int(sim.lose_reason).is_equal(ColonySim.LoseReason.NONE)
	assert_int(sim.stock).is_greater_equal(def.goal_food)
	assert_int(sim.delivered).is_equal(sim.stock)
	assert_float(sim.food_goal_progress()).is_equal(1.0)
	assert_float(sim.seconds()).is_less(float(def.time_limit))
	assert_bool(delivered and picked).is_true()
	var tick: int = sim.tick
	sim.step()
	assert_int(sim.tick).is_equal(tick)


func test_time_runs_out() -> void:
	var def: ScenarioDef = _open_def()
	def.time_limit = 3
	var sim: ColonySim = ColonySim.new(def, RuleSet.new())
	_run(sim, 400)
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.LOST)
	assert_int(sim.lose_reason).is_equal(ColonySim.LoseReason.TIME)
	assert_float(sim.food_goal_progress()).is_equal(0.0)


func test_hungry_colony_dies_out() -> void:
	var def: ScenarioDef = _open_def()
	def.hunger = true
	def.energy_seconds = 2
	def.food = []
	var rules: RuleSet = RuleSet.new()
	rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	var sim: ColonySim = ColonySim.new(def, rules)
	_run(sim, 1200)
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.LOST)
	assert_int(sim.lose_reason).is_equal(ColonySim.LoseReason.EXTINCT)
	assert_int(sim.deaths).is_equal(12)
	assert_int(sim.alive_count).is_equal(0)
	assert_int(sim.colony_size()).is_equal(0)


func test_too_many_losses_end_the_scenario() -> void:
	var def: ScenarioDef = Scenarios.by_id("haul")
	var sim: ColonySim = ColonySim.new(def, def.starting_rules())
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
	assert_int(sim.lose_reason).is_equal(ColonySim.LoseReason.LOSSES)
	assert_int(sim.deaths).is_greater(def.max_deaths)


func test_trail_cards_lay_scent_and_followers_use_it() -> void:
	var def: ScenarioDef = Scenarios.by_id("highway")
	var sim: ColonySim = ColonySim.new(def, def.solved_rules())
	_run(sim, 60 * 100)
	assert_float(sim.field.total(0)).is_greater(1.0)
	assert_float(sim.field.total(1)).is_equal(0.0)
	var nest_cell: int = WorldMap.cell_of(def.nest.x, def.nest.y)
	assert_float(sim.field.value(nest_cell, 0)).is_less(0.5)
	var bare: ColonySim = ColonySim.new(def, def.starting_rules())
	_run(bare, 60 * 100)
	assert_float(bare.field.total(0)).is_equal(0.0)
	assert_int(sim.stock).is_greater(bare.stock)


func test_soldiers_kill_beetles() -> void:
	var def: ScenarioDef = Scenarios.by_id("beetles")
	var sim: ColonySim = ColonySim.new(def, def.solved_rules())
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.WON)
	assert_int(sim.kills).is_greater_equal(def.goal_kills)
	assert_int(sim.enemies.alive_count).is_equal(sim.enemies.count - sim.kills)


func test_storm_floods_and_drowns_ants_in_the_river_bed() -> void:
	var def: ScenarioDef = Scenarios.by_id("storm")
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.forager(0, false), false)
	var sim: ColonySim = ColonySim.new(def, rules)
	assert_int(sim.seconds_to_weather()).is_between(1, def.flood_period)
	var saw_storm: bool = false
	var saw_flood: bool = false
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		saw_storm = saw_storm or (sim.storm and not sim.map.flooded)
		saw_flood = saw_flood or sim.map.flooded
	assert_bool(saw_storm).is_true()
	assert_bool(saw_flood).is_true()
	assert_int(sim.deaths).is_greater(def.max_deaths)
	assert_int(_open_sim().seconds_to_weather()).is_equal(-1)


func _open_sim() -> ColonySim:
	return ColonySim.new(_open_def(), RuleSet.new())


func test_spawn_queue_and_nearest_ant() -> void:
	var sim: ColonySim = _open_sim()
	assert_int(sim.colony_size()).is_equal(12)
	assert_int(sim.alive_count).is_equal(0)
	_run(sim, 30)
	assert_int(sim.alive_count).is_equal(12)
	assert_int(sim.spawn_ant(W, 40.5, 30.5)).is_equal(-1)
	assert_int(sim.nearest_ant(20.5, 30.5, 3.0)).is_greater_equal(0)
	assert_int(sim.nearest_ant(80.0, 50.0, 3.0)).is_equal(-1)
	var big: ScenarioDef = _open_def()
	big.max_ants = 40
	var roomy: ColonySim = ColonySim.new(big, RuleSet.new())
	var index: int = roomy.spawn_ant(RuleSet.SOLDIER, 60.5, 40.5)
	assert_int(index).is_greater_equal(0)
	assert_int(roomy.caste[index]).is_equal(RuleSet.SOLDIER)
	assert_int(roomy.hp[index]).is_equal(ColonySim.MAX_HP[RuleSet.SOLDIER])
	assert_int(roomy.nearest_ant(60.0, 40.0, 3.0)).is_equal(index)
	roomy.queue_ants(W, 5)
	assert_int(roomy.colony_size()).is_equal(18)
	_run(roomy, 60)
	assert_int(roomy.alive_count).is_equal(18)


func test_brood_grows_the_colony_from_stock() -> void:
	var def: ScenarioDef = Scenarios.sandbox()
	var sim: ColonySim = ColonySim.new(def, def.starting_rules())
	_run(sim, 60 * 90)
	assert_int(sim.hatched).is_greater(0)
	assert_int(sim.alive_count).is_greater(def.workers + def.soldiers)
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.RUNNING)
	assert_float(sim.food_goal_progress()).is_equal(1.0)


func test_events_are_capped() -> void:
	var def: ScenarioDef = Scenarios.sandbox()
	var sim: ColonySim = ColonySim.new(def, def.starting_rules())
	_run(sim, 60 * 60)
	assert_int(sim.events.size()).is_less_equal(ColonySim.MAX_EVENTS * 3)
	assert_int(sim.take_events().size() % 3).is_equal(0)
	assert_int(sim.take_events().size()).is_equal(0)


func test_living_ants_are_counted_by_caste() -> void:
	var def: ScenarioDef = Scenarios.by_id("alarm")
	var sim: ColonySim = ColonySim.new(def, def.starting_rules(), 4)
	_run(sim, 600)
	var workers: int = sim.alive_of(W)
	assert_int(workers).is_greater(0)
	assert_int(workers + sim.alive_of(RuleSet.SOLDIER)).is_equal(sim.alive_count)
