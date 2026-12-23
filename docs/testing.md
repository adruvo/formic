# Testing

Four layers, from fast to slow. All of them are run by CI except the Windows screenshots.

| Layer | Command | What it proves |
| --- | --- | --- |
| Lint and type check | `tools\lint.cmd` | Format, style, every script compiles with unsafe code as errors |
| Unit and integration tests | `tools\run_tests.cmd --headless` | Rules, save, settings, platform, store, UI navigation |
| Coverage report | `tools\coverage_report.cmd` | Every non-view class is named in a test |
| Visual playtest | `tools\autoplay.cmd` | The real game walks menu -> settings -> game -> pause -> quit; screenshots |

## Lint and type check

```
pip install "gdtoolkit==4.5.0"
tools\lint.cmd            check
tools\lint.cmd --fix      run gdformat in place first
```

Three steps: `gdformat --check src test tools`, `gdlint src test tools` (rules in
`.gdlintrc`, line length 100), then `tools/check_scripts.gd` loads every script in `src/`,
`test/` and `tools/` and fails if one does not compile.

The type check is strict because `project.godot` turns these GDScript warnings into errors
(addons are excluded through `directory_rules`): `untyped_declaration`,
`unsafe_property_access`, `unsafe_method_access`, `unsafe_cast`, `unsafe_call_argument`.
In practice: declare every type, and narrow a `Variant` before using it:

```gdscript
var raw: Variant = data.get("score", 0)
if raw is int:
	var score: int = raw
```

gdtoolkit 4.5.0 parses all syntax used in the project on Godot 4.7.2, including typed
dictionaries. If a newer syntax ever breaks `gdformat`, do not use that syntax.

## Tests (gdUnit4 6.2.3)

```
tools\run_tests.cmd --headless                              all tests, no window (CI mode)
tools\run_tests.cmd                                         all tests in a real window
tools\run_tests.cmd --headless res://test/unit              one folder
tools\run_tests.cmd --headless res://test/unit/sim_rng_test.gd
```

Exit code 0 means all passed, 100 means failures. HTML and XML reports go to `reports/`.

What the script runs, verified on Windows with Godot 4.7.2:

```
godot --headless --path . --import
godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 ^
    res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://test -c --ignoreHeadlessMode
```

Facts found while setting this up:

- The stock `addons\gdUnit4\runtest.cmd -a res://test -c` (with `GODOT_BIN` set) works and
  opens a window. It cannot run headless because it passes its arguments to the test tool,
  not to the engine.
- Headless without `--ignoreHeadlessMode` aborts with exit code 103 ("Headless mode is not
  supported"). With the flag, all tests here pass headless, including the scene runner
  tests: they send key and gamepad events through `Input.parse_input_event`, which works
  without a display. Tests that need real mouse positions or rendering would not; put such
  checks in the autoplay run instead.
- `--remote-debug tcp://127.0.0.1:0` only stops Godot from opening its interactive
  debugger on a script error. The two "remote port" error lines it prints are expected.
- The import step must run first so new `class_name` scripts and the translations exist.
- A failing test that leaves the tree paused can keep a windowed run from exiting. The
  suites unpause in `after_test`; keep that when adding pause related tests.

### Layout

```
test/unit/           one suite per class or small group of classes
test/integration/    scene runner suites: menu navigation, game flow
test/fixtures/       saves/v1.json ... one file per save version, broken files, FakeSteam
```

### Rules for tests

- Tests are statically typed like the rest of the code.
- Never touch the real user files: suites that use `Settings` or `Save` call
  `Settings.use_path(...)` / `Save.use_path(...)` with a path from `create_temp_dir`.
- Scene runner suites set `Settings.set_reduced_motion(true)` so tweens do not add timing.
- A scene under test must not change scenes (`SceneRouter.go_to` would replace the test
  runner). Scene changes are covered by the autoplay run.
- Game scenes pause when the window loses focus. Suites that load them set
  `DevTools.force_automated = true`.
- Save format: every version has a fixture and a test that loads it
  (`test_every_version_has_a_fixture` fails when one is missing).
- Platform code is tested against `NullBackend` and, for the Steam adapter, against
  `test/fixtures/fake_steam.gd`, which mirrors the GodotSteam method and signal names.
  Test runs set `NO_STEAM=1` and never use a real Steam account. The real client is
  checked by hand with `tools\steam_check.cmd` (see `docs/steam-integration.md`).

## Coverage report

GDScript has no working line coverage tool, so the template uses a simple rule:

```
tools\coverage_report.cmd
```

lists every script in `src/` and whether any test file names its class (or autoload). The
command fails when a class outside the view folders (`src/game`, `src/ui/main_menu`,
`settings`, `pause`, `dialogs`, `widgets`) is not named. It must stay at 100 percent. It is
a floor, not a proof: it shows that a test exists, not that the test is good.

## Visual playtest

```
tools\autoplay.cmd                 1920x1080, screenshots in out\autoplay
tools\autoplay.cmd 1280x800        Steam Deck size
tools\screenshots.cmd              1920x1080, 1280x800, 2560x1080 into out\screens\<size>
```

`tools/autoplay.gd` is attached when the game starts with `-- --autoplay=smoke`. It sends
real key and gamepad events, checks the expected screen after each step and saves a PNG
with `get_viewport().get_texture().get_image()` after `RenderingServer.frame_post_draw`.
It needs a real window (not `--headless`). It uses its own settings and save files. Exit
code 0 and the line `AUTOPLAY OK` mean every step saw the screen it expected.

The screenshots are for looking at. After any visible change open them and check: nothing
clipped or overlapping at 1280x800, focus ring visible, text readable, hints match the
device. `out/` is ignored by git and by Godot (`out/.gdignore`).

`tools\newcomer.cmd [WxH] [en|sk|en-touch|sk-touch]` plays the first minutes like somebody who
has never seen the game, with a pointer or a synthetic finger only: menu, first card, a wrong
guess, the loss, the fix, two more scenarios, the sandbox with 2000 ants. It drags every card
and prints the time until the first one lies on the board. 22 screenshots in `out\newcomer`.
Both walks share `tools/playtest.gd`.

`tools\autoplay.cmd WxH campaign` starts from an empty profile, lays the known program of every
scenario on its board card by card, plays all 28 at 16x to a win and ends in the ending.

The walks open a window of exactly the asked size (`--size=WxH`), also where the desktop bar
would leave less room.

`tools\look.cmd [WxH] [name]` steps colonies to fixed ticks and photographs them, so two versions
can be compared at the same moment; `motion` saves frame sequences, `bench` measures 2000 ants
without vsync (mean and p95, and sim, draw and graphics card separately), `bench_near` only the
zoomed view, `weak` draws only 25, 12 and then 6 pictures a second and prints how much of 4x is
left, `moments` saves frame
sequences of the first food, a grown colony, a slain rival, a red nest that falls, a win and the
last win. `story` shows who speaks before and after a scenario, `chapter` the map after a chapter,
`ending` the scene at the end. `wrong` shows what a colony says about rules that lead nowhere, `calm` films the map at
4x and 16x and prints how much its brightness jumps. `bench` also measures 16x, uncapped and at
60 pictures a second. Set `FORMIC_OUT` to a folder to keep the pictures of all walks somewhere else than `out`.

To cover a new screen add steps to `_smoke()` or a new scenario function.

## Balance and performance

`balance_test.gd` (chapters 1 to 3) and `balance_late_test.gd` (4 to 7) are the headless balance
check: a bot plays all 28 scenarios on three fixed seeds (`ColonyBatch`, one colony per thread), once with the starting board (must lose) and once with the reference
solution (must win inside the time limit, on average inside 1.5 par times). The lean programs
that the result screen promises are played too.

`balance_cross_test.gd` guards the ideas: it carries the program of the first hour and the known
solution of every earlier scenario to every later one, on three seeds, and fails when one of them
wins two. From Toadstools on the program of the first hour has to lose all of twelve seeds. The
known program has to win every seed, and so has the second program (`ScenarioDef.other`), which
every open board needs: twelve seeds where ants can die, three where nothing can go wrong. The
star of Winter Larder must miss the known program and reward the second one. It is the slowest suite, several minutes; while tuning run only
`tools\sim_probe.cmd <id>` and this suite at the end.

`balance_late_start_test.gd` lays the cards 0.7 to 2.5 seconds after the start, while the ants
already stand around: known program and second idea win all of twelve seeds, the program of the
first hour none.

The search answers two questions for each scenario: does one lucky card win it, and is the
reference solution the only program that works.

```
tools\sim_probe.cmd            every scenario, start and solved, three seeds, then the bench
tools\sim_probe.cmd storm      one scenario while tuning
tools\sim_probe.cmd search     every single change of every board, which ones win (minutes)
tools\sim_probe.cmd bench      2000 ants, time per simulation tick
```

The autoplay run fills the sandbox with 2000 ants and prints `AUTOPLAY PERF` with the
average and worst frame time at 1x. Numbers measured on the development machine are kept in
`docs/plan.md`. `tools\bench.cmd` is still the template's pooled sprite bench.

## Music

`test/unit/music_engine_test.gd` and `music_book_test.gd` render the music and measure it;
`tools\music_export.cmd` writes it to `out\music` to listen to and look at. See
`docs/music.md`, also for what these checks cannot tell.

## CI

`.github/workflows/ci.yml` on every push to `main` and every pull request (Ubuntu,
`chickensoft-games/setup-godot@v2`, Godot 4.7.2 without .NET, export templates included):

1. `gdformat --check`, `gdlint`
2. import, type check, all tests but the cross play headless, coverage report
3. export Windows and Linux (full and demo), start the Linux build headless for 120 frames
4. upload test reports and builds as artifacts

The cross play (`balance_cross_test.gd`, `balance_late_start_test.gd`)
has two jobs of its own: it plays thousands of colonies
and takes most of the time on the four cores of a runner. A failure there blocks like any other.

`.github/workflows/mobile.yml` builds the Android debug APK, see `docs/mobile.md`.

A third job runs the autoplay smoke under `xvfb` at 1280x800 and uploads the screenshots.
It uses software rendering and is marked `continue-on-error`: it informs, it does not block.
