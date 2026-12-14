class_name CardTile
extends Control
## One card as a physical tile: in the tray (endless supply) or in a slot of a rule.
## Handles drag and drop, focus and click, and reports everything to the RulesPanel.

signal activated(tile: CardTile)
signal hovered(tile: CardTile)

const TILE_SIZE: Vector2 = Vector2(92.0, 76.0)
const LABEL_SIZE: int = 22

var card: int = Cards.NONE
var in_tray: bool = false
var caste: int = 0
var rule: int = 0
var slot: int = 0
var locked: bool = false
## Lit when a held card could be placed here.
var inviting: bool = false
## False when the tray has no card for this slot, the slot then stays quiet.
var fillable: bool = true
## The rule of this slot has no condition: says so instead of showing an empty slot.
var always: bool = false
## The card was picked up with a click and waits for a new slot.
var lifted: bool = false
## A card the scenario introduces.
var fresh: bool = false
var panel: RulesPanel

var _zoom: float = 1.0


func _init() -> void:
	custom_minimum_size = TILE_SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	set_zoom(_zoom)
	focus_entered.connect(_on_attention)
	mouse_entered.connect(_on_attention)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## Bigger cards for small boards.
func set_zoom(value: float) -> void:
	_zoom = value
	custom_minimum_size = TILE_SIZE * _zoom
	pivot_offset = custom_minimum_size * 0.5
	queue_redraw()


func set_card(value: int) -> void:
	card = value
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
	var preview: CardTile = CardTile.new()
	preview.card = card
	preview.in_tray = true
	preview.rotation = 0.08
	preview.modulate.a = 0.92
	var holder: Control = Control.new()
	holder.add_child(preview)
	preview.set_zoom(_zoom)
	preview.position = -TILE_SIZE * _zoom * 0.5
	set_drag_preview(holder)
	Audio.play_ui(&"card_pick")
	panel.begin_drag(card, self)
	return {"card": card, "tray": in_tray, "caste": caste, "rule": rule, "slot": slot}


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	if in_tray or panel == null or not data is Dictionary:
		return false
	var info: Dictionary = data
	var dragged: int = info.get("card", Cards.NONE)
	return panel.rules.can_place(caste, rule, slot, dragged)


func _drop_data(_at: Vector2, data: Variant) -> void:
	var info: Dictionary = data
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
	if what == NOTIFICATION_DRAG_END and panel != null:
		panel.end_drag()


func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(12)
	box.anti_aliasing_size = 1.2
	if card == Cards.NONE:
		_draw_empty(box, rect)
	else:
		_draw_card(box, rect)
	if has_focus():
		var ring: StyleBoxFlat = StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = Color.WHITE
		ring.set_border_width_all(4)
		ring.set_corner_radius_all(15)
		draw_style_box(ring, rect.grow(4.0))


func _draw_empty(box: StyleBoxFlat, rect: Rect2) -> void:
	var quiet: bool = not fillable and not inviting
	box.bg_color = Color(Palette.BACKGROUND_DEEP, 0.25 if quiet else 0.55)
	box.border_color = _slot_color() if inviting else Color(_slot_color(), 0.5)
	box.set_border_width_all(4 if inviting else (0 if quiet else 2))
	draw_style_box(box, rect)
	if always and not inviting:
		_draw_label(tr("RULES_ALWAYS"), Palette.TEXT_DIM, size.y * 0.5 + 8.0)
	elif not quiet:
		_draw_slot_hint()


func _draw_card(box: StyleBoxFlat, rect: Rect2) -> void:
	var tint: Color = CardArt.kind_color(card)
	box.bg_color = Palette.CARD_FACE.darkened(0.24 if locked else 0.0)
	box.border_color = tint.darkened(0.3 if locked else 0.1)
	box.set_border_width_all(2)
	box.border_width_top = 9
	box.border_width_bottom = 5
	if not locked:
		# Only cards that can be taken cast a shadow.
		box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		box.shadow_size = 5
		box.shadow_offset = Vector2(0.0, 3.0)
	if lifted:
		draw_set_transform(Vector2(0.0, -8.0), -0.05)
	draw_style_box(box, rect)
	var middle: Vector2 = Vector2(size.x * 0.5, 31.0 * _zoom)
	CardArt.draw(self, card, middle, 36.0 * _zoom, Palette.CARD_INK)
	_draw_label(tr(Cards.name_key(card)), Palette.CARD_INK, size.y - 11.0 * _zoom)
	if fresh:
		_draw_fresh()
	draw_set_transform(Vector2.ZERO)


func _slot_color() -> Color:
	var kind: Cards.Kind = RuleSet.slot_kind(slot)
	if kind == Cards.Kind.ACTION:
		return Palette.card_action()
	if kind == Cards.Kind.MARKER:
		return Palette.trail(0)
	return Palette.card_condition()


func _draw_slot_hint() -> void:
	var color: Color = Color(_slot_color(), 0.75 if inviting else 0.4)
	var center: Vector2 = size * 0.5
	draw_line(center - Vector2(9.0, 0.0), center + Vector2(9.0, 0.0), color, 3.0, true)
	draw_line(center - Vector2(0.0, 9.0), center + Vector2(0.0, 9.0), color, 3.0, true)


func _draw_label(text: String, color: Color, baseline: float) -> void:
	var font: Font = get_theme_font(&"font", &"KeycapLabel")
	var font_size: int = roundi(float(LABEL_SIZE) * _zoom)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	while width > size.x - 8.0 and font_size > 16:
		font_size -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var at: Vector2 = Vector2((size.x - width) * 0.5, baseline)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


## A green dot marks the cards that are new in this scenario.
func _draw_fresh() -> void:
	var corner: Vector2 = Vector2(size.x - 5.0, 5.0)
	draw_circle(corner, 11.0, Palette.BACKGROUND, true, -1.0, true)
	draw_circle(corner, 8.0, Palette.ACCENT, true, -1.0, true)


func _is_inside(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(point)


func _on_attention() -> void:
	hovered.emit(self)
