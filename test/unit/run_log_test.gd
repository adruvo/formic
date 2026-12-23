extends GdUnitTestSuite
## The curve of a run on the result board, and the fade of light that lies over the picture.


func test_a_run_is_written_down_and_drawn() -> void:
	var def: ScenarioDef = Scenarios.by_id("crumbs")
	var sim: ColonySim = ColonySim.new(def, def.solved_rules(), 4)
	var log: RunLog = RunLog.new()
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
		log.note(sim)
	log.note(sim, true)
	assert_int(log.goal).is_equal(def.goal_food)
	assert_float(log.seconds()).is_equal(sim.seconds())
	assert_float(log.top()).is_greater_equal(float(def.goal_food))
	assert_int(log.points.size()).is_between(4, int(sim.seconds() / RunLog.EVERY) + 3)
	var area: Rect2 = Rect2(10.0, 20.0, 300.0, 80.0)
	var line: PackedVector2Array = RunChart.curve(log, area, log.seconds(), log.top())
	assert_int(line.size()).is_equal(log.points.size())
	assert_float(line[-1].x).is_equal_approx(area.end.x, 0.01)
	for point: Vector2 in line:
		assert_bool(area.grow(0.01).has_point(point)).is_true()


func test_a_fight_counts_foes() -> void:
	assert_bool(RunLog.counts_foes(Scenarios.by_id("crumbs"))).is_false()
	var fight: ScenarioDef = ScenarioDef.new()
	fight.goal_kills = 4
	assert_bool(RunLog.counts_foes(fight)).is_true()
	assert_int(RunLog.goal_of(fight)).is_equal(4)


func test_weather_does_not_pump_at_high_speed() -> void:
	# A storm that comes every 40 seconds and lasts 8, as the picture shows it at every speed.
	var swing: Dictionary[int, float] = {}
	for speed: int in [1, 4, 16]:
		var fade: CalmFade = CalmFade.new(0.8)
		var low: float = 1.0
		var high: float = 0.0
		for frame: int in 60 * 60:
			var now: float = fmod(float(frame * speed) / 60.0, 40.0)
			var before: float = fade.value
			fade.update(1.0 if now < 8.0 else 0.0, 1.0 / 60.0, float(speed))
			assert_float(absf(fade.value - before)).is_less(0.8 / 60.0 + 0.001)
			if frame > 600:
				low = minf(low, fade.value)
				high = maxf(high, fade.value)
		swing[speed] = high - low
	assert_float(swing[1]).is_equal_approx(1.0, 0.01)
	assert_float(swing[4]).is_less(0.6)
	assert_float(swing[16]).is_less(0.06)
