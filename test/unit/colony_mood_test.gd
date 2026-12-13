extends GdUnitTestSuite


func test_layers_come_in_with_traffic() -> void:
	var empty: Dictionary[StringName, float] = ColonyMood.levels(0, 0.0, 0.0, 0.0)
	assert_float(empty[&"bed"]).is_equal(1.0)
	assert_float(empty[&"kalimba"]).is_equal(0.0)
	var first: Dictionary[StringName, float] = ColonyMood.levels(30, 0.1, 0.0, 0.0)
	assert_float(first[&"kalimba"]).is_greater(0.3)
	assert_float(first[&"feet"]).is_equal(0.0)
	var highway: Dictionary[StringName, float] = ColonyMood.levels(140, 0.8, 0.6, 0.0)
	assert_float(highway[&"strings"]).is_equal(1.0)
	assert_float(highway[&"feet"]).is_greater(0.9)
	assert_float(highway[&"tension"]).is_equal(0.0)
	assert_float(ColonyMood.traffic(2000, 1.0, 1.0)).is_equal(1.0)


func test_danger_brings_tension_and_pushes_the_tune_back() -> void:
	var enemies: EnemySwarm = EnemySwarm.new([], 1)
	assert_float(ColonyMood.danger(false, enemies)).is_equal(0.0)
	var beetle: int = enemies.add(EnemySwarm.BEETLE, 20.0, 20.0)
	assert_float(ColonyMood.danger(false, enemies)).is_equal(ColonyMood.BEETLE_DANGER)
	enemies.add(EnemySwarm.RAIDER, 30.0, 20.0)
	assert_float(ColonyMood.danger(false, enemies)).is_equal(ColonyMood.RAIDER_DANGER)
	assert_float(ColonyMood.danger(true, enemies)).is_equal(1.0)
	enemies.hit(beetle, 9999)
	enemies.hit(1, 9999)
	assert_float(ColonyMood.danger(false, enemies)).is_equal(0.0)
	var calm: Dictionary[StringName, float] = ColonyMood.levels(100, 0.6, 0.3, 0.0)
	var storm: Dictionary[StringName, float] = ColonyMood.levels(100, 0.6, 0.3, 1.0)
	assert_float(storm[&"tension"]).is_equal(1.0)
	assert_float(storm[&"strings"]).is_less(calm[&"strings"])


func test_every_level_belongs_to_a_layer_of_the_theme() -> void:
	var theme: MusicTheme = MusicBook.tunnels()
	var levels: Dictionary[StringName, float] = ColonyMood.levels(50, 0.5, 0.5, 0.5)
	assert_int(levels.size()).is_equal(theme.layers.size())
	for layer: StringName in levels:
		assert_int(theme.layer_index(layer)).is_greater_equal(0)
		assert_float(levels[layer]).is_between(0.0, 1.0)
