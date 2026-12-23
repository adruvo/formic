class_name Story
extends RefCounted
## The thread through the campaign: what Magda, the last scout of a nest that was lost, says
## before and after a scenario, and what the queen says when a chapter is done. The words are in
## locale/strings.csv, here is only who speaks when. Nothing here is needed to play.

## Places where Magda is on her guard, and those that still hurt.
const ALERT: PackedStringArray = [
	"highway", "beetles", "alarm", "gate", "pits", "storm", "frost", "rivals", "siege", "queen"
]
const LOW: PackedStringArray = ["road", "breadcrumbs", "scouts", "bridge", "larder", "nightfall"]
const TIME_LINES: int = 3
const LOSS_LINES: int = 3


## Why the colony is here, before the first win. null where nobody has anything to say.
static func before(def: ScenarioDef) -> StoryLine:
	if def.is_sandbox:
		return null
	var line: String = "STORY_%s_BEFORE" % def.id.to_upper()
	return StoryLine.make(StoryLine.Who.SCOUT, line, _look(def.id))


static func after_win(def: ScenarioDef) -> StoryLine:
	if def.is_sandbox:
		return null
	var line: String = "STORY_%s_AFTER" % def.id.to_upper()
	if def.id == "queen":
		return StoryLine.make(StoryLine.Who.RED_QUEEN, line)
	return StoryLine.make(StoryLine.Who.SCOUT, line, "scout_low" if LOW.has(def.id) else "")


## attempt: how many runs were lost here before, so she does not repeat herself at once.
static func after_loss(reason: ColonySim.LoseReason, attempt: int) -> StoryLine:
	var line: String = "STORY_LOST_TIME_%d" % (attempt % TIME_LINES + 1)
	if reason == ColonySim.LoseReason.LOSSES:
		line = "STORY_LOST_LOSSES_%d" % (attempt % LOSS_LINES + 1)
	elif reason == ColonySim.LoseReason.EXTINCT:
		line = "STORY_LOST_EXTINCT_1"
	return StoryLine.make(StoryLine.Who.SCOUT, line, "scout_low")


## The queen looks at the chamber that was filled. chapter counts from 0.
static func chapter_done(chapter: int) -> StoryLine:
	return StoryLine.make(StoryLine.Who.QUEEN, "STORY_CHAPTER_%d" % (chapter + 1))


## The words of the ending before the last card is laid.
static func ending() -> Array[StoryLine]:
	return [
		StoryLine.make(StoryLine.Who.QUEEN, "ENDING_1"),
		StoryLine.make(StoryLine.Who.SCOUT, "ENDING_2", "scout_low"),
		StoryLine.make(StoryLine.Who.SCOUT, "ENDING_3"),
	]


## Cards the last rule can hold: what is left to do for an old scout.
static func last_cards() -> PackedInt32Array:
	return [Cards.A_GO_HOME, Cards.A_WANDER, Cards.A_FOLLOW_A]


static func farewell(card: int) -> StoryLine:
	match card:
		Cards.A_GO_HOME:
			return StoryLine.make(StoryLine.Who.SCOUT, "ENDING_HOME", "scout_low")
		Cards.A_WANDER:
			return StoryLine.make(StoryLine.Who.SCOUT, "ENDING_WANDER", "scout_alert")
	return StoryLine.make(StoryLine.Who.SCOUT, "ENDING_FOLLOW")


static func _look(id: String) -> String:
	if ALERT.has(id):
		return "scout_alert"
	return "scout_low" if LOW.has(id) else "scout_calm"
