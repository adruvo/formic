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
  focus back on close.
- `ui_accept` and `ui_cancel` are overridden in `project.godot` to add gamepad A and B.
  Godot's defaults have no gamepad button for them.
- Texts are translation keys from `locale/strings.csv` (en, sk). No literal UI text in code.
- Motion goes through `Juice` presets and respects the reduced motion setting.

## Dev tools

`DevTools` reads arguments after `--` and attaches a tool node from `tools/`:
`--autoplay=smoke` (scripted playtest with screenshots), `--autoplay=perf` (only the sandbox
with 2000 ants: frame time and the speed that is really reached) and `--bench=N` (performance bench).
The `tools/`, `test/`, `docs/`, `ci/` folders and gdUnit4 are excluded from exports.

## The colony simulation

- `ColonySim` holds every ant in packed arrays (position, heading, caste, cargo, energy,
  the rule it ran last). There is no object per ant.
- `AntLoop` is the hot loop: one flat function that updates a quarter of the ants per tick
  (each ant thinks at 15 Hz), with an inline random generator seeded from `SimRng`. What an
  ant perceives becomes a bit mask (one bit per condition card); which rule that mask
  triggers is looked up in a table that fills itself and is thrown away when the board
  changes. Card ids are literals in that loop; `cards_rule_set_test.gd` pins them to `Cards`.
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
- `EnemySwarm` owns beetles and raiders and a coarse grid that ants use to see enemies.
- `ScenarioDef` is plain data: map shapes, goals, par values, the cards offered, the locked
  preset and a reference solution (used by the balance test, the hints and the autoplay).
  `RuleLists` builds its rules.
- `ColonyDiagnosis` explains a lost run in one translated line. `HintLadder` finds the next
  open step towards the reference solution. Both are plain classes with tests.
- `ColonyCode` packs a program into base 32 with a checksum and treats every text it reads
  as hostile: it returns a checked `RuleSet` or null. `RuleSet.apply_shared` then respects
  locked slots, the cards of the scenario and its castes.

## The game screen

`game.gd` connects the parts: `GameHud` (numbers, map, text line, speed buttons) on the left,
`RulesPanel` on the right, overlays on top. `HintGuide` puts the help of `HintLadder` on the
screen, `ColonyFeedback` turns the events of the sim into sounds, shakes and music levels.

- `RulesPanel` owns one `RuleRow` per rule (tiles, meter, "never", arrow) and a
  `RuleSpotlight`, which decides whose ants the map points out and for how long. `AntBuffer`
  writes the rule of every ant into its instance flags and the ant shader compares it with
  one uniform, so lighting the ants of a rule costs nothing per ant on the CPU.

- `WorldView` only reads the sim: ants, enemies and food are three `MultiMesh` batches, the
  ground and the trails are two shader quads. Ant motion between two thinks is interpolated
  in the vertex shader, so `AntBuffer` writes an ant's instance data only when it thought.
  The batches have a fixed `custom_aabb`; without it Godot culls them by the bounds of the
  first frame.
- `GroundPainter` is a `SubViewport` that renders once per map: an expensive soil shader plus
  roots, leaves, stones and grass. The runtime ground shader only adds light, rain and water.
- `MapCamera` is pure math for zoom and pan, `WorldControls` feeds it with mouse, touch, keys
  and gamepad and reports which ant was picked.
- `SimRunner` steps the sim. From three steps per frame on it uses one task of the
  `WorkerThreadPool`, so drawing and simulating overlap. There is never more than one batch
  and the sim itself stays single threaded, so a run does not depend on the speed or on the
  thread (tested). `game.gd` calls `finish()` before it reads or changes anything: first in
  `_process`, first in `_input`, and before every overlay.
- A batch stops after 16 ms. If the computer cannot keep up, the game runs slower instead of
  dropping frames, and the real speed is shown next to the speed buttons.

The pictures on the colony map are made from the real renderer by `tools\map_pictures.cmd` and
committed (`assets/maps`). Run it again after changing a map or the ground.

Sounds: `SfxSynth` renders everything in code. Short sounds are made at boot, long ones and
the ambience loops on a worker thread. `Audio.set_ambience` fades the loops; `ColonyFeedback` derives
the levels from the number of ants and the share that follows a trail. The same place sets the
layers of the music through `ColonyMood`.

Progress (`ColonyProgress`) is the `colony` section of the save: stars, best card counts,
the player's program per scenario, hatchery purchases. Royal jelly is earned stars minus
spending. Platform writes (stats, achievement, the fewest cards leaderboard) go through
`Platform.backend` and are skipped while the build uses Valve's shared test app id
(`GameConfig.may_write_platform`).
