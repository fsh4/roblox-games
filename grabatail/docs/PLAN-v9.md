# GRAB A TAIL v9 plan (owner feedback of 2026-12-23)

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
