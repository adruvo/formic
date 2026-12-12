class_name SfxSynth
extends RefCounted
## Tiny procedural sounds so the template has audio feedback with zero asset files.
## Replace the entries in Audio with real streams per game.

const MIX_RATE: int = 44100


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


static func card_pick() -> AudioStreamWAV:
	return tone(420.0, 640.0, 0.05, 0.3, 0.15, 3)


static func card_snap() -> AudioStreamWAV:
	return tone(300.0, 150.0, 0.07, 0.42, 0.35, 4)


static func card_remove() -> AudioStreamWAV:
	return tone(520.0, 240.0, 0.09, 0.26, 0.2, 5)


static func deliver() -> AudioStreamWAV:
	return tone(900.0, 1350.0, 0.06, 0.16)


static func hatch() -> AudioStreamWAV:
	return tone(500.0, 1000.0, 0.12, 0.22)


static func star() -> AudioStreamWAV:
	return tone(880.0, 1760.0, 0.22, 0.34)


static func win() -> AudioStreamWAV:
	return tone(392.0, 1175.0, 0.5, 0.34)


static func lose() -> AudioStreamWAV:
	return tone(330.0, 110.0, 0.6, 0.34, 0.1, 9)


static func alarm() -> AudioStreamWAV:
	return tone(240.0, 180.0, 0.3, 0.34, 0.3, 11)


static func crunch() -> AudioStreamWAV:
	return tone(160.0, 60.0, 0.14, 0.4, 0.6, 12)


static func thunder() -> AudioStreamWAV:
	return tone(90.0, 40.0, 1.1, 0.5, 0.75, 13)
