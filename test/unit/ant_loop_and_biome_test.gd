extends GdUnitTestSuite
## AntLoop facts, the compiled rule table, causes of death, Biome and RuleLists.

const W: int = RuleSet.WORKER


func test_facts_are_a_bit_per_condition() -> void:
	assert_int(AntLoop.facts_of(Cards.NONE, Cards.NONE)).is_equal(0)
	var one: int = AntLoop.facts_of(Cards.C_CARRYING, Cards.NONE)
	var two: int = AntLoop.facts_of(Cards.C_CARRYING, Cards.C_AT_NEST)
	assert_int(one).is_not_equal(0)
	assert_int(two & one).is_equal(one)
	assert_int(two).is_not_equal(one)
	assert_int(AntLoop.facts_of(Cards.C_AT_NEST, Cards.C_CARRYING)).is_equal(two)


func test_rules_changed_during_the_run_take_effect() -> void:
	var def: ScenarioDef = Scenarios.by_id("crumbs")
	var rules: RuleSet = def.starting_rules()
	var sim: ColonySim = ColonySim.new(def, rules, 5)
	for step: int in 200:
		sim.step()
	assert_int(sim.picked).is_equal(0)
	rules.apply_list(def.solution, false)
	for step: int in 600:
		sim.step()
	assert_int(sim.picked).is_greater(0)
	var total: int = 0
	for hits: int in sim.total_rule_hits():
		total += hits
	assert_int(total).is_greater(0)


func test_causes_of_death_add_up() -> void:
	for id: String in ["storm", "haul", "alarm"]:
		var def: ScenarioDef = Scenarios.by_id(id)
		var sim: ColonySim = ColonySim.new(def, def.starting_rules(), 5)
		while sim.outcome == ColonySim.Outcome.RUNNING:
			sim.step()
		var sum: int = 0
		for count: int in sim.deaths_by:
			sum += count
		assert_int(sum).is_equal(sim.deaths)


func test_biomes_differ_and_unknown_ones_fall_back() -> void:
	var soils: Dictionary[Color, bool] = {}
	for id: String in Biome.ids():
		var biome: Biome = Biome.by_id(id)
		soils[biome.soil_light] = true
		assert_int(biome.leaves.size()).is_greater(0)
		# Soil stays darker than the ants' food, so the crowd is readable.
		assert_float(biome.soil_dark.get_luminance()).is_less(biome.soil_light.get_luminance())
	assert_int(soils.size()).is_equal(Biome.ids().size())
	assert_bool(Biome.by_id("nope").soil_light == Biome.by_id("loam").soil_light).is_true()


func test_rule_lists_build_whole_rules() -> void:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.forager(0, true) + RuleLists.guard(), false)
	assert_int(rules.card_at(W, 2, RuleSet.SLOT_MARKER)).is_equal(Cards.M_LAY_A)
	assert_bool(rules.rule_is_active(RuleSet.SOLDIER, 0)).is_true()
	assert_array(RuleLists.campaign_cards([Cards.A_FLEE])).contains([Cards.A_FLEE, Cards.A_WANDER])


func test_every_scenario_has_a_picture_for_the_map() -> void:
	for id: String in Scenarios.ids():
		assert_object(ScenarioTile.picture_of(Scenarios.by_id(id))).is_not_null()
	assert_object(ScenarioTile.picture_of(Scenarios.sandbox())).is_not_null()
	assert_object(ScenarioTile.picture_of(null)).is_not_null()
