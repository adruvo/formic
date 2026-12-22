# Formic: Rule the Colony

An ant colony automation game. You never steer an ant. You give each caste a short list of
rule cards (WHEN conditions THEN action, first match from the top wins) and watch a few
hundred ants turn those cards into highways, patrols and storm drills.

Godot 4.7.2 (standard build), GDScript only, statically typed. Built from the shared
Godot game template; all art, sound and animation are made in code.

## What is in it

- **28 scenarios in seven chapters**, from one missing card to boards that start empty, with a
  final challenge and an ending. Three stars each (goal, time, few cards) and a leaf for a win
  that costs next to no ants.
- **30 rule cards**: 16 conditions, 11 actions, 3 trail markers. Two castes: workers and
  soldiers, each with six rules.
- **Cards as objects**: drag a card from the shelf into a slot or a whole rule by its number,
  click and click, or use keyboard, gamepad or touch. The rule an ant is running lights up on
  the board and stands in a bubble above the ant.
- **Simulation**: 96 x 60 grid, three pheromone channels that evaporate and spread, food, rocks,
  clay to dig, streams to bridge, hunger, floods, frost and six kinds of rivals.
  Deterministic from a seed, 60 ticks a second, pause / 1x / 4x / 16x.
- **A land with rules of its own**: toadstools that spoil the larder, trails of strangers, warm
  compost in the frost, spiders that mend. From the second chapter on no earlier
  solution is good enough: tests carry each of them to every later scenario.
- **Hints when asked**, and one concrete line that says why a colony failed.
- **Colony codes**: copy a program as a short text, paste one from a friend.
- **Sandbox** with up to 2000 ants, bought in the hatchery with royal jelly. Ant colors too.
- **Demo build** (feature tag `demo`): the first two chapters.
- English and Slovak, desktop and phone layout, an Android debug build (`docs/mobile.md`).

## Layout

- `src/sim/`: the rules. `ColonySim` (ants in packed arrays), `PheromoneField`, `WorldMap`,
  `EnemySwarm`, `RuleSet`, `ScenarioScore`.
- `src/data/`: `Cards`, `ScenarioDef`, `Scenarios`, `ColonyProgress` (save), `GameSession`.
- `src/game/`: the game screen. `WorldView` (MultiMesh and shaders), `RulesPanel`,
  `CardTile`, `HintHand`, `ResultOverlay`.
- `src/ui/`: menu, colony map with the hatchery, ending, demo end, settings, credits, pause.
- `assets/shaders/`: ground, pheromone trails, ants (leg animation in the shader), rivals, nest, air, food.

## Requirements

- Godot 4.7.2 standard build. The scripts look in
  `%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64\`; set `GODOT_BIN` to the console
  executable if it is elsewhere.
- Python 3.9+ and `pip install "gdtoolkit==4.5.0"` for lint.
- Godot 4.7.2 export templates for Windows and Linux to export.

## Commands

```
tools\lint.cmd                    format check, lint, type check
tools\run_tests.cmd --headless    all tests (exit code 0 = green)
tools\coverage_report.cmd         every non-view class has a test
tools\autoplay.cmd                scripted playtest, screenshots in out\autoplay
tools\autoplay.cmd 1280x800       the same at Steam Deck size
tools\sim_probe.cmd               bot plays every scenario, then times 2000 ants
tools\export.cmd                  Windows + Linux builds in build\
tools\export.cmd demo             demo builds (feature tag "demo")
tools\android.cmd debug           debug APK for phones
```

Run the game: open the project in Godot and press F5, or
`godot --path .` from the repository root.

## Documentation

- [docs/gdd.md](docs/gdd.md): the game design
- [docs/plan.md](docs/plan.md): what is done, what is next, measured numbers
- [docs/architecture.md](docs/architecture.md): layers, rules, how the pieces connect
- [docs/testing.md](docs/testing.md): tests, lint, visual playtest, bench, CI
- [docs/release.md](docs/release.md): Steam demo and DLC, SteamPipe, leaderboards, item
  store, Google Play unlock, what needs the owner's accounts
- [CLAUDE.md](CLAUDE.md): conventions for coding agents

## Third party

- [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3, MIT, in `addons/gdUnit4`
- [Outfit](https://github.com/Outfitio/Outfit-Fonts) font, SIL Open Font License 1.1,
  license in `assets/fonts/OFL.txt`
- [Grandstander](https://github.com/Etcetera-Type-Co/Grandstander) font, SIL Open Font
  License 1.1, license in `assets/fonts/OFL-Grandstander.txt`
- [GodotSteam](https://godotsteam.com) GDExtension, MIT, fetched by
  `tools\fetch_godotsteam.cmd`, not stored in git

## License

All rights reserved. See [LICENSE](LICENSE).
