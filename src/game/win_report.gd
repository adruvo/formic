class_name WinReport
extends RefCounted
## Tells the platform about a win: stats and the fewest cards leaderboard. Never written to
## Valve's shared test app.


## False when nothing was sent. ranked is called with the place of the score.
static func send(def: ScenarioDef, delivered: int, cards: int, ranked: Callable) -> bool:
	var backend: PlatformBackend = Platform.backend
	if not GameConfig.may_write_platform(backend.backend_name()):
		return false
	backend.add_stat_int(GameConfig.STAT_WINS, 1)
	backend.add_stat_int(GameConfig.STAT_FOOD, delivered)
	if def.index >= 1:
		backend.unlock_achievement(GameConfig.ACHIEVEMENT_FIRST_HIGHWAY)
	backend.store_stats()
	if not backend.score_submitted.is_connected(ranked):
		backend.score_submitted.connect(ranked)
	backend.submit_score(ScenarioScore.board_name(def), ScenarioScore.board_score(cards))
	return true
