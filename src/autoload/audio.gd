extends Node
## Plays sounds through pooled players on the SFX and UI buses; music is a MusicPlayer.
## Buttons get hover and click sounds automatically. Ambience loops have a level that the
## screens set; it fades by itself. No game rules here.

const SFX_PLAYERS: int = 8
const UI_PLAYERS: int = 4
const LOOP_FADE_PER_SECOND: float = 1.4
## Ambience loops and the bus they play on.
const LOOPS: Dictionary[StringName, StringName] = {
	&"soil_bed": &"Music",
	&"shimmer": &"SFX",
	&"patter": &"SFX",
}
## Loud sounds that push the music down: how far (0..1) and for how many seconds.
const DUCKS: Dictionary[StringName, Vector2] = {
	&"thunder": Vector2(0.65, 0.9),
	&"win": Vector2(0.75, 1.5),
	&"lose": Vector2(0.75, 0.6),
	&"alarm": Vector2(0.4, 0.2),
	&"crunch": Vector2(0.3, 0.1),
}

var music: MusicPlayer = MusicPlayer.new()

var _streams: Dictionary[StringName, AudioStream] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_ui: int = 0
var _ui_quiet_until_msec: int = 0
var _loop_players: Dictionary[StringName, AudioStreamPlayer] = {}
var _loop_levels: Dictionary[StringName, float] = {}
var _render_task: int = -1
## The place whose air is heard, the one that is wanted, and those that were rendered.
var _place: String = ""
var _wanted_place: String = ""
var _beds: Dictionary[String, AudioStream] = {}
var _bed_task: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(&"Music")
	_ensure_bus(&"SFX")
	_ensure_bus(&"UI")
	for index: int in SFX_PLAYERS:
		_sfx_players.append(_make_player(&"SFX"))
	for index: int in UI_PLAYERS:
		_ui_players.append(_make_player(&"UI"))
	music.name = "Music"
	add_child(music)
	# Without a sound device (servers, CI) nobody hears it, so nothing is rendered.
	if AudioServer.get_driver_name() != "Dummy":
		music.setup(MusicBook.themes())
	register(&"ui_hover", SfxSynth.hover())
	register(&"ui_click", SfxSynth.click())
	register(&"ui_confirm", SfxSynth.confirm())
	register(&"ui_back", SfxSynth.back())
	register(&"ui_error", SfxSynth.error())
	register(&"pickup", SfxSynth.pickup())
	register(&"card_pick", SfxSynth.card_pick())
	register(&"card_snap", SfxSynth.card_snap())
	register(&"card_remove", SfxSynth.card_remove())
	register(&"deliver", SfxSynth.deliver())
	register(&"hatch", SfxSynth.hatch())
	register(&"star", SfxSynth.star())
	register(&"lose", SfxSynth.lose())
	register(&"alarm", SfxSynth.alarm())
	register(&"crunch", SfxSynth.crunch())
	register(&"thunder", SfxSynth.thunder())
	register(&"page", SfxSynth.page())
	register(&"dig", SfxSynth.dig())
	register(&"splash", SfxSynth.splash())
	register(&"bite", SfxSynth.bite())
	register(&"frost", SfxSynth.frost())
	register(&"leaf", SfxSynth.leaf())
	register(&"speak", SfxSynth.speak(false))
	register(&"speak_queen", SfxSynth.speak(true))
	for loop: StringName in LOOPS:
		_loop_players[loop] = _make_player(LOOPS[loop])
		_loop_players[loop].volume_linear = 0.0
		_loop_levels[loop] = 0.0
	# The long sounds take a moment to compute, the menu does not wait for them.
	_render_task = WorkerThreadPool.add_task(_render_long_sounds, false, "sounds")
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	wait_for_sounds()
	_wait_for_bed()


func _process(delta: float) -> void:
	_change_place()
	for loop: StringName in LOOPS:
		var player: AudioStreamPlayer = _loop_players[loop]
		var level: float = _loop_levels[loop]
		if loop == &"soil_bed" and _wanted_place != _place:
			level = 0.0
		if player.stream == null:
			continue
		if level > 0.0 and not player.playing:
			player.play()
		var now: float = move_toward(player.volume_linear, level, delta * LOOP_FADE_PER_SECOND)
		player.volume_linear = now
		if now <= 0.0 and player.playing:
			player.stop()


## Blocks until the sounds that are rendered on a worker thread exist.
func wait_for_sounds() -> void:
	if _render_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_render_task)
		_render_task = -1


## Loudness 0..1 an ambience loop fades to. 0 stops it.
func set_loop_level(loop: StringName, level: float) -> void:
	if _loop_levels.has(loop):
		_loop_levels[loop] = clampf(level, 0.0, 1.0)


func loop_level(loop: StringName) -> float:
	return _loop_levels.get(loop, 0.0)


## Levels of soil, feet and trail in one call.
func set_ambience(soil: float, feet: float, trail: float) -> void:
	set_loop_level(&"soil_bed", soil)
	set_loop_level(&"patter", feet)
	set_loop_level(&"shimmer", trail)


## The air of a biome under everything else, "" for plain soil. The old one fades out first.
func set_place(biome_id: String) -> void:
	_wanted_place = biome_id


func place() -> String:
	return _place


func _change_place() -> void:
	if _wanted_place == _place or _loop_players[&"soil_bed"].stream == null:
		return
	# Nobody hears it, see _ready().
	if AudioServer.get_driver_name() == "Dummy":
		_place = _wanted_place
		return
	if not _beds.has(_wanted_place):
		if _bed_task >= 0 and WorkerThreadPool.is_task_completed(_bed_task):
			_wait_for_bed()
		elif _bed_task < 0:
			_bed_task = WorkerThreadPool.add_task(
				_render_bed.bind(_wanted_place), false, "air of a place"
			)
		return
	var player: AudioStreamPlayer = _loop_players[&"soil_bed"]
	if player.playing and player.volume_linear > 0.0:
		return
	player.stop()
	player.stream = _beds[_wanted_place]
	_place = _wanted_place


func _render_bed(biome_id: String) -> void:
	_keep_bed.call_deferred(biome_id, PlaceSounds.bed(biome_id))


func _keep_bed(biome_id: String, stream: AudioStream) -> void:
	_beds[biome_id] = stream


func _wait_for_bed() -> void:
	if _bed_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_bed_task)
		_bed_task = -1


func _render_long_sounds() -> void:
	register.call_deferred(&"trail", SfxSynth.trail())
	register.call_deferred(&"win", SfxSynth.win())
	_set_loop_stream.call_deferred(&"patter", SfxSynth.patter())
	_set_loop_stream.call_deferred(&"soil_bed", SfxSynth.soil_bed())
	_set_loop_stream.call_deferred(&"shimmer", SfxSynth.shimmer())


func _set_loop_stream(loop: StringName, stream: AudioStream) -> void:
	register(loop, stream)
	_loop_players[loop].stream = stream
	if loop == &"soil_bed":
		_beds[""] = stream


func register(sound: StringName, stream: AudioStream) -> void:
	_streams[sound] = stream


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


func play_sfx(sound: StringName, pitch_variation: float = 0.0, pitch: float = 1.0) -> void:
	_next_sfx = _play(_sfx_players, _next_sfx, sound, pitch_variation, pitch)
	if DUCKS.has(sound):
		music.duck(DUCKS[sound].x, DUCKS[sound].y)


func play_ui(sound: StringName, pitch_variation: float = 0.0) -> void:
	if Time.get_ticks_msec() < _ui_quiet_until_msec:
		return
	_next_ui = _play(_ui_players, _next_ui, sound, pitch_variation, 1.0)


## Silences UI sounds briefly, used when a screen moves focus by itself.
func quiet_ui(seconds: float = 0.15) -> void:
	_ui_quiet_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)


func _play(
	players: Array[AudioStreamPlayer],
	next: int,
	sound: StringName,
	pitch_variation: float,
	pitch: float
) -> int:
	if not _streams.has(sound):
		if _render_task >= 0:
			return next
		push_warning("Unknown sound: %s" % sound)
		return next
	var player: AudioStreamPlayer = players[next]
	player.stream = _streams[sound]
	player.pitch_scale = pitch + randf_range(-pitch_variation, pitch_variation)
	player.play()
	return (next + 1) % players.size()


func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node
		# A button that moves to another parent is added a second time.
		if button.pressed.is_connected(play_ui.bind(&"ui_click")):
			return
		button.focus_entered.connect(play_ui.bind(&"ui_hover"))
		button.mouse_entered.connect(play_ui.bind(&"ui_hover"))
		button.pressed.connect(play_ui.bind(&"ui_click"))
