class_name ScenarioPlate
extends PanelContainer
## The wooden plate at the bottom of the colony map: what the scenario in focus is called, what
## it asks for, what the player has reached there, and the button that starts it.

signal play_pressed

var shown: ScenarioTile

var _title: Label
var _task: Label
var _best: Label
var _play: Button


func _init() -> void:
	name = "Plate"
	var style: StyleBoxFlat = Materials.box(Materials.WOOD, Materials.WOOD.darkened(0.4), 18, 14.0)
	style.content_margin_left = 26.0
	add_theme_stylebox_override(&"panel", style)
	Materials.dress(self, Materials.Kind.WOOD)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	add_child(row)
	var words: VBoxContainer = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 2)
	row.add_child(words)
	_title = Parts.label(words, &"SubHeaderLabel", "")
	_title.clip_text = true
	_task = Parts.label(words, &"Label", "")
	_task.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_task.add_theme_font_size_override(&"font_size", 25)
	_task.add_theme_constant_override(&"line_spacing", -3)
	_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_task.max_lines_visible = 3
	_task.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_best = Parts.label(words, &"DimLabel", "")
	_best.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_play = Parts.button(row, "MENU_PLAY", true, 170.0)
	_play.name = "PlayScenario"
	_play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_play.focus_mode = Control.FOCUS_NONE
	_play.pressed.connect(play_pressed.emit)


func show_tile(tile: ScenarioTile) -> void:
	shown = tile
	if tile == null:
		return
	var def: ScenarioDef = tile.def
	_title.text = tile.caption if not tile.caption.is_empty() else def.title_key
	_play.disabled = tile.locked
	_task.visible = not def.is_sandbox
	_task.text = tr(def.brief_key).format(def.brief_values()) if not def.is_sandbox else ""
	_best.visible = tile.best_cards > 0
	var best: PackedStringArray = PackedStringArray()
	best.append(tr("MAP_BEST_CARDS").format({"cards": tile.best_cards}))
	var seconds: int = ColonyProgress.best_time(Save.data, def.id)
	if seconds > 0:
		best.append(GameHud.clock(seconds))
	_best.text = "   ".join(best)
