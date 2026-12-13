class_name ColonyMood
extends RefCounted
## What the colony does, turned into the levels of the music layers (MusicBook.tunnels).
## Only shares and counts go in, never ticks, so the music is the same at 1x and at 16x.

const BEETLE_DANGER: float = 0.5
const RAIDER_DANGER: float = 0.85


## 0 peaceful, 1 the storm is here or near.
static func danger(storm: bool, enemies: EnemySwarm) -> float:
	if storm:
		return 1.0
	var worst: float = 0.0
	for index: int in enemies.count:
		if enemies.alive[index] != 0:
			var raider: bool = enemies.kind[index] == EnemySwarm.RAIDER
			worst = maxf(worst, RAIDER_DANGER if raider else BEETLE_DANGER)
	return worst


## 0..1: how busy the colony is. Many ants, ants on a trail and a filling store all count.
static func traffic(ants: int, trail_share: float, goal: float) -> float:
	var size: float = clampf(sqrt(float(maxi(ants, 0)) / 160.0), 0.0, 1.0)
	var order: float = clampf(trail_share * 1.4, 0.0, 1.0)
	return clampf(size * (0.3 + 0.5 * order) + 0.35 * clampf(goal, 0.0, 1.0), 0.0, 1.0)


static func levels(
	ants: int, trail_share: float, goal: float, danger_now: float
) -> Dictionary[StringName, float]:
	var busy: float = traffic(ants, trail_share, goal)
	return {
		&"bed": 1.0 - 0.25 * danger_now,
		&"kalimba": smoothstep(0.04, 0.22, busy),
		&"strings": smoothstep(0.25, 0.5, busy) * (1.0 - 0.6 * danger_now),
		&"feet": maxf(smoothstep(0.4, 0.75, busy), 0.6 * danger_now),
		&"tension": danger_now,
	}
