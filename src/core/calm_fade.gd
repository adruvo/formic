class_name CalmFade
extends RefCounted
## A light or a color over the whole picture that comes and goes, such as a storm or frost.
## When the colony runs faster the fade gets slower in real time, so weather that changes
## every few seconds at 16x lies over the map as a faint haze and does not pump.

## How much of a faster colony the fade makes up for, 0 nothing and 1 all of it and more.
const CALM: float = 0.85

var value: float = 0.0

var _per_second: float


## per_second: how fast it fades while the colony runs at its own pace.
func _init(per_second: float, start: float = 0.0) -> void:
	_per_second = per_second
	value = start


## speed: 1 for the pace of the colony, 0 while it stands still.
func update(target: float, delta: float, speed: float) -> float:
	var slower: float = pow(maxf(speed, 1.0), CALM)
	value = move_toward(value, target, delta * _per_second / slower)
	return value
