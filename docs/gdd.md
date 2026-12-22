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
- Some scenarios limit how many cards the board holds at all (Eight Cards).

Conditions (16): Has food, No food, Sees food, At nest, Smells A / B / C, Sees foe, Hungry,
1 in 4 (a per-ant mood that changes every few seconds), Low stock, Bad sky (storm or frost is
coming or here), Far out (a long way from the nest), Scout (every third ant, for life), Hurt
(half the strength gone), Barrier (next to clay or water that can be worked on).

Actions (11): Wander, Grab, Drop, Go home, Follow A / B / C, Attack, Flee, Dig, Bridge.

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

A 96 x 60 grid of soil seen from above: rocks, a nest, food piles (some regrow). With hunger
on, ants far from home starve unless a rule sends them back to eat. The nest raises new ants
from stock in scenarios that allow it. Ants close to the nest heal slowly.

Barriers are worked on by the ants themselves:

- Clay: an ant with the Dig card gnaws through the nearest clay. A tunnel stays open.
- Water: an ant with the Bridge card lies down in the stream and becomes a stone of a living
  bridge two ants wide. It never comes back and counts as lost. About ten ants span a stream.

Weather comes on a timer and warns seven seconds ahead (card: Bad sky):

- Storm: the river bed floods and drowns everybody in it.
- Frost: everybody farther than five cells from the nest may freeze every second.

Rivals:

| Rival | Behavior | The answer |
|-------|----------|------------|
| Beetle | patrols one spot, strong | soldiers, guided by trail B |
| Raider | walks to the nest and steals food | guards near the nest |
| Stag beetle | marches on the nest, heavy armor | many soldiers, hurt ones go home |
| Spider | hunts what comes near, one bite kills a worker | workers flee, soldiers in a group |
| Antlion | sits in its pit, cannot be worn down | walk around it |
| Red nest | sends raiders until it is torn down | lead the soldiers there and keep them there |

## Scenarios

### What the player does

Teaching a card needs a filled board, inventing needs an empty one. So only the first chapter
fills gaps. From "Empty Board" on (scenario 8) the board starts empty in almost every
scenario, all cards learned so far are in the tray, and the map asks a question instead of a
slot. To keep the empty board from being tedious, "My last board" lays out the program of the
last scenario with one press.

Three things keep solutions open:

- New cards come one or two at a time and change what the old ones are good for. Trail B is a
  way home in Breadcrumbs, an alarm in Alarm! and a road to the enemy in The Red Nest.
- Every scenario has at least two known winning programs of different size (reference and
  lean). Where the reference wins by speed, the lean one wins with fewer cards.
- The plain forager with plain guards, the program of the first hour, still passes Beetle Road and
  sometimes four others; the other 13 scenarios from chapter 3 on beat it on every seed.

### The campaign

| # | Scenario | Chapter and ground | The question | New cards |
|---|----------|--------------------|--------------|-----------|
| 1 | First Crumbs | 1 Leaf Litter | what is a rule | Wander |
| 2 | Homeward | 1 | WHEN: a condition | Has food, Go home |
| 3 | The Highway | 1 | laying a trail | Trail A |
| 4 | Follow Your Nose | 1 | using a trail | Smells A, Follow A |
| 5 | Order Matters | 1 | first match wins | - |
| 6 | Two Ifs | 2 Moss Meadow | two conditions must both hold | No food, At nest, Drop |
| 7 | Your Own Road | 2 | three rules together | - |
| 8 | Empty Board | 2 | the whole forager from nothing | Grab |
| 9 | Eight Cards | 2 | which cards can go, when only eight fit | Sees food |
| 10 | Breadcrumbs | 2 | get home without a Go home card | trail B |
| 11 | Beetle Road | 3 Dark Wood | a second caste | Sees foe, Attack |
| 12 | Alarm! | 3 | one caste signals the other | Flee |
| 13 | Stag Party | 3 | an enemy stronger than one soldier | Hurt |
| 14 | The Web | 3 | two hunters in a gap, few losses | - |
| 15 | The Long Haul | 4 Dry Bank | ants that must eat | Hungry |
| 16 | Sand Traps | 4 | a danger nobody can fight | - |
| 17 | Short Leash | 4 | stay close | Far out |
| 18 | A Few Brave Ants | 4 | not everybody has to search | Scout, 1 in 4 |
| 19 | Behind the Wall | 5 Clay and Water | the map can be changed | Barrier, Dig |
| 20 | Living Bridge | 5 | a way that costs ants | Bridge |
| 21 | Storm Season | 5 | get out in time | Bad sky |
| 22 | Water and Clay | 5 | six rules for eight jobs | - |
| 23 | First Frost | 6 First Frost | home before the frost | - |
| 24 | Winter Larder | 6 | frost and hunger together | - |
| 25 | The Red Nest | 6 | attack a base | - |
| 26 | Siege | 7 The Hollow | soldiers that dig | - |
| 27 | The Long Night | 7 | frost, spiders and raiders, two castes | - |
| 28 | The Red Queen | 7 | everything: bridge, wall, two red nests | - |

The Red Queen is the end of the campaign. After it the ending plays: the grown colony at
work in the morning, three sentences, the stars and leaves of the campaign, and the credits.

The starting board always loses and a reference solution always wins on three seeds (checked
by a test for every scenario). First win is expected inside two minutes: the first scenario
needs one card, and a ghost hand shows where it goes.

### Goals that invite another try

A win gives up to three stars: the goal, the par time, the par card count. Scenarios with
danger have one more goal, the leaf: win with next to no lost ants (`par_losses`; ants in a
bridge count). Fast programs send everybody, careful ones do not, so the leaf and the time
star often ask for different boards. Stars and leaves are collected over all wins, and each
gives one royal jelly. The result shows time, cards and losses beside par, the own best and
what is known to work.

### Help

`HintLadder` compares the board with the reference solution and finds the next open step. It
shows it in three levels: a nudge in words, the marked slot, and the card with a ghost hand.
It climbs when the player asks (Hint button, H, right stick click), after 40 seconds of a
running colony without progress, and after a loss. A finished step resets it to the nudge.
On a board that starts empty (from Empty Board on) it stays quiet until the player asks,
because another program than the known one may be on its way; a click on "My last board" lays out
the cards of the scenario before.
When all rules are there in the wrong order it points at the arrow that moves one up.

### Why did it fail

`ColonyDiagnosis` looks at the lost run (food picked up, dropped, delivered, causes of death,
idle ants) and at the board and names the first thing that explains the result in one line,
for example "Ants carry food, but no rule brings it home." The result stands beside the board,
which stays bright, with the next open step in words and the hint hand on the slot.

### Why improve

A win names one next goal: the par time, the par card count, or, with all three stars, the
smallest card count that is known to work (`ScenarioDef.spare`, played by the balance test).
Most scenarios have such a lean program. Example: in "Two Ifs" the reference solution has 12
cards, 11 are enough.

Sandbox: all cards, both castes, beetles, a growing colony up to 2000 ants, no goal.

## Meta

- Colony map: one page per chapter with the painted maps along an ant trail; scenarios open one
  after another, stars, the leaf and the best card count are shown.
- Hatchery: royal jelly buys the sandbox (4) and ant colors (2 to 12). Fixed prices, no
  randomness, no real money.
- Fewest cards leaderboard per scenario through `Platform.backend`.
- Colony codes: the Share button turns a program into a text like
  `FORMIC-586E-0AT1-1JMF-004P-B8`. A code from somebody else is pasted from the clipboard,
  checked (length, alphabet, version, checksum, every card) and loaded as far as the
  scenario allows; the dialog says how many cards were left out before anything changes.

## Look and sound

The ground is painted once per map: soil grain, moss, roots, twigs, leaf litter, pebbles,
grass, mushrooms and a nest mound, in eight palettes (`Biome`: loam, moss, autumn, sand, river,
dusk, frost, hollow). Light drifts over it as if through leaves. Ants are cream with a dark rim and slightly
different shades, so they stay readable on every ground and inside a crowd.

Crowds: ants keep to the right, walk around each other and spread further sideways the more
there are, so a busy trail is a road with two directions. Trails are glowing droplets, wider
and brighter with traffic. Crumbs are carried high in front of the head and pile up around
the entrance, which glows while food comes in. The camera zooms (wheel, triggers, pinch, the
+ and - buttons) and pans (drag, W A S D, right stick, two fingers).

Cards are cream tiles with a colored top edge per kind (blue conditions, orange actions,
trail colors for markers), icons drawn in code. They are things: a thick tile that rises under
the pointer, hangs and swings while it is carried, flies when it is placed with a click, and is
pressed into its recess with a wooden knock. The rule that runs lights its number, sparks run
along its arrow, and the picked ant carries a bubble with the same number. Display font
Grandstander, body font Outfit.

All sounds are synthesized in layers: a bed of soil rumble and crickets, footsteps that grow
with the number of ants, a glassy shimmer while a trail is used, a wooden card snap, a plop
per crumb that climbs with the goal, a chord for the win. The music is calm and earthy:
kalimba, plucked strings, a soft pad and small percussion in layers that come in with the
traffic, and a drone with a heartbeat for enemies and storms (`docs/music.md`). Reduced motion and screen shake
settings are respected.

## Business model

Premium on Steam with a free demo; on mobile free to try with one unlock. The demo holds
the first two chapters (ten scenarios) and ends with a thank you screen, which has a wishlist
button once the game has a store page; the other chapters and
the sandbox tile lead there too. No paid random rewards, no consumables.
