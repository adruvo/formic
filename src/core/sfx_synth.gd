class_name SfxSynth
extends RefCounted
## All sounds of the game, synthesized in code. Simple ones are one tone(); richer ones mix
## layers (tones, filtered noise) into a float buffer that is scaled to a fixed peak, so
## nothing can clip. Ambience loops use a lower rate, they take long to compute and are
## rendered on a worker thread by Audio.

const MIX_RATE: int = 44100
const LOOP_RATE: int = 22050


## One enveloped tone that can glide from freq_start to freq_end. 16 bit mono.
static func tone(
	freq_start: float,
	freq_end: float,
	duration: float,
	volume: float = 0.4,
	noise_mix: float = 0.0,
	seed_value: int = 7
) -> AudioStreamWAV:
	var frames: int = maxi(int(duration * float(MIX_RATE)), 1)
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(frames * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var phase: float = 0.0
	var attack: float = minf(0.004 * float(MIX_RATE), float(frames) * 0.2)
	for frame: int in frames:
		var progress: float = float(frame) / float(frames)
		var freq: float = lerpf(freq_start, freq_end, progress)
		phase += TAU * freq / float(MIX_RATE)
		var envelope: float = minf(float(frame) / maxf(attack, 1.0), 1.0) * pow(1.0 - progress, 2.2)
		var value: float = sin(phase) * (1.0 - noise_mix) + rng.randf_range(-1.0, 1.0) * noise_mix
		var sample: int = int(clampf(value * envelope * volume, -1.0, 1.0) * 32767.0)
		bytes.encode_s16(frame * 2, sample)
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	return stream


static func hover() -> AudioStreamWAV:
	return tone(880.0, 990.0, 0.035, 0.16)


static func click() -> AudioStreamWAV:
	return tone(660.0, 440.0, 0.07, 0.32)


static func confirm() -> AudioStreamWAV:
	return tone(520.0, 1040.0, 0.14, 0.3)


static func back() -> AudioStreamWAV:
	return tone(440.0, 260.0, 0.11, 0.3)


static func pickup() -> AudioStreamWAV:
	return tone(780.0, 1560.0, 0.16, 0.34)


static func error() -> AudioStreamWAV:
	return tone(180.0, 120.0, 0.18, 0.34, 0.25)


## Paper sliding off a pile.
static func card_pick() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.11, MIX_RATE)
	_add_noise(mix, 0.0, 0.1, 0.5, 0.35, 3, MIX_RATE)
	_add_tone(mix, 0.02, 0.07, Vector2(520.0, 760.0), 0.4, MIX_RATE)
	return _stream(mix, 0.3, MIX_RATE)


## A wooden tile that snaps into its slot: click, knock and a short low body.
static func card_snap() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.2, MIX_RATE)
	_add_noise(mix, 0.0, 0.018, 1.0, 0.9, 4, MIX_RATE)
	_add_tone(mix, 0.0, 0.06, Vector2(1240.0, 980.0), 0.5, MIX_RATE)
	_add_tone(mix, 0.004, 0.11, Vector2(430.0, 300.0), 0.8, MIX_RATE)
	_add_tone(mix, 0.006, 0.18, Vector2(150.0, 95.0), 0.9, MIX_RATE)
	_add_noise(mix, 0.055, 0.02, 0.3, 0.7, 6, MIX_RATE)
	return _stream(mix, 0.5, MIX_RATE)


static func card_remove() -> AudioStreamWAV:
	return tone(520.0, 240.0, 0.09, 0.26, 0.2, 5)


## A seed dropping into the store: a tiny woody plop.
static func deliver() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.14, MIX_RATE)
	_add_tone(mix, 0.0, 0.05, Vector2(620.0, 1180.0), 0.9, MIX_RATE)
	_add_tone(mix, 0.012, 0.12, Vector2(1180.0, 1175.0), 0.5, MIX_RATE)
	_add_noise(mix, 0.0, 0.012, 0.4, 0.6, 8, MIX_RATE)
	return _stream(mix, 0.17, MIX_RATE)


static func hatch() -> AudioStreamWAV:
	return tone(500.0, 1000.0, 0.12, 0.22)


static func star() -> AudioStreamWAV:
	return tone(880.0, 1760.0, 0.22, 0.34)


## The success chord: a soft major chord that opens note by note, each with bell partials.
static func win() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(2.1, LOOP_RATE)
	var notes: PackedFloat32Array = [196.0, 293.66, 392.0, 493.88, 587.33, 880.0]
	for index: int in notes.size():
		var start: float = float(index) * 0.085
		var pitch: float = notes[index]
		var length: float = 2.05 - start
		_add_tone(mix, start, length, Vector2(pitch, pitch), 1.0, LOOP_RATE)
		_add_tone(mix, start, length * 0.6, Vector2(pitch, pitch) * 2.0, 0.35, LOOP_RATE)
		_add_tone(mix, start, length * 0.25, Vector2(pitch, pitch) * 3.01, 0.22, LOOP_RATE)
	_add_noise(mix, 0.0, 0.5, 0.06, 0.8, 21, LOOP_RATE)
	return _stream(mix, 0.5, LOOP_RATE)


## Somebody laid the first drops of a trail.
static func trail() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.9, LOOP_RATE)
	var notes: PackedFloat32Array = [1174.7, 1568.0, 1760.0, 2349.3, 3136.0]
	for index: int in notes.size():
		var pitch: Vector2 = Vector2(notes[index], notes[index] * 1.003)
		_add_tone(mix, float(index) * 0.07, 0.5, pitch, 0.7, LOOP_RATE)
	return _stream(mix, 0.2, LOOP_RATE)


static func lose() -> AudioStreamWAV:
	return tone(330.0, 110.0, 0.6, 0.34, 0.1, 9)


static func alarm() -> AudioStreamWAV:
	return tone(240.0, 180.0, 0.3, 0.34, 0.3, 11)


static func crunch() -> AudioStreamWAV:
	return tone(160.0, 60.0, 0.14, 0.4, 0.6, 12)


static func thunder() -> AudioStreamWAV:
	return tone(90.0, 40.0, 1.1, 0.5, 0.75, 13)


## A leaf of the colony map turned over.
static func page() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.2, MIX_RATE)
	_add_noise(mix, 0.0, 0.17, 0.7, 0.2, 41, MIX_RATE)
	_add_noise(mix, 0.05, 0.14, 0.5, 0.5, 42, MIX_RATE)
	return _stream(mix, 0.18, MIX_RATE)


## Jaws that break a crumb of clay loose.
static func dig() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.16, MIX_RATE)
	for grain: int in 5:
		var start: float = 0.012 * float(grain) + 0.004 * float(grain % 2)
		_add_noise(mix, start, 0.05, 0.9 - 0.13 * float(grain), 0.3, 50 + grain, MIX_RATE)
	_add_tone(mix, 0.0, 0.06, Vector2(210.0, 120.0), 0.35, MIX_RATE)
	return _stream(mix, 0.2, MIX_RATE)


## An ant that lies down in the stream.
static func splash() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.24, MIX_RATE)
	_add_noise(mix, 0.0, 0.12, 0.5, 0.25, 61, MIX_RATE)
	_add_tone(mix, 0.02, 0.09, Vector2(380.0, 940.0), 0.6, MIX_RATE)
	_add_tone(mix, 0.09, 0.1, Vector2(520.0, 1250.0), 0.35, MIX_RATE)
	return _stream(mix, 0.2, MIX_RATE)


## A small dry snap: somebody was lost.
static func bite() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.1, MIX_RATE)
	_add_noise(mix, 0.0, 0.014, 1.0, 0.8, 71, MIX_RATE)
	_add_noise(mix, 0.024, 0.05, 0.6, 0.35, 72, MIX_RATE)
	_add_tone(mix, 0.0, 0.07, Vector2(300.0, 110.0), 0.5, MIX_RATE)
	return _stream(mix, 0.2, MIX_RATE)


## Frost that creeps over the ground: thin glass, high and falling.
static func frost() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(1.5, LOOP_RATE)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 81
	for crystal: int in 16:
		var start: float = rng.randf_range(0.0, 0.9)
		var pitch: float = rng.randf_range(1900.0, 4300.0)
		_add_tone(mix, start, 0.4, Vector2(pitch, pitch * 0.97), 0.5, LOOP_RATE)
	_add_noise(mix, 0.0, 1.4, 0.3, 0.6, 82, LOOP_RATE)
	return _stream(mix, 0.24, LOOP_RATE)


## The leaf: two warm notes and a rustle.
static func leaf() -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.7, LOOP_RATE)
	_add_tone(mix, 0.0, 0.5, Vector2(659.3, 659.3), 0.8, LOOP_RATE)
	_add_tone(mix, 0.09, 0.6, Vector2(987.8, 987.8), 0.8, LOOP_RATE)
	_add_noise(mix, 0.0, 0.25, 0.25, 0.4, 91, LOOP_RATE)
	return _stream(mix, 0.32, LOOP_RATE)


## An ant speaks: a rib drawn over a comb, three short strokes. A queen is bigger, so hers are
## lower and slower.
static func speak(deep: bool) -> AudioStreamWAV:
	var mix: PackedFloat32Array = _buffer(0.62, MIX_RATE)
	var strokes: PackedFloat32Array = [0.0, 0.13, 0.33] if deep else [0.0, 0.09, 0.15, 0.29]
	for stroke: int in strokes.size():
		var teeth: int = 11 - 2 * (stroke % 2)
		var pitch: float = (640.0 if deep else 1350.0) * (1.0 + 0.09 * float(stroke % 3))
		for tooth: int in teeth:
			var swell: float = sin(PI * (float(tooth) + 0.5) / float(teeth))
			var start: float = strokes[stroke] + float(tooth) * (0.0105 if deep else 0.0062)
			_add_tone(mix, start, 0.012, Vector2(pitch, pitch * 0.8), swell * 0.7, MIX_RATE)
			_add_noise(mix, start, 0.005, swell * 0.5, 0.5, 100 + tooth, MIX_RATE)
	return _stream(mix, 0.13, MIX_RATE)


## Loop: the breath of the soil and crickets far away.
static func soil_bed() -> AudioStreamWAV:
	var seconds: float = 8.0
	var mix: PackedFloat32Array = _buffer(seconds, LOOP_RATE)
	_add_rumble(mix, 0.5, 31)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	for cricket: int in 3:
		var pitch: float = 3300.0 + 520.0 * float(cricket)
		var at: float = rng.randf_range(0.1, 0.9)
		while at < seconds - 0.4:
			var loud: float = rng.randf_range(0.06, 0.12)
			for pulse: int in rng.randi_range(3, 5):
				var start: float = at + float(pulse) * 0.052
				_add_tone(mix, start, 0.045, Vector2(pitch, pitch * 0.985), loud, LOOP_RATE)
			at += rng.randf_range(0.55, 1.7)
	return _loop(mix, 0.34)


## Loop: hundreds of tiny feet. Audio turns it up with the number of ants.
static func patter() -> AudioStreamWAV:
	var seconds: float = 3.0
	var mix: PackedFloat32Array = _buffer(seconds, LOOP_RATE)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	for step: int in 210:
		var start: float = rng.randf_range(0.0, seconds - 0.03)
		var loud: float = 0.2 + 0.8 * pow(rng.randf(), 3.0)
		_add_noise(mix, start, rng.randf_range(0.004, 0.011), loud, 0.85, step, LOOP_RATE)
		var pitch: float = rng.randf_range(900.0, 2400.0)
		_add_tone(mix, start, 0.009, Vector2(pitch, pitch * 0.7), loud * 0.35, LOOP_RATE)
	return _loop(mix, 0.4)


## Loop: glassy tones that swell while ants follow a trail. Every partial makes a whole
## number of turns per loop, so there is no seam.
static func shimmer() -> AudioStreamWAV:
	var seconds: float = 4.0
	var mix: PackedFloat32Array = _buffer(seconds, LOOP_RATE)
	var partials: PackedFloat32Array = [587.25, 880.0, 1174.5, 1760.0, 2349.25]
	for index: int in partials.size():
		var turn: float = TAU * partials[index] / float(LOOP_RATE)
		var swell: float = TAU * float(index + 1) / float(mix.size())
		var loud: float = 1.0 / float(index + 2)
		for frame: int in mix.size():
			var wave: float = 0.5 - 0.5 * cos(float(frame) * swell)
			mix[frame] += sin(float(frame) * turn) * wave * loud
	return _loop(mix, 0.22)


## Highest absolute sample of a 16 bit stream, 0..32767.
static func peak_of(stream: AudioStreamWAV) -> int:
	var peak: int = 0
	var bytes: PackedByteArray = stream.data
	@warning_ignore("integer_division")
	for frame: int in bytes.size() / 2:
		peak = maxi(peak, absi(bytes.decode_s16(frame * 2)))
	return peak


static func _buffer(seconds: float, rate: int) -> PackedFloat32Array:
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(maxi(int(seconds * float(rate)), 1))
	return mix


## Adds a decaying sine that glides from pitch.x to pitch.y.
static func _add_tone(
	mix: PackedFloat32Array, start: float, seconds: float, pitch: Vector2, loud: float, rate: int
) -> void:
	var first: int = int(start * float(rate))
	var frames: int = mini(int(seconds * float(rate)), mix.size() - first)
	var attack: float = maxf(minf(0.004 * float(rate), float(frames) * 0.25), 1.0)
	var phase: float = 0.0
	for frame: int in frames:
		var progress: float = float(frame) / float(frames)
		phase += TAU * lerpf(pitch.x, pitch.y, progress) / float(rate)
		var fade: float = 1.0 - progress
		mix[first + frame] += sin(phase) * loud * fade * fade * minf(float(frame) / attack, 1.0)


## Adds a decaying burst of noise. bright 0..1: low pass, 1 lets everything through.
static func _add_noise(
	mix: PackedFloat32Array,
	start: float,
	seconds: float,
	loud: float,
	bright: float,
	seed_value: int,
	rate: int
) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var first: int = int(start * float(rate))
	var frames: int = mini(int(seconds * float(rate)), mix.size() - first)
	var smooth: float = 0.0
	for frame: int in frames:
		smooth += (rng.randf_range(-1.0, 1.0) - smooth) * bright
		var fade: float = 1.0 - float(frame) / float(frames)
		mix[first + frame] += smooth * loud * fade * fade


## Fills the buffer with deep noise whose end flows into its start.
static func _add_rumble(mix: PackedFloat32Array, loud: float, seed_value: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	@warning_ignore("integer_division")
	var overlap: int = mix.size() / 8
	var low: float = 0.0
	var lower: float = 0.0
	for frame: int in mix.size() + overlap:
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.06
		lower += (low - lower) * 0.05
		var value: float = (lower * 5.0 + low * 0.35) * loud
		if frame < overlap:
			mix[frame] += value * float(frame) / float(overlap)
		elif frame < mix.size():
			mix[frame] += value
		else:
			mix[frame - mix.size()] += value * (1.0 - float(frame - mix.size()) / float(overlap))


## 16 bit mono stream, scaled so that the loudest sample is exactly peak (0..1).
static func _stream(mix: PackedFloat32Array, peak: float, rate: int) -> AudioStreamWAV:
	var loudest: float = 0.0001
	for value: float in mix:
		loudest = maxf(loudest, absf(value))
	var gain: float = clampf(peak, 0.0, 1.0) / loudest * 32767.0
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(mix.size() * 2)
	for frame: int in mix.size():
		bytes.encode_s16(frame * 2, int(mix[frame] * gain))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = bytes
	return stream


static func _loop(mix: PackedFloat32Array, peak: float) -> AudioStreamWAV:
	var stream: AudioStreamWAV = _stream(mix, peak, LOOP_RATE)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = mix.size() - 1
	return stream
