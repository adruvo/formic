extends GdUnitTestSuite
## The note over the map: what it says (AntNotice), how it looks (AntNote) and where it lies
## (NotePlace), so that it never hides the ants it talks about.

const W: int = RuleSet.WORKER
const ROOM: Vector2 = Vector2(1200.0, 760.0)
const NOWHERE: Rect2 = Rect2(-900.0, -900.0, 1.0, 1.0)


func _sim(id: String, workers: String, ticks: int) -> ColonySim:
	var rules: RuleSet = RuleSet.new()
	rules.apply_list(RuleLists.program(W, workers), false)
	var sim: ColonySim = ColonySim.new(Scenarios.by_id(id), rules, 4)
	for tick: int in ticks:
		sim.step()
	return sim


func _crowd(middle: Vector2, reach: float) -> PackedVector2Array:
	var list: PackedVector2Array = PackedVector2Array()
	for index: int in 40:
		list.append(middle + Vector2.from_angle(float(index) * 2.4) * reach * float(index) / 40.0)
	return list


func test_idle_ants_are_put_into_words_and_cards() -> void:
	var sim: ColonySim = _sim(
		"homeward", "sees_food not_carrying grab / carrying at_nest drop", 300
	)
	var why: IdleReason = IdleReason.find(sim, 4)
	var notice: AntNotice = AntNotice.of_idle(why)
	assert_bool(notice.idle).is_true()
	assert_str(notice.title).contains(str(why.count))
	assert_int(notice.cards[0]).is_equal(Cards.C_NOT_CARRYING)
	assert_int(notice.seals[0]).is_equal(AntNotice.Seal.TRUE)
	assert_int(notice.seals[1]).is_equal(AntNotice.Seal.FALSE)
	assert_int(notice.cards.size()).is_equal(notice.seals.size())
	assert_int(notice.id).is_equal(AntNotice.of_idle(why).id)


func test_every_trouble_has_words_in_both_languages() -> void:
	var before: String = TranslationServer.get_locale()
	# What a title counts: ants, crumbs or foes, but a rule that is never asked has a number
	# and an empty larder has none.
	var numbers: Dictionary[int, String] = {
		RuleTrouble.Kind.HIDDEN: "5", RuleTrouble.Kind.LARDER: " "
	}
	for language: String in ["en", "sk"]:
		TranslationServer.set_locale(language)
		for kind: int in RuleTrouble.Kind.size():
			var trouble: RuleTrouble = RuleTrouble.new()
			trouble.kind = kind as RuleTrouble.Kind
			trouble.count = 27
			trouble.rule = 2
			trouble.below = 4
			trouble.goal = 60
			trouble.action = Cards.A_FOLLOW_A
			var notice: AntNotice = AntNotice.of_trouble(trouble)
			var number: String = numbers.get(kind, "27")
			assert_str(notice.title).contains(number).not_contains("TROUBLE")
			assert_str(notice.title).not_contains("{")
			assert_str(notice.words).contains("3").not_contains("TROUBLE").not_contains("{")
			assert_int(notice.cards[-1]).is_equal(Cards.A_FOLLOW_A)
	TranslationServer.set_locale(before)


## Waiting ants, then a rule that leads nowhere, and the bubble of an inspected ant alone.
func test_the_ants_say_one_thing_at_a_time() -> void:
	var voice: ColonyVoice = ColonyVoice.new()
	var sim: ColonySim = _sim("homeward", "sees_food not_carrying grab", 0)
	_live(voice, sim, 20.0)
	assert_bool(voice.told).is_true()
	assert_bool(voice.is_stuck()).is_true()
	assert_bool(voice.notice.idle).is_true()
	assert_object(voice.why).is_not_null()
	assert_object(voice.wrong).is_null()
	voice = ColonyVoice.new()
	sim = _sim("homeward", "go_home", 0)
	_live(voice, sim, 20.0)
	assert_bool(voice.told).is_false()
	assert_object(voice.why).is_null()
	assert_int(voice.wrong.kind).is_equal(RuleTrouble.Kind.HOME)
	assert_bool(voice.notice.idle).is_false()
	voice.advance(sim, 4, 0, 0.1, true)
	assert_object(voice.notice).is_null()
	voice.reset()
	voice.advance(sim, 4, -1, 0.1, true)
	assert_object(voice.notice).is_null()


func _live(voice: ColonyVoice, sim: ColonySim, seconds: float) -> void:
	for turn: int in int(seconds / 0.4):
		for tick: int in 24:
			sim.step()
		voice.look(sim, 4, sim.take_rule_hits(), 0.4)
		voice.advance(sim, 4, -1, 0.4, true)


func test_the_note_does_not_cover_what_it_talks_about() -> void:
	var size: Vector2 = Vector2(480.0, 230.0)
	var signs: Array[Rect2] = [Rect2(0.0, 0.0, 1200.0, 70.0), Rect2(0.0, 80.0, 620.0, 90.0)]
	for middle: Vector2 in [
		Vector2(200.0, 380.0), Vector2(1100.0, 700.0), Vector2(600.0, 90.0), Vector2(20.0, 740.0)
	]:
		var ants: PackedVector2Array = _crowd(middle, 90.0)
		var at: Vector2 = NotePlace.find(
			size, ROOM, middle, ants, PackedVector2Array(), signs, NOWHERE
		)
		var area: Rect2 = Rect2(at, size)
		assert_bool(Rect2(Vector2.ZERO, ROOM).encloses(area)).is_true()
		for ant: Vector2 in ants:
			assert_bool(area.has_point(ant)).is_false()
		for sign: Rect2 in signs:
			assert_bool(area.intersects(sign)).is_false()
		# Near enough to see what it belongs to.
		assert_float(NotePlace.gap(area, middle)).is_less(260.0)


func test_an_open_note_stays_where_it_is() -> void:
	var size: Vector2 = Vector2(400.0, 200.0)
	var none: Array[Rect2] = []
	var ants: PackedVector2Array = _crowd(Vector2(600.0, 400.0), 80.0)
	var first: Vector2 = NotePlace.find(
		size, ROOM, Vector2(600.0, 400.0), ants, PackedVector2Array(), none, NOWHERE
	)
	var moved: PackedVector2Array = _crowd(Vector2(630.0, 410.0), 80.0)
	var second: Vector2 = NotePlace.find(
		size,
		ROOM,
		Vector2(630.0, 410.0),
		moved,
		PackedVector2Array(),
		none,
		NOWHERE,
		Rect2(first, size)
	)
	assert_vector(second).is_equal(first)


func test_the_note_opens_and_closes() -> void:
	var note: AntNote = auto_free(AntNote.new())
	add_child(note)
	var sim: ColonySim = _sim(
		"homeward", "sees_food not_carrying grab / carrying at_nest drop", 300
	)
	note.tell(AntNotice.of_idle(IdleReason.find(sim, 4)))
	assert_bool(note.is_open()).is_true()
	assert_bool(note.looks_for_place()).is_true()
	note.move_to(Vector2(300.0, 200.0))
	note.follow(Vector2(200.0, 200.0), 20.0, 1.0)
	assert_bool(note.visible).is_true()
	assert_bool(note.looks_for_place()).is_true()
	assert_vector(note.position).is_equal(Vector2(300.0, 200.0))
	assert_vector(note.rest_area().size).is_equal(note.size)
	note.tell(null)
	note.follow(Vector2(200.0, 200.0), 20.0, 1.0)
	assert_bool(note.visible).is_false()
	assert_bool(note.rest_area().has_area()).is_false()
