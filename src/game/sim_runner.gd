class_name SimRunner
extends RefCounted
## Steps a ColonySim on a worker thread while the main thread draws.
## Only one batch runs at a time and the sim itself is single threaded, so the result is
## the same as stepping it in a loop. The owner must call finish() before it touches the
## sim, its rules or its map.

## Batches smaller than this run at once on the main thread. A single tick is worth a thread:
## with 2000 ants it takes a millisecond that the main thread can use for drawing.
const THREAD_FROM: int = 1
## A batch stops after this time, so the game slows down instead of dropping frames.
const BUDGET_USEC: int = 16000
const SPEED_WINDOW: float = 0.5

## Runs after the steps of a batch, on the same thread (fills the draw buffer).
var after_steps: Callable = Callable()

var _sim: ColonySim
var _ticks: int = 0
var _done: int = 0
var _task: int = -1
var _window_ticks: int = 0
var _window_time: float = 0.0
var _measured: float = 0.0
var _spent_usec: int = 0


## Starts a batch. Waits for the one before it.
func start(sim: ColonySim, ticks: int) -> void:
	finish()
	_sim = sim
	_ticks = ticks
	_done = 0
	if ticks >= THREAD_FROM:
		_task = WorkerThreadPool.add_task(_work, true, "colony")
	else:
		_work()


## Waits for the running batch. Safe to call at any time.
func finish() -> void:
	if _task < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1


## Steps the last finished batch made, can be less than asked when time ran out.
func steps_done() -> int:
	return _done


## Feeds the speed meter, once per frame with the steps of that frame.
func measure(ticks: int, delta: float) -> void:
	_window_ticks += ticks
	_window_time += delta
	if _window_time >= SPEED_WINDOW:
		_measured = float(_window_ticks) / (_window_time * float(ColonySim.TICKS_PER_SECOND))
		_window_ticks = 0
		_window_time = 0.0


func reset_meter() -> void:
	_window_ticks = 0
	_window_time = 0.0
	_measured = 0.0


## Real speed over the last half second, 0 until it is known.
func measured_speed() -> float:
	return _measured


## Time the last batch took on its thread, in milliseconds. For the bench.
func batch_ms() -> float:
	return float(_spent_usec) / 1000.0


func _work() -> void:
	var started: int = Time.get_ticks_usec()
	for step: int in _ticks:
		_sim.step()
		_done += 1
		if step & 1 == 1 and Time.get_ticks_usec() - started > BUDGET_USEC:
			break
	if after_steps.is_valid():
		after_steps.call()
	_spent_usec = Time.get_ticks_usec() - started
