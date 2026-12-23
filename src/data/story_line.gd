class_name StoryLine
extends RefCounted
## Something one of the three old acquaintances says: who, with which face, and the words.

enum Who { SCOUT, QUEEN, RED_QUEEN }

const FACES: String = "res://assets/portraits/%s.webp"

var who: Who = Who.SCOUT
## Translation key of the words.
var key: String = ""
## File name of the portrait.
var face: String = "scout_calm"


static func make(speaker: Who, words: String, look: String = "") -> StoryLine:
	var line: StoryLine = StoryLine.new()
	line.who = speaker
	line.key = words
	match speaker:
		Who.QUEEN:
			line.face = "queen"
		Who.RED_QUEEN:
			line.face = "red_queen"
		_:
			line.face = look if not look.is_empty() else "scout_calm"
	return line


func name_key() -> String:
	return ["STORY_MAGDA", "STORY_QUEEN", "STORY_RED_QUEEN"][who]


func portrait() -> Texture2D:
	return load(FACES % face)
