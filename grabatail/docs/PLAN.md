# GRAB A TAIL - plan (version 9 design, live since 2026-12-23 as place version 10)

Universe 6019046692, place 17581720949. The first design is kept in `docs/archive/PLAN-v8.md`.

Order of work: 1 animals, 2 R15, 3 run, 4 lobby + pens, 5 UI + loading, 6 sound/VFX/light, 7 tests + publish + notes.

## What was wrong in v8 (own check of every picture)
- Eyes were plates in front of the face: they went into the snout, brows floated, three eye states shared planes.
- Head, legs and wings shared the body grid, so faces were coplanar (flicker) at every joint.
- Ellipsoid bodies made noisy one-brick steps. LihFolk critters are big rounded boxes, big heads, flush dark eyes with iris and two glints, blush.
- Lobby 272x256 and crowded: trees in the cannon and boards, bunting through roofs, props jammed at the gate, noisy lawn.
- Herd every 24-38 studs: 7-9 animals in view. Road half width 16.5.
- GRAB shown from 38 studs away; leap and swipe had no cooldown.
- Nothing to own or show: no pen, no reveal, no luck.
- UI: dark pills and cream panels, not the genre.

## Reference systems (videos + guides)
- Throw an Egg: strength -> height -> luck; zone bar I/II/III; reveal with "1 in N"; pets in a fenced pen pay per second; one big orange button; server timer bottom right.
- Snipe For Animals: 3-6 animals in view, marker over each; hit -> dice multiply the luck; size (Large, Huge, Massive) and mutation; pen with $/s, slot sign "8 > 10 $20K", yellow ground arrows, server banner for rare catches.
- Steal a Brainrot: one thing at a time, commons heavily weighted, timed server luck windows.

## Loop v9
1. Own pen in the lobby (8 pens, 8 players). Walk to the sleeping animals at the road, GRAB appears only when close.
2. Drag run: wider road, fewer animals, leap from one to the next. Every metre, perfect grab and rare tail raises LUCK (clover card, top right).
3. The run ends when the grip is gone, on a fall, or with HOME. You always bring home the animal you held last. HOME keeps the full luck, a fall halves it (push your luck, but nobody leaves with nothing).
4. Crate drops into the own pen: shakes, silhouette, size roll and skin roll, "1 in N", name.
5. It walks in the pen and pays coins per second. Slots 4 -> 16. Barn for the rest, sell in the panel.
6. Coins -> gloves (grip, reach, luck), slots. Further worlds -> rarer animals.
7. Every 8 minutes 90 s Lucky Stampede for all servers (small timer, bottom right): luck x2, golden odds x3.

## Rarity and luck
Rarity: Common, Uncommon, Rare, Epic, Legendary, Mythic. Weight inside a world: 40/27/17/9/5/2 style, plus Unicorn 1 in 300.
Size at the reveal: Normal, Big 1/4 (x2), Huge 1/20 (x5), Massive 1/150 (x15). Skin: Golden 1/25 (x3), Diamond 1/120 (x8), Rainbow 1/600 (x25). Chance = base * luck, capped at 60 %. A skin seen on the road is kept.
Luck = 1 + distance part + perfect grabs + glove + friends + pass + event. The server computes it from its own numbers.

## Cooldowns
Leap 0.9 s after a landing (button shows the ring), missed swipe 0.6 s and costs grip, new run 1.5 s after coming home, all buys 0.3 s.

## World
| World | From (m) | Own animals |
|---|---|---|
| Meadow | 0 | Chicken, Duck, Pig, Sheep, Goat, Cow ... |
| Savanna | 2,500 | Ostrich, Zebra, Giraffe, Lion, Rhino, Elephant |
| Jungle | 7,000 | Capybara, Red Panda, Peacock, Crocodile, Gorilla, Tiger |
| Snow Peaks | 13,500 | Penguin, Arctic Fox, Moose, Polar Bear, Mammoth |
| Dino Valley | 22,000 | Raptor, Ankylosaurus, Triceratops, T-Rex, Dragon |
| The Moon | 33,000 | Moon Bunny, Space Cat, Robo Dog, Axolotl, Moon Wolf, Star Whale; about half of the herd, the rest from every world |
37 animals with the Unicorn, 4 looks each: 148 tails in the album.

## Money
Income is settled on the server from the time that passed, the client only shows it. Pen 4 -> 16 spots, prices 500 ... 6B, barn 60, sell = 45 s of income.
Gloves 0 / 250 / 2,500 / 25K / 300K / 4M / 50M / 800M. Pace of a simulated player: 5 min $10-430/s, 4 h $1.8-4.5M/s with 16 spots and the last glove.

## Tech
- Avatars are R15 with one fixed height and width; every pose is written on the joints before physics.
- Voxel models: `tools/vox` (python) -> GLB -> Open Cloud -> `.rbxm` in `assets/models`, so nothing is loaded from the web at runtime.
- `tools/vox/check.py` looks for flicker (coplanar faces), loose parts and eyes that are not seated in the head.
- Offline play tests in `tools/sim`: tests, pens, economy, balance, panels, long, multi, tour, worlds, reveals, moon. `tools/shots.sh` draws their frames.
- `tools/cloudtest.luau` checks a saved version on a real Roblox server before it is published.
- Store pictures: `python3 tools/vox/poster.py <dir> icon_art t_rex t_pen t_moon home` from the frames of worlds 5, worlds 6, tour and first; `tools/storepage.py` uploads them.

## Open
Maturity and Compliance questionnaire (owner only), a play test on a real phone, a real purchase, a real badge award, a Moon badge (free badges are limited to five a day).
Ideas for later: trading between players, a weekly animal, a code box for social media.
