extends GdUnitTestSuite
## Clay, streams, frost and the rivals that came with them, and the board with a card limit.

const W: int = RuleSet.WORKER


func _solved(id: String) -> ColonySim:
	var def: ScenarioDef = Scenarios.by_id(id)
	return ColonySim.new(def, def.solved_rules())


func _run(sim: ColonySim, ticks: int) -> void:
	for step: int in ticks:
		if sim.outcome == ColonySim.Outcome.RUNNING:
			sim.step()


func test_clay_gives_way_after_some_strokes() -> void:
	var map: WorldMap = WorldMap.build(Scenarios.by_id("clay"), SimRng.new(3))
	assert_bool(map.has_work).is_true()
	var cell: int = map.terrain.find(WorldMap.CLAY)
	assert_int(cell).is_greater(0)
	assert_int(map.blocked[cell]).is_equal(1)
	var version: int = map.terrain_version
	for stroke: int in WorldMap.CLAY_STROKES - 1:
		assert_bool(map.dig(cell)).is_false()
	assert_bool(map.dig(cell)).is_true()
	assert_int(map.blocked[cell]).is_equal(0)
	assert_int(map.dug).is_equal(1)
	assert_int(map.terrain_version).is_greater(version)
	assert_bool(map.dig(cell)).is_false()


func test_a_bridge_starts_at_the_shore_and_grows_across() -> void:
	var def: ScenarioDef = Scenarios.by_id("bridge")
	var map: WorldMap = WorldMap.build(def, SimRng.new(3))
	var row: int = map.nest.y
	var cell: int = -1
	for x: int in range(map.nest.x, WorldMap.W):
		if map.terrain[WorldMap.cell_of(x, row)] == WorldMap.STREAM:
			cell = WorldMap.cell_of(x, row)
			break
	assert_int(cell).is_greater(0)
	assert_bool(map.build_bridge(cell)).is_true()
	assert_int(map.terrain[cell]).is_equal(WorldMap.BRIDGE)
	assert_int(map.blocked[cell]).is_equal(0)
	assert_bool(map.build_bridge(cell)).is_false()
	assert_bool(map.build_bridge(cell + 1)).is_true()


func test_diggers_and_bridge_builders_open_the_way() -> void:
	var clay: ColonySim = _solved("clay")
	_run(clay, 100000)
	assert_int(clay.outcome).is_equal(ColonySim.Outcome.WON)
	assert_int(clay.map.dug).is_greater(0)
	var bridge: ColonySim = _solved("bridge")
	_run(bridge, 100000)
	assert_int(bridge.outcome).is_equal(ColonySim.Outcome.WON)
	assert_int(bridge.bridged).is_greater(0)
	# The ants of a bridge never come back: they count as lost.
	assert_int(bridge.losses()).is_equal(bridge.deaths + bridge.bridged)


func test_frost_comes_with_a_warning_and_kills_outside() -> void:
	var def: ScenarioDef = Scenarios.by_id("frost")
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.rule(W, 0, Cards.NONE, Cards.NONE, Cards.A_WANDER), false)
	var sim: ColonySim = ColonySim.new(def, rules)
	assert_int(sim.seconds_to_weather()).is_greater(0)
	var warned: bool = false
	var froze: bool = false
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		warned = warned or (sim.storm and not sim.freezing)
		froze = froze or sim.freezing
	assert_bool(warned).is_true()
	assert_bool(froze).is_true()
	assert_int(sim.deaths_by[ColonySim.DeathCause.FROZEN]).is_greater(0)
	assert_str(ColonyDiagnosis.of(sim).key).is_equal("DIAG_FROZEN")


func test_a_hill_sends_raiders_until_it_is_gone() -> void:
	var swarm: EnemySwarm = EnemySwarm.new([Vector4i(0, ScenarioDef.ENEMY_HILL, 60, 30)], 5, 2)
	var map: WorldMap = WorldMap.build(Scenarios.by_id("crumbs"), SimRng.new(3))
	for step: int in 400:
		swarm.step(step, map, 0)
	assert_int(swarm.hills_left()).is_equal(1)
	assert_int(swarm.alive_count).is_greater(1)
	assert_bool(swarm.hit(0, 100000)).is_true()
	assert_int(swarm.hills_left()).is_equal(0)


func test_missing_work_is_named() -> void:
	for id: String in ["clay", "bridge"]:
		var def: ScenarioDef = Scenarios.by_id(id)
		var rules: RuleSet = RuleSet.new()
		rules.apply_list(RuleLists.forager(0, true), false)
		var sim: ColonySim = ColonySim.new(def, rules)
		_run(sim, 100000)
		assert_int(sim.outcome).is_equal(ColonySim.Outcome.LOST)
		var key: String = "DIAG_NO_DIG" if id == "clay" else "DIAG_NO_BRIDGE"
		assert_str(ColonyDiagnosis.of(sim).key).is_equal(key)


func test_a_card_limit_refuses_one_card_too_many() -> void:
	var rules: RuleSet = RuleSet.new()
	rules.limit = 2
	assert_bool(rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_WANDER)).is_true()
	assert_bool(rules.is_full()).is_false()
	assert_bool(rules.place(W, 0, RuleSet.SLOT_CONDITION_A, Cards.C_CARRYING)).is_true()
	assert_bool(rules.is_full()).is_true()
	assert_bool(rules.place(W, 1, RuleSet.SLOT_ACTION, Cards.A_DROP)).is_false()
	# Another card in the place of one that lies there is no card more.
	assert_bool(rules.place(W, 0, RuleSet.SLOT_ACTION, Cards.A_GO_HOME)).is_true()
	assert_int(rules.card_count()).is_equal(2)


func test_leaves_are_for_careful_wins() -> void:
	var def: ScenarioDef = Scenarios.by_id("pits")
	assert_bool(ScenarioScore.offers_leaf(def)).is_true()
	assert_bool(ScenarioScore.leaf(def, true, def.par_losses)).is_true()
	assert_bool(ScenarioScore.leaf(def, true, def.par_losses + 1)).is_false()
	assert_bool(ScenarioScore.leaf(def, false, 0)).is_false()
	assert_bool(ScenarioScore.offers_leaf(Scenarios.by_id("crumbs"))).is_false()
	assert_bool(ScenarioScore.offers_leaf(Scenarios.sandbox())).is_false()


func test_demo_and_ending() -> void:
	assert_bool(Scenarios.in_demo(Scenarios.by_id("crumbs"))).is_true()
	assert_bool(Scenarios.in_demo(Scenarios.by_id("queen"))).is_false()
	assert_bool(Scenarios.in_demo(Scenarios.sandbox())).is_false()
	assert_str(Scenarios.ending_colony().id).is_equal("ending")
	assert_object(Scenarios.by_id("ending")).is_null()
	for def: ScenarioDef in [Scenarios.by_id("crumbs"), Scenarios.by_id("storm")]:
		assert_bool(def.is_open_board()).is_equal(def.id == "storm")
