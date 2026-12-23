extends GdUnitTestSuite
## The card board in the real game scene: how much of it a beginner sees, what it says
## about each rule, and moving cards by click and by finger.

const GAME: String = "res://src/game/game.tscn"
const W: int = RuleSet.WORKER
const A: int = RuleSet.SLOT_CONDITION_A
const B: int = RuleSet.SLOT_CONDITION_B
const ACTION: int = RuleSet.SLOT_ACTION

var _dir: String


func before() -> void:
	_dir = create_temp_dir("rules_board")


func before_test() -> void:
	Settings.use_path(_dir.path_join("settings.cfg"))
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	var save_path: String = _dir.path_join("save.json")
	for path: String in [save_path, save_path + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Save.use_path(save_path)


func after_test() -> void:
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)
	InputHints.pointing = false
	get_tree().paused = false


func after() -> void:
	Settings.set_reduced_motion(false)
	GameSession.select("crumbs")


func _start(id: String) -> GdUnitSceneRunner:
	GameSession.select(id)
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	return runner


func _panel(runner: GdUnitSceneRunner) -> RulesPanel:
	return runner.scene().call("panel")


func _row(runner: GdUnitSceneRunner, rule: int) -> RuleRow:
	return runner.find_child("Rule%d" % rule)


func _screen_point(control: Control) -> Vector2:
	return control.get_viewport().get_screen_transform() * control.get_global_rect().get_center()


func _touch(at: Vector2, pressed: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_the_first_boards_show_only_what_they_need() -> void:
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var panel: RulesPanel = _panel(runner)
	assert_bool(_row(runner, 3).visible).is_true()
	assert_bool(_row(runner, 4).visible).is_false()
	assert_bool(panel.slot_tile(0, RuleSet.SLOT_MARKER).visible).is_false()
	assert_bool(panel.up_button(1).disabled).is_true()
	assert_bool((runner.find_child("Share") as Button).visible).is_false()
	runner = await _start("alarm")
	panel = _panel(runner)
	assert_bool(_row(runner, 5).visible).is_true()
	assert_bool(panel.slot_tile(0, RuleSet.SLOT_MARKER).visible).is_true()
	assert_bool((runner.find_child("Share") as Button).visible).is_true()


func test_a_rule_below_an_always_rule_says_never() -> void:
	var runner: GdUnitSceneRunner = await _start("homeward")
	var panel: RulesPanel = _panel(runner)
	assert_bool(_row(runner, 3).is_never()).is_false()
	assert_bool(panel.place_card(W, 2, ACTION, Cards.A_GO_HOME)).is_true()
	assert_bool(panel.slot_tile(2, A).always).is_true()
	assert_bool(_row(runner, 3).is_never()).is_true()
	assert_bool(panel.place_card(W, 2, A, Cards.C_CARRYING)).is_true()
	assert_bool(panel.slot_tile(2, A).always).is_false()
	assert_bool(_row(runner, 3).is_never()).is_false()


func test_a_click_lifts_a_card_and_moves_it() -> void:
	var runner: GdUnitSceneRunner = await _start("homeward")
	var panel: RulesPanel = _panel(runner)
	panel.place_card(W, 2, A, Cards.C_CARRYING)
	var from: CardTile = panel.slot_tile(2, A)
	var to: CardTile = panel.slot_tile(2, B)
	from.activated.emit(from)
	assert_int(panel.held_card).is_equal(Cards.C_CARRYING)
	assert_int(panel.rules.card_at(W, 2, A)).is_equal(Cards.C_CARRYING)
	to.activated.emit(to)
	assert_int(panel.held_card).is_equal(Cards.NONE)
	assert_int(panel.rules.card_at(W, 2, A)).is_equal(Cards.NONE)
	assert_int(panel.rules.card_at(W, 2, B)).is_equal(Cards.C_CARRYING)
	# The same slot twice takes the card off the board.
	to.activated.emit(to)
	to.activated.emit(to)
	assert_int(panel.rules.card_at(W, 2, B)).is_equal(Cards.NONE)
	assert_int(panel.held_card).is_equal(Cards.NONE)


func test_a_finger_drags_a_card_into_a_rule() -> void:
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var panel: RulesPanel = _panel(runner)
	var from: Vector2 = _screen_point(panel.tray_tile(Cards.A_WANDER))
	var to: Vector2 = _screen_point(panel.slot_tile(3, ACTION))
	_touch(from, true)
	await runner.simulate_frames(1)
	var at: Vector2 = from
	for step: int in 12:
		var next: Vector2 = from.lerp(to, float(step + 1) / 12.0)
		var drag: InputEventScreenDrag = InputEventScreenDrag.new()
		drag.position = next
		drag.relative = next - at
		at = next
		Input.parse_input_event(drag)
		Input.flush_buffered_events()
		await runner.simulate_frames(1)
	_touch(to, false)
	await runner.simulate_frames(2)
	assert_int(panel.rules.card_at(W, 3, ACTION)).is_equal(Cards.A_WANDER)
	assert_int(panel.held_card).is_equal(Cards.NONE)


func test_a_loss_names_the_next_step_beside_the_board() -> void:
	var runner: GdUnitSceneRunner = await _start("homeward")
	var sim: ColonySim = runner.scene().call("resting_sim")
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
	await runner.simulate_frames(6)
	var result: ResultOverlay = runner.scene().call("result")
	assert_bool(result.won).is_false()
	assert_str(result.diagnosis).is_not_empty()
	assert_str(result.next_step).is_not_empty()
	var dialog: Control = result.first_button().get_parent().get_parent()
	var board: Rect2 = _panel(runner).get_global_rect()
	assert_bool(dialog.get_global_rect().intersects(board)).is_false()
	# The shelf stays free as well: the missing card can be dragged over at once.
	(
		assert_bool(dialog.get_global_rect().intersects(_panel(runner).shelf.get_global_rect()))
		. is_false()
	)


func test_a_win_names_the_next_goal() -> void:
	var result: ResultOverlay = auto_free(ResultOverlay.new())
	result.def = Scenarios.by_id("scent")
	result.won = true
	result.stars = 3
	result.seconds = 10
	result.cards = result.def.par_cards
	add_child(result)
	await await_idle_frame()
	var goal: Label = result.find_child("NextGoal", true, false)
	var lean: int = result.def.lean_rules().card_count()
	assert_int(lean).is_less(result.def.par_cards)
	assert_str(goal.text).is_equal(tr("RESULT_GOAL_LEAN").format({"cards": lean}))


func test_spotlight_waits_for_the_first_ant() -> void:
	var light: RuleSpotlight = RuleSpotlight.new()
	light.changed(W, 2)
	for second: int in 8:
		light.advance(1.0)
	assert_bool(light.is_on()).is_true()
	light.ants = 3
	light.advance(1.0)
	assert_bool(light.is_on()).is_true()
	light.advance(RuleSpotlight.CHANGED_SECONDS)
	assert_bool(light.is_on()).is_false()
	# Nobody ever follows it: it gives up.
	light.changed(W, 1)
	light.advance(RuleSpotlight.WAIT_SECONDS + 1.0)
	assert_bool(light.is_on()).is_false()
	# A pointer on a rule keeps it on until it leaves.
	light.hovered(W, 0)
	light.advance(100.0)
	assert_bool(light.is_on()).is_true()
	assert_float(light.strength).is_equal(1.0)
	light.hovered(W, -1)
	light.advance(1.0)
	assert_int(light.rule).is_equal(-1)


func test_a_rule_dragged_by_its_number_changes_the_order() -> void:
	var runner: GdUnitSceneRunner = await _start("storm")
	var panel: RulesPanel = _panel(runner)
	panel.place_card(W, 0, ACTION, Cards.A_WANDER)
	panel.place_card(W, 1, ACTION, Cards.A_GRAB)
	panel.place_card(W, 2, ACTION, Cards.A_DROP)
	var data: Variant = _row(runner, 2).grip(Vector2(10.0, 20.0))
	assert_bool(_row(runner, 0)._can_drop_data(Vector2.ZERO, data)).is_true()
	_row(runner, 0)._drop_data(Vector2.ZERO, data)
	assert_int(panel.rules.card_at(W, 0, ACTION)).is_equal(Cards.A_DROP)
	assert_int(panel.rules.card_at(W, 1, ACTION)).is_equal(Cards.A_WANDER)
	assert_int(panel.rules.card_at(W, 2, ACTION)).is_equal(Cards.A_GRAB)
	assert_bool(panel.can_move_rule(0, 9)).is_false()
	assert_bool(panel.can_move_rule(1, 1)).is_false()


func test_an_empty_board_offers_the_last_one() -> void:
	ColonyProgress.save_rules(Save.data, "island", Scenarios.by_id("crumbs").solved_rules())
	ColonyProgress.save_rules(Save.data, "bridge", Scenarios.by_id("road").solved_rules())
	var runner: GdUnitSceneRunner = await _start("storm")
	var button: Button = runner.find_child("LastBoard")
	assert_bool(button.visible).is_true()
	button.pressed.emit()
	await runner.simulate_frames(2)
	assert_bool(button.visible).is_false()
	assert_int(_panel(runner).rules.card_count()).is_equal(
		Scenarios.by_id("road").solved_rules().card_count()
	)


func test_a_long_shelf_shows_every_card_at_once() -> void:
	var runner: GdUnitSceneRunner = await _start("sandbox")
	var panel: RulesPanel = _panel(runner)
	assert_int(panel.shelf.tiles.size()).is_equal(Cards.all_ids().size())
	await runner.simulate_frames(3)
	var room: Rect2 = panel.shelf.get_global_rect().grow(1.0)
	for card: int in Cards.all_ids():
		assert_bool(panel.tray_tile(card).is_visible_in_tree()).is_true()
		assert_bool(room.encloses(panel.tray_tile(card).get_global_rect())).is_true()
	# Conditions stand above what to do.
	var when: float = panel.tray_tile(Cards.C_CARRYING).global_position.y
	assert_float(when).is_less(panel.tray_tile(Cards.A_DIG).global_position.y)


func test_a_phone_keeps_the_cards_in_a_drawer() -> void:
	Mobile.pretend_phone(true)
	var runner: GdUnitSceneRunner = await _start("pits")
	var panel: RulesPanel = _panel(runner)
	await runner.simulate_frames(3)
	panel.shelf.set_open(false)
	assert_bool(panel.shelf.is_open).is_false()
	assert_bool((runner.find_child("Drawer") as Button).visible).is_true()
	panel.slot_tile(5, ACTION).activated.emit(panel.slot_tile(5, ACTION))
	assert_bool(panel.shelf.is_open).is_true()
	# The sign with the losses stands beside the leaf with the goal, also when its words grow.
	var leaf: Control = runner.find_child("Goal")
	var losses: Control = runner.find_child("Status")
	losses.custom_minimum_size.x = losses.size.x + 40.0
	await runner.simulate_frames(3)
	assert_bool(losses.is_visible_in_tree()).is_true()
	assert_bool(losses.get_global_rect().intersects(leaf.get_global_rect())).is_false()
	Mobile.pretend_phone(false)


func test_everything_fits_the_screen_at_every_interface_size() -> void:
	for zoom: float in [0.8, 1.0, 1.5]:
		Settings.set_ui_scale(zoom)
		var runner: GdUnitSceneRunner = await _start("queen")
		await runner.simulate_frames(3)
		var screen: Rect2 = Rect2(
			Vector2.ZERO, runner.scene().get_viewport().get_visible_rect().size
		)
		for name_of: String in ["Restart", "Strip", "Shelf", "Rule5", "Speed0"]:
			var control: Control = runner.find_child(name_of)
			assert_bool(screen.grow(1.0).encloses(control.get_global_rect())).is_true()
	Settings.set_ui_scale(1.0)


## With every card out the shelf runs under the whole screen in two rows, so the map keeps two
## thirds of the width and more than two thirds of the height.
func test_the_map_stays_big_with_every_card_out() -> void:
	for id: String in ["sandbox", "queen"]:
		var runner: GdUnitSceneRunner = await _start(id)
		await runner.simulate_frames(3)
		var panel: RulesPanel = _panel(runner)
		var screen: Vector2 = runner.scene().get_viewport().get_visible_rect().size
		var world: WorldView = runner.scene().call("world")
		assert_float(world.size.x / screen.x).is_greater(0.63)
		assert_float(world.size.y / screen.y).is_greater(0.68)
		assert_float(panel.shelf.size.x).is_greater(screen.x * 0.95)
		var foot: BoardFoot = panel.foot()
		assert_bool(world.get_global_rect().encloses(foot.get_global_rect())).is_true()
	# A short shelf stays under the map and the help stays on the board.
	var short: GdUnitSceneRunner = await _start("storm")
	await short.simulate_frames(3)
	var narrow: RulesPanel = _panel(short)
	assert_bool(narrow.is_ancestor_of(narrow.foot())).is_true()
	assert_float(narrow.shelf.size.x).is_less(narrow.global_position.x)


func test_the_clock_waits_for_the_first_rule() -> void:
	var runner: GdUnitSceneRunner = await _start("storm")
	var sim: ColonySim = runner.scene().call("resting_sim")
	for frame: int in 400:
		if not runner.scene().call("waits_for_rules"):
			await get_tree().process_frame
	assert_bool(runner.scene().call("waits_for_rules")).is_true()
	var tick: int = sim.tick
	await runner.simulate_frames(20)
	assert_int(sim.tick).is_equal(tick)
	var status: Label = runner.find_child("Status").get_child(0)
	await get_tree().create_timer(0.6).timeout
	assert_str(status.text).is_equal(tr("HUD_WAITS"))
	_panel(runner).place_card(W, 0, ACTION, Cards.A_WANDER)
	assert_bool(runner.scene().call("waits_for_rules")).is_false()
	for frame: int in 60:
		if sim.tick == tick:
			await get_tree().process_frame
	assert_int(sim.tick).is_greater(tick)


func test_ants_without_a_rule_point_at_the_board() -> void:
	var runner: GdUnitSceneRunner = await _start("storm")
	var panel: RulesPanel = _panel(runner)
	panel.place_card(W, 0, A, Cards.C_SEES_FOOD)
	panel.place_card(W, 0, ACTION, Cards.A_GRAB)
	var world: WorldView = runner.scene().call("world")
	for turn: int in 80:
		if not world.note().is_open():
			await get_tree().create_timer(0.1).timeout
	assert_bool(world.note().is_open()).is_true()
	assert_bool(world.note().notice.idle).is_true()
	assert_str(world.note().notice.words).is_equal(tr("IDLE_FILL").format({"rule": 2}))
	assert_int(_row(runner, 1).waiting()).is_greater(10)
	# It does not hop from ant to ant while somebody reads it.
	var ant: int = world.note().notice.ants[0]
	for turn: int in 12:
		await get_tree().create_timer(0.1).timeout
		assert_int(world.note().notice.ants[0]).is_equal(ant)
	assert_int(_row(runner, 0).waiting()).is_equal(0)
	assert_bool(panel.slot_tile(0, A).unmet).is_true()
	panel.place_card(W, 1, ACTION, Cards.A_WANDER)
	for turn: int in 30:
		if world.note().is_open():
			await get_tree().create_timer(0.1).timeout
	assert_bool(world.note().is_open()).is_false()
	assert_int(_row(runner, 1).waiting()).is_equal(0)


func test_a_rule_that_leads_nowhere_is_shown_while_it_runs() -> void:
	var runner: GdUnitSceneRunner = await _start("homeward")
	var panel: RulesPanel = _panel(runner)
	panel.place_card(W, 2, ACTION, Cards.A_GO_HOME)
	# The game has to notice the new rule before the time jumps.
	await get_tree().create_timer(0.8).timeout
	var sim: ColonySim = runner.scene().call("resting_sim")
	for tick: int in 900:
		sim.step()
	var world: WorldView = runner.scene().call("world")
	for turn: int in 90:
		if not world.note().is_open():
			await get_tree().create_timer(0.1).timeout
	assert_bool(world.note().is_open()).is_true()
	assert_bool(world.note().notice.idle).is_false()
	assert_bool(panel.slot_tile(2, ACTION).asking).is_true()
	assert_int(_row(runner, 2).waiting()).is_greater(20)
	assert_int(_row(runner, 3).waiting()).is_equal(0)
	# It says which rule and what happens, never the card that is missing.
	assert_str(world.note().notice.words).contains("3").not_contains("Has food")
	panel.place_card(W, 2, A, Cards.C_CARRYING)
	for turn: int in 20:
		if world.note().is_open():
			await get_tree().create_timer(0.1).timeout
	assert_bool(world.note().is_open()).is_false()
	assert_bool(panel.slot_tile(2, ACTION).asking).is_false()


func test_a_stopped_colony_goes_one_step() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	runner.simulate_key_pressed(KEY_PERIOD)
	await runner.await_input_processed()
	for frame: int in 60:
		await get_tree().process_frame
	assert_int(runner.scene().call("speed")).is_equal(0)
	var sim: ColonySim = runner.scene().call("resting_sim")
	var tick: int = sim.tick
	(runner.find_child("Step") as Button).pressed.emit()
	for frame: int in 400:
		if sim.tick < tick + 12:
			await get_tree().process_frame
	for frame: int in 30:
		await get_tree().process_frame
	assert_int(sim.tick).is_equal(tick + 12)


func test_the_hint_button_shows_its_key() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	var button: Button = runner.find_child("HintButton")
	var cap: Control = runner.find_child("HintKey")
	assert_bool(button.is_visible_in_tree()).is_true()
	assert_str((cap.get_child(0) as Label).text).is_equal("H")
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	assert_str((cap.get_child(0) as Label).text).is_equal("RS")
	InputHints.set_device(InputGlyphs.Device.TOUCH)
	assert_bool(cap.visible).is_false()


## A board that starts empty helps only who asks. A finger has to find the way as well.
func test_a_finger_gets_help_at_once_on_an_empty_board() -> void:
	var runner: GdUnitSceneRunner = await _start("scratch")
	var panel: RulesPanel = _panel(runner)
	var button: Button = runner.find_child("HintButton")
	assert_bool(button.is_visible_in_tree()).is_true()
	for press: int in 3:
		_touch(_screen_point(button), true)
		_touch(_screen_point(button), false)
		await runner.simulate_frames(3)
	assert_int(panel.hint_card).is_not_equal(Cards.NONE)


func test_an_empty_board_has_no_star_yet() -> void:
	var header: BoardHeader = auto_free(BoardHeader.new())
	add_child(header)
	var def: ScenarioDef = Scenarios.by_id("storm")
	header.setup(def, true)
	var star: StarRow = header.find_children("*", "StarRow", true, false)[0]
	header.show_cards(0, def)
	assert_int(star.filled).is_equal(0)
	header.show_cards(def.par_cards, def)
	assert_int(star.filled).is_equal(1)
	header.show_cards(def.par_cards + 1, def)
	assert_int(star.filled).is_equal(0)


func test_the_ring_is_only_for_keys_and_pads() -> void:
	assert_bool(UiOverlay.hides_ring()).is_false()
	InputHints.pointing = true
	assert_bool(UiOverlay.hides_ring()).is_true()
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var tile: CardTile = _panel(runner).tray_tile(Cards.A_WANDER)
	assert_bool(tile.has_focus()).is_true()
	assert_bool(tile.has_focus(true)).is_false()
	runner.simulate_key_pressed(KEY_RIGHT)
	await runner.await_input_processed()
	assert_bool(InputHints.pointing).is_false()


func test_the_plate_names_the_stars() -> void:
	var road: ScenarioDef = Scenarios.by_id("road")
	assert_str(ScenarioPlate.goals(road)).contains(str(road.par_cards)).contains("1:45")
	var larder: ScenarioDef = Scenarios.by_id("larder")
	assert_str(ScenarioPlate.goals(larder)).contains(str(larder.par_stock))
	assert_object(auto_free(HudIcon.new(HudIcon.Kind.TIME))).is_not_null()
