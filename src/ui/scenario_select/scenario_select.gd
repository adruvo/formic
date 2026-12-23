extends Control
## The colony map: the nest cut open, a chamber for each chapter and one for the sandbox, all
## of it on one screen. A plate tells about the scenario in focus. Shoulder buttons and page
## keys jump from chamber to chamber.

const MARGIN: float = 30.0

var _content: Control
var _nest: NestMap
var _plate: ScenarioPlate
var _header: Control
var _jelly: Label
var _stars: Label
var _tiles: Array[ScenarioTile] = []
var _sandbox: ScenarioTile
## The tile a finger has chosen: the first tap shows it, the second one starts it.
var _chosen: ScenarioTile
## The queen looks at the chamber that was filled last. Her words lie where the plate is.
var _queen: Speech


func _ready() -> void:
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	_nest = NestMap.new()
	_content.add_child(_nest)
	var safe: Control = Control.new()
	safe.name = "Safe"
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(safe)
	SafeArea.keep(safe)
	_header = _build_header()
	safe.add_child(_header)
	_header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_header.offset_left = MARGIN
	_header.offset_right = -MARGIN
	_header.offset_top = 14.0
	_plate = ScenarioPlate.new()
	_plate.play_pressed.connect(func() -> void: _start(_plate.shown))
	_content.add_child(_plate)
	resized.connect(_place_plate)
	var done: int = ColonyProgress.chapters_done(Save.data)
	_nest.celebrates = done > ColonyProgress.told(Save.data)
	_fill()
	if _nest.celebrates:
		_nest.celebrates = false
		_tell_chapter(done)
	_place_plate()
	Audio.set_ambience(0.7, 0.1, 0.0)
	Audio.set_place("")
	Audio.music.play(MusicBook.MENU)
	Juice.fade_in(_content, 0.25)


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


func _input(event: InputEvent) -> void:
	if _is_blocked():
		return
	var turn: int = 0
	if event is InputEventJoypadButton and event.is_pressed():
		var pad: InputEventJoypadButton = event
		if pad.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			turn = 1
		elif pad.button_index == JOY_BUTTON_LEFT_SHOULDER:
			turn = -1
	elif event.is_action_pressed(&"ui_page_down"):
		turn = 1
	elif event.is_action_pressed(&"ui_page_up"):
		turn = -1
	if turn != 0:
		get_viewport().set_input_as_handled()
		show_page(page() + turn)


func tile(index: int) -> ScenarioTile:
	return _tiles[index]


func sandbox_tile() -> ScenarioTile:
	return _sandbox


## The chamber of the scenario on the plate.
func page() -> int:
	var shown: ScenarioTile = _plate.shown
	if shown == null or shown.def.is_sandbox:
		return Scenarios.CHAPTERS
	return shown.def.chapter


func open_hatchery() -> void:
	var hatchery: Hatchery = Hatchery.new()
	hatchery.closed.connect(_fill)
	UiOverlay.open(_content, hatchery, self)


## Looks at a chamber: chapters first, the sandbox last. The focus goes to its first open
## scenario; a chamber that is not dug yet is only shown on the plate.
func show_page(index: int) -> void:
	var next: int = clampi(index, 0, Scenarios.CHAPTERS)
	var group: Array = _nest.groups[next]
	for one: ScenarioTile in group:
		if not one.disabled:
			Audio.play_ui(&"page", 0.06)
			UiOverlay.focus(one)
			_plate.show_tile(one)
			return
	var first: ScenarioTile = group[0]
	_plate.show_tile(first)


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _build_header() -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override(&"separation", 14)
	var back: Button = Parts.button(header, "COMMON_BACK", false)
	back.name = "Back"
	back.pressed.connect(_on_back)
	var star_sign: PanelContainer = Materials.make_sign("StarSign")
	star_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(star_sign)
	_stars = Parts.label(star_sign, &"HudLabel", "")
	_stars.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(space)
	var jelly_sign: PanelContainer = Materials.make_sign("JellySign")
	jelly_sign.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(jelly_sign)
	_jelly = Parts.label(jelly_sign, &"HudLabel", "")
	_jelly.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var hatchery: Button = Parts.button(header, "MAP_HATCHERY", false)
	hatchery.name = "HatcheryButton"
	hatchery.pressed.connect(open_hatchery)
	return header


## The plate lies between the sandbox and the last chapter.
func _place_plate() -> void:
	var height: float = 176.0
	_plate.size = Vector2(size.x * 0.45, height)
	_plate.position = Vector2(size.x * 0.195, size.y - height - 20.0)
	if _queen != null:
		# She may need more lines than the plate has.
		_queen.size = Vector2(_plate.size.x, 0.0)
		_queen.position = Vector2(_plate.position.x, size.y - _queen.size.y - 20.0)


## A chapter is done: its chamber fills up, the queen has a word about it, and one press leads
## on. The map stays free all the time, so nobody has to listen.
func _tell_chapter(done: int) -> void:
	ColonyProgress.set_told(Save.data, done)
	Save.save_game()
	_queen = Speech.new()
	_content.add_child(_queen)
	_queen.say(Story.chapter_done(done - 1))
	var next: Button = Button.new()
	next.name = "Next"
	next.text = "RESULT_NEXT"
	next.theme_type_variation = &"PrimaryButton"
	next.custom_minimum_size = Vector2(170.0, 80.0)
	PhonePage.touch(next)
	_queen.add_beside(next)
	next.pressed.connect(_on_queen_heard.bind(_plate.shown if done < Scenarios.CHAPTERS else null))
	_plate.visible = false
	_place_plate()
	# It is as tall as its words, which are known only after the text was laid out.
	_queen.minimum_size_changed.connect(_place_plate, CONNECT_DEFERRED)
	_queen.sound()
	UiOverlay.focus(next)


func _on_queen_heard(next: ScenarioTile) -> void:
	_queen.queue_free()
	_queen = null
	_plate.visible = true
	if next != null:
		_start(next)


func queen() -> Speech:
	return _queen


func _show_numbers() -> void:
	var data: Dictionary = Save.data
	var ids: PackedStringArray = Scenarios.ids()
	_jelly.text = tr("HATCHERY_JELLY").format({"amount": ColonyProgress.jelly(data)})
	var values: Dictionary = {
		"stars": ColonyProgress.total_stars(data), "max": ids.size() * ScenarioScore.MAX_STARS
	}
	_stars.text = tr("MENU_STARS").format(values)


func _fill() -> void:
	_tiles.clear()
	_show_numbers()
	var data: Dictionary = Save.data
	var ids: PackedStringArray = Scenarios.ids()
	var groups: Array = []
	var open: int = 0
	for chapter: int in Scenarios.CHAPTERS:
		var group: Array[ScenarioTile] = []
		for def: ScenarioDef in Scenarios.of_chapter(chapter):
			var one: ScenarioTile = _make_tile(def, ids)
			group.append(one)
			_tiles.append(one)
			if not one.locked:
				open = chapter + 1
		groups.append(group)
	_sandbox = _make_sandbox()
	groups.append([_sandbox])
	_nest.open_chapters = open
	_nest.full_chapters = ColonyProgress.chapters_done(data)
	_nest.fill(groups, not _sandbox.locked)
	var newest: int = mini(ColonyProgress.next_index(data, ids), ids.size() - 1)
	if Platform.entitlements.is_demo():
		newest = mini(newest, _last_demo_index())
	var played: ScenarioDef = Scenarios.by_id(GameSession.scenario_id)
	# Coming back from a scenario that was already won shows that scenario again.
	var target: ScenarioTile = _tiles[newest]
	if played != null and not played.is_sandbox and played.index < newest - 1:
		if played.id == ColonyProgress.last_played(data):
			target = _tiles[played.index]
	_plate.show_tile(target)
	UiOverlay.focus(target)


func _make_tile(def: ScenarioDef, ids: PackedStringArray) -> ScenarioTile:
	var made: ScenarioTile = ScenarioTile.new()
	made.name = "Tile_" + def.id
	made.def = def
	made.stars = ColonyProgress.stars(Save.data, def.id)
	made.best_cards = ColonyProgress.best_cards(Save.data, def.id)
	made.leaf = ColonyProgress.has_leaf(Save.data, def.id)
	made.locked = not ColonyProgress.is_open(Save.data, def.index, ids)
	if Platform.entitlements.is_demo() and not Scenarios.in_demo(def):
		made.caption = "MAP_MORE_DEMO"
		made.locked = false
		made.pressed.connect(SceneRouter.go_to_demo_end)
	else:
		made.pressed.connect(_on_tile.bind(made))
	for looked: Signal in [made.focus_entered, made.mouse_entered]:
		looked.connect(_plate.show_tile.bind(made))
	return made


func _make_sandbox() -> ScenarioTile:
	var made: ScenarioTile = ScenarioTile.new()
	made.name = "Tile_sandbox"
	made.def = Scenarios.sandbox()
	var demo: bool = Platform.entitlements.is_demo()
	var owned: bool = ColonyProgress.owns(Save.data, ColonyProgress.ITEM_SANDBOX)
	made.locked = not owned and not demo
	made.caption = "MAP_SANDBOX" if owned and not demo else "MAP_SANDBOX_LOCKED"
	if demo:
		made.caption = "MAP_SANDBOX_FULL"
		made.pressed.connect(SceneRouter.go_to_demo_end)
	else:
		made.pressed.connect(_on_tile.bind(made))
	for looked: Signal in [made.focus_entered, made.mouse_entered]:
		looked.connect(_plate.show_tile.bind(made))
	return made


func _last_demo_index() -> int:
	var last: int = 0
	for def: ScenarioDef in Scenarios.all():
		if Scenarios.in_demo(def):
			last = def.index
	return last


## A mouse or a key starts the scenario at once, a finger looks at it first.
func _on_tile(tile_pressed: ScenarioTile) -> void:
	if InputHints.device == InputGlyphs.Device.TOUCH and _chosen != tile_pressed:
		_chosen = tile_pressed
		_plate.show_tile(tile_pressed)
		Audio.play_ui(&"ui_hover")
		return
	_start(tile_pressed)


func _start(tile_pressed: ScenarioTile) -> void:
	if tile_pressed == null or tile_pressed.locked:
		return
	Audio.play_ui(&"ui_confirm")
	if Platform.entitlements.is_demo() and not Scenarios.in_demo(tile_pressed.def):
		SceneRouter.go_to_demo_end()
		return
	GameSession.select(tile_pressed.def.id)
	SceneRouter.go_to_game()


func _on_back() -> void:
	Audio.play_ui(&"ui_back")
	SceneRouter.go_to_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_numbers()
		_plate.show_tile(_plate.shown)
