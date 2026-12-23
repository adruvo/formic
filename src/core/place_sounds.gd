class_name PlaceSounds
extends SfxSynth
## The air of every kind of ground, as a loop under the game: dry leaves, birds over the moss,
## an owl in the dark wood, wind over sand, the stream, frost that cracks, the drips of the
## hollow. Rendered on a worker thread the first time a place is visited, see Audio.

const SECONDS: float = 9.0
const PEAK: float = 0.34


## The loop of a biome, the plain soil for unknown names.
static func bed(biome_id: String) -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(SECONDS, LOOP_RATE)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = biome_id.hash()
	match biome_id:
		"loam":
			_add_rumble(mix, 0.5, 31)
			_add_crickets(mix, rng, 2, 3300.0, 0.07)
			_add_rustles(mix, rng, 5, 0.16)
		"autumn":
			_add_rumble(mix, 0.35, 32)
			_add_wind(mix, 0.5, 0.10, 2, 33)
			_add_rustles(mix, rng, 11, 0.26)
		"moss":
			_add_rumble(mix, 0.4, 34)
			_add_birds(mix, rng)
			_add_drips(mix, rng, 4, 0.10, 900.0)
		"dusk":
			_add_rumble(mix, 0.55, 35)
			_add_crickets(mix, rng, 3, 2350.0, 0.06)
			_add_owl(mix, 2.1)
		"sand":
			_add_wind(mix, 0.9, 0.16, 1, 36)
			_add_wind(mix, 0.3, 0.55, 3, 37)
			_add_crickets(mix, rng, 1, 5200.0, 0.03)
		"river":
			_add_wind(mix, 0.55, 0.22, 2, 38)
			_add_bubbles(mix, rng)
		"frost":
			_add_wind(mix, 0.8, 0.07, 1, 39)
			_add_wind(mix, 0.16, 0.75, 2, 40)
			_add_cracks(mix, rng)
		"hollow":
			_add_drone(mix)
			_add_rumble(mix, 0.6, 41)
			_add_drips(mix, rng, 5, 0.16, 520.0)
		_:
			return soil_bed()
	return _loop(mix, PEAK)


static func _add_crickets(
	mix: PackedFloat32Array, rng: RandomNumberGenerator, many: int, base: float, loud: float
) -> void:
	for cricket: int in many:
		var pitch: float = base * (1.0 + 0.15 * float(cricket))
		var at: float = rng.randf_range(0.1, 0.9)
		while at < SECONDS - 0.4:
			var now: float = loud * rng.randf_range(0.7, 1.3)
			for pulse: int in rng.randi_range(3, 5):
				var start: float = at + float(pulse) * 0.052
				_add_tone(mix, start, 0.045, Vector2(pitch, pitch * 0.985), now, LOOP_RATE)
			at += rng.randf_range(0.8, 2.4)


## Something small walks through dry leaves and stops again.
static func _add_rustles(
	mix: PackedFloat32Array, rng: RandomNumberGenerator, many: int, loud: float
) -> void:
	for walk: int in many:
		var at: float = rng.randf_range(0.0, SECONDS - 0.8)
		var near: float = loud * rng.randf_range(0.35, 1.0)
		for step: int in rng.randi_range(4, 10):
			var start: float = at + float(step) * rng.randf_range(0.03, 0.07)
			var bright: float = rng.randf_range(0.3, 0.6)
			_add_noise(mix, start, 0.05, near, bright, walk * 31 + step, LOOP_RATE)


## Low passed noise that swells `swells` times per loop. The end flows into the start.
static func _add_wind(
	mix: PackedFloat32Array, loud: float, bright: float, swells: int, seed_value: int
) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	@warning_ignore("integer_division")
	var overlap: int = mix.size() / 8
	var turn: float = TAU * float(swells) / float(mix.size())
	var first: float = 0.0
	var second: float = 0.0
	for frame: int in mix.size() + overlap:
		first += (rng.randf_range(-1.0, 1.0) - first) * bright
		second += (first - second) * bright
		var swell: float = 0.55 - 0.3 * cos(float(frame) * turn + float(seed_value))
		swell -= 0.15 * cos(float(frame) * turn * 2.0)
		var value: float = second * swell * loud
		if frame < overlap:
			mix[frame] += value * float(frame) / float(overlap)
		elif frame < mix.size():
			mix[frame] += value
		else:
			mix[frame - mix.size()] += value * (1.0 - float(frame - mix.size()) / float(overlap))


## Two birds far away that answer each other.
static func _add_birds(mix: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	for call: int in 5:
		var at: float = 0.4 + 1.7 * float(call) + rng.randf_range(0.0, 0.5)
		var base: float = 2500.0 if call % 2 == 0 else 3150.0
		for note: int in 3 + call % 2:
			var pitch: Vector2 = Vector2(base, base * (1.16 if note % 2 == 0 else 0.9))
			_add_tone(mix, at + 0.13 * float(note), 0.11, pitch, 0.055, LOOP_RATE)


static func _add_drips(
	mix: PackedFloat32Array, rng: RandomNumberGenerator, many: int, loud: float, base: float
) -> void:
	for drip: int in many:
		var at: float = (float(drip) + rng.randf_range(0.1, 0.6)) * (SECONDS - 1.2) / float(many)
		var pitch: float = base * rng.randf_range(0.85, 1.3)
		# The drop, and the same again from the walls.
		for echo: int in 4:
			var far: float = loud * pow(0.42, float(echo))
			var start: float = at + 0.17 * float(echo)
			_add_tone(mix, start, 0.09, Vector2(pitch, pitch * 1.7), far, LOOP_RATE)


static func _add_owl(mix: PackedFloat32Array, at: float) -> void:
	for hoot: int in 3:
		var start: float = at + [0.0, 0.62, 0.86][hoot]
		var length: float = 0.42 if hoot != 1 else 0.2
		_add_tone(mix, start, length, Vector2(372.0, 345.0), 0.13, LOOP_RATE)
		_add_tone(mix, start, length, Vector2(744.0, 690.0), 0.025, LOOP_RATE)


static func _add_bubbles(mix: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	for bubble: int in 190:
		var pitch: float = rng.randf_range(260.0, 1100.0)
		var glide: Vector2 = Vector2(pitch, pitch * rng.randf_range(1.2, 1.9))
		var start: float = rng.randf_range(0.0, SECONDS - 0.12)
		_add_tone(mix, start, rng.randf_range(0.03, 0.1), glide, 0.05, LOOP_RATE)


## Ice that takes the weight of the night.
static func _add_cracks(mix: PackedFloat32Array, rng: RandomNumberGenerator) -> void:
	for crack: int in 9:
		var at: float = rng.randf_range(0.2, SECONDS - 0.5)
		for tick: int in rng.randi_range(1, 4):
			var start: float = at + float(tick) * rng.randf_range(0.02, 0.05)
			var pitch: float = rng.randf_range(1500.0, 3600.0)
			_add_noise(mix, start, 0.012, 0.12, 0.9, crack * 7 + tick, LOOP_RATE)
			_add_tone(mix, start, 0.09, Vector2(pitch, pitch * 0.96), 0.035, LOOP_RATE)


## A room under the earth hums. Every partial makes a whole number of turns per loop.
static func _add_drone(mix: PackedFloat32Array) -> void:
	var turns: PackedFloat32Array = [495.0, 742.0, 991.0]
	for partial: int in turns.size():
		var turn: float = TAU * turns[partial] / float(mix.size())
		var swell: float = TAU * float(partial + 1) / float(mix.size())
		for frame: int in mix.size():
			var wave: float = 0.7 - 0.3 * cos(float(frame) * swell)
			mix[frame] += sin(float(frame) * turn) * wave * 0.09 / float(partial + 1)
