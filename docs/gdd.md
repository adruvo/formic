# Formic: Rule the Colony - game design

## Pitch

"The Farmer Was Replaced" without typing. You are the instinct of an ant colony. You never
click an ant. Each caste has an ordered list of rule cards, and every ant, several times a
second, performs the first rule from the top whose conditions are true. A handful of cards
turns into foraging highways, soldier patrols and evacuations before the rain.

References: The Farmer Was Replaced (programming as play), Gladiabots (rule lists),
Microtopia and Empires of the Undergrowth (ants as a crowd).

Audience: players of automation and programming puzzles who like to watch a system they
built run by itself. Sessions of 5 to 20 minutes, one scenario at a time.

## The rule board

A rule is `WHEN condition AND condition THEN action (+ trail)`.

- Two condition slots. Both must hold. An empty rule condition means "always".
- One action slot. A rule without an action is ignored.
- One optional marker slot: lay trail A, B or C while doing the action.
- Six rules per caste. First match from the top wins. Rules can be moved up.
- Some slots are locked by the scenario (the part that is already taught).

Conditions (12): Has food, No food, Sees food, At nest, Smells A / B / C, Sees foe, Hungry,
1 in 4 (a per-ant mood that changes every few seconds), Low stock, Storm.

Actions (9): Wander, Grab, Drop, Go home, Follow A / B / C, Attack, Flee.

Markers (3): Trail A (teal), Trail B (pink), Trail C (amber).

A trail is strongest where the ant started the rule and fades along the way, so "Go home +
Trail A" from a food pile gives a gradient that "Follow A" climbs back to the food. Trails
evaporate in about a minute and spread a little.

Feedback while programming: the board can be edited while the colony runs; the rule of the
inspected ant glows; each rule has a meter showing what share of the caste used it lately.

## World

A 96 x 60 grid of soil seen from above: rocks, a nest, food piles (some regrow), a river
bed that floods on a timer. Enemies: beetles (strong, patrol one spot) and raiders (weak,
walk to the nest and steal food). Workers die fast, soldiers bite hard. With hunger on, ants
far from home starve unless a rule sends them back to eat. The nest raises new ants from
stock in scenarios that allow it.

## Scenarios

Each has a food goal (sometimes a kill goal), a time limit, sometimes a limit of lost ants,
and three stars: goal reached, par time, par card count. One star gives one royal jelly.

| # | Scenario | Teaches | The player adds |
|---|----------|---------|-----------------|
| 1 | First Crumbs | the board, Wander | one card |
| 2 | The Highway | Trail A | one marker |
| 3 | Your Own Road | Smells A, Follow A, Go home | three rules |
| 4 | From Scratch | Grab, Drop, Sees food, At nest | the whole forager |
| 5 | Beetle Road | soldiers, Sees foe, Attack | a second caste |
| 6 | Alarm! | Flee, Trail B as an alarm | cooperation of castes |
| 7 | The Long Haul | Hungry, Low stock | survival far from home |
| 8 | Storm Season | Storm, the flood | an evacuation rule |

The starting board always loses and a reference solution always wins (checked by a test).
First win is expected inside two minutes: the first scenario needs one card, and a ghost
hand shows where it goes.

Sandbox: all cards, both castes, beetles, a growing colony up to 2000 ants, no goal.

## Meta

- Colony map: scenarios open one after another, stars and the best card count are shown.
- Hatchery: royal jelly buys the sandbox (4) and ant colors (2 to 3). Fixed prices, no
  randomness, no real money.
- Fewest cards leaderboard per scenario through `Platform.backend`.
- Colony codes (`RuleSet.to_code`) describe a whole program as a short text. The UI for
  sharing them is not built yet.

## Look and sound

Warm dark soil with rocks that cast shadows, glowing translucent trails, lime food crumbs,
cream ants whose legs move in the shader. Cards are cream tiles with a colored top edge per
kind (blue conditions, orange actions, trail colors for markers), hand drawn icons in code,
snap and wobble on placing. Display font Grandstander, body font Outfit. All sounds are
synthesized. Reduced motion and screen shake settings are respected.

## Business model

Premium on Steam with a free demo; on mobile free to try with one unlock. The demo holds
the eight scenarios and ends with a wishlist screen; the sandbox tile leads there too. The
full game is planned with 30+ scenarios, two more castes (nurse, digger) and digging.
No paid random rewards, no consumables.
