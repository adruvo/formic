extends GdUnitTestSuite
## ColonyMoments: what is worth a small celebration, and only once.


func _sim(id: String) -> ColonySim:
	var def: ScenarioDef = Scenarios.by_id(id)
	return ColonySim.new(def, def.solved_rules(), 5)


func test_the_first_food_is_noticed_once() -> void:
	var sim: ColonySim = _sim("crumbs")
	var moments: ColonyMoments = ColonyMoments.new()
	moments.reset(sim)
	var home: PackedFloat32Array = [float(ColonySim.EVENT_DELIVER), 12.0, 30.0]
	moments.look(sim, home)
	assert_array(moments.fresh).contains_exactly([ColonyMoments.FIRST_FOOD])
	assert_vector(moments.place).is_equal(Vector2(12.0, 30.0))
	moments.look(sim, home)
	assert_array(moments.fresh).is_empty()
	moments.reset(sim)
	moments.look(sim, home)
	assert_array(moments.fresh).contains_exactly([ColonyMoments.FIRST_FOOD])


func test_a_played_run_brings_trail_and_growth() -> void:
	var sim: ColonySim = _sim("order")
	var moments: ColonyMoments = ColonyMoments.new()
	moments.reset(sim)
	var seen: Array[StringName] = []
	while sim.outcome == ColonySim.Outcome.RUNNING:
		for step: int in 15:
			sim.step()
		moments.look(sim, sim.take_events())
		seen.append_array(moments.fresh)
		moments.fresh.clear()
		moments.look_at_rules(sim, sim.take_rule_hits(), 1.0)
		seen.append_array(moments.fresh)
	assert_int(seen.count(ColonyMoments.FIRST_FOOD)).is_equal(1)
	assert_int(seen.count(ColonyMoments.FIRST_TRAIL)).is_equal(1)
	assert_int(seen.count(ColonyMoments.GROWN)).is_equal(1)


func test_every_red_nest_counts_and_a_rival_only_once() -> void:
	var sim: ColonySim = _sim("queen")
	var moments: ColonyMoments = ColonyMoments.new()
	moments.reset(sim)
	var falls: int = 0
	var rivals: int = 0
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		moments.look(sim, sim.take_events())
		falls += moments.fresh.count(ColonyMoments.NEST_FALLS)
		rivals += moments.fresh.count(ColonyMoments.RIVAL)
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.WON)
	assert_int(falls).is_equal(2)
	assert_int(rivals).is_less_equal(1)
