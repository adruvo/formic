# Plan and state

## Done in the first playable (0.1.0)

- Simulation core in `src/sim` with unit tests, determinism test and a headless balance test.
- 8 scenarios, 24 cards, 2 castes, sandbox, hatchery, colony map, demo end screen.
- Card board with drag and drop, click and click, keyboard and gamepad.
- Tutorial hints (ghost hand), stars, royal jelly, saved programs per scenario.
- English and Slovak.
- Autoplay that plays the loop (win, loss, hatchery, resume from the save, 2000 ant sandbox).

## Measured (development machine: desktop, RTX 3070 Ti, Windows 11)

| What | Number |
|------|--------|
| Simulation tick, 2000 ants (headless) | about 1.3 ms, 2.6 microseconds per ant update |
| Frame at 1x, 2000 ants, 1920x1080, vsync off | 4.3 ms average, 11 ms worst |
| Campaign scenarios (up to 80 ants) at 16x | no measurable load |
| Sandbox with 2000 ants at 16x | does NOT hold 16x: the frame budget caps it near 7x |

## Known weak spots

1. The colony at 2000 ants collapses onto a few trails; it reads as thick lines, not as a
   crowd. Trails need lanes or crowd avoidance.
2. 16x with a full sandbox is capped by the frame budget. The ant loop needs a move to a
   worker thread or a compute path before the full game.
3. Touch: drag and drop works with a mouse; it was never tried on a touch screen. The
   card tiles are 92 px, which is on the small side for phones.
4. No music. Sounds are short synthesized blips.
5. Colony codes have no UI. Only the fewest cards board uses the platform.
6. Scenario 4 (From Scratch) is a big step: six empty rules after three guided ones.

## Next

1. Playtest with people who have not seen it: where do they stop in scenarios 3 and 4?
2. Chapter 2 (scenarios 9 to 16): rival ant colony, digging caste, two food kinds.
3. Share and load colony codes; show friends' card counts on the result screen.
4. Lanes on trails, death and carry animations, ambient sound.
5. Steam page, own app id, then stats and achievements can be switched on
   (`GameConfig.STEAM_APP_ID`).
