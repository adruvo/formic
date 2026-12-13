extends Control
## The game screen: steps the ColonySim, shows it, lets the player edit the rule cards
## while it runs and ends with the result overlay. All rules live in src/sim.

const SPEEDS: PackedInt32Array = [0, 1, 4, 16]
const HUD_EVERY_SECONDS: float = 0.12
const ACTIVITY_EVERY_SECONDS: float = 0.4
const PICK_REACH: float = 3.0

var def: ScenarioDef
var rules: RuleSet
var sim: ColonySim

var _speed_index: int = 1
var _last_running_speed: int = 1
var _accumulator: float = 0.0
var _hud_timer: float = 0.0
var _activity_timer: float = 0.0
var _deliver_quiet: float = 0.0
var _asked_ticks: int = 0
var _was_running: bool = false
var _trail_heard: bool = false
var _finished: bool = false
var _leaving: bool = false
var _pause_menu: PauseMenu
var _share: ShareDialog
var _result: ResultOverlay
var _shake: ScreenShake = ScreenShake.new()

var _content: MarginContainer
var _world: WorldView
var _panel: RulesPanel
var _hand: HintHand
var _hud: GameHud
var _runner: SimRunner = SimRunner.new()
var _ladder: HintLadder


func _ready() -> void:
	def = GameSession.current()
	rules = ColonyProgress.load_rules(Save.data, def)
	sim = ColonySim.new(def, rules)
	_build()
	_world.worker_color = Palette.skin(ColonyProgress.skin(Save.data))
	_world.set_sim(sim)
	_panel.setup(rules, def)
	_panel.rules_changed.connect(_on_rules_changed)
	_panel.caste_changed.connect(_on_caste_changed)
	_panel.share_pressed.connect(open_share)
	_runner.after_steps = _world.write_ants
	_ladder = HintLadder.new(def)
	_ladder.update(rules)
	_set_speed(1)
	Audio.music.play(MusicBook.GAME)
	_update_hud()
	_update_hint()
	var first: CardTile = _panel.tray_tile(def.cards[0]) if not def.cards.is_empty() else null
	if first != null:
		UiOverlay.focus(first)
	Juice.fade_in(_content, 0.3)


## The sim may run on a worker thread between two frames. finish() comes first, so the rest
## of the frame reads a sim that stands still; the next batch starts at the very end.
func _process(delta: float) -> void:
	_runner.finish()
	_runner.measure(_runner.steps_done() if _was_running else 0, delta)
	_handle_events(delta)
	_shake.strength = Settings.data.screen_shake
	_world.shake_offset = _shake.update(delta)
	_follow_selected()
	_hud_timer -= delta
	if _hud_timer <= 0.0:
		_hud_timer = HUD_EVERY_SECONDS
		_update_hud()
	_activity_timer -= delta
	if _activity_timer <= 0.0:
		_activity_timer = ACTIVITY_EVERY_SECONDS
		_show_activity()
	_world.refresh(delta)
	_was_running = false
	if sim.outcome != ColonySim.Outcome.RUNNING:
		if not _finished:
			_finish()
		return
	var chosen: int = SPEEDS[_speed_index]
	if chosen == 0:
		return
	if _ladder.advance(delta):
		_show_hint()
	# Steps a full batch had no time for are made up later, up to a short moment.
	_accumulator += minf(float(_asked_ticks - _runner.steps_done()), float(chosen))
	_accumulator += delta * float(ColonySim.TICKS_PER_SECOND * chosen)
	_asked_ticks = mini(int(_accumulator), chosen * 2)
	_accumulator = minf(_accumulator - float(_asked_ticks), 1.0)
	_world.tick_alpha = clampf(_accumulator, 0.0, 1.0)
	_was_running = true
	_runner.start(sim, _asked_ticks)


func _exit_tree() -> void:
	_runner.finish()


## Game keys are read before the focused control, because Space and Tab would otherwise
## be taken by it (accept and focus-next).
func _input(event: InputEvent) -> void:
	# Anything the player does may read or change the sim and its rules.
	_runner.finish()
	if _pause_menu != null or _share != null or _result != null or _leaving:
		return
	var used: bool = true
	if event.is_action_pressed(&"run_stop"):
		_set_speed(_last_running_speed if _speed_index == 0 else 0)
	elif event.is_action_pressed(&"speed_up"):
		_set_speed(mini(_speed_index + 1, SPEEDS.size() - 1))
	elif event.is_action_pressed(&"speed_down"):
		_set_speed(maxi(_speed_index - 1, 0))
	elif event.is_action_pressed(&"restart"):
		restart()
	elif event.is_action_pressed(&"hint"):
		ask_hint()
	elif event.is_action_pressed(&"switch_caste") and def.uses_soldiers:
		_panel.show_caste(1 - _panel.caste_shown)
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu != null or _share != null or _result != null:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not DevTools.is_automated():
			open_pause.call_deferred()


func panel() -> RulesPanel:
	return _panel


func world() -> WorldView:
	return _world


func speed() -> int:
	return SPEEDS[_speed_index]


func is_pause_open() -> bool:
	return _pause_menu != null


func result() -> ResultOverlay:
	return _result


## Starts the scenario again with the rules that are on the board.
func restart() -> void:
	_runner.finish()
	_runner.reset_meter()
	_asked_ticks = 0
	_was_running = false
	_trail_heard = false
	sim = ColonySim.new(def, rules)
	_finished = false
	_accumulator = 0.0
	_world.set_sim(sim)
	_update_hud()
	Audio.play_ui(&"ui_confirm")
	if _speed_index == 0:
		_set_speed(_last_running_speed)


func open_pause() -> void:
	var busy: bool = _pause_menu != null or _share != null or _result != null or _leaving
	if busy or SceneRouter.is_transitioning:
		return
	_halt()
	Events.pause_changed.emit(true)
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_leave.bind(false))
	UiOverlay.open(_content, _pause_menu, self)


## Copy or load a colony code. The board changes only when a valid code is loaded.
func open_share() -> void:
	if _pause_menu != null or _share != null or _result != null or _leaving:
		return
	_halt()
	_share = ShareDialog.new()
	_share.rules = rules
	_share.def = def
	_share.loaded.connect(load_shared)
	_share.closed.connect(_on_share_closed)
	UiOverlay.open(_content, _share, self)


func share_dialog() -> ShareDialog:
	return _share


func load_shared(other: RuleSet) -> void:
	rules.apply_shared(other, def.cards, RuleSet.CASTES if def.uses_soldiers else 1)
	_panel.refresh()
	_on_rules_changed()
	Audio.play_ui(&"card_snap")


## More help with the next step: first words, then the slot, then the card.
func ask_hint() -> void:
	if _ladder.ask():
		Audio.play_ui(&"trail")
		_show_hint()
	else:
		Audio.play_ui(&"ui_error")


func hint_ladder() -> HintLadder:
	return _ladder


## Stops the world for an overlay.
func _halt() -> void:
	_runner.finish()
	get_tree().paused = true
	Audio.set_ambience(0.35, 0.0, 0.0)


func _on_share_closed() -> void:
	_share = null
	get_tree().paused = false


func _on_resumed() -> void:
	_pause_menu = null
	get_tree().paused = false
	Events.pause_changed.emit(false)


func _leave(to_next: bool) -> void:
	_leaving = true
	_runner.finish()
	Audio.set_ambience(0.35, 0.0, 0.0)
	ColonyProgress.save_rules(Save.data, def.id, rules)
	Save.save_game()
	var next: ScenarioDef = GameSession.next()
	if not to_next:
		SceneRouter.go_to_scenarios()
	elif next != null:
		GameSession.select(next.id)
		SceneRouter.go_to_game()
	elif Platform.entitlements.is_demo():
		SceneRouter.go_to_demo_end()
	else:
		SceneRouter.go_to_scenarios()


func _set_speed(index: int) -> void:
	_speed_index = clampi(index, 0, SPEEDS.size() - 1)
	if _speed_index > 0:
		_last_running_speed = _speed_index
	_runner.reset_meter()
	_hud.show_speed(_speed_index)


func _on_rules_changed() -> void:
	ColonyProgress.save_rules(Save.data, def.id, rules)
	_update_hint()
	_update_hud()
	if not _trail_heard and rules.data.has(Cards.M_LAY_A):
		_trail_heard = true
		Audio.play_sfx(&"trail")


func _on_caste_changed(caste: int) -> void:
	_select_any(caste, false)
	_update_hint()


func _on_ant_picked(at: Vector2) -> void:
	var found: int = sim.nearest_ant(at.x, at.y, PICK_REACH)
	_world.selected = found
	if found < 0:
		return
	Audio.play_ui(&"ui_hover")
	if sim.caste[found] != _panel.caste_shown and def.uses_soldiers:
		_panel.show_caste(sim.caste[found])
		_world.selected = found


## Keeps one ant inspected, so a rule row is always lit and the player sees the program run.
func _follow_selected() -> void:
	var index: int = _world.selected
	if index < 0 or index >= sim.count or sim.alive[index] == 0:
		_select_any(_panel.caste_shown, false)
		index = _world.selected
	if index < 0:
		_panel.set_running_rule(_panel.caste_shown, -1)
		return
	var rule: int = sim.rule_of[index]
	_panel.set_running_rule(sim.caste[index], rule if rule < RuleSet.MAX_RULES else -1)


func _select_any(caste: int, other_than_current: bool) -> void:
	var start: int = _world.selected + 1 if other_than_current else 0
	for offset: int in sim.count:
		var index: int = (start + offset * 7) % maxi(sim.count, 1)
		if sim.alive[index] != 0 and sim.caste[index] == caste:
			_world.selected = index
			return
	_world.selected = -1


func _handle_events(delta: float) -> void:
	_deliver_quiet -= delta
	var events: PackedFloat32Array = sim.take_events()
	if events.is_empty():
		return
	_world.add_effects(events)
	for start: int in range(0, events.size() - 2, 3):
		match int(events[start]):
			ColonySim.EVENT_DELIVER:
				if _deliver_quiet <= 0.0:
					_deliver_quiet = 0.09
					# The plop climbs with the goal, so the last crumbs sound like it.
					var climb: float = sim.food_goal_progress() * 0.5 if def.goal_food > 0 else 0.0
					Audio.play_sfx(&"deliver", 0.06, 0.9 + climb)
					var label: Label = _hud.food_label()
					label.pivot_offset = label.size * 0.5
					Juice.punch(label, 0.12, 0.12)
			ColonySim.EVENT_ENEMY_DIED:
				Audio.play_sfx(&"crunch", 0.1)
				_shake.add_trauma(0.5)
				HitStop.trigger(get_tree(), 0.05)
			ColonySim.EVENT_HATCH:
				Audio.play_sfx(&"hatch", 0.1)
			ColonySim.EVENT_ENEMY_ARRIVED, ColonySim.EVENT_STOLEN:
				Audio.play_sfx(&"alarm", 0.05)
			ColonySim.EVENT_FLOOD:
				Audio.play_sfx(&"thunder")
				_shake.add_trauma(0.7)


func _update_hud() -> void:
	_hud.update_numbers(sim)
	_hud.show_real_speed(SPEEDS[_speed_index], _runner.measured_speed())


## Rule meters, and the ambience that follows what the ants do.
func _show_activity() -> void:
	var hits: PackedInt32Array = sim.take_rule_hits()
	_panel.set_activity(hits)
	var total: int = 0
	var on_trail: int = 0
	for index: int in hits.size():
		total += hits[index]
		@warning_ignore("integer_division")
		var caste: int = index / ColonySim.HIT_STRIDE
		var rule: int = index % ColonySim.HIT_STRIDE
		if Cards.channel(rules.card_at(caste, rule, RuleSet.SLOT_ACTION)) >= 0:
			on_trail += hits[index]
	var feet: float = 0.0
	if total > 0:
		feet = 0.08 + 0.5 * sqrt(float(sim.alive_count) / 2000.0) * (0.7 + 0.3 * _world.camera.zoom)
	var trail_share: float = float(on_trail) / float(maxi(total, 1))
	Audio.set_ambience(0.7, feet, 0.4 * trail_share)
	var danger: float = ColonyMood.danger(sim.storm, sim.enemies)
	var goal: float = sim.food_goal_progress() if def.goal_food > 0 else 0.0
	Audio.music.set_levels(ColonyMood.levels(sim.alive_count, trail_share, goal, danger))


## Looks at the board and shows the help for the next open step.
func _update_hint() -> void:
	_ladder.update(rules)
	_show_hint()


func _show_hint() -> void:
	_hand.point(null, null, Cards.NONE)
	_panel.hint_card = Cards.NONE
	var level: HintLadder.Level = _ladder.level
	var can_help: bool = level != HintLadder.Level.NONE and level != HintLadder.Level.CARD
	var moves: bool = _ladder.kind == HintLadder.Kind.MOVE_UP
	var values: Dictionary = {"rule": _ladder.rule + 1}
	var text: String = tr(def.brief_key)
	if level == HintLadder.Level.NUDGE or (level != HintLadder.Level.NONE and def.hint_level == 3):
		text = tr(def.hint_key())
	elif level == HintLadder.Level.SLOT:
		text = tr("HINT_MOVE_SLOT" if moves else "HINT_SLOT").format(values)
	elif level == HintLadder.Level.CARD:
		values["card"] = tr(Cards.name_key(_ladder.card))
		text = tr("HINT_MOVE_CARD" if moves else "HINT_CARD").format(values)
	_hud.show_text(text, can_help)
	if level < HintLadder.Level.SLOT:
		return
	if _ladder.caste != _panel.caste_shown:
		var tab: Button = _panel.tab_button(_ladder.caste)
		_hud.show_text(tr("HINT_TAB"), can_help)
		_hand.point(tab, tab, Cards.NONE)
		return
	var target: Control = _panel.slot_tile(_ladder.rule, _ladder.slot)
	if moves:
		target = _panel.up_button(_ladder.rule)
	if level == HintLadder.Level.SLOT or moves:
		_hand.point(target, target, Cards.NONE)
		return
	_hand.point(_panel.tray_tile(_ladder.card), target, _ladder.card)
	_panel.hint_card = _ladder.card
	_panel.hint_slot = Vector2i(_ladder.rule, _ladder.slot)


func _diagnosis() -> String:
	var found: ColonyDiagnosis = ColonyDiagnosis.of(sim)
	return tr(found.key).format(found.values)


func _finish() -> void:
	_finished = true
	_update_hud()
	var won: bool = sim.outcome == ColonySim.Outcome.WON
	var seconds: int = int(sim.seconds())
	var cards: int = rules.card_count()
	var stars: int = ScenarioScore.stars(def, won, float(seconds), cards)
	var gain: int = 0
	if not won:
		_ladder.count_loss()
		_show_hint()
	ColonyProgress.save_rules(Save.data, def.id, rules)
	if won:
		gain = ColonyProgress.record_win(Save.data, def.id, stars, cards, seconds)
	Save.save_game()
	Audio.play_sfx(&"hatch" if won else &"lose")
	_shake.add_trauma(0.35)
	_halt()
	_result = ResultOverlay.new()
	_result.def = def
	_result.won = won
	_result.stars = stars
	_result.seconds = seconds
	_result.cards = cards
	_result.deaths = sim.deaths
	_result.jelly_gain = gain
	_result.lose_reason = sim.lose_reason
	_result.diagnosis = "" if won else _diagnosis()
	_result.has_next = GameSession.next() != null or Platform.entitlements.is_demo()
	_result.retry_requested.connect(_on_result_retry)
	_result.map_requested.connect(_on_result_leave.bind(false))
	_result.next_requested.connect(_on_result_leave.bind(true))
	UiOverlay.open(_content, _result, self)
	if won:
		_report_win(cards)


## Stats and the fewest cards leaderboard. Never written to Valve's shared test app.
func _report_win(cards: int) -> void:
	var backend: PlatformBackend = Platform.backend
	if not GameConfig.may_write_platform(backend.backend_name()):
		return
	backend.add_stat_int(GameConfig.STAT_WINS, 1)
	backend.add_stat_int(GameConfig.STAT_FOOD, sim.delivered)
	if def.index >= 1:
		backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_HIGHWAY)
	backend.store_stats()
	if not backend.score_submitted.is_connected(_on_score_submitted):
		backend.score_submitted.connect(_on_score_submitted)
	backend.submit_score(ScenarioScore.board_name(def), ScenarioScore.board_score(cards))


func _on_score_submitted(_board: String, success: bool, rank: int) -> void:
	if success and is_instance_valid(_result):
		_result.show_rank(rank)


func _on_result_retry() -> void:
	_result = null
	get_tree().paused = false
	restart()


func _on_result_leave(to_next: bool) -> void:
	_result = null
	_leave(to_next)


func _build() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Palette.BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	_content = MarginContainer.new()
	_content.name = "Content"
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		_content.add_theme_constant_override("margin_" + side, 18)
	add_child(_content)
	var split: HBoxContainer = HBoxContainer.new()
	split.add_theme_constant_override(&"separation", 16)
	_content.add_child(split)
	_hud = GameHud.new()
	split.add_child(_hud)
	_hud.build(def, SPEEDS)
	_hud.speed_chosen.connect(_set_speed)
	_hud.restart_pressed.connect(restart)
	_hud.pause_pressed.connect(open_pause)
	_hud.hint_pressed.connect(ask_hint)
	_world = _hud.world
	_hud.controls.picked.connect(_on_ant_picked)
	_panel = RulesPanel.new()
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	split.add_child(_panel)
	_hand = HintHand.new()
	_hand.name = "HintHand"
	add_child(_hand)
