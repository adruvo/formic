class_name Hatchery
extends Control
## The hatchery: spend royal jelly (one per star and leaf earned) on the sandbox and ant colors.
## Fixed prices, fixed content, no real money.

signal closed

var _jelly: Label
var _rows: VBoxContainer
var _close: Button


func _ready() -> void:
	name = "Hatchery"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: Container = PhonePage.frame(self)
	var panel: PanelContainer = PanelContainer.new()
	Materials.dress(panel, Materials.Kind.WOOD)
	panel.custom_minimum_size = Vector2(900.0, 0.0)
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = Label.new()
	title.theme_type_variation = &"HeaderLabel"
	title.text = "HATCHERY_TITLE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_jelly = Label.new()
	_jelly.theme_type_variation = &"AccentLabel"
	_jelly.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	header.add_child(_jelly)
	var info: Label = Label.new()
	info.theme_type_variation = &"DimLabel"
	info.text = "HATCHERY_INFO"
	column.add_child(info)
	_rows = VBoxContainer.new()
	column.add_child(_rows)
	_close = Button.new()
	_close.text = "COMMON_BACK"
	_close.custom_minimum_size = Vector2(240.0, 72.0)
	_close.size_flags_horizontal = Control.SIZE_SHRINK_END
	_close.pressed.connect(close)
	column.add_child(_close)
	_rebuild()
	UiOverlay.focus(_close)
	Juice.fade_in(self, 0.14)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		close()


func close() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	closed.emit()


## Buys the item or, for a color that is owned, puts it on or takes it off.
func use_item(item: String) -> void:
	if ColonyProgress.owns(Save.data, item):
		if ColonyProgress.SKINS.has(item):
			var wearing: bool = ColonyProgress.skin(Save.data) == item
			ColonyProgress.set_skin(Save.data, "" if wearing else item)
	elif ColonyProgress.buy(Save.data, item):
		Audio.play_sfx(&"star")
		if ColonyProgress.SKINS.has(item):
			ColonyProgress.set_skin(Save.data, item)
	else:
		Audio.play_ui(&"ui_error")
		return
	Save.save_game()
	_rebuild()
	var again: Button = _rows.find_child("Buy_" + item, true, false)
	UiOverlay.focus(again if again != null and not again.disabled else _close)


func _rebuild() -> void:
	_jelly.text = tr("HATCHERY_JELLY").format({"amount": ColonyProgress.jelly(Save.data)})
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for item: String in ColonyProgress.SHOP:
		var row: PanelContainer = PanelContainer.new()
		row.theme_type_variation = &"RowPanel"
		var box: HBoxContainer = HBoxContainer.new()
		row.add_child(box)
		var swatch: Control = Control.new()
		swatch.custom_minimum_size = Vector2(76.0, 56.0)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.draw.connect(_draw_swatch.bind(swatch, item))
		box.add_child(swatch)
		var label: Label = Label.new()
		label.text = "SHOP_" + item.to_upper()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(label)
		var button: Button = Button.new()
		button.name = "Buy_" + item
		button.theme_type_variation = &"SmallButton"
		button.custom_minimum_size = Vector2(230.0, 56.0)
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if not ColonyProgress.owns(Save.data, item):
			button.text = tr("HATCHERY_BUY").format({"price": ColonyProgress.SHOP[item]})
			button.disabled = not ColonyProgress.can_buy(Save.data, item)
		elif not ColonyProgress.SKINS.has(item):
			button.text = tr("HATCHERY_OWNED")
			button.disabled = true
		elif ColonyProgress.skin(Save.data) == item:
			button.text = tr("HATCHERY_TAKE_OFF")
		else:
			button.text = tr("HATCHERY_WEAR")
		button.pressed.connect(use_item.bind(item))
		box.add_child(button)
		_rows.add_child(row)


## An ant in the color, for the sandbox a small crowd of them.
func _draw_swatch(swatch: Control, item: String) -> void:
	var center: Vector2 = swatch.size * 0.5
	if item != ColonyProgress.ITEM_SANDBOX:
		CardArt.ant(swatch, center + Vector2(2.0, 4.0), 30.0, Color(0.0, 0.0, 0.0, 0.4))
		CardArt.ant(swatch, center, 30.0, Palette.skin(item))
		return
	for at: Vector2 in [Vector2(-22.0, -10.0), Vector2(4.0, 12.0), Vector2(22.0, -12.0)]:
		CardArt.ant(swatch, center + at, 17.0, Palette.ANT)
