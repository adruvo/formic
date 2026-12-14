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

## Scenario check (0.2.1, seeds 5, 9, 23)

Solved time against par, and how many of all single card changes win from the start board.

| Scenario | Solved | Par | Single changes that win | Fewest known cards / par |
|----------|--------|-----|-------------------------|--------------------------|
| First Crumbs | 29 to 34 s | 60 s | 3 of 6 | 9 / 9 |
| Homeward | 63 to 76 s | 80 s | 0 of 10 | 9 / 9 |
| The Highway | 144 to 169 s | 160 s | 1 of 7 | 12 / 12 |
| Follow Your Nose | 134 to 161 s | 160 s | 1 of 11 | 11 / 12 |
| Order Matters | 115 to 123 s | 150 s | 0 of 33 | 10 / 12 |
| Two Ifs | 78 to 82 s | 110 s | 1 of 31 | 11 / 12 |
| Your Own Road | 113 to 138 s | 170 s | 0 of 18 | 10 / 12 |
| Beetle Road | 131 to 164 s | 170 s | 1 of 174 | 13 / 17 |
| Restless Meadow | 216 to 224 s | 225 s | 0 of 34 | 14 / 14 |
| Alarm! | 96 to 112 s | 170 s | 1 of 251 | 13 / 21 |
| The Long Haul | 157 to 166 s | 210 s | 0 of 121 | 11 / 14 |
| Storm Season | 182 to 194 s | 240 s | 0 of 251 | 13 / 19 |
| From Scratch | 101 to 107 s | 150 s | 0 of 36 | 9 / 12 |

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

| What | 0.1.0 | 0.2.0 |
|------|-------|-------|
| Simulation tick, 2000 ants, headless | 1.12 ms | 0.80 ms |
| Sandbox, 2000 ants, 16x, editor build | near 7x | 13.4x to 15.0x |
| Sandbox, 2000 ants, 16x, release build | not measured | 15.4x |
| Frame at 1x, 2000 ants, 1920x1080, release build | not measured | 8.1 ms average, 14.2 ms worst (vsync on) |
| Frame at 16x, 2000 ants, 1920x1080, release build | not measured | 11.5 ms average, 19.3 ms worst |
| Solved campaign, all scenarios, colony time at 1x | not measured | about 27 minutes |

0.2.1 in the editor build, machine under load: 4.9 ms average and 9.6 ms worst at 1x, 14.9x
real speed at 16x with 12 to 16 ms average and 23 ms worst; 1.0 ms per tick headless. No frame
over 50 ms.

The machine was shared with other work while measuring, so the numbers are rather high.
The campaign scenarios (up to 140 ants) hold 16x.

## Known weak spots

1. A full sandbox reaches about 15x instead of 16x in a release build. A weaker CPU will show
   a lower real speed. The next step would be splitting the ant loop into two passes (think in
   parallel, act in order).
2. Dragging cards is tested with synthetic touch events, never on a touch screen; pinch and
   two finger pan are covered by code paths only. The card tiles are 92 px, small for phones.
3. Two Ifs is won by one of its two cards (slower), and Restless Meadow stays the tightest:
   its start board gets within 2 percent of the goal on one of three seeds. The learning arc was checked by a bot and by following the hints, not by new players. The
   30 minutes are an estimate.
4. The sounds were checked for level and clipping, and never in a mix by a trained ear. The
   same is true for the music: measured, never listened to.
5. Beetles and raiders have one look each and simple behavior.

## Next

1. Playtest with people who have not seen it: where do they ask for hints, where do they stop?
2. Chapter 2: rival ant colony, digging caste, two food kinds.
3. Friends' card counts on the result screen, a shared code for the daily colony.
4. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
