class_name ColonyFeedback
extends RefCounted
## Turns what happens in the simulation into sounds, ambience and music levels. The map stands
## still while the player looks at it: only a red nest that falls moves it, once and softly.

const DELIVER_QUIET: float = 0.09
const SOFT_GAP_MSEC: int = 140
## Thunder and frost at 16x: once in a while says it all.
const WEATHER_GAP_MSEC: int = 6000
## Seconds between two pulses of the food number, or it flickers at high speed.
const PULSE_GAP: float = 1.0

var shake: ScreenShake = ScreenShake.new()
var moments: ColonyMoments = ColonyMoments.new()
var ribbon: MomentRibbon = MomentRibbon.new()
## Returns the part of the map nothing else is written on, as a Rect2.
var room: Callable

var _world: WorldView
var _food_label: Label
var _deliver_quiet: float = 0.0
var _pulse_quiet: float = 0.0
var _soft_until: Dictionary[StringName, int] = {}


func _init(world: WorldView, food_label: Label) -> void:
	_world = world
	_food_label = food_label
	_world.add_child(ribbon)


func reset(sim: ColonySim) -> void:
	moments.reset(sim)
	ribbon.clear()


## Plays the events since the last call.
func play_events(sim: ColonySim, delta: float) -> void:
	_deliver_quiet -= delta
	_pulse_quiet -= delta
	var events: PackedFloat32Array = sim.take_events()
	if events.is_empty():
		return
	_world.add_effects(events)
	moments.look(sim, events)
	_celebrate(sim)
	for start: int in range(0, events.size() - 2, 3):
		match int(events[start]):
			ColonySim.EVENT_DELIVER:
				_deliver(sim)
			ColonySim.EVENT_ENEMY_DIED:
				Audio.play_sfx(&"crunch", 0.1)
				Haptics.play(Haptics.Kind.MEDIUM)
			ColonySim.EVENT_HATCH:
				_soft(&"hatch", 0.1)
			ColonySim.EVENT_ENEMY_ARRIVED, ColonySim.EVENT_STOLEN:
				Audio.play_sfx(&"alarm", 0.05)
			ColonySim.EVENT_SPOILED:
				Audio.play_sfx(&"alarm", 0.05, 0.7)
			ColonySim.EVENT_DUG:
				_soft(&"dig", 0.16)
			ColonySim.EVENT_BRIDGE:
				_soft(&"splash", 0.12)
			ColonySim.EVENT_ANT_DIED:
				_soft(&"bite", 0.2)
			ColonySim.EVENT_FROST:
				_soft(&"frost", 0.04, WEATHER_GAP_MSEC)
			ColonySim.EVENT_FLOOD:
				_soft(&"thunder", 0.0, WEATHER_GAP_MSEC)


## The first one of its kind gets a big mark on the map. In the first chapter, and for rare
## things later, a ribbon says it in words.
func _celebrate(sim: ColonySim) -> void:
	for moment: StringName in moments.fresh:
		if moment == ColonyMoments.NEST_FALLS:
			_world.celebrate(WorldEffects.MARK_COLLAPSE, moments.place)
			if shake.swing():
				HitStop.trigger(_world.get_tree(), 0.12)
			Audio.play_sfx(&"thunder", 0.05)
			Haptics.play(Haptics.Kind.MEDIUM)
		else:
			_world.celebrate(WorldEffects.MARK_FIRST, moments.place)
			Audio.play_sfx(&"trail" if moment == ColonyMoments.FIRST_TRAIL else &"star", 0.04)
		var small: bool = moment == ColonyMoments.FIRST_FOOD or moment == ColonyMoments.FIRST_TRAIL
		if not small or sim.def.chapter == 0:
			var area: Rect2 = room.call() if room.is_valid() else _world.window_rect()
			ribbon.say(moment, area)


## The scenario is won: light runs over the map from the nest.
func victory(sim: ColonySim) -> void:
	ribbon.clear()
	_world.celebrate(WorldEffects.MARK_VICTORY, Vector2(sim.map.nest) + Vector2(0.5, 0.5))


## Ambience and music follow what the ants do. hits comes from take_rule_hits().
func follow(sim: ColonySim, hits: PackedInt32Array) -> void:
	var total: int = 0
	var on_trail: int = 0
	for index: int in hits.size():
		total += hits[index]
		@warning_ignore("integer_division")
		var caste: int = index / ColonySim.HIT_STRIDE
		var rule: int = index % ColonySim.HIT_STRIDE
		if Cards.channel(sim.rules.card_at(caste, rule, RuleSet.SLOT_ACTION)) >= 0:
			on_trail += hits[index]
	var feet: float = 0.0
	if total > 0:
		feet = 0.08 + 0.5 * sqrt(float(sim.alive_count) / 2000.0) * (0.7 + 0.3 * _world.camera.zoom)
	var trail_share: float = float(on_trail) / float(maxi(total, 1))
	Audio.set_ambience(0.7, feet, 0.4 * trail_share)
	moments.look_at_rules(sim, hits, float(total) / float(maxi(sim.alive_count, 1)))
	if moments.fresh.has(ColonyMoments.FIRST_TRAIL):
		_celebrate(sim)
		moments.fresh.clear()
	var danger: float = ColonyMood.danger(sim.storm, sim.enemies)
	var goal: float = sim.food_goal_progress() if sim.def.goal_food > 0 else 0.0
	Audio.music.set_levels(ColonyMood.levels(sim.alive_count, trail_share, goal, danger))


## Sounds of single ants and of the weather: at most one of each kind in a short while, at 16x too.
func _soft(sound: StringName, variation: float, gap: int = SOFT_GAP_MSEC) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _soft_until.get(sound, 0):
		return
	_soft_until[sound] = now + gap
	Audio.play_sfx(sound, variation)


func _deliver(sim: ColonySim) -> void:
	if _deliver_quiet > 0.0:
		return
	_deliver_quiet = DELIVER_QUIET
	# The plop climbs with the goal, so the last crumbs sound like it.
	var climb: float = sim.food_goal_progress() * 0.5 if sim.def.goal_food > 0 else 0.0
	Audio.play_sfx(&"deliver", 0.06, 0.9 + climb)
	if _pulse_quiet > 0.0:
		return
	_pulse_quiet = PULSE_GAP
	_food_label.pivot_offset = Vector2(0.0, _food_label.size.y * 0.5)
	Juice.punch(_food_label, 0.12, 0.12)
