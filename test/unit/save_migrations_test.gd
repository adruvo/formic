extends GdUnitTestSuite


func test_defaults_are_current_version() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_bool(SaveMigrations.can_migrate(data)).is_true()
	assert_int(SaveProfile.best_score(data)).is_equal(0)


func test_version_of_handles_json_numbers_and_garbage() -> void:
	assert_int(SaveMigrations.version_of({"version": 2.0})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2})).is_equal(2)
	assert_int(SaveMigrations.version_of({"version": 2.5})).is_equal(0)
	assert_int(SaveMigrations.version_of({"version": "3"})).is_equal(0)
	assert_int(SaveMigrations.version_of({})).is_equal(0)


func test_v1_migrates_through_every_step() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1.0, "score": 42.0})
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(SaveProfile.best_score(data)).is_equal(42)
	assert_int(SaveProfile.runs(data)).is_equal(1)
	assert_int(SaveProfile.pickups(data)).is_equal(0)
	assert_bool(data.has("score")).is_false()
	assert_bool(data.has("unlocked")).is_true()


func test_v1_with_zero_score_has_no_runs() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "score": 0})
	assert_int(SaveProfile.runs(data)).is_equal(0)


func test_v2_migrates() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 2, "best_score": 17, "runs": 5})
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(SaveProfile.best_score(data)).is_equal(17)
	assert_int(SaveProfile.runs(data)).is_equal(5)


func test_current_version_is_kept_and_missing_keys_filled() -> void:
	var source: Dictionary = {"version": 3, "profile": {"best_score": 9}, "extra": "kept"}
	var data: Dictionary = SaveMigrations.migrate(source)
	assert_int(SaveProfile.best_score(data)).is_equal(9)
	assert_int(SaveProfile.runs(data)).is_equal(0)
	assert_str(str(data["extra"])).is_equal("kept")
	assert_bool(data.has("daily")).is_true()
	assert_bool(source.has("daily")).is_false()


func test_unknown_versions_are_rejected() -> void:
	assert_dict(SaveMigrations.migrate({"version": 99})).is_empty()
	assert_dict(SaveMigrations.migrate({"version": 0})).is_empty()
	assert_dict(SaveMigrations.migrate({"score": 5})).is_empty()
	assert_bool(SaveMigrations.can_migrate({"version": 99})).is_false()


func test_wrong_value_types_do_not_crash() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 1, "score": "many"})
	assert_int(SaveProfile.best_score(data)).is_equal(0)


func test_profile_record_run() -> void:
	var data: Dictionary = SaveMigrations.defaults()
	assert_bool(SaveProfile.record_run(data, 5, 5)).is_true()
	assert_bool(SaveProfile.record_run(data, 3, 3)).is_false()
	assert_bool(SaveProfile.record_run(data, 5, -2)).is_false()
	assert_int(SaveProfile.best_score(data)).is_equal(5)
	assert_int(SaveProfile.runs(data)).is_equal(3)
	assert_int(SaveProfile.pickups(data)).is_equal(8)


func test_profile_reads_from_broken_data() -> void:
	assert_int(SaveProfile.best_score({})).is_equal(0)
	assert_int(SaveProfile.best_score({"profile": "nope"})).is_equal(0)
	assert_int(SaveProfile.runs({"profile": {"runs": "x"}})).is_equal(0)
	var data: Dictionary = {}
	SaveProfile.record_run(data, 2, 2)
	assert_int(SaveProfile.best_score(data)).is_equal(2)


func test_v3_gains_an_empty_colony() -> void:
	var data: Dictionary = SaveMigrations.migrate({"version": 3, "profile": {"best_score": 9}})
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(ColonyProgress.total_stars(data)).is_equal(0)
	assert_str(ColonyProgress.skin(data)).is_equal("")
	assert_int(SaveProfile.best_score(data)).is_equal(9)


func test_v4_gains_leaves_and_keeps_its_stars() -> void:
	var colony: Dictionary = {"stars": {"crumbs": 3}, "last": "crumbs"}
	var data: Dictionary = SaveMigrations.migrate({"version": 4, "colony": colony})
	assert_int(SaveMigrations.version_of(data)).is_equal(SaveMigrations.CURRENT_VERSION)
	assert_int(ColonyProgress.total_stars(data)).is_equal(3)
	assert_int(ColonyProgress.total_leaves(data)).is_equal(0)
	assert_int(ColonyProgress.best_losses(data, "crumbs")).is_equal(-1)
	assert_bool(ColonyProgress.is_finished(data)).is_false()
	# A broken section does not stop the upgrade.
	assert_dict(SaveMigrations.migrate({"version": 4, "colony": 3})).is_not_empty()


func test_v5_learns_what_the_queen_has_said() -> void:
	# Two chapters are done: she speaks about the second one, not about both.
	var stars: Dictionary = {"crumbs": 3, "order": 2, "breadcrumbs": 1}
	var data: Dictionary = SaveMigrations.migrate({"version": 5, "colony": {"stars": stars}})
	assert_int(SaveMigrations.version_of(data)).is_equal(6)
	assert_int(ColonyProgress.told(data)).is_equal(1)
	assert_int(ColonyProgress.chapters_done(data)).is_equal(2)
	assert_int(ColonyProgress.total_stars(data)).is_equal(6)
	# Who has finished everything is not told anything a second time.
	for id: String in SaveMigrations.V6_CHAPTER_ENDS:
		stars[id] = 1
	data = SaveMigrations.migrate({"version": 5, "colony": {"stars": stars}})
	assert_int(ColonyProgress.told(data)).is_equal(Scenarios.CHAPTERS)
	ColonyProgress.set_told(data, 3)
	assert_int(ColonyProgress.told(data)).is_equal(3)
	assert_dict(SaveMigrations.migrate({"version": 5, "colony": 3})).is_not_empty()
