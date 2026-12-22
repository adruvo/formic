class_name GameConfig
extends RefCounted
## The one place for ids a forked game must change. See docs/new-game.md.

## Used for file names and logs. Lower snake case.
const GAME_ID: String = "formic"

## Steam app id of the full game. 480 is Valve's public test app (Spacewar).
const STEAM_APP_ID: int = 480

## Steam DLC app ids by the id used in game code.
const DLC_APP_IDS: Dictionary[String, int] = {
	"supporter_pack": 0,
}

## Mobile: the single non-consumable product that unlocks the full game.
const FULL_UNLOCK_PRODUCT: String = "full_game_unlock"

## Store items sold through the IapBackend. Value is the Steam Inventory item definition id.
## Every item has fixed, known content. No paid random rewards.
const STORE_ITEMS: Dictionary[String, int] = {
	"cosmetic_pack_1": 100,
}

## Leaderboard names exactly as created in Steamworks.
const LEADERBOARD_DAILY: String = "daily_seed"

## Achievement and stat api names exactly as created in Steamworks.
const ACHIEVEMENT_FIRST_HIGHWAY: String = "ACH_FIRST_HIGHWAY"
const STAT_FOOD: String = "stat_food"
const STAT_WINS: String = "stat_wins"
## Valve's public test app. Nothing may be written to it: it is a real, shared app.
const STEAM_TEST_APP_ID: int = 480

const SUPPORTED_LOCALES: PackedStringArray = ["en", "sk"]


## True once the full game has its own app id: only then is there a store page to open.
## On the test app the page would be Spacewar's.
static func has_store_page(app_id: int = STEAM_APP_ID) -> bool:
	return app_id > 0 and app_id != STEAM_TEST_APP_ID


## False while the game still runs on Valve's test app id through real Steam: stats,
## achievements and scores must not be written to an app that is not ours.
static func may_write_platform(backend_name: String) -> bool:
	return backend_name != "steam" or STEAM_APP_ID != STEAM_TEST_APP_ID
