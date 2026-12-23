class_name MenuBackdrop
extends Control
## The living background of the menus: a small colony that forages on its own, dimmed on
## the left where the menu sits.

## A little faster than life, at any frame rate.
const SPEED: float = 2.0
const MAX_TICKS: int = 4

## The colony to show, null for the one of the menu.
var def: ScenarioDef
## How many times faster than life it runs.
var pace: float = SPEED
## How dark the left side is, 0 for the bare view.
var shade: float = 1.0

var _world: WorldView
var _sim: ColonySim
var _shade: TextureRect
var _ticks_due: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if def == null:
		def = Scenarios.menu_colony()
	_sim = ColonySim.new(def, def.starting_rules())
	_sim.spawn_per_tick = 2
	_world = WorldView.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.worker_color = Palette.ANT
	add_child(_world)
	_world.set_sim(_sim)
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(Palette.BACKGROUND_DEEP, 0.96))
	gradient.set_color(1, Color(Palette.BACKGROUND_DEEP, 0.0))
	gradient.add_point(0.38, Color(Palette.BACKGROUND_DEEP, 0.8))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0.82, 0.0)
	_shade = TextureRect.new()
	_shade.texture = texture
	_shade.modulate.a = shade
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	resized.connect(_layout)
	_layout()
	Audio.set_ambience(0.7, 0.1, 0.0)
	Audio.set_place(def.biome)
	Audio.music.play(MusicBook.MENU)


func colony() -> ColonySim:
	return _sim


func view() -> WorldView:
	return _world


func _layout() -> void:
	var ratio: float = float(WorldMap.W) / float(WorldMap.H)
	var width: float = maxf(size.x, size.y * ratio) * 1.04
	_world.size = Vector2(width, width / ratio)
	_world.position = (size - _world.size) * 0.5


func _process(delta: float) -> void:
	if Juice.reduced_motion and _sim.tick > 1500 and pace >= SPEED:
		return
	_ticks_due = minf(
		_ticks_due + delta * pace * float(ColonySim.TICKS_PER_SECOND), float(MAX_TICKS)
	)
	while _ticks_due >= 1.0:
		_ticks_due -= 1.0
		_sim.step()
	_sim.take_events()
