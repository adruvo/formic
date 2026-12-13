class_name MusicBook
extends RefCounted
## The music of Formic, written for this game. Two themes in D dorian, the key of the trail
## and win sounds: "hollow" for the menus and "tunnels" for the colony. See docs/music.md
## for the notation.
##
## Layers of "tunnels": bed (always), kalimba (the first traffic), strings (a busy colony),
## feet (a highway) and tension (enemies and storms). ColonyMood decides their levels.

const MENU: StringName = &"hollow"
const GAME: StringName = &"tunnels"
const ROOT: int = 50


static func themes() -> Array[MusicTheme]:
	return [hollow(), tunnels()]


## Slow and nearly empty: a pad that breathes, a low string and drops of kalimba.
static func hollow() -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(MENU, ROOT, MusicTheme.DORIAN)
	theme.tempo(58.0, 4.0)
	theme.bar_count = 12
	theme.chords = [0, 0, -1, -1, 2, 2, 3, 3, -3, -1, 3, -3]
	theme.loudness = 0.05
	theme.room = 2.4
	var pad: MusicPart = (
		MusicPart
		. of(
			&"pad",
			0,
			0.27,
			[
				"0+4+9 -*",
				"- - - - 0+4+8 -*",
				"-1+3+8 -*",
				"- - - - -1+3+7 -*",
				"-2+2+6 -*",
				"- - - - -2+4+8 -*",
				"-4+3+7 -*",
				"- - - - -4+3+9 -*",
				"-3+4+8 -*",
				"-1+3+6 -*",
				"-4+3+5 -*",
				"-3+1+6 -*",
			]
		)
	)
	pad.placed(0.0, 1.0).wet(0.35)
	var low: MusicPart = MusicPart.of(
		&"pluck",
		-1,
		0.85,
		["0 - - - - - . .", "0 - - 2 - - - .", "0 - - - - - . .", "0 - - . 2 - - -"]
	)
	low.chordal().placed(-0.15).wet(0.25)
	var drops: MusicPart = (
		MusicPart
		. of(
			&"kalimba",
			1,
			0.5,
			[
				"7 - . 4 - . 8 -",
				"- .*",
				"6 - . 3 - . 8 -",
				". . . . . . 4? -",
				"4 - . 6 - . 9 -",
				"- - . . 8 - 7? -",
				"5 - . 7 - . 10 -",
				". .*",
				"8 - . 6 - . 4 -",
				"- - . . 3? - 1 -",
				"5 - . 3 - . 0 -",
				". . . . 1? - . .",
			]
		)
	)
	drops.placed(0.25).wet(0.75)
	var echo: MusicPart = MusicPart.of(
		&"bell", 2, 0.09, ["", ". . . . 4 - - -", "", ". . 1 - - - - -", "", "", "", ". . . 0 -*"]
	)
	echo.placed(-0.5).wet(0.9)
	theme.layers = [MusicLayer.of(&"bed", [pad, low]), MusicLayer.of(&"drops", [drops, echo])]
	return theme


static func tunnels() -> MusicTheme:
	var theme: MusicTheme = MusicTheme.create(GAME, ROOT, MusicTheme.DORIAN)
	theme.tempo(76.0, 4.0)
	theme.steps_per_bar = 16
	theme.bar_count = 16
	theme.chords = [0, 0, 3, 3, 0, 0, -1, -1, -3, -3, 2, 3, 0, 1, 3, -3]
	theme.loudness = 0.08
	theme.room = 1.5
	theme.layer_fade = 3.0
	theme.layers = [
		_bed(),
		_kalimba(),
		_strings(),
		_feet(),
		_tension(),
	]
	return theme


static func _bed() -> MusicLayer:
	var pad: MusicPart = (
		MusicPart
		. of(
			&"pad",
			0,
			0.24,
			[
				"0+4+9 -*",
				"0+4+8 -*",
				"-4+0+5 -*",
				"-4+0+8 -*",
				"0+4+9 -*",
				"0+2+8 -*",
				"-1+3+8 -*",
				"-1+3+7 -*",
				"-3+1+6 -*",
				"-3+1+7 -*",
				"-2+2+6 -*",
				"-4+3+7 -*",
				"0+4+9 -*",
				"-2+1+3 -*",
				"-4+0+5 -*",
				"-3+1+6 -*",
			]
		)
	)
	pad.placed(0.0, 1.0).wet(0.35)
	var bass: MusicPart = MusicPart.of(
		&"bass", -1, 0.42, ["0 - - - - - - - - - . . 2? - - -", "0 - - - - - - - - - - - . . . ."]
	)
	bass.chordal().wet(0.08)
	return MusicLayer.of(&"bed", [pad, bass])


## Groups of three against the four of the bar: many small legs, one direction.
static func _kalimba() -> MusicLayer:
	var part: MusicPart = (
		MusicPart
		. of(
			&"kalimba",
			1,
			0.44,
			[
				"0 . . 2 . . 4? . . 2 . . 3 . . .",
				"0 . . 2 . . 3? . . 4 . . 2 . 1? .",
				"2 . . 3 . . 1? . . 2 . . 0 . . .",
				"0 . . 2 . . 4? . . 3 . . 2? . . 2?",
			]
		)
	)
	part.chordal().placed(0.3).wet(0.45)
	var answer: MusicPart = (
		MusicPart
		. of(
			&"marimba",
			0,
			0.34,
			[
				". . 0 . . . . . 2? . . . . . . .",
				". . 0 . . . . . 2? . . . . . 3? .",
			]
		)
	)
	answer.chordal().placed(-0.35).wet(0.25)
	return MusicLayer.of(&"kalimba", [part, answer], true, 0.0)


## Question and answer, two bars each.
static func _strings() -> MusicLayer:
	var tune: MusicPart = (
		MusicPart
		. of(
			&"pluck",
			1,
			1.0,
			[
				"4 - - 6 - - 4 - 2 - - - - - . .",
				". . . . 2 - 3 - 4 - - - 1 - - -",
				"3 - - 5 - - 3 - 1 - - - - - . .",
				". . . . 1 - 2 - 3 - - - 0 - - -",
				"4 - - 6 - - 7 - 8 - - - - - . .",
				". . . . 9 - 8 - 7 - - - 4 - - -",
				"6 - - 8 - - 6 - 3 - - - - - . .",
				". . . . 5 - 4 - 3 - - - 1 - - -",
				"4 - - - - - 6 - 5 - 4 - 1 - - -",
				"",
				"2 - - - - - 4 - 6 - 4 - 2 - - -",
				"3 - - - - - 5 - 7 - 5 - 3 - - -",
				"4 - - 6 - - 4 - 2 - - - - - . .",
				". . . . 3 - 2 - 1 - - - -2 - - -",
				"0 - - 1 - - 3 - 5 - - - - - . .",
				". . . . 4 - 3 - 1 - - - -3 - - -",
			]
		)
	)
	tune.placed(-0.25).wet(0.35)
	var below: MusicPart = MusicPart.of(
		&"pluck",
		0,
		0.65,
		["0 - . . 2? - . . 1 - . . 2? - . .", "0 - . . 2? - . . 3 - . . 1? - . ."]
	)
	below.chordal().placed(0.45).wet(0.2)
	return MusicLayer.of(&"strings", [tune, below], true, 0.0)


## Feet on soil. Quiet percussion without a snare, the bar stays soft.
static func _feet() -> MusicLayer:
	var shaker: MusicPart = MusicPart.of(
		&"shaker",
		0,
		0.4,
		["0 0? 0? 0 0? 0? 0 0? 0 0? 0? 0 0? 0? 0 0?", "0 0? 0? 0 0? 0? 0 0? 0 0? 0? 0 0? 0 0? 0?"]
	)
	shaker.wet(0.1)
	var wood: MusicPart = (
		MusicPart
		. of(
			&"wood",
			0,
			0.3,
			[
				". . . 0 . . . . . . 2? . . . 0 .",
				". . . 0 . . . . . 4? . 2? . . 0 .",
			]
		)
	)
	wood.wet(0.3)
	var ground: MusicPart = MusicPart.of(
		&"thump", 0, 0.5, ["0 . . . . . 0? . . . 0 . . . . .", "0 . . . . . 0? . . . 0 . . 0? . ."]
	)
	ground.wet(0.08)
	return MusicLayer.of(&"feet", [shaker, wood, ground], false, 0.0)


## A drone that leans on the two half tones of the scale, a heartbeat and a nervous mallet.
static func _tension() -> MusicLayer:
	var drone: MusicPart = MusicPart.of(
		&"drone", -1, 0.2, ["0+7 -*", "- -*", "0+8 -*", "- -*", "0+7 -*", "- -*", "-1+8 -*", "- -*"]
	)
	drone.wet(0.2)
	var heart: MusicPart = MusicPart.of(
		&"tom",
		-1,
		0.5,
		["-6 . . -6? . . . . . . . . . . . .", "-6 . . -6? . . . . -4? . . . . . . ."]
	)
	heart.wet(0.25)
	var nerves: MusicPart = (
		MusicPart
		. of(
			&"marimba",
			0,
			0.22,
			[
				"8 9? 8? 9? 8 9? 8? 9? 8 9? 8? 9? 8 . . .",
				". .*",
				"5 6? 5? 6? 5 6? 5? 6? 5 6? 5? 6? 5 . . .",
				". . . . . . . . 8? 9? 8? 9? 8 9 8 9",
			]
		)
	)
	nerves.wet(0.35)
	return MusicLayer.of(&"tension", [drone, heart, nerves], false, 0.0)
