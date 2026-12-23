extends GdUnitTestSuite


func test_tone_has_expected_format_and_length() -> void:
	var stream: AudioStreamWAV = SfxSynth.tone(440.0, 880.0, 0.1)
	assert_int(stream.format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
	assert_int(stream.mix_rate).is_equal(SfxSynth.MIX_RATE)
	assert_bool(stream.stereo).is_false()
	assert_int(stream.data.size()).is_equal(4410 * 2)
	assert_float(stream.get_length()).is_equal_approx(0.1, 0.005)


func test_tone_is_audible_and_ends_silent() -> void:
	var data: PackedByteArray = SfxSynth.tone(440.0, 440.0, 0.1, 0.5).data
	var peak: int = 0
	for frame: int in data.size() / 2:
		peak = maxi(peak, absi(data.decode_s16(frame * 2)))
	assert_int(peak).is_between(3000, 17000)
	assert_int(absi(data.decode_s16(data.size() - 2))).is_less(50)


func test_tone_is_deterministic() -> void:
	var a: PackedByteArray = SfxSynth.tone(200.0, 100.0, 0.05, 0.4, 0.3, 5).data
	var b: PackedByteArray = SfxSynth.tone(200.0, 100.0, 0.05, 0.4, 0.3, 5).data
	assert_bool(a == b).is_true()


func test_presets_exist() -> void:
	var presets: Array[AudioStreamWAV] = [
		SfxSynth.hover(),
		SfxSynth.click(),
		SfxSynth.confirm(),
		SfxSynth.back(),
		SfxSynth.pickup(),
		SfxSynth.error(),
	]
	for stream: AudioStreamWAV in presets:
		assert_int(stream.data.size()).is_greater(100)


## Every sound is loud enough to hear and no sample touches the limit.
func test_no_sound_clips_and_loops_are_seamless() -> void:
	var sounds: Dictionary[String, AudioStreamWAV] = {
		"page": SfxSynth.page(),
		"dig": SfxSynth.dig(),
		"splash": SfxSynth.splash(),
		"bite": SfxSynth.bite(),
		"frost": SfxSynth.frost(),
		"leaf": SfxSynth.leaf(),
		"hover": SfxSynth.hover(),
		"click": SfxSynth.click(),
		"confirm": SfxSynth.confirm(),
		"back": SfxSynth.back(),
		"pickup": SfxSynth.pickup(),
		"error": SfxSynth.error(),
		"card_pick": SfxSynth.card_pick(),
		"card_snap": SfxSynth.card_snap(),
		"deliver": SfxSynth.deliver(),
		"win": SfxSynth.win(),
		"trail": SfxSynth.trail(),
		"speak": SfxSynth.speak(false),
		"speak_queen": SfxSynth.speak(true),
	}
	var loops: Dictionary[String, AudioStreamWAV] = {
		"soil_bed": SfxSynth.soil_bed(),
		"patter": SfxSynth.patter(),
		"shimmer": SfxSynth.shimmer(),
	}
	for biome: String in Biome.ids():
		loops["air of " + biome] = PlaceSounds.bed(biome)
	for sound: String in loops:
		sounds[sound] = loops[sound]
		assert_int(loops[sound].loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
		var bytes: PackedByteArray = loops[sound].data
		var jump: int = absi(bytes.decode_s16(0) - bytes.decode_s16(bytes.size() - 2))
		assert_int(jump).is_less(2000)
	for sound: String in sounds:
		(
			assert_int(SfxSynth.peak_of(sounds[sound]))
			. override_failure_message("peak of " + sound)
			. is_between(1500, 32000)
		)


func test_zero_duration_still_gives_a_valid_stream() -> void:
	assert_int(SfxSynth.tone(440.0, 440.0, 0.0).data.size()).is_equal(2)


func test_dev_tools_argument_parsing() -> void:
	var arguments: PackedStringArray = PackedStringArray(["--autoplay=smoke", "--bench", "x"])
	assert_str(DevTools.argument(arguments, "--autoplay")).is_equal("smoke")
	assert_str(DevTools.argument(arguments, "--bench")).is_equal("1")
	assert_str(DevTools.argument(arguments, "--missing")).is_equal("")
	assert_str(DevTools.argument(PackedStringArray(["--autoplayer=1"]), "--autoplay")).is_equal("")


func test_dev_tools_scripts_exist_and_tests_are_not_automated() -> void:
	for flag: String in DevTools.TOOLS:
		assert_bool(ResourceLoader.exists(DevTools.TOOLS[flag])).is_true()
	assert_bool(DevTools.is_automated()).is_false()
	DevTools.force_automated = true
	assert_bool(DevTools.is_automated()).is_true()
	DevTools.force_automated = false
