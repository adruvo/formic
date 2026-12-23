# Architecture

Godot 4.7.2 (standard build), GDScript only, statically typed everywhere. This template is
the starting point for several small commercial games, so the rules below are about keeping
game rules testable and keeping store and platform code out of the game.

## Layers

```
src/sim/        Pure rules. RefCounted only. No Node, no singletons, no engine time.
src/data/       Plain data and file formats: GameConfig, save store + migrations, settings data.
src/core/       Engine helpers without game rules: object pool, juice, screen shake, hit-stop,
                input glyphs, procedural sounds, dev tool hook.
src/music/      Music engine: themes as data, voices, renderer, cache, player (docs/music.md).
                Knows nothing about the game.
src/platform/   PlatformBackend interface, NullBackend (local), SteamBackend (GodotSteam adapter),
                PlatformLobby with LocalLobby (ENet on localhost) and SteamLobby (co-op).
src/store/      Entitlements and the IapBackend interface (NullIap, PlatformInventoryIap).
src/autoload/   Thin singletons that connect the layers to the engine.
src/ui/         Theme, screens and widgets.
src/game/       The game view. Reads input, steps the sim, draws, adds juice.
```

Allowed direction of dependencies: `game` and `ui` may use everything. `autoload` may use
`core`, `data`, `music`, `platform`, `store`. `data` may use `music` (the compositions are data). `sim` may use only `sim` (and plain data classes).
Nothing outside `src/platform/steam_backend.gd` and `src/platform/steam_lobby.gd` may call
Steam. `tools/steam_check.gd` is the one tool that does, to check the adapter.

## The sim rule

Everything that decides the outcome of the game lives in `src/sim/` as `RefCounted` classes:

- no `Node`, no autoload access, no `Input`, no `Time`, no global `randi()`;
- randomness only through `SimRng` (seeded, state can be saved and restored);
- time only through `step()` calls. The view turns frame time into steps.

This makes a run reproducible from its seed (daily runs, replays, bug reports) and lets unit
tests run thousands of ticks in milliseconds. `ColonySim` is the
root of the rules and `src/game/game.gd` is the only place that steps it.

## Autoloads

Order in `project.godot` matters (later ones use earlier ones).

| Name | File | Job |
| --- | --- | --- |
| `Events` | `src/autoload/events.gd` | Signal bus only. No state. |
| `Settings` | `src/autoload/settings.gd` | Loads `user://settings.cfg` into `SettingsData`, applies it at boot and on change. |
| `Platform` | `src/autoload/platform.gd` | Owns `backend`, `iap`, `entitlements`. Pumps SDK callbacks. |
| `Save` | `src/autoload/save.gd` | Holds the loaded save dictionary; files are handled by `SaveStore`. |
| `Audio` | `src/autoload/audio.gd` | Pooled SFX and UI players, `music` (a `MusicPlayer`), ducking, automatic button sounds. |
| `InputHints` | `src/autoload/input_hints.gd` | Tracks the last used device for glyph hints. |
| `Mobile` | `src/autoload/mobile.gd` | Phone or not, Android back button, safe area, pause in the background. |
| `SceneRouter` | `src/autoload/scene_router.gd` | Scene changes with a fade, global toast, dev tools hook. |

None of them contain game rules. Each keeps its logic in a plain class that is unit tested
(`SettingsData`, `SaveStore`, `SaveMigrations`, `InputGlyphs`, `PlatformFactory`, ...).
`InputHints` was added to the list in the original brief because device tracking needs
`_input` and fits none of the others.

## Platform and store

```
game code
   |  Platform.entitlements.is_full_game() / owns_dlc(id) / owns(product)
   |  Platform.iap.purchase(product) / request_products()
   |  Platform.backend.unlock_achievement / set_stat_int / submit_score / fetch_top ...
   |  Platform.backend.lobby().create / join / create_host_peer / create_client_peer
   v
Entitlements ----> IapBackend ------------> NullIap                (editor, tests, no SDK)
     |                  \-----------------> PlatformInventoryIap   (Steam Inventory Service)
     v                                              |
PlatformBackend <-----------------------------------/
     |---- NullBackend    local JSON: achievements, stats, leaderboards, inventory
     \---- SteamBackend   GodotSteam through Object.call(), only if the extension is loaded

PlatformLobby (base: not available)
     |---- LocalLobby     NullBackend: two instances on one machine, ENet on localhost
     \---- SteamLobby     Steam lobby + SteamMultiplayerPeer (Steam networking)
```

- `PlatformFactory.create()` uses `SteamBackend` only when `ClassDB.class_exists("Steam")`,
  the singleton exists, Steam was not switched off (`--no-steam` or `NO_STEAM=1`) and
  `steamInitEx` reports success. Otherwise `NullBackend`.
- The GodotSteam 4.24 GDExtension is in `addons/godotsteam/`; its binaries are fetched by
  `tools\fetch_godotsteam.cmd`, not committed. The adapter is checked against the real
  Steam client with `tools\steam_check.cmd`. Details: `docs/steam-integration.md`.
- Every tool script runs with `NO_STEAM=1`, so tests never touch a real Steam account.
- `PlatformBackend` covers: achievements, stats (int and float), DLC ownership,
  leaderboards (`submit_score`, `fetch_top`, `fetch_around_player`) and the hosted item store
  (`list_store_items`, `start_purchase`, `owned_items`), the store page
  (`open_store_page`), rich presence and the co-op lobby (`lobby()`). Answers that need the
  network arrive as signals. Connect before calling: `NullBackend` emits before the call
  returns, `SteamBackend` on a later `tick()`.
- Co-op: `lobby()` gives a `PlatformLobby` whose `create_host_peer()` /
  `create_client_peer()` return a `MultiplayerPeer` for Godot's high-level multiplayer.
- Cloud saves are Steam Auto-Cloud: configured in Steamworks, no code.
- `ISteamMicroTxn` is deliberately not used. It needs an own web server.
- No paid random rewards. Every `StoreItem` / `StoreProduct` has fixed, listed content.
- Business models (`Entitlements.Model`):
  - `PREMIUM` (desktop): the purchase is the unlock. The demo is a separate export with the
    feature tag `demo` (`OS.has_feature("demo")`). DLC is asked from the platform.
  - `FREE_WITH_UNLOCK` (mobile): free download, one non-consumable product
    (`GameConfig.FULL_UNLOCK_PRODUCT`) unlocks the full game through the `IapBackend`.
- In `NullBackend` and `NullIap` purchases succeed only in debug builds
  (`simulate_purchases`), so a release build without a real store never hands out paid items.

Game code asks `owns(...)` and never calls a store SDK.

## Save

`SaveStore` (JSON):

- every file has an integer `version`; `SaveMigrations.migrate()` upgrades step by step
  (`_v1_to_v2`, `_v2_to_v3`, ...) and fills keys that are missing;
- atomic write: write `save.json.tmp`, parse it back, move the old file to `save.json.bak`,
  rename the temp file over `save.json`;
- recovery: broken main file is moved to `save.json.corrupt` and the backup is used; with
  no usable backup the game starts with defaults; a file from a newer build is kept as
  `save.json.newer` and never overwritten in place;
- `SaveStore.last_status` tells what happened, `Save` turns it into a toast.

To change the format: bump `CURRENT_VERSION`, add one migration step, add
`test/fixtures/saves/vN.json` and a test. Old steps are never edited.

## Settings

`SettingsData` holds the values; `Settings` applies them: master / music / SFX volume (the
UI bus follows SFX), window mode, vsync, UI scale (`content_scale_factor`), language,
reduced motion, screen shake amount, color-safe palette flag and input bindings. Bindings
are stored as `InputEvent` objects in the config file, only for actions the player changed.
`ui_*` actions are not rebindable so menus always work.

## UI

- Base size 1920x1080, stretch mode `canvas_items`, aspect `expand`. 1280x800 (Steam Deck),
  16:10 and ultrawide get more space instead of bars. Layout uses containers and margins,
  never fixed screen positions.
- The smallest font in the theme is 24 px, which is 16 px on a 1280x800 screen. A test
  enforces it.
- `ThemeBuilder` builds the theme in code from `Palette`; `tools/build_theme.cmd` saves it
  to `src/ui/theme/main_theme.tres`, the project default theme. Font: Outfit (OFL).
- Every screen works with keyboard, gamepad, mouse and touch: a first focus is set on
  open, focus states are visible, `UiOverlay` locks the screen below a modal and gives the
  focus back on close. While the player points (`InputHints.pointing`) a focus set by code is
  silent: no ring and no unasked explanation. Any key or pad button brings the ring back.
- `ui_accept` and `ui_cancel` are overridden in `project.godot` to add gamepad A and B.
  Godot's defaults have no gamepad button for them.
- Texts are translation keys from `locale/strings.csv` (en, sk). No literal UI text in code.
- Phones (`Mobile.is_phone()`, `--phone` on a desktop): `PhonePage` draws a page up to 1.4 times
  larger, buttons grow to a finger's size, card tiles are wider, key hints disappear and
  settings that a phone does not have are left out. `SafeArea.keep` stays clear of notches.
- The colony map (`ScenarioSelect`) is one screen: `NestMap` cuts the chambers and shafts out of
  the soil (`nest_section.gdshader`), a `ScenarioTile` is a round picture in a chamber, and
  `ScenarioPlate` tells about the chosen one. On touch the first tap chooses, the second plays.
- `Materials.dress` gives a panel wood, leaf, soil or wax (`material.gdshader`).
- Motion goes through `Juice` presets and respects the reduced motion setting.

## Dev tools

`DevTools` reads arguments after `--` and attaches a tool node from `tools/`:
`--autoplay=smoke` (scripted playtest with screenshots), `--autoplay=campaign` (all scenarios to
the ending), `--autoplay=perf` (only the sandbox with 2000 ants), `--look=name` (fixed moments to
compare two versions, and an uncapped frame bench) and `--bench=N` (performance bench).
The `tools/`, `test/`, `docs/`, `ci/` folders and gdUnit4 are excluded from exports.

## The colony simulation

- `ColonySim` holds every ant in packed arrays (position, heading, caste, cargo, energy,
  the rule it ran last). There is no object per ant.
- `AntLoop` is the hot loop: one flat function that updates a quarter of the ants per tick
  (each ant thinks at 15 Hz), with an inline random generator seeded from `SimRng`. What an
  ant perceives becomes a bit mask (one bit per condition card); which rule that mask
  triggers is looked up in a table that fills itself and is thrown away when the board
  changes. The table holds the whole decision in one number (action, marker, counter), and facts
  that depend only on the place come from `WorldMap.place`. Card ids are literals in that loop; `cards_rule_set_test.gd` pins them to `Cards`.
- Lanes: every ant has a personal offset. Going home it swings to one side, following a
  trail it prefers the other, and the spread grows with the size of the colony. `crowd`
  counts ants per cell; in a full cell ants step aside.
- A rule is four slots: two conditions (both must hold, empty means always), one action,
  one optional trail marker. The first active rule from the top whose conditions hold is
  the one the ant performs. `RuleSet` stores both castes in one `PackedInt32Array` and
  knows which slots a scenario has locked.
- `PheromoneField` keeps three channels interleaved per cell. Evaporation is one global
  multiplier (`scale`), not a pass over the grid; diffusion handles one row of one channel
  per tick. The view uploads the array as one RGB float texture.
- `WorldMap` precomputes the way home as a flow field (distance and angle per cell), once
  for dry ground and once for the flood, so `Go home` costs one array read. The angles point
  at the farthest corner in sight, so ways are straight instead of eight-directional.
- `WorldMap` also knows clay and streams, which ants change: `dig` opens a clay cell after some
  strokes, `build_bridge` lets a bridge grow straight across from the shore. Both repair the way
  home and the "work near here" index around the cell instead of computing the map again.
- Weather is a flood or a frost with a warning phase (`ColonySim.storm`, then `map.flooded` or
  `freezing`). Losses are deaths plus the ants that lie in a bridge (`losses()`).
- `EnemySwarm` owns six kinds (beetle, stag beetle, raider, spider, antlion, rival hill) and a
  coarse grid that ants use to see them. A hill sends raiders until it is destroyed.
- `ScenarioDef` is plain data: map shapes, goals, par values, the cards offered, the locked
  preset and a reference solution (used by the balance test, the hints and the autoplay), the
  leanest known program (`lean`) and one with a second idea (`other`). `RuleLists` builds its
  rules, `RuleLists.program` from words. The chapters live in `CampaignEarly`, `CampaignWood`,
  `CampaignMiddle` and `CampaignLate`.
- The land can carry toadstools (`poison`: endless, spoil stored food), smells that never fade
  (`scents`, written into the field every six ticks), warm ground (`warm`), a winter without a
  break (`chill`), prey (`prey`), spiders that mend (`spiders_heal`) and a goal of holding out
  (`goal_hold`). All of them are 0 or empty unless a scenario asks for them.
- `IdleReason.find` explains ants that stand still while the colony runs: which caste, how many,
  what they sense (`AntSenses`, the readable twin of the bit mask in `AntLoop`) and which rule to
  change: turn it on, swap a condition, or fill a free one. It only reads the sim.
- `RuleTrouble` finds a rule that runs and gets nobody anywhere: ants that go home at home, carry
  food past the nest, follow a trail nobody lays or walk into their death. It names the rule and
  what happens, never the missing card. `ColonySim.deaths_under` counts the dead by rule.
- `RunLog` keeps food and ants of a run in at most a few dozen points for the curve of the result.
- `ColonyDiagnosis` explains a lost run in one translated line. `HintLadder` finds the next
  open step towards the reference solution. Both are plain classes with tests.
- `ColonyCode` packs a program into base 32 with a checksum and treats every text it reads
  as hostile: it returns a checked `RuleSet` or null. `RuleSet.apply_shared` then respects
  locked slots, the cards of the scenario and its castes.

## The game screen

`game.gd` connects the parts. Left: `GameHud` (numbers, map) with the `CardShelf` below the map.
Right: the goal note, the `RulesPanel` board and the speed buttons. Overlays on top. All of it
stands in a `FitBox`, which draws the screen smaller when a big interface size or a long language
would not fit. When the shelf would need more than two rows under the map, `_arrange` lays it
under the whole screen instead, so the map keeps two thirds of the width; `RulesPanel.set_low`
then packs the board and `BoardFoot` hangs over the map as a sign that fades. Until the first
rule can run the clock stands still (`waits_for_rules`): reading costs no time. `HintGuide` puts the help of `HintLadder` on the screen, `ColonyFeedback` turns the
events of the sim into sounds, vibration and music levels. The map stands still while the player
looks at it: only a red nest that falls moves it, one soft swing of at most 5 px in half a second
(`ScreenShake`), with 20 seconds of rest. No event that repeats may use it, or `HitStop`.

- `CardPainter` draws a card or an empty recess, `CardTile` is one of them with input, and
  `CardFlight` is a card in the air: it hangs and swings under the pointer (`hang`) or flies
  from the shelf to its slot (`fly`). With reduced motion cards are simply there.
- Cards at rest and empty slots come out of `FaceAtlas`: each is painted once at the exact pixel
  size and then costs one textured rectangle. Drawing them as polygons in every frame cost more
  than 2000 ants.
- `RulesPanel` owns one `RuleRow` per rule (tiles, meter, "never", arrow) and a
  `RuleSpotlight`, which decides whose ants the map points out and for how long. `AntBuffer`
  writes the rule of every ant into its instance flags and the ant shader compares it with
  one uniform, so lighting the ants of a rule costs nothing per ant on the CPU. The panel makes
  the shelf and fills it, the game puts it under the map. A rule can be dragged by its number.
- A shelf with more cards than two rows hold has two pages and opens the one that fits the
  focused slot.
- `ColonyVoice` decides what the ants have to say, one thing at a time. `IdleWatch` listens for
  standing ants: most of a colony standing without food coming in keeps the note open, a smaller
  group is told once per board, because waiting can be the plan. `TroubleWatch` listens for rules
  that lead nowhere, only after seven seconds of colony time without any progress, or when ants
  die in numbers: half of the allowed losses within twelve seconds, or three quarters of them
  while nothing got done. A program that works, but too slowly, is told by `ColonyForecast`: it
  notes food, kills and losses every three seconds, carries the pace of the last while on to the
  end of the time and says which goal will clearly be missed. `RuleTrouble.behind` then names what
  stands in the way: a rule hidden under an always-rule, a smaller group in one of the old
  troubles, else the numbers and the busiest rule. The counts of told and wrongly told programs
  are in `docs/plan.md`.
- `AntNotice` is what the note says, `AntNote` how it looks, `NotePlace` where it lies: the place
  that hides the fewest ants, never the ones it talks about, and it stays there while it can.
  Rings and signs stand on those ants (`WorldEffects.mark_ants`), and the same rule glows on the
  board with the unmet or doubtful cards marked.
- `CalmFade` moves whatever covers the whole map (storm, frost, dusk) with a limited speed, in real
  seconds, so weather does not blink at 16x. `AmbienceLayer` adds up the wind itself: a time that is
  multiplied by a changing speed makes every flake jump.
- `game.gd` steps a stopped colony by a fifth of a second (`step_once`).
- `BoardHeader` is the head of the board: castes, card count against par, star, share.
- Texts over the map stand on dark signs (`Materials.make_sign`) with outlined letters and drawn
  icons (`HudIcon`), so snow and sand cannot swallow them.
- `ThoughtBubble` shows the number and the action of the rule the picked ant follows.
- `Story` holds who says what: `before` and `after_win` of every scenario, `after_loss` by reason
  and attempt, `chapter_done` for the queen, `ending` and `farewell`. A `StoryLine` is a speaker,
  a key and a face. `Speech` draws it; `StoryNote` is the one over the map that leaves with the
  first card, a click or after twice the time to read it, and only comes to scenarios without a
  star. Nothing waits for anybody who speaks. `RunEnd` records the end of a run and fills the
  board of results.
- After the last scenario of a chapter the way leads to the colony map once (`ColonyProgress.told`):
  the chamber fills with what the chapter brought home (`nest_section.gdshader`, `stores`), the
  next shaft is dug, and the queen's button starts the next scenario.
- `Ending` runs a real colony. The last card becomes the rule of one lone ant.
- `HintLadder.quiet`: on a board that starts empty nothing is explained before the player asks.

- `WorldView` only reads the sim. Ants, bridges, food and rivals are `SwarmMesh` batches
  (`FoeLayer` for the rivals), ground, trails and air (`AmbienceLayer`) are shader quads,
  `NestView` is the nest that grows with the colony. The ant shader gets `far`: from far away
  it draws a few bold shapes, near by legs, antennae and segments. These are two shaders made of
  one file (`ant.gdshaderinc`), because a branch in one shader still costs its whole length on
  many graphics chips; `WorldView` switches the material.
- Instance colors and custom data are half floats in the Compatibility renderer. A tick number is
  exact only up to 2048, so the clock of the glide wraps at `AntBuffer.CLOCK` and the one of
  `MarkSwarm` after 30 seconds.
- `MarkSwarm` draws the small marks (crumb home, crumb picked up, an ant that hatched or died)
  as one batch that is sent when a mark is born and never again. Drawn one by one in script they
  cost 3 of 5 ms at 4x. `WorldEffects` keeps the rare big ones.
- `ColonyMoments` notices what is worth a celebration, `MomentRibbon` says it.
- "Simple effects" (`Juice.simple_effects`) leaves out the air layer, the moving drops of the
  trails, the light in the canopy, snow flakes, two of three layers of nest pellets and the
  rings of picked up crumbs, uploads the scents four times less often and draws the bold ants
  at every zoom. Ant motion between two thinks is interpolated
  in the vertex shader, so `AntBuffer` writes an ant's instance data only when it thought.
  The batches have a fixed `custom_aabb`; without it Godot culls them by the bounds of the
  first frame.
- `GroundPainter` is a `SubViewport` that renders once per map: an expensive soil shader plus
  roots, leaves, stones and grass. The runtime ground shader only adds light, rain and water.
- `MapCamera` is pure math for zoom and pan, `WorldControls` feeds it with mouse, touch, keys
  and gamepad and reports which ant was picked.
- `SimRunner` steps the sim. It uses one task of the
  `WorkerThreadPool`, so drawing and simulating overlap. There is never more than one batch
  and the sim itself stays single threaded, so a run does not depend on the speed or on the
  thread (tested). `game.gd` calls `finish()` before it reads or changes anything: first in
  `_process`, first in `_input`, and before every overlay.
- A batch may hold as many ticks and as much time as the last frames took (`most_ticks`,
  `budget_for`, at most 60 ms). A fixed cap of two frames and 16 ms held a machine that draws 25
  pictures a second at 1.6x although its processor had room. If the computer still cannot keep
  up, the game runs slower instead of dropping frames, and the real speed is shown next to the
  speed buttons. Only the size of a batch follows the machine, never a rule. A machine counts as
  slow when all of its last eight frames were: one long frame alone would buy a long batch and
  with it the next long frame.

The pictures on the colony map are made from the real renderer by `tools\map_pictures.cmd` and
committed (`assets/maps`, one for each scenario). Run it again after changing a map or the ground.
The faces of Magda and the queens are ray-marched by `portrait.gdshader` and saved by
`tools\build_portraits.cmd` (`assets/portraits`).

Sounds: `SfxSynth` renders everything in code. Short sounds are made at boot, long ones and
the ambience loops on a worker thread. `PlaceSounds` renders the air of a place, one loop per
biome, when a scenario of that biome opens for the first time (`Audio.set_place`).
`Audio.set_ambience` fades the loops; `ColonyFeedback` derives
the levels from the number of ants and the share that follows a trail. The same place sets the
layers of the music through `ColonyMood`.

Progress (`ColonyProgress`) is the `colony` section of the save: stars, best card counts,
fewest losses, leaves, the player's program per scenario, hatchery purchases, whether the ending
was shown, how many chapters the queen has spoken about (`told`). Royal jelly is earned stars and leaves minus spending. Platform writes (stats, achievement, the fewest cards leaderboard) go through
`Platform.backend` and are skipped while the build uses Valve's shared test app id
(`GameConfig.may_write_platform`).
