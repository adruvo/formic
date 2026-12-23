extends Control
## The game screen: steps the ColonySim, shows it, lets the player edit the rule cards
## while it runs and ends with the result overlay. All rules live in src/sim.

const SPEEDS: PackedInt32Array = [0, 1, 4, 16]
const HUD_EVERY_SECONDS: float = 0.12
const ACTIVITY_EVERY_SECONDS: float = 0.4
## Width of the board and the gaps beside the map.
const SIDE_ROOM: float = 640.0
## Height of everything beside the rules when the shelf runs under the whole screen.
const LOW_BOARD_REST: float = 577.0
const LOWEST_CARDS: float = 0.8
## Time for the ants to come out of the nest before the clock waits for a rule.
const GATHER_TICKS: int = 90
const PICK_REACH: float = 3.0
## A single step of a paused colony: a fifth of a second, every ant moves about its own length.
const STEP_TICKS: int = 12
## Real seconds between the win and its board of stars: the colony celebrates first.
const VICTORY_SECONDS: float = 1.1

var def: ScenarioDef
var rules: RuleSet
var sim: ColonySim

var _speed_index: int = 1
var _last_running_speed: int = 1
var _accumulator: float = 0.0
var _hud_timer: float = 0.0
var _activity_timer: float = 0.0
var _asked_ticks: int = 0
## Ticks that are left of a single step.
var _step_left: int = 0
var _log: RunLog = RunLog.new()
## The attempt before this one, null for none.
var _last_log: RunLog
var _was_running: bool = false
var _trail_heard: bool = false
var _finished: bool = false
var _finale: Tween
## The board of stars while the colony still celebrates.
var _waiting: ResultOverlay
var _leaving: bool = false
var _pause_menu: PauseMenu
var _share: ShareDialog
var _result: ResultOverlay

var _content: MarginContainer
## The map with the board beside it, and under both the shelf when it is long.
var _floors: VBoxContainer
var _world: WorldView
var _panel: RulesPanel
var _hud: GameHud
var _runner: SimRunner = SimRunner.new()
var _guide: HintGuide
var _feedback: ColonyFeedback
var _voice: ColonyVoice = ColonyVoice.new()


func _ready() -> void:
	def = GameSession.current()
	rules = ColonyProgress.load_rules(Save.data, def)
	sim = ColonySim.new(def, rules)
	_build()
	var skin: String = ColonyProgress.skin(Save.data)
	_world.worker_color = Palette.skin(skin)
	_world.soldier_color = Palette.soldier(skin)
	_world.set_sim(sim)
	_panel.has_last_board = _last_board() != null
	_panel.setup(rules, def)
	_panel.last_board_pressed.connect(use_last_board)
	_panel.rules_changed.connect(_on_rules_changed)
	_panel.caste_changed.connect(_on_caste_changed)
	_panel.share_pressed.connect(open_share)
	_runner.after_steps = _world.write_ants
	_set_speed(1)
	Audio.music.play(MusicBook.GAME)
	Audio.set_place(def.biome)
	_update_hud()
	_guide.update(rules)
	var first: CardTile = _panel.tray_tile(def.cards[0]) if not def.cards.is_empty() else null
	if first != null:
		UiOverlay.focus(first)
	# On a phone a finished board needs no cards, so the map is free.
	_panel.shelf.set_open(_guide.has_next_step() or rules.card_count() == 0)
	Juice.fade_in(_content, 0.3)


## The sim may run on a worker thread between two frames. finish() comes first, so the rest
## of the frame reads a sim that stands still; the next batch starts at the very end.
func _process(delta: float) -> void:
	_runner.finish()
	_runner.pace_with(delta)
	_runner.measure(_runner.steps_done() if _was_running else 0, delta)
	_feedback.play_events(sim, delta)
	_feedback.shake.strength = 0.0 if Juice.reduced_motion else Settings.data.screen_shake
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
	_let_ants_tell(delta)
	_world.refresh(delta)
	_was_running = false
	if sim.outcome != ColonySim.Outcome.RUNNING:
		if not _finished:
			_finish()
		return
	var chosen: int = SPEEDS[_speed_index]
	if chosen == 0 and _step_left > 0:
		chosen = 1
	if chosen == 0 or waits_for_rules():
		return
	_guide.advance(delta)
	# Steps a full batch had no time for are made up later, up to a short moment.
	_accumulator += minf(float(_asked_ticks - _runner.steps_done()), float(chosen))
	_accumulator += minf(delta, SimRunner.CATCH_UP) * float(ColonySim.TICKS_PER_SECOND * chosen)
	_asked_ticks = mini(int(_accumulator), SimRunner.most_ticks(chosen, delta))
	_accumulator = minf(_accumulator - float(_asked_ticks), 1.0)
	if _speed_index == 0:
		_asked_ticks = mini(_asked_ticks, _step_left)
		_step_left -= _asked_ticks
	_world.tick_alpha = clampf(_accumulator, 0.0, 1.0)
	_was_running = true
	_runner.start(sim, _asked_ticks)


func _exit_tree() -> void:
	_runner.finish()
	_drop_finale()


## Game keys are read before the focused control, because Space and Tab would otherwise
## be taken by it (accept and focus-next).
func _input(event: InputEvent) -> void:
	# Anything the player does may read or change the sim and its rules.
	_runner.finish()
	if _is_busy():
		return
	var used: bool = true
	if event.is_action_pressed(&"run_stop"):
		_set_speed(_last_running_speed if _speed_index == 0 else 0)
	elif event.is_action_pressed(&"speed_up"):
		_set_speed(mini(_speed_index + 1, SPEEDS.size() - 1))
	elif event.is_action_pressed(&"speed_down"):
		_set_speed(maxi(_speed_index - 1, 0))
	elif event.is_action_pressed(&"step_once", true):
		step_once()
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
	if _is_busy():
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not DevTools.is_automated():
			open_pause.call_deferred()


## A dialog is open, or the scenario has just ended.
func _is_busy() -> bool:
	var dialog: bool = _pause_menu != null or _share != null or _result != null
	return dialog or _leaving or _finished


## The colony while no thread works on it, for tests and tools.
func resting_sim() -> ColonySim:
	_runner.finish()
	return sim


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


## Nobody has to read a shelf of cards against the clock: until the first rule is complete the
## colony gathers at the nest and the time stands still.
func waits_for_rules() -> bool:
	return sim.tick >= GATHER_TICKS and sim.delivered == 0 and not rules.has_active_rule()


## Lets a stopped colony do one small step, so a rule can be watched as it is followed.
func step_once() -> void:
	if _speed_index != 0:
		_set_speed(0)
	_step_left = STEP_TICKS


## Starts the scenario again with the rules that are on the board.
func restart() -> void:
	_runner.finish()
	_runner.reset_meter()
	_asked_ticks = 0
	_was_running = false
	_trail_heard = false
	sim = ColonySim.new(def, rules)
	_finished = false
	_drop_finale()
	_accumulator = 0.0
	_step_left = 0
	_last_log = _log if _log.points.size() > 2 else _last_log
	_log = RunLog.new()
	_voice.reset()
	_feedback.reset(sim)
	_world.set_sim(sim)
	_update_hud()
	Audio.play_ui(&"ui_confirm")
	if _speed_index == 0:
		_set_speed(_last_running_speed)


func open_pause() -> void:
	if _is_busy() or SceneRouter.is_transitioning:
		return
	_halt()
	Events.pause_changed.emit(true)
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_leave.bind(false))
	UiOverlay.open(_content, _pause_menu, self)


## Copy or load a colony code. The board changes only when a valid code is loaded.
func open_share() -> void:
	if _is_busy():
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


## The newest board of an earlier scenario, null when there is none.
func _last_board() -> RuleSet:
	if def.is_sandbox:
		return null
	var list: Array[ScenarioDef] = Scenarios.all()
	for index: int in range(def.index - 1, -1, -1):
		if ColonyProgress.has_saved_rules(Save.data, list[index].id):
			return ColonyProgress.load_rules(Save.data, list[index])
	return null


## Lays out the cards of the scenario before, so an empty board is no typing exercise.
func use_last_board() -> void:
	var last: RuleSet = _last_board()
	if last != null:
		load_shared(last)
		_panel.deal()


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
	var demo_over: bool = Platform.entitlements.is_demo()
	if demo_over and next != null:
		demo_over = not Scenarios.in_demo(next)
	if not to_next:
		SceneRouter.go_to_scenarios()
	elif demo_over:
		SceneRouter.go_to_demo_end()
	elif next != null:
		GameSession.select(next.id)
		SceneRouter.go_to_game()
	else:
		ColonyProgress.set_finished(Save.data)
		Save.save_game()
		SceneRouter.go_to_ending()


func _set_speed(index: int) -> void:
	_speed_index = clampi(index, 0, SPEEDS.size() - 1)
	_step_left = 0
	if _speed_index > 0:
		_last_running_speed = _speed_index
	_runner.reset_meter()
	_world.speed = float(SPEEDS[_speed_index])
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
	_panel.shelf.set_open(false)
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
	var active: int = rule if rule < RuleSet.MAX_RULES else -1
	_panel.set_running_rule(caste, active)
	var action: int = rules.card_at(caste, active, RuleSet.SLOT_ACTION) if active >= 0 else -1
	# An ant without a rule has more to say, see ColonyVoice.
	_world.show_thought(index if active >= 0 else -1, active, action)


func _update_hud() -> void:
	_hud.update_numbers(sim, waits_for_rules())
	_hud.show_real_speed(SPEEDS[_speed_index], _runner.measured_speed())


## How many ants follow each rule, who has none, and the sound that goes with it.
func _show_activity() -> void:
	_log.note(sim)
	var hits: PackedInt32Array = sim.take_rule_hits()
	_panel.set_activity(hits, sim.alive_of(_panel.caste_shown))
	_feedback.follow(sim, hits)
	var running: float = ACTIVITY_EVERY_SECONDS if _speed_index > 0 else 0.0
	_voice.look(sim, _panel.rows_shown(), hits, running)
	_hud.invite_hint(_voice.is_stuck())
	var trouble: TroubleWatch = _voice.trouble
	_world.mark_ants(trouble.trouble if trouble.telling else null, _voice.anyone_idle)


## Says near the ants themselves what is wrong, and shows the rule on the board.
func _let_ants_tell(delta: float) -> void:
	_voice.advance(sim, _panel.rows_shown(), _world.selected, delta, _speed_index > 0)
	_panel.show_waiting(_voice.why, _voice.told, _voice.wrong)
	_world.show_note(_voice.notice, _hud.signs(), delta)


func _diagnosis() -> String:
	var found: ColonyDiagnosis = ColonyDiagnosis.of(sim)
	return tr(found.key).format(found.values)


func _finish() -> void:
	_finished = true
	_log.note(sim, true)
	_update_hud()
	var won: bool = sim.outcome == ColonySim.Outcome.WON
	var seconds: int = int(sim.seconds())
	var cards: int = rules.card_count()
	var losses: int = sim.losses()
	var leaf: bool = ScenarioScore.leaf(def, won, losses)
	var before: Array[int] = ColonyProgress.bests(Save.data, def.id)
	var stars: int = ScenarioScore.stars(def, won, float(seconds), cards, sim.stock)
	var gain: int = 0
	if not won:
		_guide.count_loss()
	ColonyProgress.save_rules(Save.data, def.id, rules)
	if won:
		gain = ColonyProgress.record_win(Save.data, def.id, stars, cards, seconds, losses, leaf)
	Save.save_game()
	Audio.play_sfx(&"hatch" if won else &"lose")
	var made: ResultOverlay = ResultOverlay.new()
	made.def = def
	made.won = won
	made.stars = stars
	made.seconds = seconds
	made.cards = cards
	made.losses = losses
	made.stock = sim.stock
	made.leaf = leaf
	made.run = _log
	made.run_before = _last_log
	made.best_before = before
	made.jelly_gain = gain
	made.lose_reason = sim.lose_reason
	if not won:
		made.diagnosis = _diagnosis()
		made.next_step = _guide.text() if _guide.has_next_step() else ""
		made.beside = _panel
		made.above = _panel.shelf
	made.has_next = true
	made.retry_requested.connect(_on_result_retry)
	made.map_requested.connect(_on_result_leave.bind(false))
	made.next_requested.connect(_on_result_leave.bind(true))
	if not won:
		_open_result(made)
		return
	WinReport.send(def, sim.delivered, cards, _on_score_submitted)
	_feedback.victory(sim)
	_waiting = made
	_finale = create_tween()
	_finale.tween_interval(VICTORY_SECONDS * (0.4 if Juice.reduced_motion else 1.0))
	_finale.tween_callback(_open_result.bind(made))


func _drop_finale() -> void:
	if _finale != null:
		_finale.kill()
	if _waiting != null:
		_waiting.free()
	_waiting = null


func _open_result(made: ResultOverlay) -> void:
	_waiting = null
	_halt()
	_result = made
	UiOverlay.open(_content, _result, self)


## With all cards out two rows under the map are not enough. The shelf then runs under the
## board too and the board gets lower, the map keeps its size.
func _arrange() -> void:
	var room: Vector2 = get_viewport_rect().size
	var long: bool = CardShelf.rows_for(def.cards, room.x - SIDE_ROOM) > 2
	var home: Control = _floors if long else _hud
	if _panel.shelf.get_parent() != home:
		var focused: Control = get_viewport().gui_get_focus_owner()
		_panel.shelf.reparent(home, false)
		if focused != null and _panel.shelf.is_ancestor_of(focused):
			focused.grab_focus(UiOverlay.hides_ring())
	var tile: float = (room.y - LOW_BOARD_REST) / float(RuleSet.MAX_RULES) - 6.0
	var zoom: float = clampf(tile / CardPainter.TILE.y, LOWEST_CARDS, 1.0) if long else 1.0
	_hud.set_low(long)
	_panel.set_low(zoom, _hud.stage if long else null)
	_hang_foot()


func _hang_foot() -> void:
	if _panel.foot().get_parent() == _hud.stage:
		_hud.hang(_panel.foot())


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
	var background: SoilBackdrop = SoilBackdrop.new()
	add_child(background)
	_content = MarginContainer.new()
	_content.name = "Content"
	var safe: Control = Control.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)
	SafeArea.keep(safe)
	var fit: FitBox = FitBox.new()
	safe.add_child(fit)
	for side: String in ["left", "top", "right", "bottom"]:
		_content.add_theme_constant_override("margin_" + side, 10)
	fit.add_child(_content)
	var split: HBoxContainer = HBoxContainer.new()
	split.add_theme_constant_override(&"separation", 10)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_floors = VBoxContainer.new()
	_floors.add_theme_constant_override(&"separation", 10)
	_content.add_child(_floors)
	_floors.add_child(split)
	_hud = GameHud.new()
	split.add_child(_hud)
	_hud.build(def, SPEEDS)
	_hud.speed_chosen.connect(_set_speed)
	_hud.restart_pressed.connect(restart)
	_hud.step_pressed.connect(step_once)
	_hud.pause_pressed.connect(open_pause)
	_hud.hint_pressed.connect(ask_hint)
	_world = _hud.world
	_hud.controls.picked.connect(_on_ant_picked)
	var side_column: VBoxContainer = VBoxContainer.new()
	side_column.name = "Side"
	side_column.alignment = BoxContainer.ALIGNMENT_CENTER
	side_column.add_theme_constant_override(&"separation", 10)
	split.add_child(side_column)
	_panel = RulesPanel.new()
	if PhonePage.active():
		_hud.build_phone(_panel.shelf)
	else:
		side_column.add_child(_hud.goal)
		_hud.add_child(_panel.shelf)
	side_column.add_child(_panel)
	side_column.add_child(_hud.speed_bar)
	if not PhonePage.active():
		_arrange()
		get_viewport().size_changed.connect(_arrange, CONNECT_DEFERRED)
		_world.resized.connect(_hang_foot)
	var hand: HintHand = HintHand.new()
	hand.name = "HintHand"
	add_child(hand)
	var air: Control = Control.new()
	air.name = "Air"
	air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	air.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(air)
	_panel.air = air
	_guide = HintGuide.new(def, _panel, _hud, hand)
	_feedback = ColonyFeedback.new(_world, _hud.food_label())
	_feedback.reset(sim)
