extends Control
## Main menu: play (the next open scenario), colony map, settings, credits, quit.

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")

@onready var _column: VBoxContainer = %Column
@onready var _title: Label = %Title
@onready var _content: MarginContainer = %Content
@onready var _play: Button = %Play
@onready var _settings: Button = %Settings
@onready var _credits: Button = %Credits
@onready var _quit: Button = %Quit
@onready var _progress: Label = %Progress
@onready var _scenarios: Button = %Scenarios
@onready var _demo_badge: PanelContainer = %DemoBadge
@onready var _version: Label = %Version
@onready var _hints: HintBar = %Hints


func _ready() -> void:
	PhonePage.keep(_content)
	if PhonePage.active():
		for side: String in ["margin_top", "margin_bottom"]:
			_content.add_theme_constant_override(side, PhonePage.AIR)
		_content.add_theme_constant_override(&"margin_left", 60)
		_title.add_theme_font_size_override(&"font_size", 84)
		_hints.visible = false
		for button: Button in _buttons():
			PhonePage.touch(button)
	_play.pressed.connect(_on_play)
	_settings.pressed.connect(_on_settings)
	_scenarios.pressed.connect(_on_scenarios)
	_credits.pressed.connect(_on_credits)
	_quit.pressed.connect(_on_quit)
	_demo_badge.visible = Platform.entitlements.is_demo()
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	# Quit makes no sense on phones and consoles handle it themselves.
	_quit.visible = not OS.has_feature("mobile")
	_refresh_progress()
	UiOverlay.focus(_play)
	Juice.fade_in(_content, 0.3)
	_arrive.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_progress()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_quit()


func _buttons() -> Array[Button]:
	return [_play, _scenarios, _settings, _credits, _quit]


## The name first, then the buttons one after another.
func _arrive() -> void:
	var things: Array[Control] = [_title]
	things.append_array(_buttons())
	Parts.cascade(things, 0.05)


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _refresh_progress() -> void:
	var stars: int = ColonyProgress.total_stars(Save.data)
	var most: int = Scenarios.all().size() * ScenarioScore.MAX_STARS
	_progress.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_progress.text = tr("MENU_STARS").format({"stars": stars, "max": most}) if stars > 0 else ""
	var leaves: int = ColonyProgress.total_leaves(Save.data)
	if leaves > 0:
		_progress.text += "     " + tr("MENU_LEAVES").format({"leaves": leaves})
	_play.text = "MENU_CONTINUE" if stars > 0 else "MENU_PLAY"


func _on_play() -> void:
	Audio.play_ui(&"ui_confirm")
	var ids: PackedStringArray = Scenarios.ids()
	var next: int = ColonyProgress.next_index(Save.data, ids)
	if next >= ids.size():
		SceneRouter.go_to_scenarios()
		return
	GameSession.select(ids[next])
	SceneRouter.go_to_game()


func _on_scenarios() -> void:
	SceneRouter.go_to_scenarios()


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	UiOverlay.open(_content, screen, self)


func _on_credits() -> void:
	UiOverlay.open(_content, CreditsScreen.new(), self)


func _on_quit() -> void:
	if not _quit.visible:
		return
	var dialog: ConfirmDialog = ConfirmDialog.create("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	UiOverlay.open(_content, dialog, self)
	dialog.finished.connect(_on_quit_answer)


func _on_quit_answer(confirmed: bool) -> void:
	if confirmed:
		SceneRouter.quit_game()
