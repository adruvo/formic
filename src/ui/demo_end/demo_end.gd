extends Control
## End of the demo: a friendly thank you with a way to the store page of the full game.
## No purchase happens here, the button only opens the store page.

var _wishlist: Button


func _ready() -> void:
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var margin: MarginContainer = MarginContainer.new()
	margin.name = "Content"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 150)
	margin.add_theme_constant_override(&"margin_right", 100)
	add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.custom_minimum_size = Vector2(820.0, 0.0)
	column.add_theme_constant_override(&"separation", 18)
	margin.add_child(column)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "DEMO_END_TITLE"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title)
	var text: Label = Label.new()
	text.text = "DEMO_END_TEXT"
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	var list: Label = Label.new()
	list.theme_type_variation = &"AccentLabel"
	list.text = "DEMO_END_LIST"
	list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(list)
	_wishlist = Button.new()
	_wishlist.name = "Wishlist"
	_wishlist.theme_type_variation = &"PrimaryButton"
	_wishlist.text = "DEMO_END_WISHLIST"
	_wishlist.custom_minimum_size = Vector2(520.0, 84.0)
	_wishlist.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_wishlist.pressed.connect(_on_wishlist)
	# Nothing to put on a wish list before the game has a page of its own.
	_wishlist.visible = GameConfig.has_store_page()
	column.add_child(_wishlist)
	var back: Button = Button.new()
	back.name = "Back"
	back.text = "DEMO_END_BACK"
	back.custom_minimum_size = Vector2(520.0, 84.0)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(SceneRouter.go_to_scenarios)
	column.add_child(back)
	UiOverlay.focus(_wishlist if _wishlist.visible else back)
	Juice.fade_in(margin, 0.3)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		SceneRouter.go_to_scenarios()


func _on_wishlist() -> void:
	if not Platform.backend.open_store_page():
		Events.toast_requested.emit("DEMO_END_NO_STORE")
