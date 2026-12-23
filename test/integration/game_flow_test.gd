extends GdUnitTestSuite
## Plays the real game scene, the colony map and the demo end with simulated input.

const GAME: String = "res://src/game/game.tscn"
const MAP: String = "res://src/ui/scenario_select/scenario_select.tscn"
const DEMO_END: String = "res://src/ui/demo_end/demo_end.tscn"
const ENDING: String = "res://src/ui/ending/ending.tscn"
const W: int = RuleSet.WORKER

var _dir: String


func before() -> void:
	_dir = create_temp_dir("game_flow")


func before_test() -> void:
	var settings_path: String = _dir.path_join("settings.cfg")
	if FileAccess.file_exists(settings_path):
		DirAccess.remove_absolute(settings_path)
	Settings.use_path(settings_path)
	Settings.set_language("en")
	Settings.set_reduced_motion(true)
	var save_path: String = _dir.path_join("save.json")
	for path: String in [save_path, save_path + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Save.use_path(save_path)
	GameSession.select("crumbs")
	InputHints.set_device(InputGlyphs.Device.KEYBOARD)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0


func after() -> void:
	Settings.set_reduced_motion(false)
	GameSession.select("crumbs")


func _key(runner: GdUnitSceneRunner, key: Key) -> void:
	runner.simulate_key_pressed(key)
	await runner.await_input_processed()
	await runner.simulate_frames(2)


func _pad(runner: GdUnitSceneRunner, button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await runner.await_input_processed()
	await runner.simulate_frames(2)


func _start(id: String) -> GdUnitSceneRunner:
	GameSession.select(id)
	var runner: GdUnitSceneRunner = scene_runner(GAME)
	await runner.simulate_frames(3)
	return runner


func _finish(runner: GdUnitSceneRunner) -> ResultOverlay:
	var sim: ColonySim = runner.scene().call("resting_sim")
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
	await runner.simulate_frames(3)
	# A won colony celebrates for a moment before the stars come.
	if sim.outcome == ColonySim.Outcome.WON:
		assert_object(runner.scene().call("result")).is_null()
		for frame: int in 600:
			if runner.scene().call("result") == null:
				await get_tree().process_frame
	var result: ResultOverlay = runner.scene().call("result")
	return result


func test_first_scenario_is_solved_with_two_key_presses() -> void:
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var panel: RulesPanel = runner.scene().call("panel")
	var hand: HintHand = runner.find_child("HintHand")
	var strip: Label = runner.find_child("Strip")
	assert_bool(hand.visible).is_true()
	assert_str(strip.text.replace("\n", " ")).is_equal(tr("TUTOR_CRUMBS"))
	assert_object(get_viewport().gui_get_focus_owner()).is_same(panel.tray_tile(Cards.A_WANDER))
	await _key(runner, KEY_ENTER)
	assert_int(panel.held_card).is_equal(Cards.A_WANDER)
	assert_bool(panel.slot_tile(3, RuleSet.SLOT_ACTION).inviting).is_true()
	assert_bool(panel.slot_tile(3, RuleSet.SLOT_MARKER).inviting).is_false()
	await _key(runner, KEY_ENTER)
	assert_int(panel.held_card).is_equal(Cards.NONE)
	assert_int(panel.rules.card_at(W, 3, RuleSet.SLOT_ACTION)).is_equal(Cards.A_WANDER)
	assert_bool(hand.visible).is_false()
	assert_str(strip.text).is_equal(
		tr("SCENARIO_CRUMBS_BRIEF").format(Scenarios.by_id("crumbs").brief_values())
	)
	assert_bool(ColonyProgress.has_saved_rules(Save.data, "crumbs")).is_true()
	var result: ResultOverlay = await _finish(runner)
	assert_object(result).is_not_null()
	assert_bool(result.won).is_true()
	assert_int(result.stars).is_between(1, 3)
	assert_bool(get_tree().paused).is_true()
	assert_int(ColonyProgress.stars(Save.data, "crumbs")).is_equal(result.stars)
	assert_int(ColonyProgress.jelly(Save.data)).is_equal(result.jelly_gain)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(result.first_button())
	result.show_rank(3)
	result.retry_requested.emit()
	await runner.simulate_frames(2)


func test_doing_nothing_loses_and_again_restarts() -> void:
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var result: ResultOverlay = await _finish(runner)
	assert_bool(result.won).is_false()
	assert_int(result.lose_reason).is_equal(ColonySim.LoseReason.TIME)
	assert_int(ColonyProgress.stars(Save.data, "crumbs")).is_equal(0)
	assert_str(result.diagnosis).is_not_empty()
	assert_str(result.first_button().text).is_equal("RESULT_RETRY")
	await _key(runner, KEY_ENTER)
	await runner.simulate_frames(3)
	assert_object(runner.scene().call("result")).is_null()
	assert_bool(get_tree().paused).is_false()
	var sim: ColonySim = runner.scene().call("resting_sim")
	assert_int(sim.outcome).is_equal(ColonySim.Outcome.RUNNING)
	assert_float(sim.seconds()).is_less(5.0)


func test_keyboard_puts_the_hinted_card_into_the_hinted_slot() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	var panel: RulesPanel = runner.scene().call("panel")
	var hand: HintHand = runner.find_child("HintHand")
	# The help climbs: words, then the slot, then the card.
	assert_int(panel.hint_card).is_equal(Cards.NONE)
	assert_bool(hand.visible).is_false()
	await _key(runner, KEY_H)
	assert_bool(hand.visible).is_true()
	assert_int(panel.hint_card).is_equal(Cards.NONE)
	await _pad(runner, JOY_BUTTON_RIGHT_STICK)
	assert_int(panel.hint_card).is_equal(Cards.M_LAY_A)
	panel.tray_tile(Cards.M_LAY_A).grab_focus()
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ENTER)
	assert_bool(panel.rules.equals(Scenarios.by_id("highway").solved_rules())).is_true()
	assert_int(panel.hint_card).is_equal(Cards.NONE)


func test_speed_keys_and_restart() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	var game: Node = runner.scene()
	assert_int(game.call("speed")).is_equal(1)
	await _key(runner, KEY_E)
	assert_int(game.call("speed")).is_equal(4)
	await _key(runner, KEY_E)
	await _key(runner, KEY_E)
	assert_int(game.call("speed")).is_equal(16)
	await runner.simulate_frames(20)
	var sim: ColonySim = game.call("resting_sim")
	assert_int(sim.tick).is_greater(20)
	await _key(runner, KEY_Q)
	assert_int(game.call("speed")).is_equal(4)
	await _key(runner, KEY_SPACE)
	assert_int(game.call("speed")).is_equal(0)
	var tick: int = sim.tick
	await runner.simulate_frames(5)
	assert_int(sim.tick).is_equal(tick)
	await _key(runner, KEY_SPACE)
	assert_int(game.call("speed")).is_equal(4)
	await _key(runner, KEY_R)
	var fresh: ColonySim = game.call("resting_sim")
	assert_int(fresh.tick).is_less(tick)
	var speed_button: Button = runner.find_child("Speed16")
	speed_button.pressed.emit()
	assert_int(game.call("speed")).is_equal(16)


func test_pause_menu_opens_and_resumes() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	var game: Node = runner.scene()
	await _key(runner, KEY_ESCAPE)
	assert_bool(game.call("is_pause_open")).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_object(runner.find_child("PauseMenu", true, false)).is_not_null()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_bool(game.call("is_pause_open")).is_false()
	assert_bool(get_tree().paused).is_false()


func test_rules_panel_edits_tabs_and_highlight() -> void:
	var runner: GdUnitSceneRunner = await _start("beetles")
	var panel: RulesPanel = runner.scene().call("panel")
	var changes: Array[int] = [0]
	panel.rules_changed.connect(func() -> void: changes[0] += 1)
	var count: int = panel.rules.card_count()
	assert_bool(panel.place_card(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION, Cards.A_ATTACK)).is_true()
	assert_int(panel.caste_shown).is_equal(RuleSet.SOLDIER)
	assert_int(panel.slot_tile(0, RuleSet.SLOT_ACTION).card).is_equal(Cards.A_ATTACK)
	(
		assert_bool(panel.place_card(RuleSet.SOLDIER, 0, RuleSet.SLOT_MARKER, Cards.A_ATTACK))
		. is_false()
	)
	panel.place_card(RuleSet.SOLDIER, 1, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	panel.move_rule_up(1)
	assert_int(panel.rules.card_at(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION)).is_equal(
		Cards.A_WANDER
	)
	panel.move_rule_up(0)
	assert_bool(panel.remove_card(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION)).is_true()
	assert_bool(panel.remove_card(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION)).is_false()
	assert_int(panel.rules.card_count()).is_equal(count + 1)
	assert_int(changes[0]).is_equal(4)
	await _key(runner, KEY_TAB)
	assert_int(panel.caste_shown).is_equal(W)
	panel.set_running_rule(W, 1)
	var row: RuleRow = runner.find_child("Rule1")
	assert_bool(row.is_marked()).is_true()
	panel.set_running_rule(RuleSet.SOLDIER, 1)
	assert_bool(row.is_marked()).is_false()
	var hits: PackedInt32Array = PackedInt32Array()
	hits.resize(RuleSet.CASTES * ColonySim.HIT_STRIDE)
	hits[2] = 5
	panel.set_activity(hits, 40)
	# A tile in the tray picks up, the same tile again puts the card back.
	var tile: CardTile = panel.tray_tile(Cards.A_WANDER)
	tile.activated.emit(tile)
	assert_int(panel.held_card).is_equal(Cards.A_WANDER)
	tile.activated.emit(tile)
	assert_int(panel.held_card).is_equal(Cards.NONE)
	tile.activated.emit(tile)
	await _key(runner, KEY_ESCAPE)
	assert_int(panel.held_card).is_equal(Cards.NONE)
	assert_bool(runner.scene().call("is_pause_open")).is_false()
	# A drag that ends outside every slot takes the card off the board.
	panel.place_card(W, 5, RuleSet.SLOT_ACTION, Cards.A_WANDER)
	panel.begin_drag(Cards.A_WANDER, panel.slot_tile(5, RuleSet.SLOT_ACTION))
	panel.end_drag(false)
	assert_int(panel.rules.card_at(W, 5, RuleSet.SLOT_ACTION)).is_equal(Cards.NONE)


func test_clicking_the_world_selects_an_ant_and_lights_its_rule() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	await runner.simulate_frames(30)
	var view: WorldView = runner.scene().call("world")
	var sim: ColonySim = runner.scene().call("resting_sim")
	# Nobody is inspected until the player picks an ant.
	assert_int(view.selected).is_equal(-1)
	var target: int = sim.count - 1
	var at: Vector2 = view.from_world(Vector2(sim.x[target], sim.y[target]))
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = at
	var controls: WorldControls = runner.find_child("WorldControls")
	controls._gui_input(click)
	var release: InputEventMouseButton = click.duplicate()
	release.pressed = false
	controls._gui_input(release)
	assert_int(view.selected).is_greater_equal(0)
	var found: Vector2 = Vector2(sim.x[view.selected], sim.y[view.selected])
	assert_float(found.distance_to(Vector2(sim.x[target], sim.y[target]))).is_less(3.5)
	assert_bool(view.window_rect().has_point(at)).is_true()
	assert_float(view.to_world(at).distance_to(Vector2(sim.x[target], sim.y[target]))).is_less(0.1)


func test_wheel_zooms_drag_pans_and_the_map_stays_in_the_window() -> void:
	var runner: GdUnitSceneRunner = await _start("highway")
	var view: WorldView = runner.scene().call("world")
	var controls: WorldControls = runner.find_child("WorldControls")
	var before: float = view.unit()
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = view.window_rect().get_center()
	for step: int in 6:
		controls._gui_input(wheel)
	await runner.simulate_frames(3)
	assert_float(view.unit()).is_greater(before * 2.0)
	var center: Vector2 = view.camera.center
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = wheel.position
	controls._gui_input(press)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = press.position + Vector2(90.0, 0.0)
	motion.relative = Vector2(90.0, 0.0)
	controls._gui_input(motion)
	await runner.simulate_frames(3)
	assert_float(view.camera.center.x).is_less(center.x)


func test_share_dialog_loads_a_code_and_refuses_garbage() -> void:
	var runner: GdUnitSceneRunner = await _start("road")
	var game: Node = runner.scene()
	var panel: RulesPanel = game.call("panel")
	game.call("open_share")
	await runner.simulate_frames(2)
	var dialog: ShareDialog = game.call("share_dialog")
	assert_bool(get_tree().paused).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_not_null()
	dialog.check("FORMIC-AAAA")
	assert_bool(dialog.can_load()).is_false()
	dialog.check(ColonyCode.encode(Scenarios.by_id("road").solved_rules()))
	assert_bool(dialog.can_load()).is_true()
	var load_button: Button = runner.find_child("Load", true, false)
	load_button.pressed.emit()
	await runner.simulate_frames(3)
	assert_bool(get_tree().paused).is_false()
	assert_object(game.call("share_dialog")).is_null()
	assert_bool(panel.rules.equals(Scenarios.by_id("road").solved_rules())).is_true()


func test_a_worker_thread_gives_the_same_colony_as_a_loop() -> void:
	var def: ScenarioDef = Scenarios.by_id("alarm")
	var threaded: ColonySim = ColonySim.new(def, def.solved_rules(), 4)
	var plain: ColonySim = ColonySim.new(def, def.solved_rules(), 4)
	var runner: SimRunner = SimRunner.new()
	for batch: int in 60:
		runner.start(threaded, 12)
		runner.finish()
	for step: int in threaded.tick:
		plain.step()
	assert_int(threaded.tick).is_greater(100)
	assert_int(threaded.state_hash()).is_equal(plain.state_hash())


func test_colony_map_locks_and_hatchery_sells() -> void:
	ColonyProgress.record_win(Save.data, "crumbs", 3, 9, 20)
	var runner: GdUnitSceneRunner = scene_runner(MAP)
	await runner.simulate_frames(3)
	var map: Node = runner.scene()
	var first: ScenarioTile = map.call("tile", 0)
	var second: ScenarioTile = map.call("tile", 1)
	var third: ScenarioTile = map.call("tile", 2)
	var sandbox: ScenarioTile = map.call("sandbox_tile")
	assert_bool(first.disabled).is_false()
	assert_int(first.stars).is_equal(3)
	assert_bool(second.disabled).is_false()
	assert_bool(third.disabled).is_true()
	assert_bool(sandbox.disabled).is_true()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(second)
	map.call("open_hatchery")
	await runner.simulate_frames(3)
	var hatchery: Hatchery = runner.find_child("Hatchery", true, false)
	assert_object(hatchery).is_not_null()
	hatchery.use_item("sandbox")
	assert_bool(ColonyProgress.owns(Save.data, "sandbox")).is_false()
	hatchery.use_item("skin_moss")
	assert_bool(ColonyProgress.owns(Save.data, "skin_moss")).is_true()
	assert_str(ColonyProgress.skin(Save.data)).is_equal("skin_moss")
	hatchery.use_item("skin_moss")
	assert_str(ColonyProgress.skin(Save.data)).is_equal("")
	assert_int(ColonyProgress.jelly(Save.data)).is_equal(1)
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("Hatchery", true, false)).is_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_not_null()


func test_the_plate_of_the_map_describes_the_chosen_chamber() -> void:
	ColonyProgress.record_win(Save.data, "crumbs", 3, 9, 20)
	var runner: GdUnitSceneRunner = scene_runner(MAP)
	await runner.simulate_frames(3)
	assert_int(runner.scene().find_children("*", "ScenarioPlate", true, false).size()).is_equal(1)
	var nests: Array[Node] = runner.scene().find_children("*", "NestMap", true, false)
	assert_int(nests.size()).is_equal(1)
	var nest: NestMap = nests[0]
	var area: Rect2 = Rect2(Vector2.ZERO, nest.size)
	for chamber: int in Scenarios.CHAPTERS:
		assert_bool(area.has_point(nest.chamber_center(chamber))).is_true()
	var play: Button = runner.find_child("PlayScenario", true, false)
	assert_bool(play.is_visible_in_tree()).is_true()


func test_the_scout_speaks_first_and_never_holds_anything_up() -> void:
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var hud: GameHud = runner.scene().get("_hud")
	var note: StoryNote = hud.story()
	assert_object(note).is_not_null()
	assert_str(note.line().key).is_equal(Story.before(Scenarios.by_id("crumbs")).key)
	# What the colony achieves meanwhile is written over the map above her.
	assert_float(hud.free_map().end.y).is_equal(note.position.y)
	assert_float(hud.free_map().end.y).is_less(hud.world.window_rect().end.y)
	# Two presses solve the first scenario although she is still speaking, and then she stops.
	await _key(runner, KEY_ENTER)
	await _key(runner, KEY_ENTER)
	assert_bool(is_instance_valid(note)).is_false()
	var result: ResultOverlay = await _finish(runner)
	assert_str(result.says.key).is_equal(Story.after_win(Scenarios.by_id("crumbs")).key)


func test_who_has_won_a_scenario_is_not_told_its_story_again() -> void:
	ColonyProgress.record_win(Save.data, "crumbs", 2, 9, 30)
	var runner: GdUnitSceneRunner = await _start("crumbs")
	var hud: GameHud = runner.scene().get("_hud")
	assert_object(hud.story()).is_null()


func test_the_queen_speaks_once_about_a_finished_chapter() -> void:
	for def: ScenarioDef in Scenarios.of_chapter(0):
		assert_bool(RunEnd.leads_to_nest(def)).is_false()
		ColonyProgress.record_win(Save.data, def.id, 2, 9, 30)
	assert_bool(RunEnd.leads_to_nest(Scenarios.of_chapter(0)[0])).is_true()
	var runner: GdUnitSceneRunner = scene_runner(MAP)
	await runner.simulate_frames(4)
	var queen: Speech = runner.scene().call("queen")
	assert_object(queen).is_not_null()
	assert_str(queen.line().key).is_equal(Story.chapter_done(0).key)
	assert_int(ColonyProgress.told(Save.data)).is_equal(1)
	# Everything around her stays in reach, and her button leads to the next chapter.
	var screen: Rect2 = Rect2(Vector2.ZERO, runner.scene().get_viewport().get_visible_rect().size)
	assert_bool(screen.encloses(queen.get_global_rect())).is_true()
	var map: Control = runner.scene()
	var next: ScenarioTile = map.call("tile", 5)
	assert_bool(next.disabled).is_false()
	var again: GdUnitSceneRunner = scene_runner(MAP)
	await again.simulate_frames(4)
	assert_object(again.scene().call("queen")).is_null()


func test_a_ribbon_names_a_moment_and_leaves() -> void:
	var ribbon: MomentRibbon = auto_free(MomentRibbon.new())
	add_child(ribbon)
	ribbon.say(ColonyMoments.FIRST_FOOD, Rect2(0.0, 0.0, 900.0, 600.0))
	assert_bool(ribbon.visible).is_true()
	ribbon.clear()
	assert_bool(ribbon.visible).is_false()


func test_demo_end_offers_the_store_only_when_there_is_a_page() -> void:
	var runner: GdUnitSceneRunner = scene_runner(DEMO_END)
	await runner.simulate_frames(3)
	var wishlist: Button = runner.find_child("Wishlist")
	var back: Button = runner.find_child("Back")
	assert_bool(wishlist.visible).is_equal(GameConfig.has_store_page())
	var first: Button = wishlist if wishlist.visible else back
	assert_object(get_viewport().gui_get_focus_owner()).is_same(first)
	wishlist.pressed.emit()
	await runner.simulate_frames(2)
	assert_str(wishlist.text).is_equal("DEMO_END_WISHLIST")


func test_colony_map_turns_its_pages() -> void:
	for id: String in Scenarios.ids().slice(0, 12):
		ColonyProgress.record_win(Save.data, id, 1, 20, 100)
	var runner: GdUnitSceneRunner = scene_runner(MAP)
	await runner.simulate_frames(3)
	var map: Node = runner.scene()
	# Opens on the chapter with the next scenario.
	assert_int(map.call("page")).is_equal(2)
	await _pad(runner, JOY_BUTTON_LEFT_SHOULDER)
	assert_int(map.call("page")).is_equal(1)
	await _pad(runner, JOY_BUTTON_RIGHT_SHOULDER)
	assert_int(map.call("page")).is_equal(2)
	map.call("show_page", 99)
	assert_int(map.call("page")).is_equal(Scenarios.CHAPTERS)
	map.call("show_page", 0)
	var first: ScenarioTile = map.call("tile", 0)
	first.grab_focus()
	await _key(runner, KEY_LEFT)
	assert_int(map.call("page")).is_equal(0)
	var last: ScenarioTile = map.call("tile", 4)
	last.grab_focus()
	await _key(runner, KEY_RIGHT)
	assert_int(map.call("page")).is_equal(1)
	assert_object(get_viewport().gui_get_focus_owner()).is_same(map.call("tile", 5))


func test_the_last_card_is_laid_and_the_ending_can_be_skipped() -> void:
	var runner: GdUnitSceneRunner = scene_runner(ENDING)
	await runner.simulate_frames(3)
	var stats: Label = runner.find_child("Stats")
	var cards: Control = runner.find_child("Cards")
	assert_bool(stats.visible).is_false()
	for line: int in Story.ending().size() - 1:
		assert_bool(cards.visible).is_false()
		await _key(runner, KEY_SPACE)
	assert_bool(cards.visible).is_true()
	# Go home has the focus. Magda obeys it like every ant did.
	var magda: int = runner.scene().call("scout")
	var backdrop: MenuBackdrop = runner.find_child("Backdrop")
	assert_int(magda).is_greater_equal(0)
	await _key(runner, KEY_ENTER)
	assert_bool(cards.visible).is_false()
	var rules: RuleSet = backdrop.colony().rules
	assert_int(rules.card_at(RuleSet.SOLDIER, 0, RuleSet.SLOT_ACTION)).is_equal(Cards.A_GO_HOME)
	assert_bool(stats.visible).is_false()
	await _key(runner, KEY_SPACE)
	assert_bool(stats.visible).is_true()
	assert_str(stats.text).contains("84")
	var credits: Button = runner.find_child("Credits")
	credits.pressed.emit()
	await runner.simulate_frames(3)
	assert_object(runner.find_child("CreditsScreen", true, false)).is_not_null()
	await _key(runner, KEY_ESCAPE)
	await runner.simulate_frames(3)
	assert_object(runner.find_child("CreditsScreen", true, false)).is_null()


func test_widgets_draw_without_errors() -> void:
	var row: StarRow = auto_free(StarRow.new(40.0))
	add_child(row)
	row.set_filled(2)
	assert_int(row.filled).is_equal(2)
	var tween: Tween = row.reveal(5)
	assert_int(row.filled).is_equal(3)
	tween.kill()
	var holder: Control = auto_free(Control.new())
	add_child(holder)
	for card: int in Cards.all_ids():
		var tile: CardTile = CardTile.new()
		tile.in_tray = true
		tile.card = card
		holder.add_child(tile)
		assert_bool(CardArt.kind_color(card).a > 0.0).is_true()
	await await_idle_frame()
	await await_idle_frame()


## Plays a scenario fast with everything that used to shake: slain beetles, a flood, spoiled
## stock, a loss. Returns the farthest the picture moved.
func _farthest_shake(id: String, rules: RuleSet) -> float:
	Settings.set_reduced_motion(false)
	var runner: GdUnitSceneRunner = await _start(id)
	var game: Node = runner.scene()
	var panel: RulesPanel = game.call("panel")
	panel.rules.apply_shared(rules, panel.def.cards, RuleSet.CASTES)
	var world: WorldView = game.call("world")
	var home: Rect2 = world.camera.map_rect(world.window_size())
	var farthest: float = 0.0
	for frame: int in 3000:
		var sim: ColonySim = game.call("resting_sim")
		for tick: int in 64:
			if sim.outcome == ColonySim.Outcome.RUNNING:
				sim.step()
		await get_tree().process_frame
		farthest = maxf(farthest, world.shake_offset.length())
		assert_float(world.shake_offset.length()).is_less_equal(ScreenShake.MAX_OFFSET)
		assert_bool(world.camera.map_rect(world.window_size()).is_equal_approx(home)).is_true()
		if farthest == 0.0:
			assert_bool(HitStop.is_active()).is_false()
		if game.call("result") != null:
			break
	assert_object(game.call("result")).is_not_null()
	Settings.set_reduced_motion(true)
	return farthest


func test_the_map_stands_still_in_ordinary_play() -> void:
	for id: String in ["alarm", "storm", "twoifs"]:
		var solved: RuleSet = Scenarios.by_id(id).solved_rules()
		assert_float(await _farthest_shake(id, solved)).override_failure_message(id).is_equal(0.0)
		get_tree().paused = false
	# Poison in the larder, and a loss in the end.
	var plain: RuleSet = RuleSet.new()
	plain.apply_list(RuleLists.forager(0, true), false)
	assert_float(await _farthest_shake("twoifs", plain)).is_equal(0.0)


func test_a_falling_nest_swings_the_map_once_unless_switched_off() -> void:
	var solved: RuleSet = Scenarios.by_id("rivals").solved_rules()
	assert_float(await _farthest_shake("rivals", solved)).is_greater(0.5)
	get_tree().paused = false
	Settings.set_screen_shake(0.0)
	assert_float(await _farthest_shake("rivals", solved)).is_equal(0.0)
	Settings.set_screen_shake(1.0)
