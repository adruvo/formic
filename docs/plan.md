# Plan and state

## Done

0.1.0, the first playable:

- Simulation core in `src/sim` with unit tests, determinism test and a headless balance test.
- 24 cards, 2 castes, sandbox, hatchery, colony map, demo end screen, English and Slovak.
- Card board with drag and drop, click and click, keyboard and gamepad.

0.2.0, the second round:

- 13 scenarios instead of 8, one new idea each, partly filled boards until the final exam.
- Hints that climb from words to the slot to the card; a lost run is explained in one line.
- Crowds with lanes, two-way traffic and jostling; bigger ants, crumbs and nest activity.
- Painted ground in six palettes, zoom and pan with mouse, touch, keys and gamepad.
- The sim runs on a worker thread at high speed; the real speed is shown when it is lower.
- Colony codes with a share dialog.
- Layered synthesized sounds with three ambience loops.
- Adaptive music rendered in code: a menu theme and a colony theme with five layers
  (`docs/music.md`).

0.2.1, the first look round (no new content). The first 20 minutes were played and
photographed as a newcomer with pointer and finger, in both languages and sizes; then:

- A small board with named columns, "always" and "never", ant counts per rule, and a light on
  the ants of a rule. Before, a wrong card said nothing until the time ran out.
- The loss dialog stands beside the board and names the next step; a win names the next goal.
- A click lifts a card instead of deleting it.
- Painted pictures on the colony map, clearer tutorial lines, a Slovak pass.
- The Long Haul cannot be won any more by removing the trail condition on most seeds, hunger
  comes a little earlier. Restless Meadow asks for 380 instead of 390. Beetle Road no longer
  offers the card that only the next scenario explains.

0.5.0, depth and look:

- 28 scenarios in seven chapters instead of 13. From Empty Board on every board starts empty.
  New cards: Far out, Scout, Hurt, Barrier, Dig, Bridge. New on the map: clay, streams, living
  bridges, frost, stag beetles, spiders, antlions and rival nests. An ending.
- Goals to come back for: a leaf for careful wins, own bests on the result, a known lean program.
- Ants with contrast, shadow, cargo, legs and antennae at every zoom; six drawn rivals; a nest
  that grows; air and small life per biome; trails without the neon wash.
- Cards as objects, a shelf under the map, rules that can be dragged by their number, a bubble
  that says which rule an ant follows, help on empty boards only when asked for.
- Colony map in pages, menu, results, settings, credits, ending; phone layout; simple effects.

0.6.0, ideas and a warmer world:

- Every scenario from the second chapter on needs its own idea. New rules of the land:
  toadstools, smells that never fade, warm compost, a winter without end, prey, spiders that
  mend, a goal of holding out. Tests carry the first program and every earlier solution to every
  later scenario and play a second idea where there is one.
- Ants whose body carries the shape from afar; raiders black with embers; own icon and first
  screen, the engine's logo is nowhere.
- Two thirds of the width for the map, the interface in wood, leaf, soil and wax, the colony map
  as a cut through the growing nest on one screen, a phone layout with a card drawer.
- Moments: first food, first road, a grown colony, a slain rival, a falling nest, the win.
- 2000 ants at 4x in less than half of the time; simple effects that count.
- An Android debug build here and in CI (`docs/mobile.md`).

Old saves load: stars, programs and purchases stay, scenarios won before stay open.

## Scenario check (0.6.0, 12 seeds)

Known program: time, cards, lost ants (with ants in bridges) and wins out of 12, once from the
start and once laid seven seconds late. Lean: the smallest known program. Second idea: wins of
the differently built program, laid late. Plain: wins of the program of the first hour. All
starting boards lose.

| Scenario | Known program | Par | Cards | Lean | Lost | Wins of 12 | Second idea | Plain |
|----------|---------------|-----|-------|------|------|------------|-------------|-------|
| First Crumbs | 27 to 41 s | 60 s | 9 | - | 0 | 12, late 12 | - | 12 of 12 |
| Homeward | 63 to 78 s | 80 s | 9 | - | 0 | 12, late 12 | - | 12 of 12 |
| The Highway | 136 to 181 s | 170 s | 12 | - | 0 | 12, late 12 | - | 12 of 12 |
| Follow Your Nose | 132 to 161 s | 160 s | 12 | 11 | 0 | 12, late 12 | - | 12 of 12 |
| Order Matters | 115 to 133 s | 135 s | 12 | 11 | 0 | 12, late 12 | - | 12 of 12 |
| Toadstools | 66 to 81 s | 80 s | 15 | 14 | 0 | 12, late 12 | - | 0 of 12 |
| Two Trails | 101 to 126 s | 105 s | 12 | - | 0 | 12, late 12 | - | 0 of 12 |
| Empty Board | 100 to 114 s | 110 s | 10 | - | 0 | 12, late 12 | - | 0 of 12 |
| Eight Cards | 182 to 233 s | 215 s | 8 | 6 | 0 | 12, late 12 | - | 0 of 12 |
| Breadcrumbs | 117 to 187 s | 130 s | 10 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Beetle Road | 139 to 209 s | 215 s | 25 | 14 | 3 to 6 | 12, late 12 | 11 of 12 | 2 of 12 |
| Alarm! | 115 to 180 s | 130 s | 22 | - | 4 to 10 | 12, late 12 | 12 of 12 | 0 of 12 |
| Stag Party | 137 to 139 s | 140 s | 17 | - | 0 to 3 | 10, late 10 | 10 of 12 | 0 of 12 |
| The Web | 146 to 201 s | 170 s | 17 | - | 9 to 15 | 10, late 12 | 11 of 12 | 1 of 12 |
| The Long Haul | 146 to 197 s | 160 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Sand Traps | 142 to 207 s | 170 s | 14 | - | 0 to 8 | 12, late 12 | - | 0 of 12 |
| Short Leash | 146 to 160 s | 150 s | 11 | - | 0 to 1 | 11, late 12 | 12 of 12 | 3 of 12 |
| A Few Brave Ants | 122 to 224 s | 160 s | 13 | - | 4 to 12 | 12, late 12 | 12 of 12 | 2 of 12 |
| Behind the Wall | 117 to 139 s | 135 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Living Bridge | 152 to 265 s | 205 s | 15 | - | 10 to 14 | 11, late 12 | 12 of 12 | 0 of 12 |
| Storm Season | 167 to 194 s | 205 s | 14 | - | 0 | 12, late 12 | - | 0 of 12 |
| Water and Clay | 152 to 263 s | 220 s | 15 | - | 5 to 23 | 12, late 12 | 12 of 12 | 0 of 12 |
| First Frost | 200 to 315 s | 260 s | 15 | - | 0 to 1 | 12, late 12 | 11 of 12 | 0 of 12 |
| Winter Larder | 240 s | 240 s | 12 | - | 1 to 7 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Red Nest | 130 to 214 s | 195 s | 20 | - | 7 to 18 | 11, late 12 | 11 of 12 | 0 of 12 |
| Siege | 168 to 265 s | 180 s | 17 | - | 6 to 19 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Long Night | 151 to 206 s | 170 s | 21 | 17 | 3 to 9 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Red Queen | 275 to 458 s | 360 s | 20 | - | 43 to 70 | 12, late 12 | 12 of 12 | 0 of 12 |

`test/unit/balance_cross_test.gd` holds these lines: the plain program wins at most 3 of 12
seeds, and no known program of an earlier scenario wins two of three seeds anywhere later. One
won run of every scenario takes about 77 minutes of colony time at 1x.

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

2000 ants in the sandbox, 1920x1080, editor build, vsync off (`tools\look.cmd 1920x1080 bench`).
Two runs of each version in turns on a quiet machine.

| What | 0.5.0 mean / p95 | 0.6.0 mean / p95 |
|------|------------------|------------------|
| Whole map, 1x | 2.6 to 3.1 / 3.8 to 4.5 ms | 1.3 / 1.7 to 1.8 ms |
| Zoomed in, 1x | 2.8 to 3.3 / 4.3 to 5.2 ms | 1.4 to 2.1 / 2.0 to 2.9 ms |
| Whole map, 1x, simple effects | 3.3 to 3.4 / 4.7 ms | 1.2 to 1.3 / 1.6 to 1.8 ms |
| Zoomed in, 1x, simple effects | 3.0 to 3.7 / 4.4 to 5.1 ms | 1.3 / 1.8 ms |
| Whole map, 4x | 6.0 to 6.7 / 7.5 to 8.4 ms | 1.4 / 1.9 to 2.0 ms |
| Simulation tick, headless | 1.2 ms | 1.2 ms |

With other programs running the same bench gave 3.7 ms at 4x (0.5.0: 9.4 ms). The gain comes from
the frame no longer waiting for the simulation: it always runs on a worker thread, ants are sent
to the graphics card once per tick, scents every second tick, and small marks are one draw call.
"Simple effects" saves up to 40 percent zoomed in, where the graphics card has work, and nothing
that can be told from noise on the whole map. It was not measured on a weak graphics chip.

## Known weak spots

1. Nobody who does not know the game has played it. That a scenario needs its own idea is proved
   against known programs only; people will find programs that no test knows.
2. Never run on a real phone. The debug APK starts in an Android 16 emulator and First Crumbs was
   won there by touch, but it was slow: 4x reached 1.6x and the first load took over 15 seconds.
   Speed, heat and vibration on a device are unknown.
3. The time star of Winter Larder comes with every win, because the goal is to hold out.
4. The known programs of Stag Party, The Web and Short Leash lose on one or two seeds of twelve:
   luck still has a say where rivals are strong. The first-hour program still wins Short Leash
   on three seeds of twelve.
5. With all cards on the shelf (sandbox, The Red Queen) the map is not wider than in 0.5.0.
6. Sounds and music were checked for level and clipping, never in a mix by a trained ear.
7. A full sandbox reaches about 15x instead of 16x.

## Next

1. Playtest with people who have not seen it: where do they ask for hints, where do they stop?
2. A run of the Android debug build on real phones, then iOS as in the template.
3. Friends' card counts on the result screen, a shared code for the daily colony.
4. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
