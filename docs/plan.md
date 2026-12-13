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

## Measured (development machine: desktop, RTX 3070 Ti, 16 CPU threads, Windows 11)

| What | 0.1.0 | 0.2.0 |
|------|-------|-------|
| Simulation tick, 2000 ants, headless | 1.12 ms | 0.80 ms |
| Sandbox, 2000 ants, 16x, editor build | near 7x | 13.4x to 15.0x |
| Sandbox, 2000 ants, 16x, release build | not measured | 15.4x |
| Frame at 1x, 2000 ants, 1920x1080, release build | not measured | 8.1 ms average, 14.2 ms worst (vsync on) |
| Frame at 16x, 2000 ants, 1920x1080, release build | not measured | 11.5 ms average, 19.3 ms worst |
| Solved campaign, all scenarios, colony time at 1x | not measured | about 27 minutes |

The machine was shared with other work while measuring, so the numbers are rather high.
The campaign scenarios (up to 140 ants) hold 16x.

## Known weak spots

1. A full sandbox reaches about 15x instead of 16x in a release build. A weaker CPU will show
   a lower real speed. The next step would be splitting the ant loop into two passes (think in
   parallel, act in order).
2. Touch (pinch, two finger pan, drag and drop) is covered by code paths only, it was never
   tried on a touch screen. The card tiles are 92 px, small for phones.
3. The learning arc was checked by a bot and by following the hints, not by new players. The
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
