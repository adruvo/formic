extends GdUnitTestSuite
## ColonyProgress, GameSession, ScenarioScore, ScenarioDef, Scenarios and small data helpers.


func _fresh() -> Dictionary:
	return SaveMigrations.defaults()


func test_fresh_save_has_nothing() -> void:
	var data: Dictionary = _fresh()
	assert_int(ColonyProgress.total_stars(data)).is_equal(0)
	assert_int(ColonyProgress.jelly(data)).is_equal(0)
	assert_int(ColonyProgress.stars(data, "crumbs")).is_equal(0)
	assert_int(ColonyProgress.best_cards(data, "crumbs")).is_equal(0)
	assert_int(ColonyProgress.best_time(data, "crumbs")).is_equal(0)
	assert_str(ColonyProgress.skin(data)).is_equal("")
	assert_str(ColonyProgress.last_played(data)).is_equal("")
	assert_int(ColonyProgress.bought(data).size()).is_equal(0)
	assert_int(ColonyProgress.next_index(data, Scenarios.ids())).is_equal(0)


func test_garbage_in_the_save_reads_as_empty() -> void:
	for data: Dictionary in [{}, {"colony": "x"}, {"colony": {"stars": 4, "bought": "a"}}]:
		assert_int(ColonyProgress.total_stars(data)).is_equal(0)
		assert_int(ColonyProgress.bought(data).size()).is_equal(0)
		assert_str(ColonyProgress.skin(data)).is_equal("")
	var odd: Dictionary = {"colony": {"skin": 5, "last": 5, "stars": {"crumbs": "3"}}}
	assert_str(ColonyProgress.skin(odd)).is_equal("")
	assert_str(ColonyProgress.last_played(odd)).is_equal("")
	assert_int(ColonyProgress.stars(odd, "crumbs")).is_equal(0)


func test_record_win_keeps_the_best_and_pays_only_new_stars() -> void:
	var data: Dictionary = _fresh()
	assert_int(ColonyProgress.record_win(data, "crumbs", 2, 12, 80)).is_equal(2)
	assert_int(ColonyProgress.record_win(data, "crumbs", 1, 9, 95)).is_equal(0)
	assert_int(ColonyProgress.record_win(data, "crumbs", 3, 10, 40)).is_equal(1)
	assert_int(ColonyProgress.stars(data, "crumbs")).is_equal(3)
	assert_int(ColonyProgress.best_cards(data, "crumbs")).is_equal(9)
	assert_int(ColonyProgress.best_time(data, "crumbs")).is_equal(40)
	assert_int(ColonyProgress.total_stars(data)).is_equal(3)
	assert_int(ColonyProgress.jelly(data)).is_equal(3)


func test_scenarios_open_one_after_another() -> void:
	var data: Dictionary = _fresh()
	var ids: PackedStringArray = Scenarios.ids()
	assert_bool(ColonyProgress.is_open(data, 0, ids)).is_true()
	assert_bool(ColonyProgress.is_open(data, 1, ids)).is_false()
	assert_bool(ColonyProgress.is_open(data, 99, ids)).is_false()
	ColonyProgress.record_win(data, ids[0], 1, 9, 50)
	assert_bool(ColonyProgress.is_open(data, 1, ids)).is_true()
	assert_bool(ColonyProgress.is_open(data, 2, ids)).is_false()
	assert_int(ColonyProgress.next_index(data, ids)).is_equal(1)
	# A scenario won before an update put new ones in front of it stays open.
	ColonyProgress.record_win(data, ids[6], 1, 9, 50)
	assert_bool(ColonyProgress.is_open(data, 6, ids)).is_true()
	assert_bool(ColonyProgress.is_open(data, 5, ids)).is_false()
	for id: String in ids:
		ColonyProgress.record_win(data, id, 1, 9, 50)
	assert_int(ColonyProgress.next_index(data, ids)).is_equal(ids.size())


func test_hatchery_spends_jelly_once() -> void:
	var data: Dictionary = _fresh()
	assert_bool(ColonyProgress.can_buy(data, "skin_moss")).is_false()
	assert_bool(ColonyProgress.buy(data, "skin_moss")).is_false()
	ColonyProgress.record_win(data, "crumbs", 3, 9, 20)
	assert_bool(ColonyProgress.can_buy(data, "sandbox")).is_false()
	assert_bool(ColonyProgress.can_buy(data, "no_such_item")).is_false()
	assert_bool(ColonyProgress.buy(data, "no_such_item")).is_false()
	assert_bool(ColonyProgress.buy(data, "skin_moss")).is_true()
	assert_bool(ColonyProgress.owns(data, "skin_moss")).is_true()
	assert_int(ColonyProgress.jelly(data)).is_equal(1)
	assert_bool(ColonyProgress.buy(data, "skin_moss")).is_false()
	assert_bool(ColonyProgress.buy(data, "skin_ember")).is_false()
	assert_int(ColonyProgress.jelly(data)).is_equal(1)
	assert_int(ColonyProgress.total_stars(data)).is_equal(3)


func test_skin_must_be_owned() -> void:
	var data: Dictionary = _fresh()
	assert_bool(ColonyProgress.set_skin(data, "skin_frost")).is_false()
	assert_bool(ColonyProgress.set_skin(data, "sandbox")).is_false()
	ColonyProgress.record_win(data, "crumbs", 3, 9, 20)
	ColonyProgress.buy(data, "skin_frost")
	assert_bool(ColonyProgress.set_skin(data, "skin_frost")).is_true()
	assert_str(ColonyProgress.skin(data)).is_equal("skin_frost")
	assert_bool(ColonyProgress.set_skin(data, "")).is_true()
	assert_str(ColonyProgress.skin(data)).is_equal("")
	assert_bool(Palette.skin("skin_frost") != Palette.skin("")).is_true()
	assert_bool(Palette.skin("nope") == Palette.ANT).is_true()
	for item: String in ColonyProgress.SHOP:
		assert_int(ColonyProgress.SHOP[item]).is_greater(0)


func test_programs_survive_the_save_file() -> void:
	var data: Dictionary = _fresh()
	var def: ScenarioDef = Scenarios.by_id("road")
	assert_bool(ColonyProgress.has_saved_rules(data, "road")).is_false()
	assert_bool(ColonyProgress.load_rules(data, def).equals(def.starting_rules())).is_true()
	ColonyProgress.save_rules(data, "road", def.solved_rules())
	assert_str(ColonyProgress.last_played(data)).is_equal("road")
	var text: String = JSON.stringify(data)
	var back: Dictionary = JSON.parse_string(text)
	assert_bool(ColonyProgress.has_saved_rules(back, "road")).is_true()
	assert_bool(ColonyProgress.load_rules(back, def).equals(def.solved_rules())).is_true()
	back["colony"]["rules"]["road"] = "broken"
	assert_bool(ColonyProgress.load_rules(back, def).equals(def.starting_rules())).is_true()


func test_progress_round_trips_through_the_save_store() -> void:
	var path: String = create_temp_dir("colony_progress").path_join("save.json")
	var store: SaveStore = SaveStore.new(path)
	var data: Dictionary = store.load_data()
	ColonyProgress.record_win(data, "crumbs", 3, 9, 20)
	ColonyProgress.buy(data, "skin_ember")
	ColonyProgress.set_skin(data, "skin_ember")
	store.save_data(data)
	var loaded: Dictionary = SaveStore.new(path).load_data()
	assert_int(ColonyProgress.stars(loaded, "crumbs")).is_equal(3)
	assert_int(ColonyProgress.jelly(loaded)).is_equal(1)
	assert_str(ColonyProgress.skin(loaded)).is_equal("skin_ember")


func test_game_session_walks_the_scenario_list() -> void:
	GameSession.select("crumbs")
	assert_str(GameSession.current().id).is_equal("crumbs")
	assert_str(GameSession.next().id).is_equal("homeward")
	GameSession.select("queen")
	assert_object(GameSession.next()).is_null()
	GameSession.select(Scenarios.SANDBOX_ID)
	assert_bool(GameSession.current().is_sandbox).is_true()
	assert_object(GameSession.next()).is_null()
	GameSession.select("no_such")
	assert_str(GameSession.current().id).is_equal("crumbs")
	GameSession.scenario_id = "broken"
	assert_str(GameSession.current().id).is_equal("crumbs")
	GameSession.select("crumbs")


func test_score_gives_one_star_per_goal() -> void:
	var def: ScenarioDef = Scenarios.by_id("crumbs")
	assert_int(ScenarioScore.stars(def, false, 1.0, 1)).is_equal(0)
	assert_int(ScenarioScore.stars(def, true, 999.0, 99)).is_equal(1)
	assert_int(ScenarioScore.stars(def, true, float(def.par_time), 99)).is_equal(2)
	assert_int(ScenarioScore.stars(def, true, 999.0, def.par_cards)).is_equal(2)
	assert_int(ScenarioScore.stars(def, true, 1.0, 1)).is_equal(ScenarioScore.MAX_STARS)
	assert_bool(ScenarioScore.time_star(def, float(def.par_time) + 0.1)).is_false()
	assert_bool(ScenarioScore.cards_star(def, def.par_cards + 1)).is_false()
	assert_str(ScenarioScore.board_name(def)).is_equal("fewest_cards_crumbs")
	assert_int(ScenarioScore.board_score(9)).is_greater(ScenarioScore.board_score(10))
	assert_int(ScenarioScore.board_score(5000)).is_equal(0)
	assert_int(ScenarioScore.cards_from_board_score(ScenarioScore.board_score(12))).is_equal(12)


func test_scenario_list_is_a_tutorial_arc() -> void:
	var list: Array[ScenarioDef] = Scenarios.all()
	assert_int(list.size()).is_equal(28)
	var known: Dictionary[int, bool] = {}
	for index: int in list.size():
		var def: ScenarioDef = list[index]
		assert_int(def.index).is_equal(index)
		assert_str(def.title_key).is_equal("SCENARIO_" + def.id.to_upper())
		assert_object(Scenarios.by_id(def.id)).is_not_null()
		assert_array(Biome.ids()).contains([def.biome])
		assert_str(def.hint_key()).is_equal("TUTOR_" + def.id.to_upper())
		if not def.goal_hold:
			assert_int(def.par_time).is_less(def.time_limit)
		for card: int in def.unlocks:
			assert_bool(known.has(card)).is_false()
			known[card] = true
			assert_bool(Cards.is_valid(card)).is_true()
		for card: int in def.cards:
			assert_bool(Cards.is_valid(card)).is_true()
		var solved: RuleSet = def.solved_rules()
		assert_int(solved.card_count()).is_less_equal(def.par_cards)
		assert_bool(solved.equals(def.starting_rules())).is_false()
		for slot: int in RuleSet.SIZE:
			var card: int = solved.data[slot]
			if card != Cards.NONE and solved.locked[slot] == 0:
				assert_bool(def.cards.has(card)).is_true()
	(
		assert_int(list[0].solved_rules().card_count() - list[0].starting_rules().card_count())
		. is_equal(1)
	)
	assert_int(known.size()).is_greater_equal(12)
	assert_object(Scenarios.by_id("nope")).is_null()
	list.clear()
	assert_int(Scenarios.all().size()).is_equal(28)


func test_sandbox_and_menu_colony() -> void:
	var sandbox: ScenarioDef = Scenarios.sandbox()
	assert_bool(sandbox.is_sandbox).is_true()
	assert_int(sandbox.goal_food).is_equal(0)
	assert_int(sandbox.time_limit).is_equal(0)
	assert_int(sandbox.max_ants).is_greater_equal(2000)
	assert_int(sandbox.cards.size()).is_greater_equal(14)
	assert_object(Scenarios.by_id(Scenarios.SANDBOX_ID)).is_not_null()
	var menu: ScenarioDef = Scenarios.menu_colony()
	assert_str(menu.id).is_equal(Scenarios.MENU_ID)
	assert_int(menu.starting_rules().card_count()).is_greater(3)


func test_scenario_texts_exist_in_both_languages() -> void:
	var defs: Array[ScenarioDef] = Scenarios.all()
	defs.append(Scenarios.sandbox())
	for locale: String in ["en", "sk"]:
		var translation: Translation = TranslationServer.get_translation_object(locale)
		for def: ScenarioDef in defs:
			assert_str(String(translation.get_message(def.title_key))).is_not_empty()
			assert_str(String(translation.get_message(def.brief_key))).is_not_empty()
			if not def.is_sandbox:
				var tutor: String = "TUTOR_" + def.id.to_upper()
				assert_str(String(translation.get_message(tutor))).is_not_empty()
				# The numbers in the brief are the numbers of the goal.
				var brief: String = translation.get_message(def.brief_key)
				assert_str(brief).contains("{time}" if def.goal_hold else "{goal}")
				assert_str(brief.format(def.brief_values())).not_contains("{")
				if def.max_deaths > 0:
					assert_str(brief).contains("{losses}")
				if def.card_limit > 0:
					assert_str(brief).contains("{cards}")
		for item: String in ColonyProgress.SHOP:
			assert_str(String(translation.get_message("SHOP_" + item.to_upper()))).is_not_empty()


func test_platform_writes_are_blocked_on_the_shared_test_app() -> void:
	assert_bool(GameConfig.may_write_platform("null")).is_true()
	var ours: bool = GameConfig.STEAM_APP_ID != GameConfig.STEAM_TEST_APP_ID
	assert_bool(GameConfig.may_write_platform("steam")).is_equal(ours)
	assert_str(GameConfig.GAME_ID).is_equal("formic")


func test_leaf_is_for_careful_wins() -> void:
	var calm: ScenarioDef = Scenarios.by_id("crumbs")
	var wild: ScenarioDef = Scenarios.by_id("alarm")
	assert_bool(ScenarioScore.offers_leaf(calm)).is_false()
	assert_bool(ScenarioScore.leaf(calm, true, 0)).is_false()
	assert_bool(ScenarioScore.offers_leaf(wild)).is_true()
	assert_bool(ScenarioScore.leaf(wild, true, wild.par_losses)).is_true()
	assert_bool(ScenarioScore.leaf(wild, true, wild.par_losses + 1)).is_false()
	assert_bool(ScenarioScore.leaf(wild, false, 0)).is_false()


func test_leaf_pays_once_and_the_fewest_losses_stay() -> void:
	var data: Dictionary = _fresh()
	assert_int(ColonyProgress.best_losses(data, "alarm")).is_equal(-1)
	assert_int(ColonyProgress.record_win(data, "alarm", 1, 20, 90, 12, false)).is_equal(1)
	assert_int(ColonyProgress.record_win(data, "alarm", 1, 20, 90, 3, true)).is_equal(1)
	assert_int(ColonyProgress.record_win(data, "alarm", 1, 20, 90, 7, true)).is_equal(0)
	assert_int(ColonyProgress.best_losses(data, "alarm")).is_equal(3)
	assert_array(ColonyProgress.bests(data, "alarm")).is_equal([90, 20, 3])
	assert_bool(ColonyProgress.has_leaf(data, "alarm")).is_true()
	assert_int(ColonyProgress.total_leaves(data)).is_equal(1)
	assert_int(ColonyProgress.jelly(data)).is_equal(2)
	assert_bool(ColonyProgress.is_finished(data)).is_false()
	ColonyProgress.set_finished(data)
	assert_bool(ColonyProgress.is_finished(data)).is_true()


func test_chapters_hold_the_whole_campaign() -> void:
	var total: int = 0
	for chapter: int in Scenarios.CHAPTERS:
		var list: Array[ScenarioDef] = Scenarios.of_chapter(chapter)
		assert_int(list.size()).is_between(3, 5)
		total += list.size()
	assert_int(total).is_equal(Scenarios.all().size())
	assert_int(CampaignEarly.crumbs().goal_food).is_equal(Scenarios.all()[0].goal_food)
	assert_bool(CampaignMiddle.storm().hunger).is_false()
	assert_bool(CampaignLate.queen().goal_hill).is_true()


## Copying the program of the first hour does not carry a player through the later chapters.
func test_later_boards_start_empty() -> void:
	for def: ScenarioDef in Scenarios.all():
		if def.index >= 7 and def.chapter < 3 or def.chapter >= 3:
			var given: int = def.starting_rules().card_count()
			assert_int(given).override_failure_message(def.id).is_less_equal(6)
