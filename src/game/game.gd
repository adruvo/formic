extends Control
## The game screen: steps the ColonySim, shows it, lets the player edit the rule cards
## while it runs and ends with the result overlay. All rules live in src/sim.

const SPEEDS: PackedInt32Array = [0, 1, 4, 16]
const FRAME_BUDGET_USEC: int = 9000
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
var _finished: bool = false
var _leaving: bool = false
var _pause_menu: PauseMenu
var _result: ResultOverlay
var _shake: ScreenShake = ScreenShake.new()

var _content: MarginContainer
var _world: WorldView
var _panel: RulesPanel
var _hand: HintHand
var _title: Label
var _food_label: Label
var _food_bar: ProgressBar
var _time_label: Label
var _ants_label: Label
var _loss_label: Label
var _status_chip: PanelContainer
var _strip: Label
var _speed_buttons: Array[Button] = []
var _hints: HintBar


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
	_world.gui_input.connect(_on_world_input)
	_title.text = def.title_key
	_set_speed(1)
	_update_hud()
	_update_hint()
	var first: CardTile = _panel.tray_tile(def.cards[0]) if not def.cards.is_empty() else null
	if first != null:
		UiOverlay.focus(first)
	Juice.fade_in(_content, 0.3)


func _process(delta: float) -> void:
	var speed: int = SPEEDS[_speed_index]
	if speed > 0 and sim.outcome == ColonySim.Outcome.RUNNING:
		_accumulator += delta * float(ColonySim.TICKS_PER_SECOND * speed)
		var ticks: int = mini(int(_accumulator), speed * 4)
		_accumulator -= float(ticks)
		var started: int = Time.get_ticks_usec()
		for done: int in ticks:
			sim.step()
			if done % 4 == 3 and Time.get_ticks_usec() - started > FRAME_BUDGET_USEC:
				_accumulator = 0.0
				break
		_world.tick_alpha = clampf(_accumulator, 0.0, 1.0)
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
		_panel.set_activity(sim.take_rule_hits())
	if sim.outcome != ColonySim.Outcome.RUNNING and not _finished:
		_finish()


## Game keys are read before the focused control, because Space and Tab would otherwise
## be taken by it (accept and focus-next).
func _input(event: InputEvent) -> void:
	if _pause_menu != null or _result != null or _leaving:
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
	elif event.is_action_pressed(&"switch_caste") and def.uses_soldiers:
		_panel.show_caste(1 - _panel.caste_shown)
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu != null or _result != null:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		open_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if is_node_ready() and not DevTools.is_automated():
			open_pause()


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
	sim = ColonySim.new(def, rules)
	_finished = false
	_accumulator = 0.0
	_world.set_sim(sim)
	_update_hud()
	Audio.play_ui(&"ui_confirm")
	if _speed_index == 0:
		_set_speed(_last_running_speed)


func open_pause() -> void:
	if _pause_menu != null or _result != null or _leaving or SceneRouter.is_transitioning:
		return
	get_tree().paused = true
	Events.pause_changed.emit(true)
	_pause_menu = PauseMenu.new()
	_pause_menu.resumed.connect(_on_resumed)
	_pause_menu.menu_requested.connect(_leave.bind(false))
	UiOverlay.open(_content, _pause_menu, self)


func _on_resumed() -> void:
	_pause_menu = null
	get_tree().paused = false
	Events.pause_changed.emit(false)


func _leave(to_next: bool) -> void:
	_leaving = true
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
	for button_index: int in _speed_buttons.size():
		_speed_buttons[button_index].set_pressed_no_signal(button_index == _speed_index)


func _on_rules_changed() -> void:
	ColonyProgress.save_rules(Save.data, def.id, rules)
	_update_hint()
	_update_hud()


func _on_caste_changed(caste: int) -> void:
	_select_any(caste, false)
	_update_hint()


func _on_world_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			var at: Vector2 = _world.to_world(button.position)
			var found: int = sim.nearest_ant(at.x, at.y, PICK_REACH)
			_world.selected = found
			if found >= 0:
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
					Audio.play_sfx(&"deliver", 0.12)
					_food_label.pivot_offset = _food_label.size * 0.5
					Juice.punch(_food_label, 0.12, 0.12)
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
	if def.goal_food > 0:
		_food_label.text = "%d / %d" % [sim.stock, def.goal_food]
		_food_bar.value = sim.food_goal_progress() * 100.0
	else:
		_food_label.text = str(sim.stock)
		_food_bar.value = 100.0
	var now: int = int(sim.seconds())
	if def.time_limit > 0:
		_time_label.text = "%s / %s" % [_clock(now), _clock(def.time_limit)]
		var late: bool = now > def.time_limit - 30
		_time_label.add_theme_color_override(
			&"font_color", Palette.negative() if late else Palette.TEXT
		)
	else:
		_time_label.text = _clock(now)
	_ants_label.text = str(sim.colony_size())
	var parts: PackedStringArray = PackedStringArray()
	if def.max_deaths > 0:
		parts.append(tr("HUD_LOSSES").format({"count": sim.deaths, "limit": def.max_deaths}))
	if def.goal_kills > 0:
		parts.append(tr("HUD_KILLS").format({"count": sim.kills, "goal": def.goal_kills}))
	var to_flood: int = sim.seconds_to_flood()
	if sim.map.flooded:
		parts.append(tr("HUD_FLOOD"))
	elif to_flood >= 0:
		parts.append(tr("HUD_FLOOD_IN").format({"seconds": to_flood}))
	_loss_label.text = "   ".join(parts)
	_status_chip.visible = not parts.is_empty()


func _clock(total: int) -> String:
	@warning_ignore("integer_division")
	return "%d:%02d" % [total / 60, total % 60]


## Points the ghost hand at the next tutorial step that is not done yet.
func _update_hint() -> void:
	var text: String = def.brief_key
	_hand.point(null, null, Cards.NONE)
	_panel.hint_card = Cards.NONE
	for step: int in def.hint_count():
		var at: int = step * 4
		var caste: int = def.hints[at]
		var card: int = def.hints[at + 3]
		if rules.card_at(caste, def.hints[at + 1], def.hints[at + 2]) == card:
			continue
		text = def.hint_key()
		var from: Control = _panel.tray_tile(card)
		var to: Control = _panel.slot_tile(def.hints[at + 1], def.hints[at + 2])
		if caste != _panel.caste_shown:
			to = _panel.find_child("Tab%d" % caste, true, false)
			_hand.point(to, to, Cards.NONE)
		else:
			_hand.point(from, to, card)
			_panel.hint_card = card
			_panel.hint_slot = Vector2i(def.hints[at + 1], def.hints[at + 2])
		break
	_strip.text = text


func _finish() -> void:
	_finished = true
	var won: bool = sim.outcome == ColonySim.Outcome.WON
	var seconds: int = int(sim.seconds())
	var cards: int = rules.card_count()
	var stars: int = ScenarioScore.stars(def, won, float(seconds), cards)
	var gain: int = 0
	ColonyProgress.save_rules(Save.data, def.id, rules)
	if won:
		gain = ColonyProgress.record_win(Save.data, def.id, stars, cards, seconds)
	Save.save_game()
	Audio.play_sfx(&"hatch" if won else &"lose")
	_shake.add_trauma(0.35)
	get_tree().paused = true
	_result = ResultOverlay.new()
	_result.def = def
	_result.won = won
	_result.stars = stars
	_result.seconds = seconds
	_result.cards = cards
	_result.deaths = sim.deaths
	_result.jelly_gain = gain
	_result.lose_reason = sim.lose_reason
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
	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 8)
	split.add_child(left)
	left.add_child(_build_top_bar())
	_world = WorldView.new()
	_world.name = "World"
	_world.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_world)
	_status_chip = PanelContainer.new()
	_status_chip.name = "Status"
	_status_chip.theme_type_variation = &"RowPanel"
	_status_chip.z_index = 20
	_status_chip.position = Vector2(34.0, 30.0)
	_status_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.add_child(_status_chip)
	_loss_label = Label.new()
	_loss_label.theme_type_variation = &"HudLabel"
	_loss_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_status_chip.add_child(_loss_label)
	_strip = Label.new()
	_strip.name = "Strip"
	_strip.theme_type_variation = &"AccentLabel"
	_strip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_strip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_strip.custom_minimum_size = Vector2(0.0, 84.0)
	_strip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	left.add_child(_strip)
	left.add_child(_build_bottom_bar())
	_panel = RulesPanel.new()
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	split.add_child(_panel)
	_hand = HintHand.new()
	_hand.name = "HintHand"
	add_child(_hand)


func _build_top_bar() -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 12)
	_title = Label.new()
	_title.theme_type_variation = &"SubHeaderLabel"
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.clip_text = true
	bar.add_child(_title)
	var food_chip: HBoxContainer = _chip(bar, "HUD_FOOD")
	_food_label = _value_label(food_chip)
	_food_bar = ProgressBar.new()
	_food_bar.custom_minimum_size = Vector2(100.0, 18.0)
	_food_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_food_bar.show_percentage = false
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Palette.BACKGROUND_DEEP
	back.set_corner_radius_all(9)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Palette.ACCENT
	fill.set_corner_radius_all(9)
	_food_bar.add_theme_stylebox_override(&"background", back)
	_food_bar.add_theme_stylebox_override(&"fill", fill)
	food_chip.add_child(_food_bar)
	_time_label = _value_label(_chip(bar, "HUD_TIME"))
	_ants_label = _value_label(_chip(bar, "HUD_ANTS"))
	var menu: Button = Button.new()
	menu.name = "PauseButton"
	menu.theme_type_variation = &"SmallButton"
	menu.text = "GAME_PAUSE"
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(open_pause)
	bar.add_child(menu)
	return bar


func _chip(bar: Control, caption_key: String) -> HBoxContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.theme_type_variation = &"RowPanel"
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	chip.add_child(box)
	if not caption_key.is_empty():
		var caption: Label = Label.new()
		caption.theme_type_variation = &"DimLabel"
		caption.text = caption_key
		box.add_child(caption)
	bar.add_child(chip)
	return box


func _value_label(box: Control) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = &"HudLabel"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(label)
	return label


func _build_bottom_bar() -> Control:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", 8)
	var group: ButtonGroup = ButtonGroup.new()
	var labels: PackedStringArray = ["II", "1x", "4x", "16x"]
	for index: int in SPEEDS.size():
		var button: Button = Button.new()
		button.name = "Speed%d" % SPEEDS[index]
		button.theme_type_variation = &"SmallButton"
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.toggle_mode = true
		button.button_group = group
		button.text = labels[index]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(72.0, 52.0)
		button.pressed.connect(_set_speed.bind(index))
		bar.add_child(button)
		_speed_buttons.append(button)
	var again: Button = Button.new()
	again.name = "Restart"
	again.theme_type_variation = &"SmallButton"
	again.text = "GAME_RESTART"
	again.focus_mode = Control.FOCUS_NONE
	again.pressed.connect(restart)
	bar.add_child(again)
	_hints = HintBar.new()
	var actions: Array[StringName] = [&"run_stop", &"speed_up", &"restart"]
	var texts: Array[String] = ["HINT_PLAY_PAUSE", "HINT_FASTER", "HINT_RESTART"]
	if def.uses_soldiers:
		actions[2] = &"switch_caste"
		texts[2] = "HINT_CASTE"
	_hints.set_hints(actions, texts)
	# The hints may be wider than the room that is left (long languages): clip, never push
	# the rules panel off the screen.
	var clip: Control = Control.new()
	clip.clip_contents = true
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.custom_minimum_size = Vector2(0.0, 52.0)
	bar.add_child(clip)
	clip.add_child(_hints)
	_hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return bar
