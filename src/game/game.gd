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
var _asked_ticks: int = 0
var _was_running: bool = false
var _trail_heard: bool = false
var _finished: bool = false
var _leaving: bool = false
var _pause_menu: PauseMenu
var _share: ShareDialog
var _result: ResultOverlay

var _content: MarginContainer
var _world: WorldView
var _panel: RulesPanel
var _hud: GameHud
var _runner: SimRunner = SimRunner.new()
var _guide: HintGuide
var _feedback: ColonyFeedback


func _ready() -> void:
	def = GameSession.current()
	rules = ColonyProgress.load_rules(Save.data, def)
	sim = ColonySim.new(def, rules)
	_build()
	var skin: String = ColonyProgress.skin(Save.data)
	_world.worker_color = Palette.skin(skin)
	_world.soldier_color = Palette.soldier(skin)
	_world.set_sim(sim)
	_panel.setup(rules, def)
	_panel.rules_changed.connect(_on_rules_changed)
	_panel.caste_changed.connect(_on_caste_changed)
	_panel.share_pressed.connect(open_share)
	_runner.after_steps = _world.write_ants
	_set_speed(1)
	Audio.music.play(MusicBook.GAME)
	_update_hud()
	_guide.update(rules)
	var first: CardTile = _panel.tray_tile(def.cards[0]) if not def.cards.is_empty() else null
	if first != null:
		UiOverlay.focus(first)
	Juice.fade_in(_content, 0.3)


## The sim may run on a worker thread between two frames. finish() comes first, so the rest
## of the frame reads a sim that stands still; the next batch starts at the very end.
func _process(delta: float) -> void:
	_runner.finish()
	_runner.measure(_runner.steps_done() if _was_running else 0, delta)
	_feedback.play_events(sim, delta)
	_feedback.shake.strength = Settings.data.screen_shake
	_world.shake_offset = _feedback.shake.update(delta)
	_follow_selected()
	_panel.spotlight.advance(delta)
	_world.point_out(_panel.spotlight)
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
	_guide.advance(delta)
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


func ask_hint() -> void:
	_guide.ask()


func hint_ladder() -> HintLadder:
	return _guide.ladder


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
	_guide.update(rules)
	_update_hud()
	if not _trail_heard and rules.data.has(Cards.M_LAY_A):
		_trail_heard = true
		Audio.play_sfx(&"trail")


func _on_caste_changed(_caste: int) -> void:
	_guide.update(rules)


func _on_ant_picked(at: Vector2) -> void:
	var found: int = sim.nearest_ant(at.x, at.y, PICK_REACH)
	_world.selected = found
	if found < 0:
		return
	Audio.play_ui(&"ui_hover")
	if sim.caste[found] != _panel.caste_shown and def.uses_soldiers:
		_panel.show_caste(sim.caste[found])
		_world.selected = found


## Lights the rule of the ant the player picked, so one program can be watched as it runs.
func _follow_selected() -> void:
	var index: int = _world.selected
	if index >= 0 and (index >= sim.count or sim.alive[index] == 0):
		_world.selected = -1
		index = -1
	var rule: int = sim.rule_of[index] if index >= 0 else ColonySim.NO_RULE
	var caste: int = sim.caste[index] if index >= 0 else 0
	_panel.set_running_rule(caste, rule if rule < RuleSet.MAX_RULES else -1)


func _update_hud() -> void:
	_hud.update_numbers(sim)
	_hud.show_real_speed(SPEEDS[_speed_index], _runner.measured_speed())


## How many ants follow each rule, who has none, and the sound that goes with it.
func _show_activity() -> void:
	var hits: PackedInt32Array = sim.take_rule_hits()
	_panel.set_activity(hits, sim.alive_of(_panel.caste_shown))
	_world.mark_idle_ants()
	_feedback.follow(sim, hits)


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
		_guide.count_loss()
	ColonyProgress.save_rules(Save.data, def.id, rules)
	if won:
		gain = ColonyProgress.record_win(Save.data, def.id, stars, cards, seconds)
	Save.save_game()
	Audio.play_sfx(&"hatch" if won else &"lose")
	_feedback.shake.add_trauma(0.35)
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
	if not won:
		_result.diagnosis = _diagnosis()
		_result.next_step = _guide.text() if _guide.has_next_step() else ""
		_result.beside = _panel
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
	# Alone on this computer everybody is number one.
	var online: bool = Platform.backend.backend_name() != "null"
	if success and online and is_instance_valid(_result):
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
	var hand: HintHand = HintHand.new()
	hand.name = "HintHand"
	add_child(hand)
	_guide = HintGuide.new(def, _panel, _hud, hand)
	_feedback = ColonyFeedback.new(_world, _hud.food_label())
