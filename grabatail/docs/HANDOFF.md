# Handoff: everything a new session needs

Written at version 41 (place version 75). This repository is public: no keys, no personal details, no notes about security gaps in here. The private half is in the owner's vault, folder `Grab A Tail Roblox Game`, note `39 Grab A Tail - devir`.

## 1. The game in one minute
A phone first Roblox game. The player walks up to a sleeping animal, grabs its tail and is dragged down a road. Grip runs down, so the player leaps to the next tail, dodges, and taps HOME before falling. At home the best catch opens in a crate, the others open small beside it. Pets stand in the pen and earn coins, also a little while offline. Coins buy gloves and pen levels, the gym trains grip, more grip reaches further zones. Rebirth resets coins and part of the grip, multiplies income and opens the next zone.

- Zones in road order and all numbers: `src/shared/Worlds.luau`. Animals: `Animals.luau`. Looks (mutations): `Mutate.luau`. Rarity: `Rarity.luau`.
- New players see parts step by step (`client/Unlocks.luau`): nest after rebirth 1 to 2, trading after 3.
- Style: thick studded toy bricks, voxel faces, few strong colours, real icons, no flat web look.

## 2. Where things are
| Topic | Server | Client | Shared numbers |
|---|---|---|---|
| Ride | `Runs`, `Naps` | `Run`, `RoadView`, `Rider`, `Rope`, `Camera` | `Sim`, `Herd`, `Road`, `Grip`, `Catch`, `Swing`, `Buck` |
| Money, pen | `Money`, `Pens`, `Data` | `Pen`, `PenButton`, `UI/Pets` | `Pens`, `Worth`, `Config` |
| Training | `Train` | `Gym`, `UI/GymBar` | `Stations`, `Config.Grip` |
| Rebirth, goals | `Rebirths`, `Goals` | `UI/Rebirth`, `UI/Goal` | `Rebirth`, `Goals` |
| Crates, films | `Runs` | `Crate`, `CrateKinds`, `Scenes/*` | `Curio`, `Mutate` |
| Events | `Calls`, `PawJar`, `PetEscape`, `TailTug`, `PetRace`, `Heist`, `Admin` | `Weather`, `Skies/*`, `EventRunners`, `UI/Events`, `UI/AdminEvents` | `Stampede`, `Jar`, `Tug`, `Conga`, `Race`, `Heist` |
| Trade, spares, fusing | `Trade`, `Ledger`, `Spares`, `Fuse` | `UI/Trade` | `Fuse` |
| Saves | `Data`, `ProfileStore`, `Sane` | `Store` | |
| Shop, passes | `Shop`, `Passes`, `Perks` | `UI/Shop` | `Products`, `Gloves`, `Perks` |
| Tutorial | `Learn` | `Lessons`, `Coach`, `Guide`, `UI/Pointer` | `Intro` |
| Input from players | `Main.server`, every module through one checked entry | `Net`, `Input` | |

Models are written in Python (`tools/vox`, one file per zone or theme, `vox.py` is the kit), uploaded once, ids in `assets/ids.json`. Tests are in `tools/sim`: `engine.luau` and `world.luau` fake Roblox, `suite.luau` starts two players against the real server code.

## 3. How events work (the next job)
`Stampede.luau` is the calendar. Everything comes from the clock and a seed, so every server shows the same event in the same second without sending messages.
- `Lanes`: Road every 8 minutes, Sky every 20, Lobby every 30, Admin never by itself. One event at a time per lane, lanes may overlap.
- `Kinds`: name, line, colour, icon, lane, `Rate` (chance within its lane), `Long` (seconds). The list is addressed by index in calls, looks and admin buttons, so only append.
- Now: Lucky, Golden and Giant Stampede (Road), Meteor Shower, Thunder Storm, Black Hole (Sky), Conga Line (Road), Pet Escape, Tail Tug, Pet Race and Sleeping Giant (Lobby), Coin Jar (Admin), Saturday Stampede (Saturday 17:00 UTC or admin).
- `Calls.luau` lets an admin start or stop any of them here or in all servers. The admin panel builds its tiles from `Kinds`.

To add one:
1. Append a row to `Kinds`, pick the lane, check that the chances of that lane still make sense and that the effect is felt without reading.
2. Effects on luck or coins go through `Stampede.lucky/coins/giant/hot` and are applied by the server. `Herd.pick` runs on both sides with the same seed: change it only there.
3. Sky and sound: a mood in `client/Skies/Moods.luau`, extra shapes in `client/Weather.luau` or `Skies`. Things that run along the road: `EventRunners.add`.
4. Icon: brick icon like the other `Ev...` icons, 64 px readable. Only icons in the corner, no countdown before the start.
5. Tests: `events`, `hack`, `festival`, `weather`, `riftsafe`, plus a case for every new message.
6. Look at it in a render on phone size with two other events running. More than four at once cover the grip bar on a phone.

Rules of the owner for events: do not remove existing ones, same on all servers, some admin only, each with its own chance, they may overlap, cooler and clearer than text plus colour. Road must stay visible. No lines flying at the camera.

## 4. Decisions that must not be undone
| Decision | Why |
|---|---|
| Server decides luck, looks, sizes, money, distance | Players called the ride messages directly and got free pets |
| Trades write in two steps with a ledger | Known item copying in other games |
| Saves use ProfileStore under `tails_v2` | The old store is only a backup source |
| Gloves can only be bought in order | Otherwise the middle of the game disappears |
| No rain, wind or speed lines, effects of looks stay near the animal | "I cannot see the road", asked for three times |
| No countdown before events, no quiz, no Sticky or Double Coins on the road | Removed by the owner |
| Training bonus only 2x | Higher ones were abused |
| Upgrade button sits on the pen sign itself | Asked for twice |
| After a ride: Back to pen is the big button, Go again the small one with the back icon | Was built the wrong way round once |
| Curiosity Blocks: a reel that rolls sideways, often the same result in a row, rare is rare | The first version gave too much |
| Rare films play only in the crate, first or second time only | Ride must not stop |
| Star Whale film is the benchmark for films | Others were called cuts without flow |
| New pets: bricks and voxels with better faces, never polished smooth | A smooth version was rejected |
| Rebirth opens the zone right after the one it asks for | It opened the Moon for Savanna players |
| Thumbnails are made by the owner | Generated ones looked like AI |

## 5. How the owner likes the work
- Turkish, warm, short, plain words. Writes fast with typos: take the sense, not the letter, and check the list once more before saying done.
- Order: read the list, look it up on the web, compare with your own idea, build the better one, test, look at pictures of it, publish, report.
- A report says what changed, what I think of it, what I do not like about it and what was not tested.
- Dislikes: big UI, generic fonts and colours, emoji, repeated questions, things half connected, bugs reported twice.
- Ask only if the answer changes the work. Ask before money, ads, new films, deleting.
- Wants to be told about problems nobody has reported yet.

## 6. Balance today
The ladder table is in `docs/PLAN.md`, version 41. Measure with `tools/sim/life.luau`, three runs side by side:
`lune run tools/sim/life.luau 0.6 2 1 1`. A normal player reaches rebirth 1 in 8 to 12 minutes, the last zone in 6 to 7 hours. Income: pen about 70%, rides 13 to 25%, goals early, road coins under 5%. If something new pays more than a tenth of the pen, run it again.

## 7. Open points
- Never tried on a real phone by the assistant: ask the owner for a clip after each big update.
- Nothing new to buy after about three hours. Secret Unicorn pays less than late Commons. Rebirths 8 to 11 give only numbers.
- A traded strong pet skips hours. Idea: refuse pets more than two zones ahead.
- The Reindeer season ends on 15 January 2027 and nothing follows.
- Only one goal is visible at a time.
- Waiting for a yes: shared rare animal, better models of the 12 most seen animals.

## 8. Things that cost time before
- `lint lines` must be 0, otherwise the game may not start. `slim.py` must run or loading gets 18 MB heavier.
- Asset moderation: a new image can stay invisible for players. `python3 tools/assets_check.py` and `tools/sounds_check.py` before publishing.
- Text size setting of the phone changes UI: `TextLock.luau` handles it, use `Kit`.
- Somebody else may publish from Studio. If the live version is not the last one in `docs/PLAN.md`, do not publish over it: look first what changed.
- The cloud test reports `FAIL products` until the live pass prices match `Products.luau`.
- Old servers keep running the old version. Restart only when nearly nobody plays.
- `tools/run/models.sh` takes about five minutes. Run it in the background and only if renders with animals are needed.
