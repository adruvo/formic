class_name MenuBackdrop
extends Control
## The living background of the menus: a small colony that forages on its own, dimmed on
## the left where the menu sits.

const TICKS_PER_FRAME: int = 2

var _world: WorldView
var _sim: ColonySim
var _shade: TextureRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var def: ScenarioDef = Scenarios.menu_colony()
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
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	resized.connect(_layout)
	_layout()
	Audio.set_ambience(0.7, 0.1, 0.0)
	Audio.music.play(MusicBook.MENU)


func colony() -> ColonySim:
	return _sim


func _layout() -> void:
	var ratio: float = float(WorldMap.W) / float(WorldMap.H)
	var width: float = maxf(size.x, size.y * ratio) * 1.04
	_world.size = Vector2(width, width / ratio)
	_world.position = (size - _world.size) * 0.5


func _process(_delta: float) -> void:
	if Juice.reduced_motion and _sim.tick > 1500:
		return
	for step: int in TICKS_PER_FRAME:
		_sim.step()
	_sim.take_events()
