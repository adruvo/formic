extends Control
## The colony map: one page for each chapter with its scenarios along a trail, one for the
## sandbox, and the hatchery. Shoulder buttons, page keys, a swipe or the row of chapters at
## the bottom turn the pages.

const SLIDE_SECONDS: float = 0.34
const SWIPE: float = 130.0

var _content: MarginContainer
var _stage: Control
var _jelly: Label
var _number: Label
var _title: Label
var _pages: Array[ChapterPage] = []
var _tabs: Array[Button] = []
var _tiles: Array[ScenarioTile] = []
var _sandbox: ScenarioTile
var _page: int = 0
var _sliding: Tween
var _back_picture: TextureRect
var _old_picture: TextureRect
var _swiped: float = 0.0
var _swipe_done: bool = false


func _ready() -> void:
	_old_picture = _picture()
	_back_picture = _picture()
	Parts.dim(self, 0.58).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var safe: Control = Control.new()
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(safe)
	SafeArea.keep(safe)
	var fit: FitBox = FitBox.new()
	safe.add_child(fit)
	_content = MarginContainer.new()
	_content.name = "Content"
	for side: String in ["left", "right"]:
		_content.add_theme_constant_override("margin_" + side, 44)
	_content.add_theme_constant_override(&"margin_top", 24)
	_content.add_theme_constant_override(&"margin_bottom", 20)
	fit.add_child(_content)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	_content.add_child(column)
	column.add_child(_build_header())
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.custom_minimum_size = Vector2(1500.0, 720.0)
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_stage)
	column.add_child(_build_footer())
	_fill()
	Audio.set_ambience(0.7, 0.1, 0.0)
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
	elif event is InputEventScreenTouch:
		_swiped = 0.0
		if event.is_pressed():
			_swipe_done = false
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event
		_swiped += drag.relative.x
		if absf(_swiped) > SWIPE and not _swipe_done:
			_swipe_done = true
			turn = -1 if _swiped > 0.0 else 1
	if turn != 0:
		get_viewport().set_input_as_handled()
		show_page(_page + turn, true)


func tile(index: int) -> ScenarioTile:
	return _tiles[index]


func sandbox_tile() -> ScenarioTile:
	return _sandbox


func page() -> int:
	return _page


func open_hatchery() -> void:
	var hatchery: Hatchery = Hatchery.new()
	hatchery.closed.connect(_fill)
	UiOverlay.open(_content, hatchery, self)


## Turns to a page: chapters first, the sandbox last.
func show_page(index: int, take_focus: bool = false) -> void:
	var next: int = clampi(index, 0, _pages.size() - 1)
	if next == _page and _pages[next].visible:
		_mark_tabs()
		return
	var forward: float = 1.0 if next > _page else -1.0
	var old: ChapterPage = _pages[_page]
	var fresh: ChapterPage = _pages[next]
	_page = next
	_mark_tabs()
	_show_title()
	_show_picture()
	if _sliding != null:
		_sliding.kill()
	for other: ChapterPage in _pages:
		other.visible = other == fresh or other == old
		other.position.x = 0.0
		other.modulate.a = 1.0
	fresh.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	old.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	Audio.play_ui(&"page", 0.06)
	if Juice.reduced_motion:
		old.visible = false
	else:
		var width: float = _stage.size.x + 120.0
		fresh.position.x = width * forward
		_sliding = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
		_sliding.set_ease(Tween.EASE_OUT)
		_sliding.tween_property(fresh, "position:x", 0.0, SLIDE_SECONDS)
		_sliding.tween_property(old, "position:x", -width * forward, SLIDE_SECONDS)
		_sliding.tween_property(old, "modulate:a", 0.0, SLIDE_SECONDS)
		_sliding.chain().tween_callback(old.hide)
	if take_focus:
		_focus_page(forward < 0.0)


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _picture() -> TextureRect:
	var made: TextureRect = TextureRect.new()
	made.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	made.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(made)
	return made


func _build_header() -> Control:
	var header: HBoxContainer = HBoxContainer.new()
	var words: VBoxContainer = VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(words)
	_number = Parts.label(words, &"SectionLabel", "")
	_number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_title = Parts.label(words, &"HeaderLabel", "")
	_title.clip_text = true
	_jelly = Parts.label(header, &"AccentLabel", "")
	_jelly.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var hatchery: Button = Parts.button(header, "MAP_HATCHERY", false)
	hatchery.name = "HatcheryButton"
	hatchery.pressed.connect(open_hatchery)
	var back: Button = Parts.button(header, "COMMON_BACK", false)
	back.name = "Back"
	back.pressed.connect(_on_back)
	return header


func _build_footer() -> Control:
	var footer: HBoxContainer = HBoxContainer.new()
	footer.add_theme_constant_override(&"separation", 10)
	var hints: HintBar = HintBar.new()
	hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_BACK"])
	var left: Control = Control.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.clip_contents = true
	left.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	footer.add_child(left)
	var group: ButtonGroup = ButtonGroup.new()
	for index: int in Scenarios.CHAPTERS + 1:
		var tab: Button = Button.new()
		tab.name = "Chapter%d" % index
		tab.toggle_mode = true
		tab.button_group = group
		tab.theme_type_variation = &"SmallButton"
		tab.custom_minimum_size = Vector2(92.0, 68.0)
		tab.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tab.text = str(index + 1) if index < Scenarios.CHAPTERS else ""
		tab.pressed.connect(show_page.bind(index))
		footer.add_child(tab)
		_tabs.append(tab)
	_tabs[-1].draw.connect(_draw_sandbox_tab)
	_tabs[-1].tooltip_text = "MAP_SANDBOX"
	var right: Control = Control.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(right)
	return footer


## The sandbox has a sign instead of a number: an ant.
func _draw_sandbox_tab() -> void:
	var tab: Button = _tabs[-1]
	var ink: Color = Palette.ACCENT_TEXT if tab.button_pressed else Palette.TEXT
	CardArt.ant(tab, tab.size * 0.5, 22.0, ink)


func _fill() -> void:
	for old: ChapterPage in _pages:
		old.queue_free()
	_pages.clear()
	_tiles.clear()
	var data: Dictionary = Save.data
	var ids: PackedStringArray = Scenarios.ids()
	_jelly.text = tr("HATCHERY_JELLY").format({"amount": ColonyProgress.jelly(data)}) + "   "
	for chapter: int in Scenarios.CHAPTERS:
		var made: ChapterPage = ChapterPage.new()
		_stage.add_child(made)
		_pages.append(made)
		for def: ScenarioDef in Scenarios.of_chapter(chapter):
			var one: ScenarioTile = _make_tile(def, ids)
			made.add_tile(one)
			made.open_tiles += int(not one.locked)
			_tiles.append(one)
	var last: ChapterPage = ChapterPage.new()
	_stage.add_child(last)
	_pages.append(last)
	_sandbox = _make_sandbox()
	last.add_tile(_sandbox)
	for index: int in _pages.size():
		_pages[index].visible = false
		_pages[index].focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		_link_edges(_pages[index])
	var newest: int = mini(ColonyProgress.next_index(data, ids), ids.size() - 1)
	if Platform.entitlements.is_demo():
		newest = mini(newest, _last_demo_index())
	var played: ScenarioDef = Scenarios.by_id(GameSession.scenario_id)
	_page = _tiles[newest].def.chapter
	# Coming back from a scenario that was already won shows its own chapter.
	var target: ScenarioTile = _tiles[newest]
	if played != null and not played.is_sandbox and played.index < newest - 1:
		if played.id == ColonyProgress.last_played(data):
			_page = played.chapter
			target = _tiles[played.index]
	_pages[_page].visible = true
	_pages[_page].focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	_mark_tabs()
	_show_title()
	_show_picture()
	UiOverlay.focus(target)
	var shown: Array[Control] = []
	shown.assign(_pages[_page].tiles)
	Parts.cascade(shown, 0.06)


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
		made.pressed.connect(_play.bind(def.id))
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
		made.pressed.connect(_play.bind(Scenarios.SANDBOX_ID))
	return made


func _last_demo_index() -> int:
	var last: int = 0
	for def: ScenarioDef in Scenarios.all():
		if Scenarios.in_demo(def):
			last = def.index
	return last


## Left of the first and right of the last tile lies the next page.
func _link_edges(made: ChapterPage) -> void:
	if made.tiles.size() == 1:
		made.tiles[0].gui_input.connect(_on_edge.bind(&"ui_left", -1, made.tiles[0]))
		return
	made.tiles[0].gui_input.connect(_on_edge.bind(&"ui_left", -1, made.tiles[0]))
	made.tiles[-1].gui_input.connect(_on_edge.bind(&"ui_right", 1, made.tiles[-1]))


func _on_edge(event: InputEvent, action: StringName, turn: int, from: ScenarioTile) -> void:
	if event.is_action_pressed(action):
		from.accept_event()
		show_page(_page + turn, true)


## Focus goes to the near side of the page: the first tile, or the last one coming back.
func _focus_page(from_right: bool) -> void:
	var list: Array[ScenarioTile] = _pages[_page].tiles.duplicate()
	if from_right:
		list.reverse()
	for one: ScenarioTile in list:
		if not one.disabled:
			UiOverlay.focus(one)
			return
	UiOverlay.focus(_tabs[_page])


func _mark_tabs() -> void:
	for index: int in _tabs.size():
		_tabs[index].set_pressed_no_signal(index == _page)
		var open: bool = index >= _pages.size() or index == Scenarios.CHAPTERS
		if not open:
			open = _pages[index].open_tiles > 0
		_tabs[index].modulate.a = 1.0 if open else 0.55


func _show_title() -> void:
	if _page == Scenarios.CHAPTERS:
		_number.text = ""
		_title.text = "MAP_SANDBOX"
		return
	_title.text = Scenarios.chapter_key(_page)
	var earned: int = 0
	for one: ScenarioTile in _pages[_page].tiles:
		earned += one.stars
	var most: int = _pages[_page].tiles.size() * ScenarioScore.MAX_STARS
	var values: Dictionary = {"stars": earned, "max": most}
	_number.text = (
		"%s     %s"
		% [tr("CHAPTER_NUMBER").format({"number": _page + 1}), tr("MENU_STARS").format(values)]
	)


## The ground of the chapter lies behind its page.
func _show_picture() -> void:
	_old_picture.texture = _back_picture.texture
	_back_picture.texture = _soft(ScenarioTile.picture_of(_pages[_page].tiles[0].def))
	if _old_picture.texture == null or Juice.reduced_motion:
		return
	_back_picture.modulate.a = 0.0
	create_tween().tween_property(_back_picture, "modulate:a", 1.0, SLIDE_SECONDS)


## Only the colors of a picture: nothing on it competes with the tiles.
static func _soft(picture: Texture2D) -> Texture2D:
	var image: Image = picture.get_image()
	if image.is_compressed():
		image.decompress()
	image.resize(16, 10, Image.INTERPOLATE_TRILINEAR)
	image.resize(256, 160, Image.INTERPOLATE_CUBIC)
	return ImageTexture.create_from_image(image)


func _play(id: String) -> void:
	if _swipe_done:
		return
	Audio.play_ui(&"ui_confirm")
	GameSession.select(id)
	SceneRouter.go_to_game()


func _on_back() -> void:
	Audio.play_ui(&"ui_back")
	SceneRouter.go_to_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_title()
