extends Control
## The colony map: pick a scenario, open the sandbox, visit the hatchery.

const COLUMNS: int = 4

var _content: MarginContainer
var _grid: GridContainer
var _jelly: Label
var _tiles: Array[ScenarioTile] = []
var _sandbox: ScenarioTile
var _hatchery_button: Button


func _ready() -> void:
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_content = MarginContainer.new()
	_content.name = "Content"
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		_content.add_theme_constant_override("margin_" + side, 70)
	_content.add_theme_constant_override(&"margin_top", 36)
	_content.add_theme_constant_override(&"margin_bottom", 30)
	add_child(_content)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 18)
	_content.add_child(column)
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "MAP_TITLE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_jelly = Label.new()
	_jelly.theme_type_variation = &"AccentLabel"
	_jelly.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	header.add_child(_jelly)
	_hatchery_button = Button.new()
	_hatchery_button.name = "HatcheryButton"
	_hatchery_button.text = "MAP_HATCHERY"
	_hatchery_button.pressed.connect(open_hatchery)
	header.add_child(_hatchery_button)
	var back: Button = Button.new()
	back.name = "Back"
	back.text = "COMMON_BACK"
	back.pressed.connect(_on_back)
	header.add_child(back)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override(&"h_separation", 22)
	_grid.add_theme_constant_override(&"v_separation", 22)
	column.add_child(_grid)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_BACK"])
	column.add_child(hints)
	_fill()
	Juice.fade_in(_content, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED:
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


func tile(index: int) -> ScenarioTile:
	return _tiles[index]


func sandbox_tile() -> ScenarioTile:
	return _sandbox


func open_hatchery() -> void:
	var hatchery: Hatchery = Hatchery.new()
	hatchery.closed.connect(_fill)
	UiOverlay.open(_content, hatchery, self)


func _fill() -> void:
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_tiles.clear()
	var data: Dictionary = Save.data
	var ids: PackedStringArray = Scenarios.ids()
	_jelly.text = tr("HATCHERY_JELLY").format({"amount": ColonyProgress.jelly(data)}) + "   "
	var focus_index: int = mini(ColonyProgress.next_index(data, ids), ids.size() - 1)
	for def: ScenarioDef in Scenarios.all():
		var scenario_tile: ScenarioTile = ScenarioTile.new()
		scenario_tile.name = "Tile_" + def.id
		scenario_tile.def = def
		scenario_tile.stars = ColonyProgress.stars(data, def.id)
		scenario_tile.best_cards = ColonyProgress.best_cards(data, def.id)
		scenario_tile.locked = not ColonyProgress.is_open(data, def.index, ids)
		scenario_tile.pressed.connect(_play.bind(def.id))
		_grid.add_child(scenario_tile)
		_tiles.append(scenario_tile)
	_sandbox = ScenarioTile.new()
	_sandbox.name = "Tile_sandbox"
	_sandbox.def = Scenarios.sandbox()
	var demo: bool = Platform.entitlements.is_demo()
	var owned: bool = ColonyProgress.owns(data, ColonyProgress.ITEM_SANDBOX)
	_sandbox.locked = not owned and not demo
	_sandbox.caption = "MAP_SANDBOX" if owned and not demo else "MAP_SANDBOX_LOCKED"
	if demo:
		_sandbox.caption = "MAP_SANDBOX_FULL"
		_sandbox.pressed.connect(SceneRouter.go_to_demo_end)
	else:
		_sandbox.pressed.connect(_play.bind(Scenarios.SANDBOX_ID))
	_grid.add_child(_sandbox)
	var more: ScenarioTile = ScenarioTile.new()
	more.name = "Tile_more"
	more.caption = "MAP_MORE_DEMO" if demo else "MAP_MORE"
	more.locked = not demo
	if demo:
		more.pressed.connect(SceneRouter.go_to_demo_end)
	_grid.add_child(more)
	UiOverlay.focus(_tiles[focus_index])


func _play(id: String) -> void:
	Audio.play_ui(&"ui_confirm")
	GameSession.select(id)
	SceneRouter.go_to_game()


func _on_back() -> void:
	Audio.play_ui(&"ui_back")
	SceneRouter.go_to_menu()
