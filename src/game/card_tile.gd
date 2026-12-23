class_name CardTile
extends Control
## One card as a physical tile: on the shelf (endless supply) or in a slot of a rule.
## Handles drag and drop, focus and click, and reports everything to the RulesPanel.

signal activated(tile: CardTile)
signal hovered(tile: CardTile)

var card: int = Cards.NONE
var in_tray: bool = false
var caste: int = 0
var rule: int = 0
var slot: int = 0
var locked: bool = false
## Lit when a held card could be placed here.
var inviting: bool = false
## False when the shelf has no card for this slot, the slot then stays quiet.
var fillable: bool = true
## The rule of this slot has no condition: says so instead of showing an empty slot.
var always: bool = false
## The card was picked up with a click and waits for a new slot.
var lifted: bool = false
## A card the scenario introduces.
var fresh: bool = false
## A card is still flying to this slot.
var arriving: bool = false
## The condition of this card is not true for the ants the map talks about.
var unmet: bool = false:
	set(value):
		if value != unmet:
			unmet = value
			queue_redraw()
## The map talks about what this card makes the ants do.
var asking: bool = false:
	set(value):
		if value != asking:
			asking = value
			queue_redraw()
## Trail slots are narrow, they show a drop with its letter.
var narrow: bool = false
var panel: RulesPanel

var _zoom: float = 1.0
var _hot: float = 0.0
var _pulse: float = 0.0


func _init() -> void:
	custom_minimum_size = CardPainter.TILE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	set_zoom(_zoom)
	set_process(false)
	set_notify_transform(true)
	add_to_group(FaceAtlas.GROUP)
	focus_entered.connect(_on_focused)
	mouse_entered.connect(_on_attention)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(_warm.bind(1.0))
	mouse_exited.connect(_warm.bind(0.0))


## Bigger cards for small boards.
func set_zoom(value: float) -> void:
	_zoom = value
	var full: Vector2 = CardPainter.tile_size() * _zoom
	custom_minimum_size = Vector2(full.x * (CardPainter.MARKER_SHARE if narrow else 1.0), full.y)
	pivot_offset = custom_minimum_size * 0.5
	queue_redraw()


func set_card(value: int) -> void:
	card = value
	set_process(inviting and not Juice.reduced_motion)
	queue_redraw()


## The slot a held card fits into breathes.
func _process(_delta: float) -> void:
	_pulse = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.007)
	queue_redraw()


## Small bounce and tilt, for a card that just landed or was refused.
func wobble() -> void:
	if Juice.reduced_motion:
		return
	var tween: Tween = create_tween()
	scale = Vector2.ONE * 1.18
	rotation = 0.1
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_property(self, "rotation", 0.0, 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(
		Tween.EASE_OUT
	)


## A card pressed into its recess: it squashes, then settles.
func press_in() -> void:
	if Juice.reduced_motion:
		return
	scale = Vector2(1.12, 0.86)
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_ELASTIC).set_ease(
		Tween.EASE_OUT
	)


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		accept_event()
		activated.emit(self)
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if (
			button.button_index == MOUSE_BUTTON_LEFT
			and not button.pressed
			and _is_inside(button.position)
		):
			activated.emit(self)
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed and not in_tray:
			panel.remove_card(caste, rule, slot)


func _get_drag_data(_at: Vector2) -> Variant:
	if card == Cards.NONE or locked or panel == null:
		return null
	set_drag_preview(CardFlight.hang(card, CardPainter.tile_size() * _zoom))
	Audio.play_ui(&"card_pick")
	panel.begin_drag(card, self)
	return {"card": card, "tray": in_tray, "caste": caste, "rule": rule, "slot": slot}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if in_tray or panel == null or not data is Dictionary:
		return false
	var info: Dictionary = data
	if info.has("moved_rule"):
		var from: int = info["moved_rule"]
		return panel.can_move_rule(from, rule)
	var dragged: int = info.get("card", Cards.NONE)
	return panel.takes(self, dragged)


func _drop_data(_at: Vector2, data: Variant) -> void:
	var info: Dictionary = data
	if info.has("moved_rule"):
		var from: int = info["moved_rule"]
		panel.move_rule(from, rule)
		return
	var dragged: int = info.get("card", Cards.NONE)
	var from_tray: bool = info.get("tray", true)
	if not from_tray:
		var from_caste: int = info.get("caste", 0)
		var from_rule: int = info.get("rule", 0)
		var from_slot: int = info.get("slot", 0)
		if from_caste == caste and from_rule == rule and from_slot == slot:
			return
		panel.remove_card(from_caste, from_rule, from_slot, true)
	panel.place_card(caste, rule, slot, dragged)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		# The picture of a resting card lies on whole pixels, wherever the card moves.
		queue_redraw()
	if what == NOTIFICATION_DRAG_END and panel != null:
		panel.end_drag(get_viewport().gui_is_drag_successful())


func _draw() -> void:
	material = null
	if card == Cards.NONE or arriving:
		_draw_slot()
	else:
		_draw_card()
	if has_focus(true) and InputHints.device != InputGlyphs.Device.TOUCH:
		var ring: StyleBoxFlat = StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Palette.SPOTLIGHT
		ring.set_border_width_all(4)
		ring.set_corner_radius_all(17)
		draw_style_box(ring, Rect2(Vector2.ZERO, size).grow(5.0))


func _draw_slot() -> void:
	var quiet: bool = not fillable and not inviting
	var glow: float = 0.7 + 0.3 * _pulse if inviting else 0.0
	var words: bool = always and not inviting and not arriving
	var faint: bool = quiet and not words
	var plus: bool = not words and not quiet
	var color: Color = _slot_color()
	var area: Vector2 = size
	var key: String = "slot %s %s %s %s" % [area, color, faint, plus]
	var paint: Callable = func(canvas: CanvasItem) -> void:
		CardPainter.slot(canvas, area, color, 0.0, faint, plus)
	# The picture of a see-through recess is premultiplied, letters over it are not.
	var plain: bool = glow <= 0.0 and not words and self_modulate.a >= 1.0
	if plain and FaceAtlas.draw(self, key, area, 2.0, paint):
		material = FaceAtlas.clear_material()
	else:
		CardPainter.slot(self, area, color, glow, faint, plus)
	if words:
		var font: Font = get_theme_font(&"font", &"KeycapLabel")
		var label_size: int = roundi(25.0 * _zoom)
		var line: float = size.y * 0.5 + 8.0
		CardPainter.text(self, font, tr("RULES_ALWAYS"), line, size.x, label_size, Palette.TEXT_DIM)


func _draw_card() -> void:
	var lift: float = 0.0
	if lifted:
		lift = 1.0
	elif not locked:
		lift = _hot * 0.35
	if lift > 0.0:
		draw_set_transform(Vector2(0.0, -9.0 * lift), -0.05 if lifted else 0.0)
	var font: Font = get_theme_font(&"font", &"KeycapLabel")
	if lift > 0.0 or not _draw_at_rest(font):
		CardPainter.card(self, font, size, card, locked, lift)
	if inviting and not lifted:
		_draw_swap()
	if fresh:
		_draw_fresh()
	if unmet or asking:
		var seal: AntNotice.Seal = AntNotice.Seal.FALSE if unmet else AntNotice.Seal.ASK
		AntNote.seal(self, Vector2(size.x - 9.0, 9.0), seal, 14.0 * size.y / CardPainter.TILE.y)
	draw_set_transform(Vector2.ZERO)


func _draw_at_rest(font: Font) -> bool:
	var area: Vector2 = size
	var shown: int = card
	var fixed: bool = locked
	var language: String = TranslationServer.get_locale()
	var key: String = "card %d %s %s %s" % [shown, area, fixed, language]
	var paint: Callable = func(canvas: CanvasItem) -> void:
		CardPainter.card(canvas, font, area, shown, fixed, 0.0)
	return FaceAtlas.draw(self, key, area, 10.0, paint)


## A held card may take the place of this one.
func _draw_swap() -> void:
	var ring: StyleBoxFlat = StyleBoxFlat.new()
	ring.bg_color = Color(_slot_color(), 0.16 + 0.14 * _pulse)
	ring.border_color = _slot_color().lightened(0.35)
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(14)
	draw_style_box(ring, Rect2(Vector2.ZERO, size))


func _slot_color() -> Color:
	var kind: Cards.Kind = RuleSet.slot_kind(slot)
	if kind == Cards.Kind.ACTION:
		return Palette.card_action()
	if kind == Cards.Kind.MARKER:
		return Palette.trail(0)
	return Palette.card_condition()


## A green dot marks the cards that are new in this scenario.
func _draw_fresh() -> void:
	var corner: Vector2 = Vector2(size.x - 5.0, 5.0)
	draw_circle(corner, 11.0, Palette.BACKGROUND, true, -1.0, true)
	draw_circle(corner, 8.0, Palette.ACCENT, true, -1.0, true)


## Cards rise a little under the pointer.
func _warm(target: float) -> void:
	if Juice.reduced_motion or not is_inside_tree():
		_hot = 0.0
		return
	create_tween().tween_method(_set_hot, _hot, target, 0.1)


func _set_hot(value: float) -> void:
	_hot = value
	queue_redraw()


func _is_inside(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point)


func _on_attention() -> void:
	hovered.emit(self)


## Focus nobody sees draws no attention, so nothing explains itself unasked.
func _on_focused() -> void:
	if has_focus(true):
		_on_attention()
