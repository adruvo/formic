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

Old saves load: stars, programs and purchases stay, scenarios won before stay open.

## The buyer's list (0.7.0)

How it was made: the scripted newcomer (pointer only, one wrong guess, one loss) and the scripted
campaign (all 28 scenarios to the ending, known programs at 16x) ran at 1920x1080, and their
pictures were judged from the view of a buyer who has never programmed. No person played it by
hand and nobody listened to it. The other games were compared from knowledge, not side by side.

| # | What hurts | State |
|---|------------|-------|
| 1 | Ants stand still under a question mark and nobody says why | fixed: note on the map, rule and cards marked on the board |
| 2 | The clock runs while a new shelf of cards is still being read | fixed: the clock waits for the first rule |
| 3 | The colony map says "12 cards 1:40" and not what that means | fixed: "For the stars: up to 12 cards, within 1:45." |
| 4 | A right program sometimes loses, so a beginner throws the right idea away | fixed: twelve of twelve seeds |
| 5 | An empty board wears a gold star, a dead Hint button, a white ring and a tip nobody asked for | fixed |
| 6 | No picture of how others solved it, only one par number | open |
| 7 | No way to go one step back or to run the colony step by step | open |
| 8 | A rule that runs but does nothing useful is not explained: in Homeward all ants "go home" inside the nest and the map looks dead until the time is up | open |
| 9 | A won run takes 2 to 3 minutes at 1x, most of it watching | open, 4x and 16x help |
| 10 | Closed chapters on the colony map are nearly black and look alike | open |

- Opus Magnum makes every solution a machine worth looking at and shows where it stands among all
  others. Formic's ants are as good to watch, but it has nothing like the histograms.
- Human Resource Machine lets a beginner step through a program and see the line that is wrong.
  The note does this for ants without a rule, not for ants with a wrong one (8).
- Empires of the Undergrowth has a narrator and a close camera that make single ants matter.
  Formic zooms in, but has no voice and fewer characters.

## Scenario check (0.7.0, 12 seeds)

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
| Beetle Road | 151 to 307 s | 215 s | 25 | 14 | 4 to 6 | 12, late 12 | 12 of 12 | 0 of 12 |
| Alarm! | 124 to 214 s | 140 s | 22 | - | 4 to 13 | 12, late 12 | 12 of 12 | 0 of 12 |
| Stag Party | 137 to 139 s | 140 s | 17 | - | 0 to 3 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Web | 141 to 190 s | 170 s | 17 | - | 9 to 18 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Long Haul | 146 to 197 s | 160 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Sand Traps | 133 to 176 s | 170 s | 14 | - | 0 to 4 | 12, late 12 | 12 of 12 | 0 of 12 |
| Short Leash | 179 to 222 s | 195 s | 11 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| A Few Brave Ants | 136 to 169 s | 160 s | 13 | - | 7 to 15 | 12, late 12 | 12 of 12 | 0 of 12 |
| Behind the Wall | 116 to 138 s | 135 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Living Bridge | 141 to 185 s | 180 s | 15 | - | 8 to 10 | 12, late 12 | 12 of 12 | 0 of 12 |
| Storm Season | 167 to 217 s | 205 s | 14 | - | 0 | 12, late 12 | 12 of 12 | 0 of 12 |
| Water and Clay | 150 to 263 s | 220 s | 15 | - | 5 to 23 | 12, late 12 | 12 of 12 | 0 of 12 |
| First Frost | 191 to 281 s | 260 s | 15 | - | 0 to 1 | 12, late 12 | 12 of 12 | 0 of 12 |
| Winter Larder | 240 s | 240 s | 12 | - | 1 to 8 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Red Nest | 134 to 228 s | 195 s | 20 | - | 10 to 16 | 12, late 11 | 12 of 12 | 0 of 12 |
| Siege | 123 to 187 s | 180 s | 17 | - | 4 to 19 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Long Night | 150 to 205 s | 170 s | 21 | 17 | 3 to 9 | 12, late 12 | 12 of 12 | 0 of 12 |
| The Red Queen | 263 to 449 s | 360 s | 20 | - | 42 to 76 | 12, late 12 | 12 of 12 | 0 of 12 |

`test/unit/balance_cross_test.gd` holds these lines: the known program and the second idea win
every seed, the plain program none, and no known program of an earlier scenario wins two of three
seeds anywhere later. One won run of every scenario takes about 76 minutes of colony time at 1x.

Where luck is left: laid late, while the ants already stand around, the known program of The Red
Nest lost 1 of 12, the second idea of Sand Traps 1 of 12, and the plain program won Two Trails 3,
The Web 2, Beetle Road 1 and A Few Brave Ants 1 of 12. Every earlier
program, second ideas included, was carried to every later scenario on 4 seeds; what won there was
tuned and played again on 24. Three still win now and then: the program of Alarm! in Stag Party (1
of 24), its second idea in The Red Nest (3) and that of Living Bridge in Water and Clay (2). The
second idea of Eight Cards is its lean program: searching with Grab instead of wandering.

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

2000 ants in the sandbox, 1920x1080, editor build, vsync off (`tools\look.cmd 1920x1080 bench`).
Three runs of each version in turns. The PC was busy: 54 to 100 percent load, 8 to 14 Godot
processes of other work beside it, so single worst frames say more about the PC than the game.

| What | 0.6.0 mean / p95 / worst | 0.7.0 mean / p95 / worst |
|------|--------------------------|--------------------------|
| Whole map, 1x | 2.6 to 3.1 / 3.8 to 5.4 / 11 to 65 ms | 2.8 to 3.8 / 4.0 to 6.1 / 13 to 69 ms |
| Zoomed in, 1x | 2.3 to 3.5 / 3.4 to 5.5 / 9 to 80 ms | 3.3 to 4.8 / 5.0 to 9.4 / 50 to 70 ms |
| Whole map, 4x | 2.2 to 4.8 / 3.0 to 9.5 / 7 to 25 ms | 2.3 to 5.6 / 3.2 to 12.8 / 8 to 56 ms |

0.7.0 draws a larger sandbox map and costs a little more for it: the median frame at 1x went from
2.4 to 2.5 ms to 2.7 to 3.2 ms. The speed work changed no rule: 267 runs over all scenarios and
boards had the same hashes before and after it. Rivals that walk round stones came later and do
change runs in which a stone is in their way.

A slow machine, made by drawing only so many pictures a second (`tools\look.cmd 1920x1080 weak`,
two runs each): what is left of 4x.

| Pictures a second | 0.6.0 | 0.7.0 |
|-------------------|-------|-------|
| 25 | 3.2 to 3.3x | 3.98 to 3.99x |
| 12 | 1.56 to 1.59x | 3.97x |

That is the 1.6x the Android emulator showed: a batch was capped at two frames of ticks. A slow
processor was not imitated, and 0.7.0 was not run in the emulator or on a phone.

## Known weak spots

1. Nobody who does not know the game has played it. That a scenario needs its own idea is proved
   against known programs only; people will find programs that no test knows.
2. Never run on a real phone. Speed, heat and vibration on a device are unknown.
3. A wrong rule that runs is only explained after the loss (see the buyer's list, 8).
4. Where rivals are strong a few wrong or late programs still win or lose by luck, see above.
5. Sounds and music were checked for level and clipping, never in a mix by a trained ear.
6. A full sandbox at 16x reaches 11 to 14x on a busy PC, in 0.6.0 as in 0.7.0.

## Next

1. Playtest with people who have not seen it: where do they ask for hints, where do they stop?
2. A run of the Android debug build on real phones, then iOS as in the template.
3. Friends' card counts on the result screen, a shared code for the daily colony.
4. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
