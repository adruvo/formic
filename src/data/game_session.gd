class_name GameSession
extends RefCounted
## What the next game scene should load. Set by the menus before the scene change.

static var scenario_id: String = "crumbs"


static func select(id: String) -> void:
	scenario_id = id if Scenarios.by_id(id) != null else Scenarios.all()[0].id


static func current() -> ScenarioDef:
	var def: ScenarioDef = Scenarios.by_id(scenario_id)
	return def if def != null else Scenarios.all()[0]


## The scenario after the current one, null after the last (or for the sandbox).
static func next() -> ScenarioDef:
	var def: ScenarioDef = current()
	var list: Array[ScenarioDef] = Scenarios.all()
	if def.is_sandbox or def.index + 1 >= list.size():
		return null
	return list[def.index + 1]
