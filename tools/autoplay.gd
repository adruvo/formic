extends "res://tools/playtest.gd"
## Scripted visual playtest. Plays the game with simulated key and gamepad events: first
## scenario won by placing a card, second lost and then won, colony map, hatchery
## purchase, resume from the save, later scenarios, the 2000 ant sandbox (with a frame
## time measurement) and the demo end. Saves a PNG after each step to out/autoplay/.
## Needs a real window (not --headless), screenshots come from the rendered viewport.
##
## --autoplay=smoke plays the tour, --autoplay=perf only measures the sandbox and
## --autoplay=campaign puts the known program of every scenario on its board card by card and
## plays all of them to the result screen at 16x (about eight minutes).
##
## Run: tools\autoplay.cmd            (or: godot --path . -- --autoplay=smoke)
## Exit code 0 means every step saw the screen it expected.


func _ready() -> void:
	_fresh_profile("en")
	if argument == "perf":
		await _wait(1.0)
		await _sandbox()
		SceneRouter.quit_game()
	elif argument == "campaign":
		await _campaign()
	else:
		await _smoke()
	if _failed:
		get_tree().quit(1)


func _smoke() -> void:
	await _wait(2.5)
	_expect_scene("MainMenu")
	await _shot("menu")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _shot("menu_gamepad_hints")
	await _key(KEY_UP)
	# Two inputs from launch to playing: Enter on Play starts the first scenario.
	await _key(KEY_ENTER)
	await _wait(1.6)
	_expect_scene("Game")
	await _shot("first_scenario_hint")
	# Pick the Wander card and place it with the keyboard, as a player would.
	await _key(KEY_ENTER)
	await _shot("card_held")
	await _key(KEY_ENTER)
	await _wait(2.5)
	await _shot("ants_wander")
	await _key(KEY_E)
	await _key(KEY_E)
	await _until_result(40.0)
	await _wait(1.8)
	_expect_node("ResultOverlay")
	await _shot("result_win")
	await _key(KEY_ENTER)
	await _wait(1.6)
	_expect_scene("Game")
	# Second scenario: lose first by doing nothing, read why, then win with the hints.
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	_expect_node("PauseMenu")
	await _shot("pause")
	await _key(KEY_ESCAPE)
	await _key(KEY_E)
	await _key(KEY_E)
	await _until_result(60.0)
	await _wait(1.0)
	await _shot("result_loss")
	await _key(KEY_ENTER)
	await _wait(0.6)
	await _key(KEY_Q)
	await _key(KEY_Q)
	await _follow_hints("hint_card")
	await _key(KEY_E)
	await _wait(6.0)
	await _shot("homeward")
	await _key(KEY_E)
	await _until_result(60.0)
	await _wait(1.8)
	await _shot("result_homeward")
	# Map button, hatchery, buy an ant color with the stars earned.
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	await _key(KEY_ENTER)
	await _wait(1.6)
	_expect_scene("ScenarioSelect")
	await _shot("colony_map")
	var map_scene: Node = get_tree().current_scene
	map_scene.call("open_hatchery")
	await _wait(0.6)
	_expect_node("Hatchery")
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_UP)
	await _key(KEY_ENTER)
	await _wait(0.4)
	await _shot("hatchery_bought")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	# Resume from the save file: reload it, the menu must offer Continue.
	Save.save_game()
	Save.use_path(SAVE_PATH)
	if ColonyProgress.total_stars(Save.data) < 2:
		_fail("progress was not restored from the save")
	await _key(KEY_ESCAPE)
	await _wait(1.6)
	_expect_scene("MainMenu")
	await _shot("menu_continue")
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	await _key(KEY_ENTER)
	await _wait(0.6)
	_expect_node("SettingsScreen")
	await _shot("settings")
	await _key(KEY_ESCAPE)
	await _wait(0.5)
	await _play_solved("scent", 1, 14.0, "scent_highway")
	await _share_dialog()
	await _order_hint()
	await _play_solved("twoifs", 1, 11.0, "twoifs_sand")
	await _play_solved("beetles", 1, 13.0, "soldiers_fight")
	await _play_solved("storm", 1, 16.2, "storm_flood")
	await _sandbox()
	SceneRouter.go_to_demo_end()
	await _wait(2.5)
	_expect_scene("DemoEnd")
	await _shot("demo_end")
	Settings.set_language("sk")
	GameSession.select("alarm")
	SceneRouter.go_to_game()
	await _wait(2.5)
	await _shot("slovak_game")
	Settings.set_language("en")
	if _failed:
		return
	print("AUTOPLAY OK: %d screenshots in %s" % [_shot_index, _out_dir])
	SceneRouter.quit_game()


## The whole game from an empty profile: every card goes from the shelf to its slot like a
## player would click it, then the colony has to win.
func _campaign() -> void:
	await _wait(1.0)
	var colony_seconds: int = 0
	for def: ScenarioDef in Scenarios.all():
		if not ColonyProgress.is_open(Save.data, def.index, Scenarios.ids()):
			_fail("%s is still locked" % def.id)
			return
		get_tree().paused = false
		GameSession.select(def.id)
		SceneRouter.go_to_game()
		await _wait(1.4)
		_expect_scene("Game")
		await _key(KEY_SPACE)
		await _lay_out(def.solved_rules())
		await _key(KEY_SPACE)
		await _key(KEY_E)
		await _key(KEY_E)
		await _wait(maxf(float(def.par_time) / 40.0, 1.0))
		await _shot("campaign_%02d_%s" % [def.index + 1, def.id])
		await _until_result(90.0)
		var result: ResultOverlay = get_tree().current_scene.call("result")
		if result == null or not result.won:
			_fail("%s was not won" % def.id)
			return
		colony_seconds += result.seconds
		print(
			(
				"CAMPAIGN %s: %d stars, %d s, %d lost"
				% [def.id, result.stars, result.seconds, result.losses]
			)
		)
	await _wait(1.5)
	await _shot("campaign_last_result")
	await _key(KEY_ENTER)
	await _wait(3.0)
	_expect_scene("Ending")
	# Two presses hear the queen and Magda out, then one card is laid.
	await _key(KEY_SPACE)
	await _key(KEY_SPACE)
	await _wait(1.0)
	await _shot("campaign_last_card")
	await _key(KEY_ENTER)
	await _wait(3.0)
	await _shot("campaign_ending")
	await _key(KEY_SPACE)
	await _wait(1.0)
	await _shot("campaign_farewell")
	if _failed:
		return
	print(
		"CAMPAIGN OK: %d scenarios, %d s of colony time" % [Scenarios.all().size(), colony_seconds]
	)
	SceneRouter.quit_game()


## Clicks the cards of a program onto the board.
func _lay_out(wanted: RuleSet) -> void:
	var game: Node = get_tree().current_scene
	var panel: RulesPanel = game.call("panel")
	var ladder: HintLadder = game.call("hint_ladder")
	while ladder.kind == HintLadder.Kind.MOVE_UP and ladder.level != HintLadder.Level.NONE:
		panel.move_rule_up(ladder.rule)
		await _wait(0.1)
	for caste: int in RuleSet.CASTES:
		for rule: int in RuleSet.MAX_RULES:
			for slot: int in RuleSet.STRIDE:
				var card: int = wanted.card_at(caste, rule, slot)
				if card == Cards.NONE or panel.rules.card_at(caste, rule, slot) == card:
					continue
				if panel.caste_shown != caste:
					panel.show_caste(caste)
				var from: CardTile = panel.tray_tile(card)
				from.activated.emit(from)
				var to: CardTile = panel.slot_tile(rule, slot)
				to.activated.emit(to)
				await _wait(0.03)
	if not panel.rules.equals(wanted):
		_fail("the board could not be laid out")


## Opens a scenario with its reference solution on the board and lets it run.
func _play_solved(id: String, speed_steps: int, seconds: float, label: String) -> void:
	var def: ScenarioDef = Scenarios.by_id(id)
	ColonyProgress.save_rules(Save.data, id, def.solved_rules())
	GameSession.select(id)
	SceneRouter.go_to_game()
	await _wait(1.6)
	_expect_scene("Game")
	for step: int in speed_steps:
		await _key(KEY_E)
	await _wait(seconds)
	await _shot(label)
	for step: int in speed_steps:
		await _key(KEY_Q)


## Asks for help until the ladder shows the card, then places it with Enter, Enter.
func _follow_hints(label: String) -> void:
	var game: Node = get_tree().current_scene
	var ladder: HintLadder = game.call("hint_ladder")
	var panel: RulesPanel = game.call("panel")
	for step: int in 12:
		if ladder.level == HintLadder.Level.NONE:
			return
		while ladder.level < HintLadder.Level.CARD:
			await _key(KEY_H)
		if step == 0:
			await _wait(1.0)
			await _shot(label)
		panel.tray_tile(ladder.card).grab_focus()
		await _key(KEY_ENTER)
		await _key(KEY_ENTER)
	_fail("the hints did not lead to the solution")


func _share_dialog() -> void:
	var game: Node = get_tree().current_scene
	game.call("open_share")
	await _wait(0.5)
	var dialog: ShareDialog = game.call("share_dialog")
	dialog.check("FORMIC-THIS-IS-NOT-A-CODE")
	await _shot("share_bad_code")
	dialog.check(ColonyCode.encode(Scenarios.by_id("storm").solved_rules()))
	await _shot("share_good_code")
	await _key(KEY_ESCAPE)
	await _wait(0.4)


func _order_hint() -> void:
	GameSession.select("order")
	SceneRouter.go_to_game()
	await _wait(1.8)
	await _key(KEY_H)
	await _key(KEY_H)
	await _wait(1.2)
	await _shot("order_hint")


## The heaviest moment of the slice: the sandbox with a full colony. Measures frame time
## and the speed that is really reached.
func _sandbox() -> void:
	GameSession.select(Scenarios.SANDBOX_ID)
	SceneRouter.go_to_game()
	await _wait(1.6)
	var game: Node = get_tree().current_scene
	var sim: ColonySim = game.call("resting_sim")
	sim.spawn_per_tick = 20
	sim.queue_ants(RuleSet.WORKER, 2000 - sim.colony_size())
	await _key(KEY_E)
	await _wait(20.0)
	await _key(KEY_Q)
	await _wait(1.0)
	await _shot("sandbox_2000_ants")
	await _measure(1)
	await _key(KEY_E)
	await _measure(4)
	await _key(KEY_E)
	await _measure(16)
	await _shot("sandbox_16x")
	await _key(KEY_Q)
	await _key(KEY_Q)
	for step: int in 6:
		await _wheel(Vector2(0.36, 0.5))
	await _wait(0.8)
	await _shot("sandbox_zoomed")


func _measure(chosen: int) -> void:
	await _wait(1.0)
	var sim: ColonySim = get_tree().current_scene.call("resting_sim")
	var frames: int = 0
	var worst: int = 0
	var first_tick: int = sim.tick
	var started: int = Time.get_ticks_usec()
	var last: int = started
	while last - started < 4000000:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxi(worst, now - last)
		last = now
		frames += 1
	var seconds: float = float(last - started) / 1000000.0
	var speed: float = float(sim.tick - first_tick) / seconds / float(ColonySim.TICKS_PER_SECOND)
	print(
		(
			"AUTOPLAY PERF: ants=%d speed=%dx real=%.1fx avg frame %.2f ms, worst %.2f ms"
			% [
				sim.alive_count,
				chosen,
				speed,
				seconds / float(frames) * 1000.0,
				float(worst) / 1000.0
			]
		)
	)
