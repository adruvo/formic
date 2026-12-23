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

0.9.0, somebody lives here:

- A thread through the campaign. Magda, an old scout, says why a place matters before it opens and
  what she thinks of it afterwards; the queen speaks once after every chapter, the Red Queen once
  at the end. Few words, drawn faces, English and Slovak. Nothing has to be pressed away: the ants
  may run while somebody speaks, and who has a star in a scenario is not told its story again.
- After every chapter the new chamber of the nest fills with what the chapter brought home.
- The ending is a scene: the colony is home, and the player lays one last card, the rule of the
  old scout. She follows it.
- Every kind of place has its own bed of sound instead of three loops for all.
- A program that works too slowly is told while it runs, with numbers and the rule that keeps
  most ants busy, never with the card that would help. So are rules that never get their turn, foes
  and nests that stand, losses that will be too many and an empty larder.
- One grown-up font and honey instead of candy green on buttons. The icon is a real ant's head.
  Empty rules behind the next one stay in the dark.
- At high speed the many crumbs and rings over the nest no longer melt into a green blaze.
- The board no longer flashes white when its sheet of painted cards is made anew.
- The Web: the first hour's program wins on none of the twelve test seeds any more, laid late either.
- The graphics card has less to do for every ant, and 16x fits its steps into a 60 Hz frame.

Old saves load: stars, programs and purchases stay, scenarios won before stay open.

## The buyer's list (0.9.0)

How it was made: the scripted newcomer (pointer only, one wrong guess, one loss) and the scripted
campaign (all 28 scenarios to the ending, known programs at 16x), judged from their pictures with
the eyes of a buyer who has never programmed. No person played it by hand and nobody listened to
it. The other games were compared from knowledge, not side by side.

| # | What hurt | State |
|---|-----------|-------|
| 1 | Nobody speaks. 28 tasks without a reason, no name, no face | fixed: Magda, two queens, one thread |
| 2 | The headings are in a round toy font, the game looks made for children | fixed: one font for adults, honey and wood |
| 3 | A program that works a little loses after four minutes and nobody said a word | fixed: told with its pace and its rule |
| 4 | The ending is a page with numbers | fixed: a scene with a last card |
| 5 | Every place sounds the same after an hour | fixed: own bed for every kind of place; one theme in layers is left |
| 6 | From Empty Board on a wall of six empty rows | better: only the next rule is lit |
| 7 | A won run takes 2 to 3 minutes at 1x, most of it watching | open, 4x and 16x help |
| 8 | No picture of how others solved it, only one par number | open |
| 9 | The notes with numbers are dry beside Magda, two voices in one game | open |
| 10 | In a big colony the ants hide the ground, the trail and each other | open, zoom helps |

- Opus Magnum makes every solution a machine worth looking at and shows with histograms where it
  stands among all others. Formic shows the own curve, but still nothing of other players.
- Human Resource Machine tells its story in a few pictures between the floors and never explains
  it. Formic has more words now and a warmer thread, but no moving scene except the ending.
- Empires of the Undergrowth has a recorded narrator and a close camera. Magda is only read, and
  the fights stay small beside it. What Formic has alone is that the player wrote the rules.

## Scenario check (0.9.0, 12 seeds)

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
| The Web | 142 to 223 s | 180 s | 17 | - | 7 to 17 | 12, late 12 | 12 of 12 | 0 of 12 |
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
none of them from the start and none late, in every scenario from Toadstools on; no known program of
an earlier scenario wins two of three seeds anywhere later. One won run of every scenario takes about
76 minutes of colony time at 1x.

What changed in 0.9.0 is The Web alone, the other numbers above are those of 0.8.0 (the rules gave the
same hashes). It starts with three soldiers instead of four, the near food lies two cells closer
to the gap and 21 losses are allowed instead of 22. On the twelve seeds of the tests the program of
the first hour wins none early and none laid late (before: 2 late), known program and second idea all.

Twelve seeds are a small sample. The Web was also played 1280 times with every program, on 32 other
seeds with delays of 0 to 24 seconds and rules laid one by one: known program 99.0 percent, second
idea 99.4, the first hour's program 3.0 percent (0.8.0, a smaller sample: 4 percent of 220 runs). Its
wins are single soldiers that happen to bring a spider down. Eleven other maps and numbers, bigger
armies among them, left that share as it was or took wins from the right ideas.

A player always gets the one seed of the scenario, and who pauses, lays the board and starts gets
nearly the same run every time. On the old seed 81 the known program lost exactly there, twice in the
campaign walk. Seed 106 was chosen for it: started on each of the first 80 ticks and after 40 longer
delays, both right ideas won 240 of 240 and the first hour's program 2 of 120.

What changed in 0.8.0:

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

Where luck is left: The Web, see above. On the one seed a player really gets, with 40 delays up to a
rule every six seconds, the first hour's program won 3 of 40 in The Red Nest, and the known
programs lost some of the slowest: 10 of 40 in Alarm!, 3 in Stag Party and A Few Brave Ants, one in
The Long Haul, Winter Larder and The Red Nest. Laid one rule every three seconds, slower than any
test asks for, a right program still lost one of 24 now and then in Alarm!, The Long Haul, A Few
Brave Ants and The Red Nest. The program of Alarm! in Stag Party (1 of 24) and the second idea of
Living Bridge in Water and Clay (2 of 24) are as they were in 0.7.0. The second idea of Eight Cards
is its lean program: searching with Grab instead of wandering.

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

2000 ants in the sandbox, 1920x1080, editor build, vsync off (`tools\look.cmd 1920x1080 bench`).
0.8.0 and 0.9.0 three times each in turns and in both orders, early in the morning: the PC was 4 to
26 percent busy with one other Godot process. Medians, the range of the means behind them:

| What | 0.8.0 mean / p95 / worst | 0.9.0 mean / p95 / worst | Graphics card |
|------|--------------------------|--------------------------|---------------|
| Whole map, 1x | 0.9 / 1.3 / 6 ms (0.9 to 1.2) | 0.9 / 1.3 / 5 ms (0.9 to 0.9) | 0.56 to 0.45 ms |
| Zoomed in, 1x | 1.2 / 1.6 / 4 ms (1.2 to 1.8) | 0.9 / 1.3 / 6 ms (0.9 to 0.9) | 1.09 to 0.81 ms |
| Whole map, 4x | 1.0 / 1.4 / 4 ms (1.0 to 1.2) | 1.0 / 1.4 / 5 ms (1.0 to 1.0) | 0.58 to 0.45 ms |
| Whole map, 16x | 2.2 / 3.0 / 6 ms (2.2 to 2.3) | 2.3 / 3.1 / 8 ms (2.3 to 2.3) | 0.53 to 0.46 ms |

Both versions reach the full 16x there. The 47 ms and 5 ms that 0.8.0 was measured with came from a
PC that was 41 to 99 percent busy; on such an evening the zoomed view took 2.0 to 4.4 ms before and
2.1 to 4.1 ms now, so there the load of the PC decides, not the game. What the game itself takes from
the graphics card is a quarter less when zoomed in. Ants alone cost up to a third less and the nest a
fifth to a third, with the same picture: 500 ants in eight views had not one different byte, the nest
2 bytes of 6.4 million, by one step.

The speed work changed no rule: 232 runs over all scenarios and boards had the same hashes as in
0.8.0, but for The Web, whose map was changed on purpose.

How often a bad program is told while it runs (one card taken away or two rules swapped, 397 boards)
and how often a good one is blamed (1368 runs of known programs, laid early, late and card by card):

| | 0.8.0 | 0.9.0 |
|-|-------|-------|
| Losing boards that were told | 132 of 252 | 203 of 252 |
| Good programs that won and were told | 5 of 1360 | 2 of 1360 |

23 of the 49 silent ones are starting boards whose ants wait for a rule: those say so themselves
(`IdleReason`). Most of the other 26 are colonies that are bitten before a pace can be seen.

How calm the picture is (`tools\look.cmd 1280x800 calm`, brightness steps from 0 to 255 between
pictures, five maps at 4x and 16x, 0.8.0 and 0.9.0 in turns): the same within the noise, 0.6 to 3.3
on average and 0 to 1 in the worst tenth, with two exceptions. The frost of Winter Larder at 4x comes
in 14 a picture (15 before): one slow front in 11 seconds, the weather the scenario is about. Rivals
at 16x reach 9: the sweep that brightens the picture when a colony wins, left on purpose.

What did flash was the board. When the sheet with the painted cards was full or had another scale
it was thrown away before the new one was there, and the board stood white for a picture or two, on a
slow phone for longer. Forced on purpose: 1 to 2 of 48 pictures in 0.8.0, none in 0.9.0.

A slow machine, made by drawing only so many pictures a second (`tools\look.cmd 1280x800 weak`):
what is left of 4x. Not measured again for 0.9.0.

| Pictures a second | 0.6.0 | 0.7.0 | 0.8.0 |
|-------------------|-------|-------|-------|
| 25 | 3.2 to 3.3x | 3.98 to 3.99x | 3.99x |
| 12 | 1.56 to 1.59x | 3.97x | 3.97x |
| 6 | - | 3.15x | 3.94x |

The Android emulator draws 2000 ants at 4x with 60 pictures a second while the PC has time for it,
see `docs/mobile.md`.

## Known weak spots

1. Nobody who does not know the game has played it. That a scenario needs its own idea is proved
   against known programs only; people will find programs that no test knows.
2. Never run on a real phone, only in the emulator, there with 2000 ants too. Speed, heat and
   vibration on a device are unknown.
3. Of 252 losing boards 26 still lose without a word while they run, most of them in fights. The
   sentence after the loss explains them.
4. Where rivals are strong a few wrong or late programs still win or lose by luck, see above.
5. Sounds and music were checked for level and clipping, never in a mix by a trained ear.
6. A full sandbox at 16x reaches 13.5 to 15.5x on a busy PC, not the full 16x.

## Next

1. Playtest with people who have not seen it: where do they ask for hints, where do they stop?
2. A run of the Android debug build on real phones, then iOS as in the template.
3. Friends' card counts on the result screen, a shared code for the daily colony.
4. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
