class_name RuleSpotlight
extends RefCounted
## Decides which rule the map points out. Pointing at a rule shows its ants as long as the
## pointer stays there. A changed or focused rule is shown for a moment. After a change that
## moment starts with the first ant that follows the rule, so the player sees what the new
## card does even when it takes the ants a while.

const CHANGED_SECONDS: float = 3.5
## A changed rule that no ant follows is given up after this time.
const WAIT_SECONDS: float = 14.0
const FOCUSED_SECONDS: float = 5.0
const FADE_SPEED: float = 5.0

var caste: int = 0
## Rule that is pointed out, -1 for none.
var rule: int = -1
## 0 to 1, eased.
var strength: float = 0.0

## Ants that follow the rule, told by the owner. Nobody else steps back for a rule without.
var ants: int = 0

var _left: float = 0.0
var _wait: float = 0.0
var _hovered: int = -1


func changed(of_caste: int, of_rule: int) -> void:
	_show(of_caste, of_rule, CHANGED_SECONDS)
	_wait = WAIT_SECONDS


func focused(of_caste: int, of_rule: int) -> void:
	_show(of_caste, of_rule, FOCUSED_SECONDS)


## The mouse is over a rule, or over none (-1). Only a new rule counts, so a card that was
## just dropped does not keep the light on under a resting pointer.
func hovered(of_caste: int, of_rule: int) -> void:
	if of_rule == _hovered:
		return
	_hovered = of_rule
	if of_rule >= 0:
		_show(of_caste, of_rule, INF)
	elif _left == INF:
		_left = 0.0


func advance(delta: float) -> void:
	if _wait > 0.0 and ants == 0:
		_wait -= delta
	else:
		_left = maxf(_left - delta, 0.0)
	if _wait < 0.0:
		_left = 0.0
	strength = move_toward(strength, 1.0 if _left > 0.0 else 0.0, delta * FADE_SPEED)
	if _left <= 0.0 and strength <= 0.0:
		rule = -1


func clear() -> void:
	_left = 0.0
	_wait = 0.0
	_hovered = -1


func is_on() -> bool:
	return rule >= 0 and _left > 0.0


func _show(of_caste: int, of_rule: int, seconds: float) -> void:
	if of_caste != caste or of_rule != rule:
		ants = 0
	caste = of_caste
	rule = of_rule
	_left = seconds
	_wait = 0.0
