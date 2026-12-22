class_name AntSenses
extends RefCounted
## What one ant perceives right now, as the bit mask of AntLoop (bit = condition card - 1).
## The loop has the same lines written flat for speed; a test holds the two together. For
## explanations only, never for the simulation itself.


static func facts(sim: ColonySim, index: int) -> int:
	var at_x: float = sim.x[index]
	var at_y: float = sim.y[index]
	var cell: int = int(at_y) * WorldMap.W + int(at_x)
	var map: WorldMap = sim.map
	var found: int = AntLoop.FACT_CARRYING if sim.carrying[index] != 0 else AntLoop.FACT_EMPTY
	if sim.stock < sim.def.stock_low_limit:
		found |= AntLoop.FACT_STOCK_LOW
	if sim.storm:
		found |= AntLoop.FACT_STORM
	if _sees_enemy(sim, at_x, at_y):
		found |= AntLoop.FACT_ENEMY
	if sim.def.hunger and sim.energy[index] < AntLoop.HUNGRY_BELOW:
		found |= AntLoop.FACT_HUNGRY
	if sim.hp[index] * 2 <= ColonySim.MAX_HP[sim.caste[index]]:
		found |= AntLoop.FACT_HURT
	if map.food_near[cell] >= 0:
		found |= AntLoop.FACT_SEES_FOOD
	if map.home_dist[cell] <= WorldMap.NEST_RADIUS:
		found |= AntLoop.FACT_AT_NEST
	elif map.home_dist[cell] >= AntLoop.FAR_FROM:
		found |= AntLoop.FACT_FAR
	if index % AntLoop.SCOUT_EVERY == 0:
		found |= AntLoop.FACT_SCOUT
	if map.has_work and map.work_near[cell] >= 0:
		found |= AntLoop.FACT_BARRIER
	for channel: int in PheromoneField.CHANNELS:
		if sim.field.value(cell, channel) > AntLoop.SMELL_THRESHOLD:
			found |= AntLoop.FACT_SMELLS_A << channel
	if AntLoop.in_the_mood(index, sim.tick):
		found |= AntLoop.FACT_CHANCE
	return found


static func _sees_enemy(sim: ColonySim, at_x: float, at_y: float) -> bool:
	if sim.enemies.alive_count == 0:
		return false
	var shift: int = EnemySwarm.GRID_SHIFT
	var slot: int = sim.enemies.grid[
		(int(at_y) >> shift) * EnemySwarm.GRID_W + (int(at_x) >> shift)
	]
	if slot == 0:
		return false
	var gap: Vector2 = Vector2(sim.enemies.x[slot - 1] - at_x, sim.enemies.y[slot - 1] - at_y)
	return gap.length_squared() < AntLoop.SEE_ENEMY_SQUARED
