class_name SaveMigrations
extends RefCounted
## Save format versions and the chain that upgrades old files step by step.
##
## To change the format: bump CURRENT_VERSION, add _vN_to_vN+1, add it to migrate(),
## add test/fixtures/saves/vN+1.json and a test. Never edit an old step.
##
## v1: {version, score}
## v2: {version, best_score, runs}
## v3: {version, profile: {best_score, runs, pickups}, unlocked: [], daily: {}}
## v4: adds colony: {stars, best_cards, best_time, rules, bought, skin, last}
## v5: colony gains best_losses, leaves and finished
## v6: colony gains told, the chapters after which the queen has spoken

const CURRENT_VERSION: int = 6
## The last scenario of every chapter when version 6 began.
const V6_CHAPTER_ENDS: PackedStringArray = [
	"order", "breadcrumbs", "spider", "scouts", "island", "rivals", "queen"
]


static func defaults() -> Dictionary:
	return {
		"version": CURRENT_VERSION,
		"profile": {"best_score": 0, "runs": 0, "pickups": 0},
		"unlocked": [],
		"daily": {},
		"colony": ColonyProgress.defaults(),
	}


## Version stored in the data, 0 when missing or not a whole number.
static func version_of(data: Dictionary) -> int:
	var raw: Variant = data.get("version", 0)
	if raw is int:
		var whole: int = raw
		return whole
	if raw is float:
		var number: float = raw
		if number == floor(number):
			return int(number)
	return 0


static func can_migrate(data: Dictionary) -> bool:
	var version: int = version_of(data)
	return version >= 1 and version <= CURRENT_VERSION


## Returns upgraded data at CURRENT_VERSION, or an empty dictionary when the version is
## unknown (missing, zero, or newer than this build).
static func migrate(data: Dictionary) -> Dictionary:
	if not can_migrate(data):
		return {}
	var result: Dictionary = data.duplicate(true)
	var version: int = version_of(result)
	while version < CURRENT_VERSION:
		match version:
			1:
				result = _v1_to_v2(result)
			2:
				result = _v2_to_v3(result)
			3:
				result = _v3_to_v4(result)
			4:
				result = _v4_to_v5(result)
			5:
				result = _v5_to_v6(result)
		version += 1
		result["version"] = version
	return _fill_missing(result, defaults())


static func _v1_to_v2(data: Dictionary) -> Dictionary:
	var score: int = _int_of(data.get("score", 0))
	return {"version": 2, "best_score": score, "runs": 1 if score > 0 else 0}


static func _v2_to_v3(data: Dictionary) -> Dictionary:
	return {
		"version": 3,
		"profile":
		{
			"best_score": _int_of(data.get("best_score", 0)),
			"runs": _int_of(data.get("runs", 0)),
			"pickups": 0,
		},
		"unlocked": [],
		"daily": {},
	}


static func _v3_to_v4(data: Dictionary) -> Dictionary:
	data["colony"] = ColonyProgress.defaults()
	return data


static func _v4_to_v5(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get("colony")
	if raw is Dictionary:
		var colony: Dictionary = raw
		colony["best_losses"] = {}
		colony["leaves"] = {}
		colony["finished"] = false
	return data


## Who has come far already hears the queen about the latest chamber, not about all of them.
static func _v5_to_v6(data: Dictionary) -> Dictionary:
	var raw: Variant = data.get("colony")
	if raw is Dictionary:
		var colony: Dictionary = raw
		var stars: Variant = colony.get("stars")
		var won: Dictionary = {}
		if stars is Dictionary:
			won = stars
		var done: int = 0
		while done < V6_CHAPTER_ENDS.size() and _int_of(won.get(V6_CHAPTER_ENDS[done], 0)) > 0:
			done += 1
		colony["told"] = done if done == V6_CHAPTER_ENDS.size() else maxi(done - 1, 0)
	return data


## Adds keys that exist in the template but not in the data. Keeps everything else.
static func _fill_missing(data: Dictionary, template: Dictionary) -> Dictionary:
	for key: Variant in template:
		if not data.has(key):
			data[key] = template[key]
		elif data[key] is Dictionary and template[key] is Dictionary:
			var child: Dictionary = data[key]
			var child_template: Dictionary = template[key]
			data[key] = _fill_missing(child, child_template)
	return data


static func _int_of(value: Variant) -> int:
	if value is int or value is float:
		var number: float = value
		return int(number)
	return 0
