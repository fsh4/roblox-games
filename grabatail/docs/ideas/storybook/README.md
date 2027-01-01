# Storybook (live since place version 89, 2027-01-01)

Zone 12, after the Crystal Rift. Designed, modelled, coded and tested on a copy of version 52, then installed with `add.sh`. Do not run `add.sh` again: the zone is in `src`. Kept as the design record.

## The idea
You ride out of the world and into an open picture book. The road is paper on blue cloth, the hills are stacked books, the trees are quills and paper windmills, lamps and pencils stand where other zones have rocks.

## Numbers
| | Crystal Rift | Storybook |
|---|---|---|
| Starts at | 75 km | 100 km |
| Length | 25 km | 30 km |
| Rebirths for the gate | 7 | 8 |
| Grip drain | 3.2M | 20.4M |
| Coins on the road | x110 | x180 |
| Called pet, middle | 4.2M/s | 4.4M to 4.8M/s |
| Called pet, mean | 6.0M/s | gold page 4.8M/s, star page 8.5M/s, fifth page 22.5M/s |

With the same grip a ride goes 13.5 km in the Rift and 2.7 km here; with eight times that grip 37 km and 15 km (`tools/sim/storybal.luau`). A first visit reads one page, a strong player four or five.

## The rule of the zone: pages
Every 3 km two paper gates stand side by side. Gold: a plain creature, Golden or better. Star: a rare creature, any look. You choose by steering. Every fifth page is a last page with a 1 in 12 chance of The Unwritten, sure after 12 last pages without it. The server decides everything; a page pays once, in order, only when the ride can really be there (`tools/sim/storysafe.luau`).

## Creatures (11)
Rule from now on: every new zone ships with 9 to 12 creatures.

| Name | Rank | What it is |
|---|---|---|
| Chapterjaw | Rare | a book whose cover is a jaw |
| Blotopus | Rare | half octopus, half ink bottle |
| Snipbeak | Epic | a bird whose beak is a pair of scissors |
| Teapotamus | Rare | half hippo, half teapot, a tea bag for a tail |
| Beanstalker | Epic | a bean pod whose neck grew through a cloud and came back with a face |
| Castle Snail | Epic | a snail that carries a castle with people in it |
| Moon Jester | Legendary | day and night face, juggler |
| Clockoo | Legendary | a cuckoo clock that walked out, its pendulum is the tail |
| Lamp Moth | Mythic | a desk lamp that learned to fly |
| Oddle | Secret | a child's drawing with parts that do not match |
| The Unwritten | Eternal | blank paper that colours itself |

## Scenes
Each one uses a trick no older scene has: Moon Jester is a chain of match cuts on one circle, Clockoo is a clock face that fills the screen, strikes twelve and opens like two doors, Lamp Moth is a shadow play on a wall that falls over, Oddle is a flat drawing at eight frames a second that gets erased twice, The Unwritten is a pop-up book seen from the desk. Code: `src/client/Scenes/Tales.luau`.

## Adding it
1. `SP=<work folder> RBX_KEY_FILE=<key file> bash docs/ideas/storybook/add.sh` applies `storybook.patch`, builds the models, copies the index pictures from `images/` (11 creatures in 11 looks, page 7), uploads models and pictures, packs them and builds the place.
2. Full suite, `tools/assets_check.py fix`, save, `cloudtest.luau`, look for players, publish.
3. Update `PLAN.md`, the game description and the vault.

If the game changed a lot in between, conflicts are most likely in `src/shared/Data/World.luau` and `AnimalRigs.luau`: keep the game's side and let `addzone.py` and `addgate.py` write them again.

The index pictures expect the eleven creatures right after number 96 in `Animals.List`. If animals were added before them, run `tools/sim/cards.luau` and `tools/vox/icons.py animals` again.

## Not known before it runs in Roblox
- The Unwritten's blank look before its colours arrive: the picture tool here cannot show it.
- Frame rate on a weak phone.
- How loud the new music feels next to the other zones on a real speaker.
