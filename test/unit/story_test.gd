extends GdUnitTestSuite
## The thread through the campaign: every place has a reason and an answer in both languages,
## short enough to be read while the ants already run.

const LONGEST: int = 170


func test_every_scenario_has_words_before_and_after() -> void:
	for def: ScenarioDef in Scenarios.all():
		_check(Story.before(def))
		_check(Story.after_win(def))
	assert_object(Story.before(Scenarios.sandbox())).is_null()
	assert_object(Story.after_win(Scenarios.sandbox())).is_null()


func test_the_queen_speaks_after_every_chapter() -> void:
	for chapter: int in Scenarios.CHAPTERS:
		var line: StoryLine = Story.chapter_done(chapter)
		_check(line)
		assert_int(line.who).is_equal(StoryLine.Who.QUEEN)


func test_a_loss_is_not_met_with_the_same_words_twice() -> void:
	for reason: ColonySim.LoseReason in [
		ColonySim.LoseReason.TIME, ColonySim.LoseReason.LOSSES, ColonySim.LoseReason.EXTINCT
	]:
		for attempt: int in 7:
			_check(Story.after_loss(reason, attempt))
	var first: StoryLine = Story.after_loss(ColonySim.LoseReason.TIME, 0)
	var second: StoryLine = Story.after_loss(ColonySim.LoseReason.TIME, 1)
	assert_str(first.key).is_not_equal(second.key)


func test_the_ending_has_an_answer_for_every_last_card() -> void:
	for line: StoryLine in Story.ending():
		_check(line)
	var heard: Array[String] = []
	for card: int in Story.last_cards():
		var line: StoryLine = Story.farewell(card)
		_check(line)
		assert_array(heard).not_contains([line.key])
		heard.append(line.key)
	assert_int(heard.size()).is_equal(3)


func test_the_last_card_can_be_pressed_like_any_button() -> void:
	var made: LastCard = auto_free(LastCard.new(Cards.A_WANDER))
	assert_int(made.card).is_equal(Cards.A_WANDER)
	assert_int(made.focus_mode).is_equal(Control.FOCUS_ALL)
	assert_float(made.custom_minimum_size.x).is_greater(60.0)


func test_only_the_red_queen_answers_the_last_win() -> void:
	var line: StoryLine = Story.after_win(Scenarios.by_id("queen"))
	assert_int(line.who).is_equal(StoryLine.Who.RED_QUEEN)
	assert_str(line.name_key()).is_equal("STORY_RED_QUEEN")


func _check(line: StoryLine) -> void:
	assert_object(line).is_not_null()
	assert_object(line.portrait()).is_not_null()
	for language: String in ["en", "sk"]:
		var words: Translation = TranslationServer.get_translation_object(language)
		var text: String = words.get_message(line.key)
		assert_str(text).override_failure_message("%s in %s" % [line.key, language]).is_not_empty()
		assert_str(text).is_not_equal(line.key)
		assert_int(text.length()).is_less_equal(LONGEST)
