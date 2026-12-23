# GRAB A TAIL - plan (2026-12-23)

Universe 6019046692, place 17581720949. The older half-made version is only a reference; this is a rebuild.
Kept from it: the offline Roblox stand-in used for tests (tools/sim) and the frame viewer idea (tools/view).

## One sentence
Grab a sleeping animal's tail, get dragged down an endless road, leap from tail to tail, and see how far you hold on.

## Why this shape
- Current hits are "verb + animal", one number that grows with distance, rare animals further out
  (Snipe For Animals, Throw Food For Animals, Drag An Egg). The title and thumbnail explain the game.
- Rodeo Stampede (300M+ downloads) proved "leave the mount before it gets angry, land on the next one".
  No good version of that exists on Roblox; ours is the funny one, because you hang on behind.
- Ragdoll comedy and "with friends" games are the other two things growing right now.

## Lessons from Kervan
| Mistake | Rule here |
|---|---|
| Fun came after minutes | First tail in hand in under 10 seconds |
| Many buttons | One action: tap. One movement: left/right |
| Months of scope | One loop, polished; content is data |
| Loud or scary sounds | Quiet mix, funny sounds, music low |
| Forced tutorial | No tutorial screens, one line on the action button |

## Core loop (one run, 30 s to 5 min)
1. A sleeping animal lies in front of you. Tap GRAB. It wakes, looks back at you, bolts.
2. You are dragged behind it. Move left/right: collect coins, dodge rocks, pick up hitchhikers.
3. GRIP is the only bar. It drains by animal, more when the animal gets MAD (each has a patience time).
4. A ring on the road shows where you would land. Tap to LEAP; land the ring on another animal to grab its tail.
   Good landing = grip back. Perfect landing = more grip and coins. First time on a species = NEW TAIL, full grip.
5. Miss = tumble. While tumbling, one tap can still grab a tail that passes by (SCRAMBLE).
6. Grip 0 or no rescue = run over. AGAIN starts the next run in under 2 seconds.

## Surprises
- Human chain: hitchhikers (granny, chef, astronaut, viking...) and real friends hang on to your ankles. Longer
  chain = more coins and slower grip drain. Rocks knock the last ones off.
- Cannon in the hub: fires you into a friend's run, you land on the end of the chain.
- Nine tails: you wear the tails you win, up to nine, fanned out behind you. Each tail adds grip.
- Variants met on the road: Golden, Diamond, Rainbow (same animal, rarer, stronger tail).
- Every animal drags differently: speed, patience, weave and hops are data per animal.

## World
Hub: fairground in a valley (pond, giant tree island, orange bridge, waterfall, grey cliffs, snowy peaks).
Road, distance in metres (1 stud = 1 m):
| World | From | Animals |
|---|---|---|
| Meadow | 0 | Chicken, Pig, Sheep, Goat, Cow |
| Savanna | 2,500 | Ostrich, Zebra, Giraffe, Lion, Rhino, Elephant |
| Jungle | 7,000 | Capybara, Crocodile, Gorilla, Tiger |
| Snow Peaks | 13,500 | Penguin, Arctic Fox, Moose, Polar Bear, Mammoth |
| Dino Valley | 22,000 | Raptor, Triceratops, T-Rex, Dragon |
| The Moon | 33,000 | Every animal above, low gravity |
The Unicorn is rare (one in three hundred) and runs in every world. Simulated players reach Savanna in 1-2 minutes, Jungle in about 7, Snow in 15-20, Dino in 22-33, Moon in 32-45.
Reaching a world opens its gate in the hub: start there next time.

## Progress
- Grip: +1 per 20 m dragged. Worn tails add percent. Gloves (coins) slow the drain.
- Tail Book: species x 4 variants. Golden animal of the day. Daily gift.
- Boards: farthest, longest chain, most tails. No passive income, no loot boxes, no pop-ups.
- Passes: 2x Grip 199, 2x Coins 149, Lucky Herd 249. Products: second chance 19, coin packs 29 / 99 / 399.
- Badges: First Tail, Savanna, Jungle, Snow Peaks, Dino Valley. The Moon badge is still to be made (free badges
  are limited to five a day).

## Look
LihFolk stud voxel style for everything: animals, trees, cliffs. One stud texture, flat palette, soft sun.
UI: county fair (awning stripes, rosettes, ticket stubs), navy outline, cream cards, one lime action colour.

## Tech
- Voxel models are written in Python (tools/vox), exported as GLB with vertex colours, uploaded, and saved as
  .rbxm so the place file already contains them. No loading from the web at runtime.
- The road is built on each client from chunks. The runner's client simulates; it sends 12 states/s; the server
  owns seed, time, rewards and limits (speed, grip, herd index). Characters are anchored and posed on every client.
- R6 characters, built by the server, so everyone looks and flops the same.
- Targets: phone 30+ fps, under 250k triangles in view, server size 8.

## Steps
1. Voxel tool + animals. 2. World chunks + hub. 3. Run feel. 4. Hub, chain, cannon. 5. Progress, UI, saves.
6. Sounds, effects. 7. Tests (offline, cloud), publish, store page, icon. 8. Notes and report.

## Store page
Text in docs/STORE.md, pictures in assets/store. `tools/vox/poster.py` draws them from the game's own models and
road frames (`tools/sim/backs.luau`); `tools/storepage.py` uploads them and sets icon, game page and homepage pictures.

## Status
Version 9 is live since 2026-12-23. Not done by a tool: the Maturity and Compliance questionnaire, a play test on a
real phone, a real purchase, a real badge award.
