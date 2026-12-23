# Conventions for agents working in this repository

The game is Formic: Rule the Colony (ant colony programmed with rule cards). Design in
`docs/gdd.md`, state and next steps in `docs/plan.md`.

Godot 4.7.2 standard build (not .NET). GDScript only. Read `docs/architecture.md` first.

## Hard rules

- Static typing everywhere. `untyped_declaration`, `unsafe_property_access`,
  `unsafe_method_access`, `unsafe_cast` and `unsafe_call_argument` are errors in
  `project.godot`. Do not lower them; fix the code (typed locals, `is` checks before use).
- Game rules live only in `src/sim/` as `RefCounted` classes: no `Node`, no autoloads, no
  `Input`, no `Time`, no global `randi()` / `randf()`. Randomness through `SimRng`, time
  through `step()`.
- Autoloads never contain game rules. Put logic in a plain class and test it.
- No store or platform SDK calls outside `src/platform/` and `src/store/`. Game code asks
  `Platform.entitlements` / `Platform.iap` / `Platform.backend`.
- No paid random rewards. No `ISteamMicroTxn` (needs an own server).
- UI text is a translation key from `locale/strings.csv` with both `en` and `sk` filled.
- Every screen must work with keyboard, gamepad, mouse and touch: set a first focus, keep
  focus states visible, open modals with `UiOverlay.open` and close with `UiOverlay.close`.
- Never use the em dash or en dash characters anywhere. Plain hyphen only.
- Commits: short imperative subject, no AI attribution, no Co-Authored-By lines.
- Never chain tests and `git push` in one command. Run, read the result, then push.
- Documents go in `docs/`. Update them in the same change as the code.
- No secrets, keys, personal e-mail addresses or local user paths in the repository.
  Only assets whose license allows redistribution, with the license file next to them.

## Commands (Windows, from the repository root)

```
tools\lint.cmd                       gdformat --check, gdlint, compile all scripts
tools\lint.cmd --fix                 reformat first
tools\run_tests.cmd --headless       all tests, exit 0 = green (this is what CI runs)
tools\run_tests.cmd --headless res://test/unit/save_store_test.gd
tools\coverage_report.cmd            every non-view class must be named in a test
tools\autoplay.cmd [WxH]             scripted playtest, screenshots in out\autoplay
tools\screenshots.cmd                the same at 1920x1080, 1280x800 and 2560x1080
tools\autoplay.cmd WxH campaign      plays all 28 scenarios to the ending (8 minutes)
tools\look.cmd [WxH] [name]          fixed moments, frame sequences (motion), frame bench
tools\newcomer.cmd [WxH] [en|sk|en-touch|sk-touch]   first minutes with a pointer or finger
tools\sim_probe.cmd [id|bench|search]   bot plays the scenarios, times 2000 ants, tries every
                                     single change of a board
tools\map_pictures.cmd               pictures of the colony map, after a map changed
tools\music_export.cmd [theme]       WAV files, spectrograms and numbers in out\music
tools\build_theme.cmd                regenerate src\ui\theme\main_theme.tres
tools\export.cmd [demo]              release builds in build\
tools\android.cmd debug|run|log      debug APK, see docs\mobile.md
tools\build_icon.cmd                 redraw assets\icon (never show the engine's logo)
tools\fetch_godotsteam.cmd           download the GodotSteam binaries (once per clone)
tools\steam_check.cmd                check the Steam adapter against the running Steam client
```

`GODOT_BIN` overrides the Godot executable. Lint needs `pip install "gdtoolkit==4.5.0"`.

## Workflow

1. Make the change with tests. New class outside the view folders: add a unit test that
   names it, or `tools\coverage_report.cmd` fails.
2. `tools\lint.cmd`, then `tools\run_tests.cmd --headless`.
3. Anything visible changed: run `tools\autoplay.cmd` and look at the PNG files yourself.
   The UI must look deliberate at 1920x1080 and at 1280x800.
4. After adding a script with `class_name`, the class cache must be refreshed
   (`godot --headless --path . --import`); the tool scripts do it for you.

## Gotchas found while building the template

- Godot's default `ui_accept` / `ui_cancel` have no gamepad button. They are overridden in
  `project.godot`; keep the override.
- `Control.set_anchors_preset` on a node that is not laid out yet gives a zero sized
  control. Use `set_anchors_and_offsets_preset`.
- Do not tween the position of a container child: the container sets it. Slide a node
  that is placed by anchors (see `Juice.slide_in`).
- A `SceneTree` script run with `-s` cannot use autoload names in `_init`. Tools that need
  autoloads work in `_process`.
- Folders `out/`, `build/` and `reports/` hold a `.gdignore` so Godot does not import
  screenshots and builds. Keep those files.
- gdUnit4 `scene_runner` scenes must not call `SceneRouter.go_to`: it would replace the
  test runner's scene. Scene changes are covered by the autoplay smoke run.
- Typed parameters reject freed objects at the call site. Hold possibly freed nodes in a
  `Variant` and check `is_instance_valid` first (see `ObjectPool.acquire`).
- Music: read `docs/music.md`. Own compositions only. `src/music/` is shared between games:
  keep game names out of it and raise `MusicCache.VERSION` when the sound of a voice changes.
- A constant dictionary or array of packed arrays comes out broken in 4.7.2. Use one flat
  packed array or a function with `match` (see `MusicVoices`).
- gdtoolkit 4.5.0 parses everything used here, including typed dictionaries. If a newer
  syntax breaks `gdformat`, avoid the syntax.

## Steam

- Read `docs/steam-integration.md` before touching `src/platform/steam_*.gd`.
- The binaries in `addons/godotsteam/win64` and `linux64` are fetched, never committed.
- Tools run with `NO_STEAM=1`. Only `tools\steam_check.cmd` uses the real Steam client; run
  it after every change to `SteamBackend` or `SteamLobby` and keep `FakeSteam` equal to the
  real signatures. It must not print or store the Steam id or the player's name.
- Steam answers arrive in `tick()`. `FakeSteam` does the same; tests pump with `tick()`.

## Mobile

- `AudioStreamWAV.loop_end` is the last frame, not the length: `total` crashes on Android.
- Never open the pause menu directly in an application notification, use `call_deferred`.

## Changing shared pieces

- Save format: bump `SaveMigrations.CURRENT_VERSION`, add one step, one fixture, one test.
  Never edit an old step.
- Theme: edit `Palette` / `ThemeBuilder`, run `tools\build_theme.cmd`, commit the `.tres`.
- New setting: field in `SettingsData` (default, read, write, reset), setter and apply in
  `Settings`, a row in `settings_screen.gd`, keys in the CSV, tests for all three.
- New platform feature: add it to `PlatformBackend` with a local `NullBackend` version and
  tests first, then to `SteamBackend` and `FakeSteam`, then document it in `docs/release.md`.

## Game specific

- Card ids are literals in `AntLoop.run` for speed. A new card needs: the const
  in `Cards`, the branch in the loop, art in `CardArt`, `CARD_X` and `CARD_X_TIP` in the CSV,
  and the id check in `test/unit/cards_rule_set_test.gd`.
- A new scenario needs an idea of its own: no program that won an earlier one may win it
  (`balance_cross_test.gd`, laid late too: `balance_late_start_test.gd`), and on an open board better a second idea in `other`.
- It also needs a reference `solution`, `par_losses`, a picture
  (`tools\map_pictures.cmd`) and a line in `balance_test.gd` or `balance_late_test.gd`.
  They demand that the starting board loses and the solution wins on three seeds (`lean` too).
  Tune with `tools\sim_probe.cmd`.
- The sim hot loop must stay free of allocations and method calls per ant. Measure with
  `tools\sim_probe.cmd bench` before and after touching it (about 1.1 ms per tick for 2000
  ants on the development machine).
- Never draw what comes by the dozen with `draw_*` calls in script, use a batch (`MarkSwarm`).
  Half floats: see `AntBuffer.CLOCK` before putting a growing number into custom data.
- The sim may run on a worker thread (`SimRunner`). Call `_runner.finish()` before any new
  code in `game.gd` reads or changes the sim, its rules or its map.
- A new reason to lose needs a line in `ColonyDiagnosis` (`DIAG_*` keys) and a test.
- A new sound goes through `SfxSynth._stream` (fixed peak) and into the clipping test.
- Game keys (run/stop, speed, restart, caste) are read in `game.gd` `_input`, before the
  focused control, because Space and Tab belong to the GUI otherwise.
- Never write stats, achievements or scores while `GameConfig.STEAM_APP_ID` is 480.
