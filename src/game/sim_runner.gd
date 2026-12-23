class_name SimRunner
extends RefCounted
## Steps a ColonySim on a worker thread while the main thread draws.
## Only one batch runs at a time and the sim itself is single threaded, so the result is
## the same as stepping it in a loop. The owner must call finish() before it touches the
## sim, its rules or its map.

## Batches smaller than this run at once on the main thread. A single tick is worth a thread:
## with 2000 ants it takes a millisecond that the main thread can use for drawing.
const THREAD_FROM: int = 1
## A batch stops after this time, so the game slows down instead of dropping frames. A machine
## that draws slowly has more time for the colony between two pictures than a fast one: there
## the batch may take as long as the drawing does anyway. The rest of a frame has to fit in as
## well: with 16 ms for the batch every other picture came too late for a 60 Hz screen.
const BUDGET_USEC: int = 14000
const BUDGET_MOST_USEC: int = 60000
const FRAME_SHARE: float = 0.85
## A machine is slow when all of this many frames were. One long frame alone would buy a long
## batch, which makes the next frame long as well.
const FRAMES_ASKED: int = 8
## Longest stretch of real time one batch makes up for. After a longer stall (a window that was
## dragged, an app that slept) the colony goes on from where it was.
const CATCH_UP: float = 0.25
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
var _budget_usec: int = BUDGET_USEC
## Seconds the main thread waited for the running batch.
var _waited: float = 0.0
## Drawing times of the last frames, in a ring.
var _drawing: PackedFloat32Array = PackedFloat32Array()
var _frame: int = 0


## Most ticks one batch may be asked for at this speed: what a slow frame needs to keep the
## speed the player chose, and at least two frames of a fast one.
static func most_ticks(speed: int, frame_seconds: float) -> int:
	var needed: float = minf(frame_seconds, CATCH_UP) * float(ColonySim.TICKS_PER_SECOND * speed)
	return maxi(ceili(needed) + speed, speed * 2)


## Time a batch may take when drawing one picture takes this long.
static func budget_for(frame_seconds: float) -> int:
	var share: int = int(frame_seconds * 1000000.0 * FRAME_SHARE)
	return clampi(share, BUDGET_USEC, BUDGET_MOST_USEC)


## Tells how long drawing takes beside the batch, once per frame. A batch that made the main
## thread wait must not buy itself more time, so the wait does not count.
func pace_with(frame_seconds: float) -> void:
	if _drawing.is_empty():
		_drawing.resize(FRAMES_ASKED)
	_drawing[_frame % FRAMES_ASKED] = maxf(frame_seconds - _waited, 0.0)
	_frame += 1
	var quickest: float = _drawing[0]
	for seconds: float in _drawing:
		quickest = minf(quickest, seconds)
	_budget_usec = budget_for(quickest)


func budget_usec() -> int:
	return _budget_usec


## Starts a batch. Waits for the one before it.
func start(sim: ColonySim, ticks: int) -> void:
	finish()
	_sim = sim
	_ticks = ticks
	_done = 0
	_waited = 0.0
	if ticks >= THREAD_FROM:
		_task = WorkerThreadPool.add_task(_work, true, "colony")
	else:
		_work()


## Waits for the running batch. Safe to call at any time.
func finish() -> void:
	if _task < 0:
		return
	var started: int = Time.get_ticks_usec()
	WorkerThreadPool.wait_for_task_completion(_task)
	_waited += float(Time.get_ticks_usec() - started) / 1000000.0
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
		if step & 1 == 1 and Time.get_ticks_usec() - started > _budget_usec:
			break
	if after_steps.is_valid():
		after_steps.call()
	_spent_usec = Time.get_ticks_usec() - started
