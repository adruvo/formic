class_name Scenarios
extends RefCounted
## The scenario table: seven chapters, the sandbox and the little colony that lives behind
## the main menu. The scenarios themselves are in CampaignEarly,
## CampaignWood, CampaignMiddle and CampaignLate.

const SANDBOX_ID: String = "sandbox"
const MENU_ID: String = "menu"
const CHAPTERS: int = 7
## The demo holds the first chapters.
const DEMO_CHAPTERS: int = 2

## Scenario builders, chapter after chapter.
static var _cache: Array[ScenarioDef] = []


## The scenarios of the campaign in play order. The list is a copy: callers may change it.
static func all() -> Array[ScenarioDef]:
	if _cache.is_empty():
		for chapter: int in CHAPTERS:
			for def: ScenarioDef in _chapter(chapter):
				def.chapter = chapter
				def.index = _cache.size()
				_cache.append(def)
	return _cache.duplicate()


## The scenarios of one chapter, 0 is the first.
static func of_chapter(chapter: int) -> Array[ScenarioDef]:
	var list: Array[ScenarioDef] = []
	for def: ScenarioDef in all():
		if def.chapter == chapter:
			list.append(def)
	return list


static func in_demo(def: ScenarioDef) -> bool:
	return not def.is_sandbox and def.chapter < DEMO_CHAPTERS


static func chapter_key(chapter: int) -> String:
	return "CHAPTER_%d" % (chapter + 1)


static func _chapter(chapter: int) -> Array[ScenarioDef]:
	match chapter:
		0:
			return [
				CampaignEarly.crumbs(),
				CampaignEarly.homeward(),
				CampaignEarly.highway(),
				CampaignEarly.scent(),
				CampaignEarly.order(),
			]
		1:
			return [
				CampaignEarly.two_ifs(),
				CampaignEarly.road(),
				CampaignEarly.scratch(),
				CampaignEarly.restless(),
				CampaignEarly.breadcrumbs(),
			]
		2:
			return [
				CampaignWood.beetles(),
				CampaignWood.alarm(),
				CampaignWood.gate(),
				CampaignWood.spider(),
			]
		3:
			return [
				CampaignMiddle.haul(),
				CampaignMiddle.pits(),
				CampaignMiddle.leash(),
				CampaignMiddle.scouts(),
			]
		4:
			return [
				CampaignMiddle.clay(),
				CampaignMiddle.bridge(),
				CampaignMiddle.storm(),
				CampaignMiddle.island(),
			]
		5:
			return [CampaignLate.frost(), CampaignLate.larder(), CampaignLate.rivals()]
	return [CampaignLate.siege(), CampaignLate.nightfall(), CampaignLate.queen()]


static func ids() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for def: ScenarioDef in all():
		result.append(def.id)
	return result


## Scenario by id, including "sandbox" and "menu". Null when unknown.
static func by_id(id: String) -> ScenarioDef:
	if id == SANDBOX_ID:
		return sandbox()
	if id == MENU_ID:
		return menu_colony()
	for def: ScenarioDef in all():
		if def.id == id:
			return def
	return null


static func sandbox() -> ScenarioDef:
	var def: ScenarioDef = base(SANDBOX_ID, 77)
	def.biome = "moss"
	def.is_sandbox = true
	def.index = all().size()
	def.nest = Vector2i(48, 30)
	def.food = [
		Vector3i(14, 12, 3),
		Vector3i(82, 12, 3),
		Vector3i(14, 48, 3),
		Vector3i(82, 48, 3),
		Vector3i(48, 9, 2),
		Vector3i(48, 51, 2),
		Vector3i(26, 30, 2),
		Vector3i(70, 30, 2),
	]
	def.food_per_cell = 26
	def.pebbles = 26
	def.workers = 260
	def.soldiers = 30
	def.max_ants = 2000
	def.brood_cost = 2
	def.regrow_seconds = 5
	def.time_limit = 0
	def.uses_soldiers = true
	def.enemies = [
		Vector4i(40, ScenarioDef.ENEMY_BEETLE, 30, 14),
		Vector4i(90, ScenarioDef.ENEMY_BEETLE, 66, 44),
		Vector4i(150, ScenarioDef.ENEMY_RAIDER, 6, 6),
		Vector4i(150, ScenarioDef.ENEMY_RAIDER, 89, 53),
	]
	def.cards = Cards.all_ids()
	def.preset_free = RuleLists.forager(0, true) + RuleLists.guard()
	return def


static func menu_colony() -> ScenarioDef:
	var def: ScenarioDef = base(MENU_ID, 2026)
	def.biome = "autumn"
	def.is_sandbox = true
	def.nest = Vector2i(66, 32)
	def.food = [
		Vector3i(86, 12, 3),
		Vector3i(88, 50, 3),
		Vector3i(44, 8, 2),
		Vector3i(46, 52, 3),
		Vector3i(76, 6, 2),
	]
	def.food_per_cell = 30
	def.rock_circles = [Vector3i(58, 18, 3), Vector3i(80, 34, 2), Vector3i(54, 44, 3)]
	def.pebbles = 10
	def.workers = 220
	def.max_ants = 520
	def.brood_cost = 2
	def.regrow_seconds = 20
	def.time_limit = 0
	def.cards = Cards.all_ids()
	def.preset_free = RuleLists.forager(0, true)
	return def


## The colony of the ending: everything the player has built, in the first light of morning.
static func ending_colony() -> ScenarioDef:
	var def: ScenarioDef = menu_colony()
	def.id = "ending"
	def.biome = "hollow"
	def.workers = 420
	def.max_ants = 900
	def.nest = Vector2i(48, 30)
	def.rock_circles = [Vector3i(20, 22, 3), Vector3i(78, 40, 3)]
	def.food = [Vector3i(16, 12, 3), Vector3i(80, 12, 3), Vector3i(14, 48, 3), Vector3i(84, 50, 3)]
	return def


## A definition with its texts, everything else is filled in by the chapter files.
static func base(id: String, seed_value: int) -> ScenarioDef:
	var def: ScenarioDef = ScenarioDef.new()
	def.id = id
	def.seed_value = seed_value
	def.title_key = "SCENARIO_%s" % id.to_upper()
	def.brief_key = "SCENARIO_%s_BRIEF" % id.to_upper()
	return def
