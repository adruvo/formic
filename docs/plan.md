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

Old saves load: stars, programs and purchases stay, scenarios won before stay open.

## Scenario check (0.5.0, seeds 5, 9, 23)

Known program: time, cards and lost ants (with ants in bridges). Lean: the smallest known program.
Plain: how often the forager and guards of the first hour win. All starting boards lose.

| Scenario | Known program | Par | Cards | Lean | Lost | Plain wins |
|----------|---------------|-----|-------|------|------|------------|
| First Crumbs | 29 to 33 s | 60 s | 9 | - | 0 | 3 of 3 |
| Homeward | 62 to 76 s | 80 s | 9 | - | 0 | 3 of 3 |
| The Highway | 127 to 190 s | 170 s | 12 | - | 0 | 3 of 3 |
| Follow Your Nose | 134 to 175 s | 160 s | 12 | 11 | 0 | 3 of 3 |
| Order Matters | 116 to 133 s | 135 s | 12 | 11 | 0 | 3 of 3 |
| Two Ifs | 79 to 84 s | 90 s | 12 | 11 | 0 | 3 of 3 |
| Your Own Road | 123 to 142 s | 140 s | 12 | 11 | 0 | 3 of 3 |
| Empty Board | 103 to 105 s | 115 s | 12 | 10 | 0 | 3 of 3 |
| Eight Cards | 194 to 225 s | 225 s | 8 | 7 | 0 | 0 of 3 |
| Breadcrumbs | 206 to 233 s | 225 s | 13 | 11 | 0 | 0 of 3 |
| Beetle Road | 134 to 163 s | 160 s | 17 | 13 | 5 to 12 | 3 of 3 |
| Alarm! | 131 to 158 s | 155 s | 20 | 13 | 4 to 9 | 2 of 3 |
| Stag Party | 155 to 161 s | 165 s | 20 | 17 | 7 to 10 | 1 of 3 |
| The Web | 189 to 246 s | 195 s | 17 | - | 5 to 9 | 0 of 3 |
| The Long Haul | 160 to 170 s | 170 s | 14 | 13 | 0 | 0 of 3 |
| Sand Traps | 217 to 308 s | 240 s | 14 | 12 | 0 | 0 of 3 |
| Short Leash | 85 to 88 s | 90 s | 14 | 10 | 0 | 0 of 3 |
| A Few Brave Ants | 167 to 183 s | 185 s | 13 | - | 7 to 11 | 1 of 3 |
| Behind the Wall | 125 to 143 s | 135 s | 14 | 12 | 0 | 0 of 3 |
| Living Bridge | 186 to 210 s | 200 s | 15 | 12 | 10 to 11 | 0 of 3 |
| Storm Season | 182 to 194 s | 205 s | 16 | 14 | 0 to 1 | 0 of 3 |
| Water and Clay | 192 to 204 s | 215 s | 15 | 13 | 9 to 22 | 0 of 3 |
| First Frost | 154 to 163 s | 165 s | 14 | 12 | 0 to 1 | 0 of 3 |
| Winter Larder | 159 to 194 s | 185 s | 14 | 13 | 0 | 0 of 3 |
| The Red Nest | 106 to 123 s | 115 s | 20 | 12 | 3 to 4 | 1 of 3 |
| Siege | 126 to 182 s | 180 s | 19 | 13 | 6 to 9 | 0 of 3 |
| The Long Night | 135 to 139 s | 140 s | 21 | 15 | 6 to 12 | 0 of 3 |
| The Red Queen | 275 to 383 s | 315 s | 20 | 13 | 47 to 68 | 0 of 3 |

One won run of every scenario takes 73 minutes of colony time at 1x. With reading, building and
two or three failed boards for each scenario (a guess, no new player was measured) the campaign
is about four to six hours; the stars, leaves and lean boards come on top.

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

2000 ants in the sandbox, 1920x1080, editor build, vsync off, other work running on the machine
(`tools\look.cmd 1920x1080 bench`). Three runs of each version in turns.

| What | 0.2.1 mean / p95 | 0.5.0 mean / p95 |
|------|------------------|------------------|
| Whole map, 1x | 3.6 to 4.4 / 5.3 to 6.3 ms | 2.5 to 5.7 / 3.8 to 11.4 ms |
| Zoomed in, 1x | 3.9 to 4.4 / 6.4 to 9.6 ms | 2.3 to 3.6 / 3.6 to 6.8 ms |
| Whole map, 4x | 7.5 to 8.3 / 10.0 to 11.6 ms | 6.0 to 6.9 / 7.1 to 9.3 ms |
| Simulation tick, headless | 1.0 ms | 1.1 ms |

The spread comes from the load of the machine: on the whole map both versions are about equal
(mean of the three runs 3.9 and 3.8 ms), zoomed in and at 4x the new one is faster. At 16x the sandbox really runs at 15.2x
to 15.5x. "Simple effects" makes no difference that can be measured here, where the processor is the
limit; it is meant for weak graphics chips and was not measured on one.

## Known weak spots

1. Nobody who does not know the game has played the new chapters. The length and the difficulty
   curve are judged by bots and by the author.
2. Never run on a phone: layout, touch and vibration were checked in a phone sized window. There
   is no Android or iOS export preset yet.
3. The later chapters share one skeleton: most known programs are the forager with one or two
   rules on top. More rules per ant or a memory card would open the end game further.
4. Sounds and music were checked for level and clipping, never in a mix by a trained ear.
5. A full sandbox reaches about 15x instead of 16x.

## Next

1. Playtest with people who have not seen it: where do they ask for hints, where do they stop?
2. Android and iOS export as in the template, then a run on real phones.
3. Friends' card counts on the result screen, a shared code for the daily colony.
4. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
