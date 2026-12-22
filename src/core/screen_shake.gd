class_name ScreenShake
extends RefCounted
## One soft swing of the picture for a rare big moment: down, back and at rest, never noise.
## Swings do not add up, and after one the picture stays still for REST seconds, so nothing
## that happens often can move it. strength comes from the screen shake setting, 0 means none.

## Pixels at 1080p that a swing stays under.
const MAX_OFFSET: float = 5.0
const SECONDS: float = 0.45
## Seconds from one swing to the next at least.
const REST: float = 20.0

var strength: float = 1.0

var _age: float = SECONDS
var _rest: float = 0.0


## Starts a swing. Returns false when there is none: switched off, or too soon after the last.
func swing() -> bool:
	if strength <= 0.0 or _rest > 0.0:
		return false
	_age = 0.0
	_rest = REST
	return true


func is_active() -> bool:
	return _age < SECONDS and strength > 0.0


## Time passes. Returns the offset for this frame.
func update(delta: float) -> Vector2:
	_rest = maxf(_rest - delta, 0.0)
	if _age >= SECONDS:
		return Vector2.ZERO
	_age += delta
	if not is_active():
		return Vector2.ZERO
	var part: float = _age / SECONDS
	var calm: float = (1.0 - part) * (1.0 - part)
	return Vector2(0.0, sin(part * TAU) * calm * MAX_OFFSET * minf(strength, 1.0))


func stop() -> void:
	_age = SECONDS
