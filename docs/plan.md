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

0.7.0, the board explains itself:

- With all cards out the shelf lies under the whole screen, so the map keeps two thirds of the
  width in the sandbox and The Red Queen, with every card in reach and no second page.
- Ants without a rule tell why: how many wait, what they sense, which condition fails and which
  rule to change, on the map and on the board.
- A right idea wins every one of twelve seeds, the program of the first hour none. Every open
  board has a proven second idea. Stags and raiders no longer get stuck on a stone, which was the
  luck of Stag Party. Numbers and maps of eleven scenarios were tuned.
- Winter Larder's second star asks for food left at the end.
- The clock waits for the first rule. The colony map says what the stars ask for.
- Names, food, time and ants on dark signs with drawn icons, readable on snow and sand.
- A machine that draws slowly keeps the speed the player chose: 4x stays 4x at 12 pictures a
  second, where it was 1.6x.
- The map stands still. Shaking is gone; only a red nest that falls moves the picture, once, softly
  and by at most 5 px. The food number and the signs do not twitch any more.

0.8.0, wrong rules speak up:

- A rule that runs and gets nobody anywhere is told while it runs: a "!" on the ants, a note with
  what happens and which rule does it, the rule and card marked on the board. Never the solution.
- The note lies where it hides the fewest ants, never the ones it talks about, on phones too.
- The Hint button carries its key, turns green when nothing works and also helps when the right
  program has one rule too many. Before, it vanished there.
- A single step for a stopped colony (period, left stick, the Step button).
- A loss and a win show the food over the time of the run beside the run before it.
- Weather no longer blinks at 4x and 16x, thunder and frost crackle at most every six seconds.
- Closed chapters can be told apart, the soil of the shelf is soil, rings are round.
- Faster ants and cards: see Measured. No rule changed (232 runs with the same hashes).
- Less luck in The Red Nest, Sand Traps and Two Trails, see the scenario check.

Old saves load: stars, programs and purchases stay, scenarios won before stay open.

## The buyer's list (0.8.0)

How it was made: the scripted newcomer (pointer only, one wrong guess, one loss) and the scripted
campaign (all 28 scenarios to the ending, known programs at 16x), judged from their pictures with
the eyes of a buyer who has never programmed. No person played it by hand and nobody listened to
it. The other games were compared from knowledge, not side by side.

| # | What hurts | State |
|---|------------|-------|
| 1 | A wrong rule looks like a frozen game: everybody "goes home" at home until the time is up | fixed: note, signs and board |
| 2 | A lost run leaves one sentence and no picture of when it went wrong | fixed: curve of the run and of the one before (not on phones, no height) |
| 3 | No way to watch one decision at a time | fixed: single step |
| 4 | Closed chapters are nearly black and look alike, so the way ahead is no promise | fixed: readable, a small lock on the rim |
| 5 | The soil of the shelf is coarse square noise under every card, all game long; big rings have corners | fixed |
| 6 | No picture of how others solved it, only one par number | open |
| 7 | A won run takes 2 to 3 minutes at 1x, most of it watching | open, 4x and 16x help |
| 8 | Every scenario sounds the same after an hour: three ambience loops, one theme in layers | open |
| 9 | Nobody speaks. No character, no name, no story between the first ant and the ending | open |
| 10 | From Empty Board on five or six empty rows at once: a wall for somebody who never programmed | open, the last board can be laid out |

- Opus Magnum makes every solution a machine worth looking at and shows with histograms where it
  stands among all others. Formic now shows the own curve, but nothing of other players.
- Human Resource Machine lets a beginner step through a program and see the line that is wrong.
  Formic now has both, the step and the wrong line, for a crowd instead of one worker. It is still
  far behind in wit and in the people who hand out the tasks.
- Empires of the Undergrowth has a narrator and a close camera that make single ants matter.
  Formic zooms in, but has no voice and fewer characters.

## Scenario check (0.8.0, 12 seeds)

Known program: time, cards, lost ants (with ants in bridges) and wins out of 12, once from the
start and once laid seconds late. Lean: the smallest known program. Second idea: wins of the
differently built program. Plain: wins of the program of the first hour. All starting boards lose.

| Scenario | Known program | Par | Cards | Lean | Lost | Wins of 12 | Second idea | Plain |
|----------|---------------|-----|-------|------|------|------------|-------------|-------|
| First Crumbs | 27 to 41 s | 60 s | 9 | - | 0 | 12, late 12 | - | 12 of 12 |
| Homeward | 63 to 78 s | 80 s | 9 | - | 0 | 12, late 12 | - | 12 of 12 |
| The Highway | 136 to 181 s | 170 s | 12 | - | 0 | 12, late 12 | - | 12 of 12 |
| Follow Your Nose | 132 to 160 s | 160 s | 12 | 11 | 0 | 12, late 12 | - | 12 of 12 |
| Order Matters | 115 to 134 s | 135 s | 12 | 11 | 0 | 12, late 12 | - | 12 of 12 |
| Toadstools | 66 to 80 s | 80 s | 15 | 14 | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Two Trails | 101 to 126 s | 105 s | 12 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Empty Board | 99 to 114 s | 110 s | 10 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Eight Cards | 182 to 234 s | 215 s | 8 | 6 | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Breadcrumbs | 116 to 186 s | 130 s | 10 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Beetle Road | 113 to 274 s | 215 s | 25 | 14 | 2 to 7 | 12, late 12 | 12 of 12 | 0 of 12 |
| Alarm! | 124 to 214 s | 140 s | 22 | - | 4 to 13 | 12, late 12 | 12 of 12 | 0 of 12 |
| Stag Party | 137 to 139 s | 140 s | 17 | - | 0 to 3 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Web | 141 to 190 s | 170 s | 17 | - | 9 to 18 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Long Haul | 146 to 197 s | 160 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Sand Traps | 123 to 148 s | 170 s | 14 | - | 0 to 4 | 12, late 12 | 12 of 12 | 0 of 12 |
| Short Leash | 179 to 222 s | 195 s | 11 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| A Few Brave Ants | 129 to 231 s | 160 s | 13 | - | 5 to 18 | 12, late 12 | 12 of 12 | 0 of 12 |
| Behind the Wall | 116 to 138 s | 135 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Living Bridge | 141 to 185 s | 180 s | 15 | - | 8 to 10 | 12, late 12 | 12 of 12 | 0 of 12 |
| Storm Season | 167 to 217 s | 205 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Water and Clay | 150 to 263 s | 220 s | 15 | - | 5 to 23 | 12, late 12 | 12 of 12 | 0 of 12 |
| First Frost | 191 to 281 s | 260 s | 15 | - | 0 to 1 | 12, late 12 | 12 of 12 | 0 of 12 |
| Winter Larder | 240 s | 240 s | 12 | - | 1 to 8 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Red Nest | 103 to 196 s | 195 s | 20 | - | 9 to 19 | 12, late 12 | 12 of 12 | 0 of 12 |
| Siege | 123 to 187 s | 180 s | 17 | - | 4 to 19 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Long Night | 150 to 205 s | 170 s | 21 | 17 | 3 to 9 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Red Queen | 263 to 449 s | 360 s | 20 | - | 42 to 76 | 12, late 12 | 12 of 12 | 0 of 12 |

`test/unit/balance_cross_test.gd` and `balance_late_start_test.gd` hold these lines: known program
and second idea win every one of twelve seeds, from the start and laid late; the plain program wins
none from the start and none late, except The Web (at most two); no known program of an earlier
scenario wins two of three seeds anywhere later. One won run of every scenario takes about 76
minutes of colony time at 1x.

What changed for that in 0.8.0:

- The Red Nest: 48 soldiers instead of 34, spiders that mend, a hill that sends raiders a little
  faster, 26 losses allowed instead of 21, 220 seconds instead of 240. Known program and second idea
  won 24 of 24 seeds early and late. The second idea of Alarm!, which won 3 of 24 in 0.7.0, won none
  of 48, and no other earlier program won one of 16.
- Sand Traps: one antlion less, at the upper edge, and 14 losses allowed instead of 12. Known program
  and second idea won 24 of 24 early and late, no earlier program won one of 24.
- Two Trails: 210 seconds instead of 270. The slowest known run took 154. The program of the first
  hour needed 237 and more when it won.
- Beetle Road has 130 workers instead of 100, A Few Brave Ants one antlion more and 18 losses
  allowed instead of 16: the plain program, laid late, won one of twelve in both, now none of 24.

Where luck is left: The Web, where the plain program laid late wins 2 of 12; three harder maps were
tried and each made the right idea lose too. Laid one rule every three seconds, slower than any
test asks for, a right program still lost one of 24 now and then in Alarm!, The Long Haul, A Few
Brave Ants and The Red Nest. The program of Alarm! in Stag Party (1 of 24) and the second idea of
Living Bridge in Water and Clay (2 of 24) are as they were in 0.7.0. The second idea of Eight Cards
is its lean program: searching with Grab instead of wandering.

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

2000 ants in the sandbox, 1920x1080, editor build, vsync off (`tools\look.cmd 1920x1080 bench`).
Six runs of each version in turns, all in one night. The PC was busy: 41 to 99 percent load, 5 to
14 Godot processes of other work beside it, so single worst frames say more about the PC than the
game. Medians of the six runs, the range of the means behind them:

| What | 0.6.0 mean / p95 / worst | 0.7.0 mean / p95 / worst | 0.8.0 mean / p95 / worst |
|------|--------------------------|--------------------------|--------------------------|
| Whole map, 1x | 3.1 / 4.8 / 9 ms (2.0 to 5.0) | 2.9 / 4.6 / 9 ms (2.5 to 3.7) | 2.8 / 4.9 / 9 ms (1.8 to 3.4) |
| Zoomed in, 1x | 4.8 / 7.1 / 11 ms (3.5 to 7.0) | 5.1 / 8.8 / 12 ms (4.0 to 7.1) | 5.0 / 7.8 / 12 ms (2.7 to 6.3) |
| Whole map, 4x | 2.9 / 4.6 / 12 ms (2.3 to 4.4) | 3.0 / 4.6 / 16 ms (2.5 to 3.2) | 2.9 / 4.7 / 9 ms (1.8 to 3.6) |
| Whole map, 16x | 19.2 / 21.7 / 39 ms (19.1 to 21.2) | 19.4 / 21.4 / 26 ms (18.9 to 19.5) | 17.7 / 20.1 / 47 ms (15.3 to 18.6) |
| Real speed at 16x | 11.9x (10.8 to 14.3) | 12.4x (12.3 to 15.1) | 15.1x (14.1 to 15.5) |

Time for drawing alone, medians: preparing a picture on the processor 1.8 ms in 0.6.0 and 0.7.0 and
1.0 ms now, the graphics card zoomed in 3.2, 4.5 and 2.9 ms. On this busy PC only a part of that
reaches the whole frame: ten runs of the zoomed view alone (`bench_near`), 0.7.0 and 0.8.0 in turns
and in both orders, had a median of 5.0 ms before and 3.6 ms now, the six long runs above show
almost nothing. With less going on beside it, the smoke walk once ran 2000 ants at a full 16.0x.

The speed work changed no rule: 232 runs over all scenarios and boards had the same hashes before
and after it. Afterwards the numbers and maps of the five scenarios above were changed on purpose.

How calm the picture is (`tools\look.cmd 1280x800 calm`, brightness steps from 0 to 255 between
pictures, the worst tenth of the picture, p95): Winter Larder's frost at 4x went from 35 to 14 and
at 16x from 42 to 1, the storm at 16x from 4 to 1. One sweep that brightens the whole picture, when
a colony wins, is left on purpose.

A slow machine, made by drawing only so many pictures a second (`tools\look.cmd 1280x800 weak`):
what is left of 4x.

| Pictures a second | 0.6.0 | 0.7.0 | 0.8.0 |
|-------------------|-------|-------|-------|
| 25 | 3.2 to 3.3x | 3.98 to 3.99x | 3.99x |
| 12 | 1.56 to 1.59x | 3.97x | 3.97x |
| 6 | - | 3.15x | 3.94x |

The Android emulator kept the full 4x at 27 pictures a second, see `docs/mobile.md`.

## Known weak spots

1. Nobody who does not know the game has played it. That a scenario needs its own idea is proved
   against known programs only; people will find programs that no test knows.
2. Never run on a real phone, only in the emulator with small colonies. Speed with a full
   colony, heat and vibration on a device are unknown.
3. The game stays silent about a wrong rule while anything at all gets done: a program that works
   badly is not explained, only one that does not work. In a trial with one card taken away from
   every program, 132 of 252 boards that lost were told so while they ran.
4. Where rivals are strong a few wrong or late programs still win or lose by luck, see above.
5. Sounds and music were checked for level and clipping, never in a mix by a trained ear.
6. A full sandbox at 16x reaches 14.1 to 15.5x on a busy PC, not the full 16x.

## Next

1. Playtest with people who have not seen it: where do they ask for hints, where do they stop?
2. A run of the Android debug build on real phones, then iOS as in the template.
3. Friends' card counts on the result screen, a shared code for the daily colony.
4. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
