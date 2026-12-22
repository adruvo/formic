class_name ColonyBatch
extends RefCounted
## Plays several colonies to their end at once, one on each worker thread. A colony shares
## nothing with another one, so the results are the same as one after another.

var sims: Array[ColonySim] = []


## Every board on every seed: the sims of board 0 first, in the order of the seeds.
static func play(def: ScenarioDef, boards: Array[RuleSet], seeds: PackedInt32Array) -> ColonyBatch:
	var batch: ColonyBatch = ColonyBatch.new()
	for board: RuleSet in boards:
		for seed_value: int in seeds:
			batch.sims.append(ColonySim.new(def, board.copy(), seed_value))
	batch.finish()
	return batch


func finish() -> void:
	var task: int = WorkerThreadPool.add_group_task(_play_one, sims.size())
	WorkerThreadPool.wait_for_group_task_completion(task)


func _play_one(index: int) -> void:
	var sim: ColonySim = sims[index]
	while sim.outcome == ColonySim.Outcome.RUNNING:
		sim.step()
