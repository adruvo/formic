class_name BoardHeader
extends HBoxContainer
## The top line of the rule board: a tab for each caste, how many cards lie on the board beside
## the number the star asks for, and the button for colony codes.

signal caste_chosen(caste: int)
signal share_pressed

var tabs: Array[Button] = []

var _title: Label
var _count: Label
var _star: StarRow
var _share: Button
## Castes whose ants wait for a rule while the other board is shown.
var _asking: Array[bool] = [false, false]


func _init() -> void:
	add_theme_constant_override(&"separation", 8)
	_title = Label.new()
	_title.theme_type_variation = &"SectionLabel"
	_title.text = "RULES_TITLE"
	add_child(_title)
	var names: PackedStringArray = ["CASTE_WORKERS", "CASTE_SOLDIERS"]
	var group: ButtonGroup = ButtonGroup.new()
	for caste: int in RuleSet.CASTES:
		var tab: Button = Button.new()
		tab.name = "Tab%d" % caste
		tab.theme_type_variation = &"SmallButton"
		tab.toggle_mode = true
		tab.button_group = group
		tab.text = names[caste]
		tab.pressed.connect(caste_chosen.emit.bind(caste))
		tab.draw.connect(_draw_asking.bind(tab, caste))
		add_child(tab)
		tabs.append(tab)
	_count = Label.new()
	_count.theme_type_variation = &"DimLabel"
	_count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_count)
	_star = StarRow.new(28.0, 1)
	_star.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_star)
	_share = Button.new()
	_share.name = "Share"
	_share.theme_type_variation = &"SmallButton"
	_share.text = "GAME_SHARE"
	_share.pressed.connect(share_pressed.emit)
	add_child(_share)


## The tabs say enough and need the room of the title.
func setup(def: ScenarioDef, can_share: bool) -> void:
	for tab: Button in tabs:
		tab.visible = def.uses_soldiers
	_title.visible = not def.uses_soldiers
	_share.visible = can_share
	_star.visible = not def.is_sandbox


func show_caste(caste: int) -> void:
	for index: int in tabs.size():
		tabs[index].set_pressed_no_signal(index == caste)


func show_cards(count: int, def: ScenarioDef) -> void:
	var shown: String = str(count) if def.is_sandbox else "%d / %d" % [count, def.par_cards]
	_count.text = tr("RULES_CARDS").format({"count": shown})
	# An empty board has not earned anything yet.
	_star.set_filled(1 if count > 0 and count <= def.par_cards else 0)


## Puts a question mark on the tab whose ants wait for a rule.
func ask(caste: int, asking: bool) -> void:
	if _asking[caste] != asking:
		_asking[caste] = asking
		tabs[caste].queue_redraw()


func _draw_asking(tab: Button, caste: int) -> void:
	if not _asking[caste]:
		return
	var center: Vector2 = Vector2(tab.size.x - 8.0, 6.0)
	tab.draw_circle(center, 17.0, Palette.BACKGROUND_DEEP, true, -1.0, true)
	tab.draw_circle(center, 15.0, Palette.WAITING, true, -1.0, true)
	var font: Font = get_theme_font(&"font", &"HeaderLabel")
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	var corner: Vector2 = center + Vector2(-15.0, 9.0)
	tab.draw_string(font, corner, "?", middle, 30.0, 25, Palette.CARD_INK)
