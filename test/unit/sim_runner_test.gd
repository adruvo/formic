extends GdUnitTestSuite
## SimRunner: the same colony whatever the machine, and enough ticks for a slow one.


func test_a_batch_equals_single_steps() -> void:
	var def: ScenarioDef = Scenarios.by_id("storm")
	var plain: ColonySim = ColonySim.new(def, def.solved_rules(), 3)
	var threaded: ColonySim = ColonySim.new(def, def.solved_rules(), 3)
	var runner: SimRunner = SimRunner.new()
	while threaded.tick < 900:
		runner.pace_with(0.08)
		runner.start(threaded, mini(37, 900 - threaded.tick))
		runner.finish()
	for tick: int in 900:
		plain.step()
	assert_int(threaded.state_hash()).is_equal(plain.state_hash())


func test_slow_frames_get_the_ticks_they_need() -> void:
	# A fast machine: two frames of ticks are plenty.
	assert_int(SimRunner.most_ticks(1, 1.0 / 60.0)).is_equal(2)
	assert_int(SimRunner.most_ticks(4, 1.0 / 60.0)).is_equal(8)
	# Twelve pictures a second at 4x need twenty ticks each.
	assert_int(SimRunner.most_ticks(4, 1.0 / 12.0)).is_greater_equal(20)
	assert_int(SimRunner.most_ticks(1, 1.0 / 12.0)).is_greater_equal(5)
	# A long stall is not made up for.
	assert_int(SimRunner.most_ticks(1, 30.0)).is_less(20)


func test_one_long_frame_does_not_buy_a_long_batch() -> void:
	var runner: SimRunner = SimRunner.new()
	for frame: int in SimRunner.FRAMES_ASKED:
		runner.pace_with(0.01)
	runner.pace_with(0.2)
	assert_int(runner.budget_usec()).is_equal(SimRunner.BUDGET_USEC)
	for frame: int in SimRunner.FRAMES_ASKED:
		runner.pace_with(0.05)
	assert_int(runner.budget_usec()).is_equal(SimRunner.budget_for(0.05))


func test_the_budget_follows_the_drawing() -> void:
	assert_int(SimRunner.budget_for(1.0 / 144.0)).is_equal(SimRunner.BUDGET_USEC)
	assert_int(SimRunner.budget_for(0.05)).is_greater(SimRunner.BUDGET_USEC)
	assert_int(SimRunner.budget_for(0.05)).is_less(50000)
	assert_int(SimRunner.budget_for(2.0)).is_equal(SimRunner.BUDGET_MOST_USEC)


func test_the_meter_tells_the_real_speed() -> void:
	var runner: SimRunner = SimRunner.new()
	assert_float(runner.measured_speed()).is_equal(0.0)
	for frame: int in 40:
		runner.measure(4, 1.0 / 60.0)
	assert_float(runner.measured_speed()).is_equal_approx(4.0, 0.05)
	runner.reset_meter()
	assert_float(runner.measured_speed()).is_equal(0.0)


func test_the_engine_does_not_cut_a_slow_frame_shorter_than_the_colony_makes_up_for() -> void:
	var steps: int = ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame")
	var rate: int = ProjectSettings.get_setting("physics/common/physics_ticks_per_second")
	assert_float(float(steps) / float(rate)).is_greater_equal(SimRunner.CATCH_UP)
