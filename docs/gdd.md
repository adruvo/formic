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

The board is as small as the scenario allows. The columns are named WHEN, DO and TRAIL. The
first four scenarios show only the rules they need, the trail column appears with the first
trail card, the arrows appear when there is something to move, and the sixth rule and Share
come with scenario 5. Slots nothing can be put into stay quiet, free ones show a plus.

Feedback while programming: the board can be edited while the colony runs, and

- each rule shows how many ants follow it right now, with a bar for their share;
- a changed rule lights its ants on the map for a moment and the others step back, starting
  with the first ant that follows it. Pointing at a rule, focusing one of its cards or
  tapping beside them does the same, also with 2000 ants;
- an empty condition says "always", and every rule below such a rule is dark and says
  "never", so a hidden rule is seen while placing the card and not after the loss;
- ants without any rule to follow stand under a question mark;
- a clicked ant is marked and its rule with it.

A click lifts a placed card: click another slot to move it, the same slot again to take it
off the board.

## World

A 96 x 60 grid of soil seen from above: rocks, a nest, food piles (some regrow), a river
bed that floods on a timer. Enemies: beetles (strong, patrol one spot) and raiders (weak,
walk to the nest and steal food). Workers die fast, soldiers bite hard. With hunger on, ants
far from home starve unless a rule sends them back to eat. The nest raises new ants from
stock in scenarios that allow it.

## Scenarios

Each has a food goal (sometimes a kill goal), a time limit, sometimes a limit of lost ants,
and three stars: goal reached, par time, par card count. One star gives one royal jelly.

Every scenario adds exactly one idea to a board that is already filled as far as it was
taught before. Only the last one starts empty.

| # | Scenario | The one new idea | The player adds | Ground |
|---|----------|------------------|-----------------|--------|
| 1 | First Crumbs | a card in a slot | Wander | loam |
| 2 | Homeward | WHEN: a condition | Has food -> Go home | autumn |
| 3 | The Highway | laying a trail | Trail A | sand |
| 4 | Follow Your Nose | using a trail | Smells A -> Follow A | moss |
| 5 | Order Matters | first match wins | no card, moves rules up | dusk |
| 6 | Two Ifs | AND: a second condition | No food, At nest | sand |
| 7 | Your Own Road | three rules together | home, follow, wander | loam |
| 8 | Beetle Road | a second caste | soldiers: Sees foe -> Attack | autumn |
| 9 | Restless Meadow | a share of the ants | 1 in 4 -> Wander | moss |
| 10 | Alarm! | one caste signals the other | Sees foe -> Flee + Trail B | dusk |
| 11 | The Long Haul | looking after the ants | Hungry -> Go home | sand |
| 12 | Storm Season | reacting to the world | Storm -> Go home | river |
| 13 | From Scratch | nothing new: the exam | the whole forager | dusk |

The starting board always loses and a reference solution always wins (checked by a test).
First win is expected inside two minutes: the first scenario needs one card, and a ghost
hand shows where it goes. Solved boards need about 27 minutes of colony time in total at
1x; with reading, thinking and a few losses the arc is meant to fill 30 minutes or more.

### Help

`HintLadder` compares the board with the reference solution and finds the next open step. It
shows it in three levels: a nudge in words, the marked slot, and the card with a ghost hand.
It climbs when the player asks (Hint button, H, right stick click), after 40 seconds of a
running colony without progress, and after a loss. A finished step resets it to the nudge.
When all rules are there in the wrong order it points at the arrow that moves one up.

### Why did it fail

`ColonyDiagnosis` looks at the lost run (food picked up, dropped, delivered, causes of death,
idle ants) and at the board and names the first thing that explains the result in one line,
for example "Ants carry food, but no rule brings it home." The result stands beside the board,
which stays bright, with the next open step in words and the hint hand on the slot.

### Why improve

A win names one next goal: the par time, the par card count, or, with all three stars, the
smallest card count that is known to work (`ScenarioDef.spare`, played by the balance test).
Nine scenarios have such a lean program. Example: in "Two Ifs" the reference solution has 12
cards, 11 are enough.

Sandbox: all cards, both castes, beetles, a growing colony up to 2000 ants, no goal.

## Meta

- Colony map: pictures of the painted maps; scenarios open one after another, stars and the best card count are shown.
- Hatchery: royal jelly buys the sandbox (4) and ant colors (2 to 3). Fixed prices, no
  randomness, no real money.
- Fewest cards leaderboard per scenario through `Platform.backend`.
- Colony codes: the Share button turns a program into a text like
  `FORMIC-586E-0AT1-1JMF-004P-B8`. A code from somebody else is pasted from the clipboard,
  checked (length, alphabet, version, checksum, every card) and loaded as far as the
  scenario allows; the dialog says how many cards were left out before anything changes.

## Look and sound

The ground is painted once per map: soil grain, moss, roots, twigs, leaf litter, pebbles,
grass, mushrooms and a nest mound, in six palettes (`Biome`: loam, moss, autumn, sand, river,
dusk). Light drifts over it as if through leaves. Ants are cream with a dark rim and slightly
different shades, so they stay readable on every ground and inside a crowd.

Crowds: ants keep to the right, walk around each other and spread further sideways the more
there are, so a busy trail is a road with two directions. Trails are glowing droplets, wider
and brighter with traffic. Crumbs are carried high in front of the head and pile up around
the entrance, which glows while food comes in. The camera zooms (wheel, triggers, pinch, the
+ and - buttons) and pans (drag, W A S D, right stick, two fingers).

Cards are cream tiles with a colored top edge per kind (blue conditions, orange actions,
trail colors for markers), hand drawn icons in code, snap and wobble on placing. Display font
Grandstander, body font Outfit.

All sounds are synthesized in layers: a bed of soil rumble and crickets, footsteps that grow
with the number of ants, a glassy shimmer while a trail is used, a wooden card snap, a plop
per crumb that climbs with the goal, a chord for the win. The music is calm and earthy:
kalimba, plucked strings, a soft pad and small percussion in layers that come in with the
traffic, and a drone with a heartbeat for enemies and storms (`docs/music.md`). Reduced motion and screen shake
settings are respected.

## Business model

Premium on Steam with a free demo; on mobile free to try with one unlock. The demo holds
the thirteen scenarios and ends with a wishlist screen; the sandbox tile leads there too. The
full game is planned with 30+ scenarios, two more castes (nurse, digger) and digging.
No paid random rewards, no consumables.
