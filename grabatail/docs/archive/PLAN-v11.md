# GRAB A TAIL - plan (version 11 design)

Universe 6019046692, place 17581720949. Older designs: `docs/archive`.

## Version 11 (this round)
What the owner said about v10: wrong mood, washed out light, broken river and wheel, cannon in front of the shop, pens glued together and too small, music does not fit, UI in the wrong places.

### Measured in the owner's clips and places
| | Snipe For Animals | Throw Food For Animals | ours v10 | ours v11 |
|---|---|---|---|---|
| players per server | 6 | 5 | 8 | 6 |
| pen, first level | 38 x 36, step 40 | 47 x 47, step 50 | 28 x 28, step 30 | 38 x 36, step 48 |
| pen, last level | 38 x 75, grows to the back | 47 x 69 | 28 x 52 | 38 x 72 |
| cap sign | "8 > 10, $20K" at the gate | same | hidden | "MAX PETS 6 > 8" + price at the gate |
| shops | both sides of the start line, dashed zone in front | tents at the front corners | side walls, cannon in front | both sides of the start line, dashed zone, opens by itself |
| grass on screen | hue 107, saturation 0.95 | hue 110, 0.95 | hue 86, 0.43 | base colour of the clip, same light |
Steal a Brainrot: 8 bases, 10 spots each, more floors by rebirth. Grow a Garden: plot grows to three sides, never to the front, so the gate never moves; three buttons (Seeds, Garden, Sell) on the upper edge bring you there.

### Decisions
1. Light: settings of the Snipe place (no sun shadows, exposure 0.5, no environment light), so colours on screen are the colours we paint. Own block-cloud sky. Dot shadows under animals.
2. Lobby: road gate in the middle of the front wall, GLOVES left and SELL right of it, tunnels further out, boards on the left wall, statue and cannon on the right side with free space around. Brown brick cliffs with grass hanging over the edge.
3. Pens: six, 10 studs apart, waterfall in the middle gap. Raised floor, real gate, a barn at the back that grows with the level, own fence per level. Animals are bigger, Massive ones are as big as the barn.
4. River: strips of falling water that move, foam blocks, stream with moving lines and stones, sound of the fall.
5. UI: windows as white studded sheets with ears and a tail (every window is an animal), PEN ROAD SHOP SELL stuck to the upper edge, stats as three clean rows bottom left.
6. Sound: voice at the grab, quiet voices in the pens, songs only where they belong.
7. Start: the sleepy face opens its eyes with every swing.
8. First minutes: one short line at the top, chevrons on the ground, hand on the button, HUD parts appear when they are needed.
Discovery (creator docs, June 2026): play-through rate and first play bounce count most, then play days in 28 days. So the first grab must happen in the first 20 seconds.

### Built in this round
- `Dial.luau`: the start meter is the sleepy face of the animal, its own tail is the needle, the mouth is the gauge.
- `Guide.luau`: lobby steps read from the profile (grab, new pet, first glove, ride), ends by itself. Side buttons and the upper tabs stay hidden until the first ride is over.
- Zones in front of the stalls (`Hub.luau`): shop and trader open when you walk up, stay shut after closing until you leave (`tools/sim/zones.luau`).
- Own avatar waits next to the crate and cheers, pets play in the pen, shopkeepers look at you.
- Resting animals on the client are capped at 36, so long sessions stay flat.
- Live as place version 15, server size 6.

## Reference systems (videos + guides)
- Throw an Egg: strength -> height -> luck; zone bar I/II/III; reveal with "1 in N"; pets in a fenced pen pay per second; one big orange button; server timer bottom right.
- Snipe For Animals: 3-6 animals in view, marker over each; hit -> dice multiply the luck; size (Large, Huge, Massive) and mutation; pen with $/s, slot sign "8 > 10 $20K", yellow ground arrows, server banner for rare catches.
- Steal a Brainrot: one thing at a time, commons heavily weighted, timed server luck windows.

## Loop v9
1. Own pen in the lobby (6 pens, 6 players). Walk to the sleeping animals at the road, GRAB appears only when close.
2. Drag run: wider road, fewer animals, leap from one to the next. Every metre, perfect grab and rare tail raises LUCK (clover card, top right).
3. The run ends when the grip is gone, on a fall, or with HOME. You always bring home the animal you held last. HOME keeps the full luck, a fall halves it (push your luck, but nobody leaves with nothing).
4. Crate drops into the own pen: shakes, silhouette, size roll and skin roll, "1 in N", name.
5. It walks in the pen and pays coins per second. Max pets 6 -> 18 in 7 pen levels. Barn for the rest, sell in the panel.
6. Coins -> gloves (grip, reach, luck), slots. Further worlds -> rarer animals.
7. Every 8 minutes 90 s Lucky Stampede for all servers (small timer, bottom right): luck x2, golden odds x3.

## The start: the tail is the meter
The animal sleeps at the line, its tail swings through a ring in front of the player. One tap: perfect inside 0.38, good inside 0.74 of the swing, else a slip (the animal still wakes and runs, without a boost).
Waiting pays: the swing speeds up in three steps, x1 (0.8 s), x2 (0.57 s), x3 (0.43 s). After the last swing it wakes up by itself. First run is slower (1.1 / 0.85 / 0.65 s).
Boost = 0.35 ... 0.95 extra speed for 1.2 ... 2.6 s, no grip loss, rocks break. A perfect start also sets the combo to its level. 50 ms are forgiven for touch delay. All numbers live in `src/shared/Swing.luau`, checked by `tools/sim/swing.luau`.

## Sound
`Recordings.luau` (Roblox licensed recordings by id and window), `Voices.luau` (takes and pitch for all 37 animals), `Mix.luau` (target loudness), `Loudness.luau` (measured, generated by `tools/audio/levels.py`), `Sound.luau` (groups Effects > Hits, Beds; Music, which makes room for the hits).
Music: fair in the lobby, muffled while the tail swings, opens on the start, one song per world, own song for the Lucky Stampede, slows down and gets dull when the grip ends.
Leap = swoosh, latch, voice of the new animal and a note that climbs with the combo.
Checks: `tools/audio/check.py` (nothing asked for is missing), `tools/sim/ear.luau` + `tools/audio/mixdown.py` (one minute of play mixed offline, loudness of every layer), `tools/cloudears.luau` (every sound loads on a real server).

## Rarity and luck
Rarity: Common, Uncommon, Rare, Epic, Legendary, Mythic. Weight inside a world: 40/27/17/9/5/2 style, plus Unicorn 1 in 300.
Size at the reveal: Normal, Big 1/4 (x2), Huge 1/20 (x5), Massive 1/150 (x15). Skin: Golden 1/25 (x3), Diamond 1/120 (x8), Rainbow 1/600 (x25). Chance = base * luck, capped at 60 %. A skin seen on the road is kept.
Luck = 1 + distance part + perfect grabs + glove + friends + pass + event. The server computes it from its own numbers.

Lobby walk speed is `Config.Walk` = 20.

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
Income is settled on the server from the time that passed, the client only shows it. Pen 6 -> 18 pets, level prices 0 / 900 / 25K / 400K / 8M / 200M / 5B, barn 60, sell = 45 s of income.
Gloves 0 / 250 / 2,500 / 25K / 300K / 4M / 50M / 800M. Pace of a simulated player: 5 min $10-430/s, 4 h $4.7-9.5M/s with 18 pets and the last glove.

## Tech
- `Guard.luau` runs every lobby and ride part on its own, so one error cannot stop the others. `Run.watch` brings a player who is stuck for 9 s back to the lobby. The first time an error shows up it is printed as `[Guard]` in the F9 console.
- Avatars are R15 with one fixed height and width; every pose is written on the joints before physics.
- Voxel models: `tools/vox` (python) -> GLB -> Open Cloud -> `.rbxm` in `assets/models`, so nothing is loaded from the web at runtime.
- `tools/vox/check.py` looks for flicker (coplanar faces), loose parts and eyes that are not seated in the head.
- Offline play tests in `tools/sim`: tests, pens, economy, balance, panels, long, multi, tour, worlds, reveals, moon, swing, aims, ear, back (falls and homes in a row, then the lobby UI and shop must work), rescue (breaks 18 functions on purpose, the player must still get back to a working lobby), savanna (new player reaches it for the first time), chain (many short rides). `tools/shots.sh` draws their frames.
- `tools/cloudtest.luau` checks a saved version on a real Roblox server before it is published.
- Store pictures: `python3 tools/vox/poster.py <dir> icon_art t_rex t_pen t_moon home` from the frames of worlds 5, worlds 6, tour and first; `tools/storepage.py` uploads them.

## Open
Maturity and Compliance questionnaire (owner only), a play test on a real phone, a real purchase, a real badge award, a Moon badge (free badges are limited to five a day).
Ideas for later: trading between players, a weekly animal, a code box for social media.
