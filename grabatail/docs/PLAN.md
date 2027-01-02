# GRAB A TAIL - plan (version 13)

Universe 6019046692, place 17581720949. Older designs: `docs/archive` (v11 with the clip measurements).

## Version 13 (owner's play test on a phone)
| Complaint | What was done |
|---|---|
| Blank screen after a ride | A slow server answer could open the crate show over the lobby. Every ride now has its own token, late answers only update the profile, and a watcher repairs the lobby. Client faults are stored in the DataStore `Faults` (key `v<PlaceVersion>`). |
| Flicker at the start and on the chest | Parts were left at the origin for a frame or doubled. `tools/sim/stray.luau` finds them: 7 in version 12, 0 now. |
| Crate scene | A round wooden stage in the real lobby, dusk behind the animal, other players hidden for that moment. |
| Training bar inside the pen | On the lawn opposite the pen gate, dashed white ring. |
| HOME button | Orange pill with the pack's return arrow, top bar row at the left. |
| Settings button | Dark circle in the top bar row (`Kit.Bar`, TopbarSafeInsets). |
| Bull timer | Small dark pill above the jump button. |
| Fist icon | Pack icons: pink bolt for Grip, white hand on Grab. |
| Fat characters | Everyone keeps their own body. Scales are clamped to Roblox's own default ranges; only a body outside 4-6.8 high, 5 wide, 2.6 deep becomes the plain one; accessories over 6 studs are left out. Poses read the real joints, so hands and feet still fit (`Pose.own`, `Pose.shift`). |

The game belongs to the group Saz Games (273225384): new assets must be uploaded to the group, assets of the user account do not load.
Next: the admin panel.

## Version 12
The owner approved the research list and left every open answer to us ("answer them yourself, take what fits the balance"). Hard wishes: trailer 1 -> 3, a bigger crate show with nothing in front of the camera, a clean skip setting, coloured global chat line for very rare wins, 3 new looks, a training station like the Folk pull-up pack, better VFX and SFX.

### Decisions
| Item | Decision | Why |
|---|---|---|
| A1 trailer | YES. Hold an animal long enough (1.5 s Common ... 5 s Secret, more for skins) and it is tamed. Little carts on a rope behind the player, one per animal: 1, second at 2,500 m, third at 7,000 m. Full: the least valuable one hops off. | last-held only made 36 % of the best animal; Rodeo Stampede keeps every animal you befriend |
| A2 HOME or fall | HOME = every cart, full luck. Fall = only the best one, half luck. Nothing tamed = the one you hold. | push your luck, nobody leaves with nothing |
| A3 + B3 + B7 show | Own stage far away from the lobby, only for the player who opens. Crate, black silhouette, "1 in N" that multiplies with every step, size steps, flash, name. Length by odds. Several crates: worst first, quick; best last, full. | clips 1-5 use the same grammar |
| B4 skip | Tap skips one step. Setting "Crate show": Always / 1 in 1K+ / 1 in 100K+ / Never. | |
| B5 news | banner and coloured chat line in the server from 1 in 10,000; all servers from 1 in 100,000 (rate limited) | 1 in 1,000 would be a line every 24 s |
| B6 photo | later (needs a permission window each time) | |
| C1 odds | unchanged, competitors sit at the same numbers | |
| C2 first luck | third run at the latest gives one Golden crate; one Rainbow walks by in run 4 | |
| C3 pity | every 10th crate is a gold crate with 2x luck, horseshoe with ten nails shows the way | Sol's RNG does it every 10th roll |
| C4 + J1 odds | "Odds" window: skins, sizes, ranks, with and without own luck. Luck pass hidden where paid random items are restricted. | Roblox rule |
| C5 looks | Candy 1/60 x5, Lava 1/300 x14, Galaxy 1/6,000 x100, plus size Titanic 1/1,500 x50 | gaps in the ladder Golden 1/25 x3, Diamond 1/120 x8, Rainbow 1/600 x25 |
| A4 prices | pen levels and gloves x4 (checked with `tools/sim`) | three carts triple the income |
| B1 bell | rare skins ring from their side, light pillar in the colour of the skin | |
| B2 Rush | grabbing a Rainbow, Shocked, Yin Yang, Galaxy or Void (since v32): slow motion, 2-3 s fast, no grip loss, obstacles break, coins x1.5 | |
| D1 D2 | lucky chest every 900 m; magnet, golden horseshoe, helmet, balloon | |
| D3 | one rolling thing per world with a warning circle | |
| D4 | sign every 500 m, flag at the own record | |
| D6 E2 | Smashers earn coins from obstacles, near miss pays | |
| F1 training | pull-up station in the own pen, six bars, one per world; reps give Grip; next world shown as "640 / 900" | Snipe: dummy next to the plot with the price sign of the next one; Steal an Egg: treadmill in the base |
| G1 | the 8 minute stampede changes: Lucky (2x luck), Golden (more gold on the road), Giant (bigger animals) | |
| later | trading, merge, rebirth, quests, notifications, ads, fourth cart pass | |

## Reference systems (videos + guides)
- Throw an Egg: strength -> height -> luck; zone bar I/II/III; reveal with "1 in N"; pets in a fenced pen pay per second; one big orange button; server timer bottom right.
- Snipe For Animals: 3-6 animals in view, marker over each; hit -> dice multiply the luck; size (Large, Huge, Massive) and mutation; pen with $/s, slot sign "8 > 10 $20K", yellow ground arrows, server banner for rare catches.
- Steal a Brainrot: one thing at a time, commons heavily weighted, timed server luck windows.

### State: live as place version 19 (2026-12-23)
- Station: `Pens.gym(index)`, right wall of the pen, front to the middle; animals keep out of it (`Pens.keep`). Client `Gym.luau` and `UI/GymBar.luau`, server `Train.luau`. A rep takes 2.2 s, a tap makes it 1.05 s, 900 s without a real tap ends it.
- After the crate show the player stands inside the own pen and looks at the new animal; the camera stays inside the fence.
- If the crate show breaks, `Crate.bail` opens the result card, so nobody is stuck.
- The stampede sign says what is on: "3x rare looks", "3x road coins", "3x big animals".
- Checked: offline tests, 18 broken-on-purpose parts, 8 bot sessions in all six worlds, 24 crate shows in a row (no growth), cloud test, 123 of 123 sounds on a real server. Not checked: a real phone, the all-servers chat line with two live servers, a real purchase.

## Loop v12
1. Own pen in the lobby (6 pens, 6 players). Walk to the sleeping animals at the road, GRAB appears only when close.
2. Drag run: hold an animal until it is tamed, it hops into a cart (1, second at 2,500 m, third at 7,000 m), leap to the next. Metres, perfect grabs and rare tails raise LUCK.
3. HOME brings every cart plus the animal in hand with full luck. Fall or no grip: only the best one, half luck.
4. Crate show on its own stage: worst first and quick, best last and full.
5. The animals walk in the pen and pay coins per second. Max pets 6 -> 18 in 7 pen levels. Barn for the rest, sell in the panel.
6. Coins -> gloves, pen, pull-up bars. Further worlds -> rarer animals.
7. Every 8 minutes 90 s Stampede for all servers: Lucky, Golden or Giant.

## The start: the tail is the meter
The animal sleeps at the line, its tail swings through a ring in front of the player. One tap: perfect inside 0.38, good inside 0.74 of the swing, else a slip (the animal still wakes and runs, without a boost).
Waiting pays: the swing speeds up in three steps, x1 (0.8 s), x2 (0.57 s), x3 (0.43 s). After the last swing it wakes up by itself. First run is slower (1.1 / 0.85 / 0.65 s).
Boost = 0.35 ... 0.95 extra speed for 1.2 ... 2.6 s, no grip loss, rocks break. A perfect start also sets the combo to its level. 50 ms are forgiven for touch delay. All numbers live in `src/shared/Swing.luau`, checked by `tools/sim/swing.luau`.

## Sound
Tame, Room, Rush, Near, Gate, Power, Chest, Bell, Heart, Step and Rep are built from lumina-sfx by `tools/audio/lumina.py`.
`Recordings.luau` (Roblox licensed recordings by id and window), `Voices.luau` (takes and pitch for all 37 animals), `Mix.luau` (target loudness), `Loudness.luau` (measured, generated by `tools/audio/levels.py`), `Sound.luau` (groups Effects > Hits, Beds; Music, which makes room for the hits).
Music: fair in the lobby, muffled while the tail swings, opens on the start, one song per world, own song for the Lucky Stampede, slows down and gets dull when the grip ends.
Leap = swoosh, latch, voice of the new animal and a note that climbs with the combo.
Checks: `tools/audio/check.py` (nothing asked for is missing), `tools/sim/ear.luau` + `tools/audio/mixdown.py` (one minute of play mixed offline, loudness of every layer), `tools/cloudears.luau` (every sound loads on a real server).

## Rarity and luck
Rarity: Common, Uncommon, Rare, Epic, Legendary, Mythic. Weight inside a world: 40/27/17/9/5/2 style, plus Unicorn 1 in 300.
Size at the reveal: Normal, Big 1/4 (x2), Huge 1/20 (x5), Massive 1/150 (x15), Titanic 1/1,500 (x50).
Look: Golden 1/25 (x3), Candy 1/60 (x5), Diamond 1/120 (x8), Lava 1/300 (x14), Rainbow 1/600 (x25), Galaxy 1/6,000 (x100). Chance = base * luck. A look seen on the road is kept. All chances are in the "Odds" window (Tail Index).

Luck = 1 + distance part + perfect grabs + glove + friends + pass + event. The server computes it from its own numbers.

Lobby walk speed is `Config.Walk` = 20.

## Cooldowns
Leap 0.9 s after a landing (button shows the ring), missed swipe 0.6 s and costs grip, new run 1.5 s after coming home, all buys 0.3 s.

## World
| World | From (m) | Own animals |
|---|---|---|
| Meadow | 0 | Chicken, Duck, Pig, Sheep, Goat, Cow ... |
| Savanna | 3,000 | Ostrich, Zebra, Giraffe, Lion, Rhino, Elephant |
| Jungle | 8,500 | Capybara, Red Panda, Peacock, Crocodile, Gorilla, Tiger |
| Snow Peaks | 16,500 | Penguin, Arctic Fox, Moose, Polar Bear, Mammoth |
| Dino Valley | 27,000 | Raptor, Ankylosaurus, Triceratops, T-Rex, Dragon |
| The Moon | 40,000 | Moon Bunny, Space Cat, Robo Dog, Axolotl, Moon Wolf, Star Whale; about half of the herd, the rest from every world |
37 animals with the Unicorn, 7 looks each: 259 tails in the album.

## Money
Income is settled on the server from the time that passed, the client only shows it. Pen 6 -> 18 pets, level prices 0 / 1.5K / 60K / 1.5M / 32M / 800M / 20B, barn 60, sell = 45 s of income.
Gloves 0 / 500 / 10K / 100K / 1.2M / 16M / 200M / 3.2B. Bars 0 / 1.2K / 75K / 2.5M / 60M / 1.5B, Grip per rep 2 / 5 / 11 / 26 / 55 / 130.
Pace of a simulated player (`tools/sim/life.py`, skill 0.6): 146 coins/s after 5 min, 1K after 10, 21K after 30, 464K after 60, 10.7M after 2 h, 22M after 3 h.

## Tech
- `Guard.luau` runs every lobby and ride part on its own, so one error cannot stop the others. `Run.watch` brings a player who is stuck for 9 s back to the lobby. The first time an error shows up it is printed as `[Guard]` in the F9 console.
- Avatars are R15 with the player's own body inside limits; every pose is written on the joints before physics.
- Voxel models: `tools/vox` (python) -> GLB -> Open Cloud -> `.rbxm` in `assets/models`, so nothing is loaded from the web at runtime.
- `tools/vox/check.py` looks for flicker (coplanar faces), loose parts and eyes that are not seated in the head.
- Offline play tests in `tools/sim`: tests, pens, carts, gym, stage, trailer, balance, panels, long, multi, tour, worlds, reveals, moon, swing, aims, ear, back (falls and homes in a row, then the lobby UI and shop must work), rescue (breaks 18 functions on purpose, the player must still get back to a working lobby), stray (parts at the origin or doubled), monkey (random presses with a slow server), savanna (new player reaches it for the first time), chain (many short rides). `tools/shots.sh` draws their frames.
- `tools/cloudtest.luau` checks a saved version on a real Roblox server before it is published.
- Store pictures: `python3 tools/vox/poster.py <dir> icon_art t_rex t_pen t_moon home` from the frames of worlds 5, worlds 6, tour and first; `tools/storepage.py` uploads them.

## Version 14 (place version 23)
- Uploads of the group are Restricted: `tools/cloud.py` grants every upload to the game, and `tools/assets_check.py fix` is run before each publish. The client reports pictures and meshes that did not load ("Assets" in the Faults store).
- Coming home: `Menu.wrong` checks every lobby group ten times a second and `Menu.mend` puts it back, `Modal.mend` clears a window nobody can see, the result card closes with a tap beside it or after 20 s. `tools/sim/blank.luau` breaks these on purpose.
- Ride: a swap keeps 95% of the speed (100% when perfect), worlds are longer, and inside each world help gets rarer while rocks, speed and gaps grow (`Config.Pace`, `Worlds.part`). `tools/sim/pace.luau` measures it. Old saves are moved to the longer road once (`Profile.Long`).
- Words during a ride use one small line under the distance (`Hud.word`, ranked, one at a time). Events are frameless icons with their time in the bottom right corner (`UI/Events.luau`, `Events.add` for each new one).
- Passengers are 12 mini figures (`Mini.luau`, `Buddy.luau`, `tools/vox/minis.py`) on a trail measured along the ground, `tools/sim/crew.luau` measures how smoothly they move.

## Version 15 (place version 24)
- Light: lower exposure and ambient in every world, less bloom, so phones do not blow out (`Worlds.luau`, `default.project.json`).
- Lobby is wider with the same parts in the same order (`tools/vox/hub.py`), start animals are only drawn for their owner.
- Ride Together: the cannon opens a list of riders (5 free places each), one press loads the player into the cannon and shoots them onto the ride. A passenger throws one snack at a time with a cooldown, no tapping (`Crew.luau`, `UI/Riders.luau`).
- Friends: +10% coins per friend in the server (5 at most), invite gifts through `ReferredByPlayerId`, paid to the host after the guest's first ride, also when the host is offline (`Social.luau`, DataStore "Invites").
- Bubbles while training: 2x to 6x for 10 s, the server picks, times and pays them (`Bubbles.luau`, `Train.luau`).
- Trade (6 for 6, 1.5 s wait after each change, 3 s countdown, pets are checked again at the swap), daily quests, rebirth (up to 10), codes, the Reindeer until 2027-01-15 (`Season.luau`).
- Admin panel: `Powers.luau` names the group and the lowest rank (254). The server asks Roblox for the rank on join and every 2 minutes, a check older than 5 minutes does not count. The button is only made after the server says yes, the client is never believed. Strangers who send admin calls are kicked after three. Every action is logged (DataStore "AdminLog").
- Notifications: `Notify.luau` is off until the owner makes a notification string and sets `GIFT` and the secret NOTIFY_KEY.
- `tools/sim/extras.luau` has 58 checks for all of this, `tools/sim/yard.luau` draws a walking pet up close.

## Version 16 (place version 26)
- Saves: ProfileStore (`Config.SaveKey` tails_v2) with session locking. The first visit copies the old save out of tails_v1, which is only read. No session means play without saving, never a second copy.
- Trade: opens at 1,500 grip (the number on the HUD) or one rebirth. Every animal has a unique tag. Both sides save the pending swap, then one record in `Trades_v1` decides Commit or Abort for both (`Ledger.luau`), so a crash between two saves cannot copy an animal.
- Difficulty: world drains 1 / 5 / 28 / 170 / 1,000 / 6,000. The gates show the grip they need in green or red, a gate that is too hard has an orange "Hard! Grab" button. Life sim, skill 0.6: Moon after about 134 minutes (60 before).
- Leap: the target glows, the distance depends on the ride, strong riders are faster in early worlds. Rare animals sometimes lie beside the road and run when seen.
- Worn tails: the strongest counts fully, the others add part of their power (`Config.Worn`). Pull ups are faster, Equip Best moves animals into the pen, known beginner animals open quickly.
- Lobby: wider, pens further apart, tent and cannon removed. Ride Together is closed by `Crew.Open = false`, the code and its tests stay.
- UI: smaller trade, invite, quest and rebirth windows, growing bars, coin spray (`Spray.luau`), rebirth banner (`Raise.luau`).
- New sims: `polish.luau`, `gates.luau`. Next: cutscenes.

## Version 17 (place version 29)
- Swap healing: Land 24%, Perfect 42%, new animal 60% of the grip (all of it in Meadow). Multiplied by power against the need of the animal (`Grip.might`, full from 5.5 times the need) and by how long the last animal was held (`Config.Power.Rest` 2.2 s, at least 30%), so quick swaps do not refill the bar. Under 1,500 grip heals are 1.7 times stronger and the first ride has no quick swap penalty. `ranges.luau <skill> quick own` plays a rider who swaps as fast as possible.
- Start meter (`Dial.luau`, `tools/dial.py`): a studded bar and a glove that slides over it and closes. Timing is unchanged (`Swing.luau`).
- Loading screen (`Cover.client.luau`, `tools/vox/cover.py`): a pig, a zebra or a T-Rex drags a screaming mini figure by the tail, jumps over a hay bale, the figure does not. Progress is a row of 16 bricks.
- Crates: `Crate.sift` drops animals from 2 or more zones below the rider's grip (`Grip.zone`) unless huge, Diamond or better, or 1 in 100,000. Riders in the first zone get a longer show with confetti.
- Only on the owner's word: events, more cutscenes, more animals, more training machines and upgrades, more zones.

## Version 18 (place version 30)
- Reset: `ResetButtonCallback` calls `Run.reset` (ends the ride, or asks the server for a new character in the lobby). The server also replaces a character with no health (`Characters.reset`), because the Dead state is off.
- Scenes: `Cutscene.luau` runs one scene (`Scenes/<Animal>.luau`: Start, Step, Stop, Length) while the ride waits. Full scene (6.1 s) for a new tail, or for a special skin or an animal above the rider's zone at most every 4 minutes, one per ride. Other grabs get a splash on the road. Skippable after 0.5 s. The Show setting turns it down.
- Star Whale: `Scenes/StarWhale.luau` on the ride, `Scenes/StarCrate.luau` in the crate (a 1.7 s leap before the reveal). Water bricks in `Spray.luau`, brick moon from `tools/moon.py`, sounds from `tools/audio/scene.py`, rings and flashes from the owner's VFX pack in `Fx.luau`.
- Test: `lune run tools/sim/whale.luau [phone]`.

## Version 19 (place version 32)
- The whale scene is staged above the real map. `Scenes/GiantWhale.luau` holds a list of shots (Grab, Turn, Rise, Draw, Wake, Face, Leap, Tail, Plunge, Back). `Low` is the ground under the player, `At` is a platform 130 studs higher, so trees and arches never cover the view.
- `Giant.luau`: a separate whale model (`tools/vox/giant.py`, about 460 studs long at scale 2.3) with a jaw, eyes, two-part fins and four tail joints; `Giant.swim` is the travelling wave. `Cosmos.luau`: night light, star sky, star sea and ring; `close` puts every value back. `Constellation.luau`: the drawn stars.
- Road: 10.1 s for a new or special whale. Crate: 8.35 s for a new or special one, 3.1 s for a repeat, over the lobby. Both can be skipped.
- Things and animals within 46 studs are moved away during the road scene and put back after it.
- Pictures from `tools/cosmos.py`, sounds Ping, Boom, Veil and Song from `tools/audio/scene.py`.
- Test: `tools/sim/whale.luau`; `tools/sim/film.luau` writes 150 frames for a clip.

## Version 20 (place version 35)
- Eight more film scenes besides the Star Whale: T-Rex, Dragon, Unicorn, Reindeer, Mammoth, Moon Wolf, Tiger, Elephant. `Scenes/Director.luau` runs the shots, `Themes.luau` holds sky, floor and props, `Colossus.luau` the giant models. Road and crate, PC and phone.
- Repeat rule (`Cutscene.luau`): the full scene the first 2 times per animal, then a 2.5 s version (at most every 90 s) or a splash. Full again for a mutation rarer than 1 in 100. The count is saved on the server. The setting "Crate show: NEVER" turns the scenes off.
- Mutations: `Aura.luau` gives Golden, Diamond, Rainbow, Candy, Lava and Galaxy their own orbiting pieces, floor mark, trail and grab burst with its own sound. The nearest 8 animals (4 on phone) get everything.
- Sounds of the scenes are licensed Creator Store recordings (`Recordings.luau`, `Mix.luau`), used by asset id only.
- Free revive (`Config.Spare`, `Spares.luau`): one at once, one more every 48 h, at most 2.
- Skies: `themes.seam` gives the sides and the top one colour where they meet, so the box edge does not show.
- Fixed: guide arrows, black lines at the ends of UI tails, map seen from below.
- An animal closer than 7 studs to the camera disappears (`Beast.gap`), so the released giraffe or elephant no longer fills the screen. Test: `tools/sim/pass.luau`.
- Test: `tools/sim/film.luau`, `tools/sim/aura.luau pc check`, `tools/sim/reveals.luau`.
- Only on the owner's word: more animals and upgrades.

## Version 21 (place version 38)
- The eight film scenes (all but the whale) are rewritten as one continuous take each, with a different idea per animal. `Scenes/Track.luau` is the spline the camera and the animal follow, `Scenes/Director.luau` runs the take, and the only hard camera change sits under a full wash of colour. No black bars. SKIP button top right, or hold SPACE, E or A.
- `Colossus.luau`: springs for head, tail and body, a low walk and act poses.
- Orbiting pieces of the mutations are real brick models: `tools/vox/charms.py` makes `A_Charms` (Saturn, Earth, Moon, Coin, Gem, Candy, Lolly, Rock, three stars). Smaller orbits, floor marks and particles; the rainbow arch over the head is gone.
- Start line: `Workspace.Walk.Front` is a solid invisible block from the checkered line on (`Hub.line` in `World.luau`). Next to it the Grab button always shows.
- Animals near the rider are hidden while a scene plays (`hush` in `Run.luau`), so nothing blocks the view on the way back.
- Test: `tools/sim/smooth.luau <Film>` counts visible camera cuts, `tools/sim/line.luau` probes the wall.

## Version 22 (place version 41)
- Lobby buttons vanished for a whole session on slow devices: `Preload.luau` lowered `Loaded` again after its time limit. It never goes down now, and `Hub.luau` waits for the profile. Test: `tools/sim/slow.luau`.
- Seven passes in `Products.luau`: VIP 299, Lucky Herd 249, Big Trailer 199, Grip 199, 2x Coins 149, Auto Train 129, Night Shift 99. `server/Passes.luau` is the only place that asks Roblox who owns what. Three old passes are off sale. Test: `tools/sim/passes.luau`.
- Small things: hints hide behind notices, event text no longer covers the free jump, a line about coins earned while away.
- Place versions 39 and 40 came from Studio on an older copy of the map (between version 18 and 19) and replaced version 21 live. They add new pull, fall and wake animations and a switched-off jungle zone with 24 animals. The 37 base animals are the same, so no save lost an animal. The Studio copy also deletes unknown animals from saves in `Data.luau`: never let a version with fewer animals go live.
- Ideas for later: `docs/ideas/tails.html`. Nothing in it is built.

## Version 23 (place version 42, the films place version 43)
- 50 new animals (88 in all) and four new zones: City 3000 m, Coral Reef 16500, Toy Box 39000, Myth Temple 59000. Ten zones now, the last one starts at 59000 m.
- Tails differ (long, short, slippery, bouncy), some animals shake the rider, a dust cloud, meteor shower, a sleeping animal that the first player on the server to reach it wins, Saturday Stampede (Saturday 17:00 UTC). Road music starts with "Chase". New gloves and training gear.
- Admin panel: Data Reset wipes one player and kicks them. The next join is a first join.
- Every animal of Legendary and above has its own film: 21 films in `Scenes/`, 14 to 20 s with the way in and out. Twelve are new (Garbage King, Kraken Jr., Claw Machine, Hydra, World Serpent, Golden Poodle, Mermaid, Yeti, Brachiosaurus, Comet Fox, Kitsune, Phoenix). The eight older ones and the Star Whale got an extra act.
- A film may set `Slow` (slow motion spans), `Cues` (sounds), `Cuts` (times where the camera may jump). `Director.impact` is the black and white hit frame, `Director.lines` the speed lines, `Director.glide` steers swimmers and flyers. A theme with `Void` plays 3400 studs up so the road does not show below it.
- `s.From`, `s.Path`, `s.Last` and the other fields that `Director.start` sets must not be written by a film.
- Tests: `film.luau pc|phone <Film> <step> road|quick|crate <variant>`, `smooth.luau <Film>` (World Serpent, Moon Wolf, Tiger and Star Whale have planned cuts).

## Version 24 (place version 45)
- Crates that never opened: the server took crates from new players too strictly and dropped a result when the herd changed between the press and the start. `Runs.luau` now has a bucket (4 at once, one back every 9 s) and keeps the older offer; `Run.Late` opens a crate that arrives after the way home. Test: `tools/sim/quick.luau`.
- Films play only in the crate. The road has no scenes any more (`Ride.luau` and 19 old films are gone). `Heroes`, `Acts`, `Moves`, `Kits`, `Vfx`, `Glow` and `Pull` in `Scenes/` build every film from shared parts.
- Every zone has its own crate model: `tools/vox/crates.py`, `CrateKinds.luau`. Test: `tools/sim/boxes.luau`.
- First 20 seconds: the first 15 crates always get the big show, a Lucky Egg with a Golden Poodle hatches after 36 seconds, a goal with a prize is always on screen (`Goals.luau`, `UI/Goal.luau`).
- Reasons to stay: seven eggs a day that hatch by play time (about 2, 5, 10, 15, 25, 40, 60 minutes) and a Dream Egg for the next day (`Eggs.luau`, `Nest.luau`, `UI/Eggs.luau`). Mix 3 pets of one kind into the next look (`Fuse.luau`). All rolls and timers are on the server.
- `Kit.Wide` and `Kit.Shade`: red anger edges, dark layers, flashes and fades reach every corner on PC and phone, under the notch too. Test: `tools/sim/wide.luau`.
- Store page: new icon and four thumbnails (`tools/vox/poster.py`). The finish of the icon and of the dragon picture is from ElevenLabs (free tier), the player and the other three are our own renders. Pictures for the icon and the previews must belong to the group.
- Balance with eggs and goals (`tools/sim/life.py`): income after 60 minutes is about three times higher than without them, the distance reached is the same (28.5 km against 27.8 km).

### Compared with Steal an Egg, Escape Tsunami for Brainrots and Snipe for Animals
They have, we had not, now done: eggs on a timer, a visible next goal, a fuse machine, a big first reward.
Index prizes are done since version 25. Still missing: a prize for joining the group, a daily bounty from an NPC ("bring me a Golden Cow"), a season event with its own currency.
Better here: the ride itself needs skill, crates have films, trading is safe.

## Open
Maturity and Compliance questionnaire (owner only), a play test on a real phone, a real purchase, a real badge award, a Moon badge (free badges are limited to five a day).
Referral Rewards banner and the notification string in Creator Hub (owner only).

## Version 25 (place version 47)

Rules for this version: the first 20 seconds have to show and not tell, every free source has to earn its place, nothing gets published before the whole list is tested.

1. Banner: one studded card for spawns, catches and events, painted in the colour of the zone, with the zone as a tag.
2. Bottom corner: event icons only. Egg clocks live at the nest, luck and coin boosts sit next to the stats, the free revive is only shown when you fall.
3. Tutorial: a hand that points at the exact button, one lesson at a time and only when it matters (grab, crate, train, glove, sell, bigger pen).
4. Mad animal: not turning the shown way costs 40 to 80 % of the grip you hold, whatever your power is. More often and harder in later zones.
5. Balance: gifts give luck and short boosts instead of piles of coins, index milestones pay once, gloves cost more, goals and quests pay less, the first rebirth comes earlier.
6. Pen: 9 levels, two new barns, green studded upgrade button on the sign.
7. Pets: barn and pen buttons that say what they do, sell question only for pets that matter to you, bulk sale from the barn, room shown.
8. Crate: rarest in the middle, the rest of the ride opens small at the sides.
9. Weather events: Thunder Storm, Meteor Shower and Black Hole, about every half hour, seen and heard in the lobby and on the road.
10. Zones: own music, own air, own small effects.
11. Mutations: Toxic, Shocked, Yin Yang, Void. Storm raises Shocked, Black Hole raises Void.

    | Look | Chance at base luck | Income | Tail power |
    |---|---|---|---|
    | Golden | 1 in 25 | 3x | |
    | Candy | 1 in 70 | 5x | |
    | Diamond | 1 in 150 | 8x | |
    | Toxic (new) | 1 in 250 | 11x | 5 |
    | Lava | 1 in 400 | 14x | |
    | Rainbow | 1 in 800 | 25x | |
    | Shocked (new) | 1 in 1,500 | 35x | 10 |
    | Yin Yang (new) | 1 in 4,000 | 55x | 12 |
    | Galaxy | 1 in 8,000 | 100x | |
    | Void (new) | 1 in 25,000 | 180x | 20 |

    The older looks became a little rarer, so four more looks do not lift the income by much: the average crate pays 3 to 6 % more at low luck, up to 21 % at 60 times luck. `Catch.Caps` holds the share of each step. Order and rules live in `Animals.Ladder`; saves keep the index, new looks go to the end of `Animals.Variants`. Mixing three pets jumps to the next look that pays at least 1.5 times as much.
    Models: `tools/vox/skins.py` paints all 88 animals, the four late looks are in `B_*.rbxm` and load after everything else. Test: `tools/sim/looks.luau`.
12. Films: the ones we have stay. New ones need a new opening and ending, and the owner is asked first. The Golden Poodle opens like a normal crate.
13. Gone: the quiz on the road, every training bubble above 2x, the thumbnails (the owner makes new ones).

Where things live: lessons `src/client/Lessons.luau` + the hand `Coach.luau`; side crates `SideCrates.luau`; event sky `Weather.luau` + `Skies/`; pen sign button `PenButton.luau`; gifts `Shared/Gifts.luau`; mad animal rules `Shared/Buck.luau`.

Room for pets: the pen holds 6 to 22, the barn 60. A new catch goes to the pen, pushes the weakest pet to the barn, and when the barn is full too the weakest pet of all is sold for coins, with a notice. Nothing is ever blocked and nothing disappears without coins. The Pets window shows how full both are.

Away pay: 36 minutes of income for 4 hours away, 6 hours of income for 12 hours away with Night Shift.

## Version 26 (place version 48)

Owner feedback after a test on a real phone.

1. Pen sign: the right sign is the button now. `PenButton.luau` is a SurfaceGui on the board (in PlayerGui, `Adornee` = the board) with "Upgrade Pen", "Level 8 > Level 9" and the price, green when the coins are there and grey when not. Nothing floats above it. At level 9 the board says "Max Level".
2. Road tab: goes to the portal of the strongest zone that is open (`door()` in `Hub.luau`), a new player goes to the start line.
3. Thunder Storm: rain picture with 20 drops per particle (`tools/themes.py Rain`), so it stays dense when a phone cuts particles. Bolts are thicker, land in front of the player every 2.4 to 4.6 s and flash twice. No speed lines during the storm (`Flair.Still`).
4. "Pull left/right": one arrow.
5. Events: nothing is shown before an event starts, no icon and no countdown.

Test: `tools/sim/door.luau [phone]` (portals, sign button, no icon before the event).

## Version 26.1 (place version 49)
Owner: "white lines cover the lobby, I cannot see my way". The storm rain and every speed or wind line on the screen are gone for good. Weather lives in the sky, the light and the sound, never in front of the camera.

## Version 27 (place version 51)
Owner: no more Sticky Hands and Double Coins all along the road. Now and then a rainbow Curious Block instead, two kinds, with a reel that slides sideways, and the animal grows on the spot. Plus one own idea.

### Curious Blocks (`Curio.luau`, `Curios.luau`, `UI/Reel.luau`)
| Kind | Results |
|---|---|
| Size (arrow) | Big 76%, Huge 20%, Massive 3.6%, Titanic 0.4% |
| Skin (star) | Golden 60%, Candy 23%, Diamond 11%, Toxic 4%, Lava 1.4%, Rainbow 0.45%, Galaxy 0.15% |

- 1 to 2.5 blocks in a ride, the first after about 600 m, never closer than 590 to the one before. The reel takes 1 to 3 s and prints the true odds.
- The server rolls (`"Cube"` in `Runs.luau`): only a real block of this road, near the rider, once per ride, for the held animal. The client never sends a result.
- The size or skin stays on the animal and comes home with it. A worse result never replaces a better one, it pays coins ("Yours is better! +N").
- Measured with the real odds: one block makes the animal worth 2.3x (size) or 3.7x (skin) at luck 1, 1.25x or 1.6x at luck 8, below 1.2x from luck 20. A gift for new players, no hole for strong ones.
- The animal grows in four beats and gives a short rush; the camera rises for giants so the road stays visible.
- Sounds are our own (`tools/audio/curio.py`).

### Coin thief (`Thief.luau`, `Bandit.luau`)
A raccoon with a sack runs in front and drops coins. Ride into it and the sack bursts. Miss it and it digs itself away; nothing is lost. It never shares a stretch of road with a block.

### Also
Road bridges are 0.1 higher, sand no longer flickers through the planks.

Test: `tools/sim/cubes.luau` (server rules and odds), `tools/sim/curio.luau pc|phone size|skin|thief`.

## Version 28 (place version 53)
Owner: a black screen after the loading screen on the phone, loading takes very long, delete the loading screen and make a simple one. A friend: is the core loop good, optimise for phones, animals and map look generic.

### Loading
| | v27 | v28 |
|---|---|---|
| Place file that reaches the player | 17.8 MB | 1.5 MB |
| Animal look sheets loaded for everybody | 72 | only the ones the player owns, 8 at most |
| Cover leaves | after 25 s at the latest, ready or not | when the lobby is loaded and the character and camera stand in it |

- 16.3 MB of the place was collision data of meshes that never collide. `tools/slim.py` empties it after every build (`build.sh` runs it). Walls and floors are plain boxes made in code, so nothing changes for the player.
- `Preload.luau`: first what the lobby shows (menu pictures, first sky, props, first zone, the animals in the own pen) in three lanes, then everything else in small calm batches, next zones first.
- `Cover.client.luau`: blue, drifting paws, logo, one bar, percent. A Skip button after 12 s. Fades in 0.35 s.

### Trees (`tools/vox/trees.py`)
Trees were 69 to 83% of all triangles. Oak, Cherry, Autumn, Pine, SnowPine and both maples are new: big clean clumps with a dark foot and a bright cap. 1,180 to 1,550 triangles instead of 3,200 to 4,240. Lobby view 996k to 555k triangles, first zone about 913k to 612k.

Test: `tools/sim/cover.luau [phone]`.

## Version 29 (place version 54)
Owner: list the biggest shortcomings seen in the clips and fix them without breaking much. Gameplay, odds and prices are unchanged.

| Shortcoming | Change |
|---|---|
| Player and animal small on the ride | `Run.lead`: camera 18.5 behind instead of 24, 11.6 high instead of 14.5, field of view 65 instead of 73. About 1.5 times bigger on screen, the road ahead stays visible |
| Nobody sees the face of a new animal | `Crate.shot`: 0.7 s close up of the face after the pop, then the camera moves back. The praise word waits until after it. Night backdrop for variants, so golden is not lost in yellow |
| Too many colours at once | Lobby paw in sand tones, low steps in the ground colour (brown stays on the high cliffs), calm ground specks, one main tree per zone, fewer flowers |
| Animal faces hard to read | `Beast`: head, eyes, ears and jaw 1.14 times bigger. Not for vehicles, stiff toys and the hydra |
| Texts over each other | Toasts wait until the crate show is over, the rebirth box hides when a window opens, window titles move away from the Roblox buttons on narrow phones |
| Small things | No "Golden Golden Poodle", grip hint only when the player is too weak, text in an empty admin log, cover sizes itself from its own gui |

Colours that cover more than 1% of the screen: Meadow 22 to 13..18 (depends on what runs past), lobby paw view 25 to 21, plaza 21 to 17. The other zones moved less than the noise between two frames.

## Version 30 (place version 55)
Owner: player reviews ("way too much happens at once", wasted revive, confusing start, hydra hides the target, tail disconnects) and own wishes (all tamed animals shown, no auto sell, zone and swap balance, lobby speed 21.5, slow motion at a rare swap, text size on some devices).

| Problem | Cause | Change |
|---|---|---|
| Tail disconnects | A save in the air grabbed an animal whose tail was still behind the hands (27 of 45 saves in `tools/sim/grip.luau`) | `Sim.Due`: the animal runs past first, then `Sim.catch` grabs. 0 of 51 now. Rope pieces overlap (`Rope.draw`) |
| Revive wasted | After the revive a second press was needed, without a hint | `Sim.Sure`: the rescuer is grabbed by itself. First falls are slowed (`Run` slow, `FALLS`), hint "Tap / Space / A", pointer on the button |
| Big animal hides the target | Camera ignored natural height | `Run.lead` rises, `covers` fades the mount to half, target shines through (`Marks`) |
| Too much at once | Banners, toasts, three name tags, thief, buck and chaser could overlap | News waits until the ride is over, one name tag, one special event at a time, smaller shakes, less confetti, words do not chase each other |
| Start confusing | Lessons only in the first ride | "Grip is low" hint in the first 6 rides, `UI/Help` (Settings, How to play) |
| Tamed animals missing | Trailer had fixed room and the weakest were sold | Up to 10 animals a ride come home (the weakest leaves when an 11th is tamed, with a note on screen) (`Cart.stow`, `Sim.Pack`), `UI/Haul` shows all of them |
| Auto sell | | `Pens.Keep` storage, at the limit the player chooses (`UI/Full`): sell weak ones, choose, or bigger pen. The ride starts again when there is room. Nothing is sold alone |
| Text and UI size | Device text size setting made text grow inside fixed boxes | `UI/TextLock` |
| Balance | | `Config.Swap`: a swap gives back at most 55% of the missing grip (perfect 75%, new animal 72%). Full bar only by luck: 5%, perfect 12%, and only when more than 35% is missing. Zone drain 13 to 20% up, speed 8% lower, slower ramp |
| Rare leap | | `Dive`: 1.2 s slow motion, camera closer, sound and stars in the colour of the animal. Legendary and up or a very rare variant, at most every 14 s |

## Version 31 (place version 56)
Owner: rarity, spawn, train and coin systems feel unbalanced next to other games; Reindeer everywhere and too fast; top training tools give too much; a new, different and harder zone with its own spawn and mutation rules, new pets and a new top rarity; rebirth gate on the road; sleeping animals at a portal should not be rare; room for more portals; a "Scary Monsters" inspired pet; find other faults myself. Correction during the work: no smooth models, keep the voxel stud style with more and smaller voxels, better faces and animations, a longer zone.

### What the big games do
| Game | Loop | What we take |
|---|---|---|
| Steal an Egg | Run far, carry home, income, speed gates 900 > 10K > 40K > 170K > 700K > 2.5M > 18M (x4 to x10 a zone) | Zone strength and train price rise x4 to x9 late, not x2 |
| Throw Food For Animals | 17 to 19 areas with a level need, tool price x5 to x10 a step | Late training tools cost far more per point |
| Fish It / Fisch | The rarest catch (1 in 250K and more) belongs to one place and time | Rift animals come only from the Rift, by a shared clock |
| Steal a Brainrot | Eight rarities, a promised Legendary every 5 minutes, rebirth needs work | Eighth rarity Eternal, a promised call after 60 tries |
| Pet Simulator 99 / +1 Speed Escape | Worlds behind a rebirth number | Gate only on late zones, reached zones stay open |

### Changes
| Part | Change |
|---|---|
| Crystal Rift | World 11, 75,000 to 100,000 m (`Worlds.Long`), needs Rebirth 6, strength 241M |
| Spawn | Only Hare, Gecko, Fox and Ram roam. Five perfect leaps light five crystals and call the animal of the hour (`Rift.phase`, 10 minute clock for all servers): Calm 5 min Opal Panther, Echo 3 min Aurora Ray, Storm 2 min Amber Raptor. From 79,000 m one call in 40 is the Star Stag (Eternal), promised at the 60th call. The server rolls (`Runs.ring`) |
| Mutations | Ten times rarer by themselves; Storm x3; leaps in the Rift add 0.15 of the usual chance (`Catch.hard`) |
| Obstacles | Crystal walls grow out of the road (`RoadView.shard`), one or two lanes stay open, coins mark the gap |
| Amber Raptor | "Primal Roar" every 9 s: up to three animals ahead shrink to small raptors for 7 s, come closer and pay x3. Own look, name and colours; nothing from JoJo |
| Rebirth gate | Moon 3, Myth 5, Rift 6. A crystal wall on the road throws the rider back, the ride counts as safe. Server: `Runs.limit`, "Start" check |
| Balance | Pool shares a rarity between its animals, visitors 1/90, Serpent 1/900, Secret 1/1500, Reindeer only in Snow Peaks, first five animals of a ride are plain, sleepers are farther away and never above Legendary |
| Time per zone (bot, skill 0.6) | City 6 min, Savanna 10, Jungle 26, Reef 45, Snow 63, Dino 105, Toy 132, Moon 189, Myth 238, Rift 450. Rebirths 6, 17, 33, 67, 146, 294, 498 min |
| Animation | Knees, blinks, squash on landing, sleep with folded legs, roar (`Beast`) |
| Faults found by myself | The odds list added up to more than 100% and showed animals that cannot come there (`Herd.shares`); last row under a button; last Index tab off the phone screen; the sign of the portal in front of you sat behind the top bar (`Signs.drop`); text over the edge of the Rebirth card; "To infinity" instead of the 100,000 m goal; egg text could name a zone without an egg; the training bar kept its own list of strengths |
| Tests | `tools/sim/rift.luau zone / roar / gate / hub`, `tools/sim/riftsafe.luau` (forged calls, passing the gate, locked start, call odds) |

## Version 32 (place version 58)
Owner: grip against the new zones, free gifts a bit weaker, how far does somebody get in a full day compared with popular games; a red dot on the Index tab of a zone with a waiting reward; the Rebirth window names the next zone; Rush weaker and only from the rarest mutations; films for the new pets in the style of a reference clip (comet through clouds, water gate, black with a line of light).

### A day without a break
`tools/sim/life.luau`, four seeds, bot skill 0.4 to 0.8. Minutes until the zone is reached. A real player is slower than the bot.

| Zone | Before | Now |
|---|---|---|
| City | 3 to 6 | 3 to 8 |
| Savanna | 9 to 13 | 9 to 12 |
| Jungle | 24 to 31 | 29 to 34 |
| Reef | 38 to 53 | 37 to 51 |
| Snow | 54 to 64 | 62 to 75 |
| Dino | 92 to 111 | 118 to 132 |
| Toy | 117 to 147 | 146 to 166 |
| Moon | 152 to 198 | 207 to 259 |
| Myth | 220 to 256 | 279 to 324 |
| Rift | 412 to 454 | 544 to 595 |

After 24 hours: about 110K m and rebirth 8 of 11. Before: 124K to 141K m.

### Changes
| Part | Change |
|---|---|
| Zone strength (`Worlds.Drain`) | Snow 320, Dino 2000, Toy 8000, Moon 34000, Myth 330000, Rift 4.2M, inside the Rift x2.1 a step. The early zones stay |
| Free gifts | Eggs promise one rarity less and 1.5x luck (the last one 2x), the later ones hatch later (18, 30, 45, 70 min). Daily gift and quest coins about a third and a fifth less |
| Rush | Only Rainbow, Shocked, Yin Yang (2 s) and Galaxy, Void (3 s). No species, no Diamond. Coins x1.5 instead of x2, speed +22% instead of +35%. The purse keeps x2 (`Config.Powers.Double`) |
| Index | `Tabs.Dot`: a badge on every zone with a prize to take |
| Rebirth | `Rebirth.opens`: a card in the colour of the zone, "This rebirth opens The Moon!" or "The Moon opens at Rebirth 3" |
| Films | `Scenes/Comet.luau`: water gate with a ring of crystals, night, two coloured cloud tunnels with a lens ring, white, black line. `Scenes/RiftActs.luau`: Opal Panther vanishes and stands in front of you, Aurora Ray flies under northern lights, Amber Raptor breaks out of gold crystals and bites, Star Stag draws a constellation. Night skies for the stag and the ray |
| Film screen | Goal, event and news boxes leave the screen while a crate opens or a film plays and come back after it (`Kit.park`) |
| Fault found | Rift animals had a tail that hung loose under the body when shown as a giant (`Colossus.whole`) |
| Tests | `tools/sim/zonedots.luau`, `life.luau` runs up to 1440 minutes |

## Version 33 (place version 60)
Owner: new players say too much happens, they do not know what to do or where pets come from. The nest must not be in the first tutorial, extras come after 1 or 2 rides. The game asked for a Rebirth that was not open yet. The road needs a very clear note: hold the tail, the animal follows, how many fit. Maybe 2 instead of 3 for free players.

Rival check: Escape Tsunami for Brainrots starts with 1 carried item and sells more. Roblox onboarding guide: teach only what the next minute needs, the rest later.

| Part | Change |
|---|---|
| Stages (`shared/Intro.luau`, counted in rides) | 0: only the ride. 1: Pen, Road, Shop, Pets. 2: Train and glove lessons, goal chip. 3: nest with the first egg ready, Index, Gift, bigger pen, and from here storms, stampedes, bucking, dust, thief, sleeping animals and Curiosity Blocks. 4: Sell, Quests, better bar, event icons. 5: Trade. Server refuses an egg before ride 3 |
| Egg ladder | Starts again at the first hatch, so three eggs do not open in a row |
| First leap | The 4th to 6th animal of the first ride are golden, so the first leap lands on a golden one |
| Pet lesson | "Your Pig lives in your pen and earns coins!" with the name of the animal just caught |
| Hold card (`UI/Keep.luau`) | Animal, "Hold its tail to keep it!", a bar that counts the seconds, then "It follows you home!" and "1 of 2 animals" / "That's the max!". Twice in the first ride, once in the second. The leap lesson waits for it |
| Animals per ride | 2 from the first metre, 3 with Big Trailer. Before: up to 10 came home behind 1 to 3 visible slots, that filled the pen. `Cart.room(big)`, no hidden pack |
| Rebirth goal (`UI/Goal.luau`) | "Reach City", then "Save 10K coins", and only when it works "You can Rebirth now!". The Rebirth button shows from the City on. The distance bar says "Needs Rebirth N" |
| Goal order | Crates, glove, egg (was egg first) |
| Quest | "Bring home" 3, 6, 10, 16 (was 6, 12, 20, 30) |
| Loading (`Preload.luau`) | The cover waited for 857 meshes (every prop of all zones, every animal of the first zone). Now only for what stands in the lobby, nearest first, 6 lanes instead of 3. Opens 9 s after the save arrives at the latest (was 45), one slow file holds it for 1.2 s at most. Skip after 5 s (was 12). The first zone loads right after. New event `LoadSeconds`: seconds from joining until the lobby opens |
| Card after a ride | Go again and the way home swapped places, home is only the back arrow |
| Tests | `tools/sim/start.luau` walks through all stages, `tools/sim/loading.luau` counts what the cover waits for |

Balance, `life.luau`: 2 instead of 10 animals a ride moves the rebirth times by a few minutes at most (first at 6 to 8 min, sixth at 270 to 359 min). First egg at 3.6 min.

## Version 34 (place versions 61 and 62)
Owner: players reported exploits, one script gave pets without a grab, buying gloves can be spammed. Close them without breaking the game. New players miss the animals: slow the first 5 to 6 leaps for a short time.

Cause: the server clamped impossible numbers instead of refusing them, and it believed which animal was grabbed.

| Part | Change |
|---|---|
| Ride (`server/Fair.luau`, limits in `Config.Fair`) | Every grab is checked: how, time since the start, place on the road, which animal, hands per second. What does not fit is refused, not trimmed. Limits come from measured honest rides (`bounds.luau`) with room to spare |
| Distance | Grows with real time, stays near the streamed position, ends where the strength of the player ends |
| Crates | None for a ride under 3 s, no coins either. A ride without a leap has its own store of 6, one more every 75 s. At most 10 animals at once and one more every 7 s, coins cap 2x instead of 10x |
| Messages (`server/Sane.luau`, `Tell.luau`) | Own speed limit for each message, no NaN, inf, long text or deep tables. Numbers passed to other players are checked first |
| Shop | A worn glove cannot be bought again, no glove change during a ride, a game pass counts only when Roblox confirms it owned |
| Faults | A refusal is written once a ride as "Refused ..." so false alarms are visible |
| First leaps (`shared/Ease.luau`) | The first 6 leaps run slow, 0.45 to 0.87 of the speed, each one faster than the last. 0.7 s of help while an animal is in front. Off after 6 rides |
| Tests | `hack.luau` (the reported script and variants), `honest.luau` (bad connection, all zones, nothing may be refused), `farm.luau` (animals a minute for a start and end loop), `ease.luau` |

Bot with a 0.45 s reaction: 49% of leaps land without the help, 75% with it.

Rule from now on: every new message is checked for what a changed client could send before it is built.

## Version 35 (place version 63)
Owner: player reviews. The shop and sell stands do not stand out and look low quality. Too much at once at the start. Things fly through the screen. Pointing at the coins is unnecessary. Return card: big "Back to pen", small "Again" with the return arrow.

| Part | Change |
|---|---|
| Stands (`tools/vox/stands.py`) | New models, pink SHOP and blue SELL with a white name plate, awning, goods and a turning glove or coin on top. Turned 20 degrees to the spawn. Floating names removed, the plate says it |
| Weather on the road (`client/Weather.luau`) | Leaves, dust and snow fell in the middle of the road where the camera drives. Now only beside the road, at 0.6 of the rate |
| Effects on the road (`client/Fx.luau`, `Spray.luau`, `Run.luau`) | 45% of the particles, 60% of the shake, no debris within 18 studs of the camera, no big flash |
| Close things (`Run.luau`, `Buddy.luau`, `RoadView.luau`) | Animals, passengers and coins that pass the camera fade out |
| Start (`Run.luau`, `Lessons.luau`) | One hint at a time. Tail kinds and catch cards wait for the third ride. The hand no longer points at the coins |
| Return card (`UI/Result.luau`) | Big "Back to pen", small "Again" with the arrow |

All of it is on the client, no new message to the server.

## Version 36 (place version 64)
Owner: mutation effects still come at the camera on the road. Mutations are far too easy in the first zones. The Curiosity Block reel is always lucky. The egg nest belongs in the small house at the end of every pen. The turned stands look ugly, put them back flat and fit them to the map.

| Part | Change |
|---|---|
| Auras on the road (`client/Aura.luau`) | Missed in version 35. Now 0.3 of the rate, 0.55 of the size, locked to the animal, no smoke, off when near the camera |
| Bursts and trails (`client/Fx.luau`, `Flair.luau`) | Road bursts are smaller, shorter and move along with the camera. The strip behind the rider ends before the camera |
| Mutation chance (`shared/Mutate.luau`) | Every look has a home zone: Golden and Candy 1, Diamond 2, Toxic 3, Lava 4, Rainbow 5, Shocked 6, Yin Yang 7, Galaxy 8, Void 9. Each zone earlier is 4 times rarer. Used by the road, crates and sleeping animals |
| Luck | Gloves, distance, leaps and friends still count. Distance gives half of what it gave |
| Curiosity Block (`shared/Curio.luau`, `UI/Reel.luau`) | Base chance BIG 85.7%, Golden 71%. Rare values grow with zone and luck. The reel is drawn from the real chances and repeats values. The roll is on the server |
| Egg nest (`client/Nest.luau`, `shared/Pens.luau`) | Inside the house of all six pens at all nine levels, on its own floor. Animals keep a free space in front |
| Stands (`tools/vox/stands.py`, `hub.py`) | Flat against the wall. Wood, stone and flowers of the map, one colour for roof and sign |
| Tests | `nest.luau` new, `cubes.luau` checks the chances |

Bot, first hour: 41 to 46 of 55 to 64 crates are normal (before 26 of 59). The middle game takes about 20 to 30% longer.

## Version 37 (place version 65)
Owner: offline earnings are far too high, even for free players. The 2x luck pass is not visible in the pass shop. Stands must lean on the wall. Luck multipliers must count on the Curiosity Block, balanced: a 100x player must not always get the best look, but lasting luck must be felt.

| Part | Change |
|---|---|
| Offline pay (`Config.Pen`, `Money.asleep`, `Pens.away`) | Free: 5% for 4 hours (12 minutes of income, was 36). Night Shift: 10% for 12 hours (72 minutes, was 6 hours), so "2x" is now true. Friend and timed coin boosts no longer count. Paid once per visit; before, repeated Hello messages could collect it again |
| Lucky Herd pass (`server/Shop.luau`, `UI/Shop.luau`) | It was hidden for players Roblox restricts from paid random items, and also when the policy check failed once. The check now retries. Restricted players see the card with a grey Locked button and the reason; Roblox rules forbid selling it to them |
| Block luck (`shared/Curio.luau`) | Each look and size has its own ceiling: `cap * base * luck / (cap - base + base * luck)`. Luck 1 gives the listed chance, more luck always helps, no luck passes the cap (Galaxy 0.6%, Titanic 2%). Gloves count half instead of a quarter. No Shocked, Yin Yang or Void from a block |
| Shown to the player | "Luck x3.4" under the reel. The Odds window has a Blocks page and now includes album and boosts. Tiny chances are written as normal numbers |
| Stands (`hub.py`) | Moved 5 studs back, the rear wall touches the cliff, in line with the portals |
| Tests | `cubes.luau` checks the curve for every zone up to 1000x, `hack.luau` the repeated Hello, `passes.luau` the new rates |

Last zone, looks from a block: luck 1 Rainbow 0.30% Galaxy 0.08%; luck 2 0.51% and 0.14%; luck 8.5 (about the best lasting luck) 1.13% and 0.34%; luck 100 1.71% and 0.56%.

## Version 38 (place version 72)
Owner: a glove needs the one before it, loading logo rework, a store description like the popular games, new Savanna music, tutorial rework (road twice, then training or gloves, then the pen, the egg nest last), trading at Rebirth 3, Grab prompt from further away, more grip for beginners.

| Part | Change |
|---|---|
| Live version 71 | Pet Escape, Paw Jar and the `;menu` command, made outside this repo, were imported first so nothing was lost |
| Glove order (`shared/Gloves.luau`, `server/Shop.luau`, `UI/Shop.luau`) | `Gloves.open` decides on the server. Locked cards say "Buy previous glove first". Who already owns a later glove goes on from there, skipped ones stay buyable. New gloves: append to `Gloves.List`, `tools/sim/gloves.luau` checks price steps (4 to 13 times) and grip steps (3 to 16%) |
| Lessons (`client/Lessons.luau`, `Guide.luau`, `Run.luau`) | Road: steer, leap, grip, and only then the keep card. Home: two rides, glove or training, the pen when there are coins, one big lesson per visit. The Rebirth lesson waits for a visible button, the egg lesson for the nest |
| Unlocks (`shared/Intro.luau`) | Step type has `Births` and `Strict`. Nest at Rebirth 1 (who already hatched keeps it), trading at Rebirth 3 for everybody, checked on the server |
| Beginner grip (`Config.Ease`) | Grip drains at 0.5, 0.5, 0.55, 0.65, 0.75, 0.88 of the normal speed on the first six rides, first zone only, off after a Rebirth. The server sends it with the ride and checks with the same number |
| Grab prompt (`client/Hub.luau`) | From 22 studs, was 13. Auto start still needs 11 |
| Logo (`tools/vox/logo.py`, `first/Cover.client.luau`) | Finer brick letters, a tiger holding the L, its tail comes out of the word. Pops in and sways a little |
| Savanna music | Two busy songs (6 to 7 hits a second) out. Marimba Paradise and Romancing The Kwela in (about 4 hits a second, major key) |
| Store text (`docs/STORE.md`) | Welcome line, how to play in short lines, features, like and join |

## Version 40 (place version 74)
Owner: a flatter and calmer ride camera that fits the animal, offline pay lower and by power, a full balance and logic scan before release with at least 100 sources. Seven reviewers read 226 pages and every source file.

| Part | Change |
|---|---|
| Camera (`Run.lead`) | 4 to 6 degrees flatter, set by the size of the animal. Shake and roll stay off with Reduced Motion |
| Offline pay (`Grip.share`, `Config.Pen`) | 4% (8% with Night Shift) times 0.35 to 1 by grip against the best zone |
| Ride pay (`Config.Ride`) | A ride also pays half of the pen income for its honest time, limited by distance, so standing still pays nothing |
| Luck | The tenth crate is at least Golden. Dream Egg is at least Legendary. Road looks have a cap per step (`Herd` CAPS) |
| Rebirth | First one gives 1.5x, 10% of trained grip stays after each later one, last steps cost 4 times more each (was 20) |
| Training | Every tenth rep counts double with sound and sparks. Late machines cost 4 times more each (was 12) |
| Goals and shop | Shorter late goals, quests use the new map, the shop scrolls to the next glove |
| Road button | Sends to a zone the player can hold: twice the grip for the first seven rides, full grip later |
| Gifts | Daily gift 3 times bigger, third invite pet smaller (it paid 100 times an early pen) |
| Saves | Unknown pets are parked, not lost. A failed load kicks with a clear message. Boards never hold up a save |
| Purchases | A second chance that is confirmed late is no longer lost |
| Phone | Far signs 1.4 times bigger, first lesson wakes up after 4 s, the jar has its name for new players, the toast moves away from the training bar |
| Fair odds | Odds window shows 5 digits, crate reel no longer shows fake near misses |
| Tests | New `mend`, `ridepay`, `late`, `taps`, `view`, `oddslook`, `shopnext` |

Open: nothing to buy between long steps after hour 3, Secret Unicorn pays less than late Commons, real phone test, traded strong pets skip hours.

## Version 39 (place version 73)
Owner: training must matter for the whole game (balance study of a public reference place), clean up the friend's events without deleting them, events overlap, have spawn rates, some admin only, same on every server, better lighting and colours, avatars keep their accessories, small "you can upgrade" note, bigger animal card and Home button on PC, two young play testers.

| Part | Change |
|---|---|
| Training (`shared/Stations.luau`, `Config.Grip`) | Bars and zone grip re-tuned so 25 s of training per visit is about 1.7 times faster than none |
| Event calendar (`shared/Stampede.luau`) | Nine kinds in four lanes, own period and chance, computed from the clock, so every server has the same event at the same second. Lanes overlap. Saturday and Coin Jar never come by chance |
| Admin calls (`server/Calls.luau`, `Admin.luau`, `UI/AdminEvents.luau`) | MemoryStore + messaging: All servers or This server, time chips, tap again to stop. Role checked on the server |
| Coin Jar (`server/PawJar.luau`, `UI/JarDonation.luau`) | Server prices, pays back 1.25 times and 2x luck when full, returns coins when it is not filled, own panel in our style |
| Pet Escape (`server/PetEscape.luau`, `client/PetEscape.luau`) | Real animals of the game. The unstick guard in `Run.luau` cancelled every throw, fixed |
| Light (`Worlds.luau`, `default.project.json`) | Sun 1.3 times stronger, warmer tint, exposure a little lower. Same shadows and phone cost |
| Avatar (`server/Characters.luau`) | The size trim removed big accessories, gone |
| Nudge (`UI/Nudge.luau`) | "You can upgrade Train!" for under two seconds, once per bar |
| Grip gate (`Grip.gate`, `Runs.start`) | A player tester found that falling at once in Snow Peaks paid better than a real ride. A far zone now needs a quarter of its suggested grip to start in, checked on the server |
| Tester fixes | First leap lesson no longer leaves the ride in slow motion, event news on the road is one small line, jar text only in the lobby, event banner under the gym bar, Rebirth panel shows the next number, goal news waits for open panels, first pet that follows is explained |
| Tests | `events` (27 attacks and rules), `hack` (33), `festival`, `nudge`, `missed`, `coach` updated to one hint at a time |

## Version 41 (place version 75)
Owner: rebirth opened zones that made no sense (Moon while still in the Savanna), a last look at training and every income source, pass prices.

| Rebirth | Needs | Opens | Normal player, minutes |
|---|---|---|---|
| 1 | Savanna, 10K | Jungle | 8 to 12 |
| 2 | Jungle, 150K | Coral Reef | 20 to 24 |
| 3 | Coral Reef, 2M | Snow Peaks | 39 to 41 |
| 4 | Snow Peaks, 40M | Dino Valley (Toy Box is free after it) | 74 to 77 |
| 5 | Toy Box, 1.5B | Moon | 153 to 157 |
| 6 | Moon, 15B | Myth Temple | 204 to 225 |
| 7 | Myth Temple, 250B | Crystal Rift | 362 to 422 |
| 8 to 11 | Myth Temple, 4 times more each | Only coins and training | |

- Old saves keep every zone they reached. Crystal Rift stays open for a save with 6 rebirths that has been there.
- Income in the long run: pen 66 to 78%, ride pay 13 to 25%, goals up to 30% early, road coins under 5%. Training gives about 80% of trained grip in the first hours and about half at the end.
- Passes: 2x Coins 249 (was 149), 2x Grip 249 (199), Lucky Herd 299 (249), VIP 349 (299), Auto Train 149 (129). Big Trailer 199 and Night Shift 99 stay. The live price is set with `tools/run/prices.py set` at the moment of publishing, the shop text comes from `Products.luau`.
- New test `ladder`. Release tools moved to `tools/run`, handoff in `CLAUDE.md`.

## Version 42 (place version 76)
Owner: first three fixes, then the events Tail Tug, Conga Line and Rainbow Rise one after the other, each after a yes. Rewards may not pass the pen income, the ride checks stay as strict as they are.

| Part | Change |
|---|---|
| Event that starts during a ride (`UI/Events.luau`, `Events.Held`) | The luck of a ride is locked at its start on both sides. The road now says "Next ride: 3x rare looks", and nothing when less than 25 s are left. The icon stays grey for that ride |
| Thunder Storm (`Skies/Moods.luau`, `Weather.luau`) | Rain and splashes in front of the camera are gone. Sky, light, bolts and sound stay |
| Golden Stampede (`Config.Ride.Gold`, `Runs.close`) | The part of the pen income a ride pays is doubled (0.5 to 1), so it can be felt in late zones and never passes the pen. Road coins stay 3x. Text "2x ride coins" |
| Tail Tug (kind 10, lane Lobby, shares it 50/50 with Pet Escape; `shared/Tug.luau`, `server/TailTug.luau`, `client/TailTug.luau`, `UI/TugBar.luau`) | A tail hangs out of a burrow at (46, 0, 67). Up to 8 players pull on a beat of 1.2 s. Three tails, each a bigger animal, one time in four the last one is a tiny Chicken. Pays 20, 30 and 40 s of the pen for at least 4 pulls |
| Messages | `TugIn`, `TugPull`, `TugOut`. The server knows the beat: one pull a beat for each player, so a script is no faster. Seat, distance, event name and state are checked |
| Balance (`life.luau`, 7 hours, three seeds, `NOEVENTS=1` switches events off) | Tail Tug pays 2.1 to 2.2% of pen and ride pay |
| Tests | `soon`, `tug` new, `hack` 7 more, `ridepay` 2 more. Pictures: `heave.luau phone duo 3` |

Published after the full suite (same known results as version 41), the cloud test (21 ok) and the approved icon sheet. `rescue` prints 34 dead on version 41 as well: its shop check is out of date. Conga Line and the thicker tail come after this version.

## Version 43 (place version 77)
- Tail Tug: flowers and bush moved out of the front view, `BigTail.luau` draws a thick curved tail, camera follows it.
- Conga Line (kind 11, Road lane, rate 35, 90 s). From animal 4 the herd walks one snake (`Conga.lane`), spacing 27, party hats, tails linked. 8 clean leaps in one ride = one shiny pet, safe in the cart, once per ride. A scramble halves the count. The server counts from its own accepted grabs and rolls the look; no new client message. The same animal twice counts once.
- Kind helpers: use `Stampede.rides(kind)`, never `kind <= 7`.
- Measured with bots: 1.2x to 1.4x leaps, prize 15/15 on early roads, 4 to 12 of 15 from Savanna on. Seven hours: rebirths within about 5% (one seed's seventh came 44 minutes earlier).
- Tests: `conga`, `conga phone`, 5 new cases in `hack`, `congaride` for numbers.
- Pet Race (kind 12, Lobby lane, rate 32, 120 s, `shared/Race`, `server/PetRace`, `client/PetRace`, `client/RaceTrack`, `UI/RacePick`, `UI/RaceBar`). Join from anywhere in the lobby, pick a pet, 5 lanes, slime, blocks, arrows, rolling blob. Every pet has the same speed, it only has one of three tricks (Quick, Steady, Springy), so the best pet does not win by itself. Empty seats get bots. Only racers see the track, the character stays anchored in the lobby. The server runs the same step simulation from the lane changes, the client never sends a place or a time. Prizes: 1st 5 points, 8 min luck and an egg, 2nd 3 points and 5 min luck, 3rd 2 points and 3 min coins, others 1 point and 2 min coins, 10 points = race egg. No prize without 3 lane changes.
- Sleeping Giant (kind 13, Lobby lane, rate 24, `shared/Heist`, `server/Heist`, `client/Heist`, `UI/HeistBar`). Walk while it sleeps, stand still while it looks, bring up to 3 eggs over the line: coins (45 s of the pen), 5 min luck, a real egg. The server checks the look, the walking speed and the start line.
- Lobby lane: every 20 minutes. Escape and Tug 22 each.
- Worn tails: `(1 + own) * (1 + worn)`. One tail gives 0.8 to 24.8% (was 0.1 to 800%), a full set 10% at the start, about 28% in zone 6 and 45 to 50% at the end. Test `worn`.
- Coins land every 1.8 s (`Config.Beat`), each drop holds 1.8 s of income. The rate on screen and the total are unchanged.
- Admin event page scrolls, the buttons and the message row stay. Tail Tug ring is bigger, at the top, with a Leave button (B on a gamepad).
- Tests: `race`, `heist`, `worn`, `fair`, 5 more in `hack`. Fairness numbers: `racebal`.

Published as place version 77 after the full suite (same known results as version 42), the cloud test (21 ok, 0 fail) and the approved `Wild` sheet (6 icons). Servers restarted because the event calendar changed.

## Version 44 (place version 78)
- Pet Race rebuilt. The lanes and the flat road of version 43 are gone. The pet runs in front, the player sits in a red kart tied to its tail.
- Track: one 3200 stud road, `Data/RaceMap` (centre line, height, gaps) and `Data/RaceLand` (parts, props) written by `tools/vox/track.py` from `tools/vox/trackline.py`. Meadow, canyon, river jump, crystal tunnel, lava spiral with a bridge over the road, big jump, stands and finish. Model `W_Race` (50 parts, 165k triangles) and `P_15` (kart, wheels, items, scenery). Look at it: `python3 track.py shots <out>`.
- Physics `shared/Race`: 30 steps a second, only plus, minus, times and divide, so server and clients agree. Steering in 5 levels, drift with two charges (0.65 s, 1.5 s), hop, ramps, trick in the air, slime, barrels, arrows, rolling blob.
- The client only sends its input code (0 to 9) and the step. The server runs the race itself, clamps old steps, refuses early ones, at most 900 changes a race, `RaceFix` at most once a second.
- Client: `Kart` (body, wheels), `RaceInput` (keys, stick, phone wheel and drift button, own send limit), `RaceRun` (one racer: kart, pet, rider, effects), `RaceTrack` (world), `PetRace` (start, camera, hints, end). Late turns of others are run again from a safe copy 45 steps back.
- Pick screen: big preview, trick, green "Selected!", check mark and green ring on the card, the others are dimmed.
- Bots think again every 5 steps (`Race.brain`), skill 0.15 to 0.6. `racebal`: no skill 50 s, middle 42 s, good 38 s, best 36 s.
- Tests: `race` now prints its result (the end line was missing), late turns, `hack` with 4 more bad messages. `fair phone race` drives a whole race with the bot brain and takes pictures.

## Version 45 (place version 79)
- Pet Race controls: steering answers in one go (`Race` LEAN .4, SLIDE .52, ANSWER 11), a reversal takes 0.07 s (was 0.17), drift after 0.8 s of steering 17 studs (was 30). Speed 74, top 98, slowest 64. Smaller hit boxes, softer penalties, thumb centre follows the finger. Test `raceresp`.
- Training: gains 3 to 700 and cheaper steps cut down, five new tools (Giraffe climb, Shark bar, Waffle wall, Comet spin, Giant hands), each with 3 levels shown as stars. Indexes 12 to 26 replace "Dragon spin 2..9", so a saved index stays valid. Trained grip is never taken back.
- Octopus Gloves (420T) after Phoenix. Luck and coins of the older gloves reduced.
- `life.luau 0.6 24`: rebirth 1 at 9 to 11 min, rebirth 4 at 71 to 74, rebirth 7 at 405 to 442, zone 11 at 555 to 593 (version 44: 467 to 551).
- Pen: tap or click an animal (`Pen.pat`): hop and heart, every third time a happy dance, every fifth a sneeze, a sleeping one wakes up grumpy. Client only, pays nothing.
- New gloves spark on the hands, a new tail cries with the voice of its animal.
- Quests pay 300 s of pen income (was 70). Leaving in the middle of a ride pays `LEFT` 14 per 200 m (was 6, measured rides pay 20 to 37).
- Goals: "Mix 3" and "1 in 1,000" come after 16 tails, 30 crates and the Jungle. The pay of each place in the list did not move.
- Dog is Uncommon, Raccoon is Rare: City had no Rare animal of its own, so Rare was shown below Epic.
- Crates of the two lowest tiers skip in two taps, a short tap in a film says "Hold to skip". Rebirth lesson no longer points at the button.
- Portal and shop titles only show near. Rare animal label on the road is bigger. Below 34 frames a second effects use half the particles. Boards end with "You".
- Tests: `yard` (patting), 3 new cases in `hack`, `tools new`, `shopnext phone last`.
- Five simulated testers (agents that read frames, sims and code, not real players) and a web study of five competitors gave the polish list.

## Version 46 (place version 80)
- Why "Myth Temple x/x" felt wrong: the number on the training screen was the grip that opens a zone, and a ride with exactly that much ended half way through the zone before it. `Grip.ready` (`Config.Power.Ready` 2.5) is the number shown now on the training bar, the portals and the road. The gates did not move.
- Late training: tools 8 to 11 give 155, 280, 500, 900 (were 145, 245, 415, 700), later levels 1.25x for 3x the price. Zones: Moon 30,000, Myth 270,000, Rift 3.2M. `life.luau 0.6`, six seeds: Myth 308 to 292 min, Rift 608 to 517, rebirth 7 about 442 to 406. Everything before Toy Box is the same.
- New audits: `cross` (tools against zones), `odds` (rarity, crate income, luck of every zone), `napval` (worth of the sleeping animal).
- Sleeping animal on the road: from the player's best zone, 28% one lower, never lower. Epic and better in 1 of 5, special look 3 to 11%.
- Yin Yang (kind 14, Sky lane, rate 12, 180 s, about every 3 hours): Yin Yang looks 10x, sky disc with two koi. `Stampede.heat(mask, look)` replaces `hot`.
- Gym Party (kind 15, Lobby lane, rate 26, 180 s, `server/GymParty`, `client/GymParty`): every accepted pull is 2x, 3x for all once the shared bar is full (60 pulls for each person who trained in this event). The server counts, the messages did not change.
- Slumber Party (kind 16, Road lane, rate 30, 90 s): from animal 6 on every third one sleeps at the roadside (`Sim` Doze, wakes at 72 studs) and is drawn with 4x luck. Both sides use `Herd.pick`.
- `Skies/Idols.luau`: one big model per event in the sky (`tools/vox/props12.py`, P_17). `tools/vox/one.py module group` builds one props module.
- Low performance (`client/Low.luau`, saved as `Set.Low`): no bloom, lobby dust, lamp lights or light beams, a third of the particles, far blob shadows and most animal auras off, one road piece less ahead, far pens at half rate, lobby wheels at a third. Road, animals and rules stay the same. Sim: 43 moving effects in the lobby become 3.
- Settings rows are lower so six fit on a phone. The invite card no longer stays on the screen when a ride starts.
- Tests: `party`, `lowparty`.

## Version 47 (place version 81)
- Curiosity Block: the odds follow the player's luck, the pet on the tail and the game passes, and the block shows the odds that are really rolled.
- Road camera: distance and height come from the shape of each animal.
- Potion Lab (`shared/Potions`, `server/Potions`, `client/Lab`, `UI/Lab`): Rebirth 10. Four ranks (Mutation, Lucky, Ultra, Cosmic), about one bottle in 20 rides, three of a rank brew one of the next, stack limit 99. The server rolls; the odds are on the panel. A weaker look never replaces a better one (`Potions.up`). Not sold for Robux.
- Trade: potions go through the same two phase ledger as pets (GiveP / TakeP) and only where `CanTrade` allows it. The save format of a trade changed, so old servers must be restarted when this is published.
- Admin, Luck page: give 1 or 10 potions. Logged like the other actions.
- Pet card (`UI/PetInfo`): hold a pet for 0.32 s in Pets, Trade or the Lab. Number that exist: `server/Census`, store `Exist_v1`, 8 shards, flushed once a minute. Pets of players who did not join since this version are not counted yet.
- Training phone (`UI/Phone`, `UI/Games/TailHop`, `UI/Games/PetStack`): from ride 3, client only, gives nothing.
- Balance: Rebirth 5 is 600M (was 1.5B), 6 is 9B (15B), 7 is 120B (250B). 8 stays 1T.
- After a fall with too little grip the goal bar says what to train. On phones the name over the next animal hides while a hint is on the screen.
- Tests: `potions`, `lab`, `labfar`; potion cases in `trade`; potions and the shared counter in the cloud test (store `ExistTest`).

## Version 48 (place version 82)
- Secret pet `Mystery`, shown as "???" (`Animals.Secret`, `Info.Hidden`, index 999): only the admin panel can give it, one for each player. It is not in `Animals.List`, so no road, egg, crate, daily gold, index page or event can pick it. $1/s, sells for 45, takes no pen slot, has no tail power.
- Refused by the server for this pet: start and road spawns, trade, potion, fusing, Pet Race, the "Exist" number. `Best`, `Slot` and the weak list skip it. Skin and size in the admin call are ignored.
- Look (`tools/vox/secret.py`): a floating eye about 18 studs wide, skin made of the ten mutation textures. `Pen.stare` hangs it 8 studs over the other pets, turned to the camera of each player. About 16k triangles, like Star Stag.
- `Sim.bonk` and a missed jump could push the grip under zero and show a number like -46,028,028. Both stop at zero now.
- Rebirth pace not changed. `life.luau`: free player about 13 h to Rebirth 9 and more than 14 h to 10; with strong luck and coin boosts Rebirth 10 comes in 4 to 7 h.
- Tests: `secret`, `secretlook`.

## Version 49
- Farthest board is weekly now (`shared/Week`, `profile.Week = { Id, Best }`, store `tails_v1_Week<id>`): a new week starts on Monday 00:00 UTC, the time left is on the board. Only the server writes it, at the end of a ride with the same checked distance as `Best`. The lifetime record (`profile.Best`, store `tails_v1_Best`) is untouched and still written. Luck and Pen boards do not reset.
- Potion Lab moved from the lawn behind SHOP to its own corner at the east wall, across from the boards: back to the wall, frame in front, two lanterns, sign readable from the street. The hay, oak, bush and flowers there moved aside (`Hub.props`, `Hub.solids`, `hub.py`). At the old spot a meteor could land inside the stand.
- Weekly #1 prize (`server/Champ`, `UI/Champ`): 5 minutes after the week turns the server reads last week's store; the first row that is not game staff (group rank 254+) gets one Ultra Potion, 5x luck for 60 minutes (`Boost.Mega`, replaces the 2x, does not multiply it) and one extra: coins 45% (2 hours of income, at least 10,000), three Lucky Potions 35%, one Cosmic Potion 20%. It is given in the lobby, once (`profile.Champ` = last paid week), on the next visit within the following week. A save made after that week cannot claim it. A full bottle shelf (99) pays coins. No client message exists for it. The last ride before the turn is still written to the old week for 200 seconds.
- The weekly board shows seven rows, the prize and last week's winner.
- Prestige and an index set: postponed by the owner until the game has more players. A zone above Crystal Rift: not now, 2 of 44 saved players ever passed 75,000 m and 29 never reached City (3,000 m).
- Tests: `weekly`, `champ`, `weeklook`, `labspot`.

## Version 50 (place version 86)
- Luck and spawn (`tools/sim/spawn.luau`, `lucky.luau` measure every zone for free, pass, pass + 2x, pass + 5x and admin luck). Road looks: `Mutate.road`, zone factors 2.3 to 1.7, so about 4% of road animals have a look in Meadow and 14% in Myth without any boost. In Crystal Rift it was 0.7% and ignored luck and the pass; now 5% and multiplied by luck.
- Rift calls use the luck of the ride: looks times luck, Star Stag chance times the square root of luck (1 in 40 without a boost, as before; the sure one at 60 calls stays).
- Very high luck hit the caps and stopped doing anything. Over 20x on the road (`Mutate.Rich`) and over 600x in a crate every doubling is one more try and the best one counts (`Mutate.tries`, 7 at most). Under these numbers the odds are the same as before. Unicorn and World Serpent are capped at 12% each.
- Potions: no hidden roll at the end of a ride any more. From Rebirth 10 a bottle floats over the road in a soap bubble (`server/Potions` lay / sip, `client/Bottles`). The server picks the metre and the kind, about one in 24,000 m, the rest is carried to the next ride; a missed one comes again after 1,500 m. `Sip` checks the live ride, the place and pays once.
- Event 17 Bubble Bath (`Skies/Suds`, `Idols` Bob, `Moods[17]`, `tools/vox/props14.py` P_19, `sky.py` bath and soap): 5x Candy pets, five times as many potion bubbles.
- White blocks on the start line: with Low performance on, 76 moving pieces of the waterfall were never placed and lay at the world origin. `Water.start` places them once.
- Tests: `bath`, `lucky`, `spawn`, new part in `potions`, `riftsafe` with luck.
- Road seams: the hill and bridge piece (D) had no side face for 8 studs at both ends in all 11 zones, so the sky was visible through the bank. `chunks.py` keeps the rise at 0 on the joint; only the W_ meshes were uploaded again.

## Version 51 (place version 87)
- Worn tails open with Rebirth 1 (`Intro` step "Wear", `Intro.worn`). Before it nothing is drawn on the back, gives Grip or can be put on; the server refuses "Wear" and "WearBest". Players who had the game open before the staged start (`Open`) keep theirs. The first rebirth puts the best set on.
- Only the strongest worn tail is drawn on the back, all of them still give Grip. The sway keeps a running phase; before, speed times clock made the tail jump on every start and stop.
- Grip lesson: one line with the hand on the road bar on the first ride, one in the lobby after the second ride. The hand flips when its target is at the bottom of the screen.
- Saves of 42 players: most stop after 1 to 4 rides at 600 to 2,500 m and never saw City. `Config.Ease` (less drain in the first zone, rides 1 to 7, before Rebirth 1) is lower. `tools/sim/city.luau` weak player: City seen by ride 4 was 33%, now 87%. `life.luau` shows no change for the later game.
- Index: the next slot shows how many kinds of animals are missing (8/9), later ones only a lock.
- Tests: `unlock`, `tailfan`, `city`, new cases in `hack` and `tests`.

## Version 52 (place version 88)
- Road camera: the lift starts a little lower and reaches higher for tall animals (`Run.luau` reach, RISE 24). Angle, distance and the rider's place on the screen stay within 1 to 4% of before.
- Low performance on: no effects on worn tails, pen pets or carried pets (`Aura`, `Avatar`, `Pen`).
- Lobby music: six songs in turn (three new ones, checked in the cloud with `cloudears`).
- Admin broadcast is a small bar at the top with the sender's avatar head, the name and one or two lines (`UI/Speech`). The server filters the text and sends the id of the sender, the client never picks it.
- Walk speed in the lobby is 25 (was 21.5). The heist keeps 21.5 (`Config.Sneak`) and escaped pets run faster by the same share, so the events play as before.
- Tests: `calmpets`, new cases in `extras`, `panels`, `camera`.

## Version 53
- Storybook, zone 12 (100 to 130 km, 8 Rebirths): 11 creatures, five scenes, pages instead of calls (`Story`, `Pages`, `Leaves`, `Scenes/Tales`). Design, numbers and the history of the pack: `docs/ideas/storybook/README.md`.
- Rule from now on: every new zone ships with 9 to 12 creatures. Older zones below 9 today: City 7, Savanna, Jungle, Reef, Snow, Toy Box and Rift 8.
- `tools/sim/zonebal.luau` is the balance check by zone: rank shares, block odds, index steps, and every zone must pay more on average than the one before.
- Seen, not changed: in Myth a bit more than half of the road animals come from older zones, so the middle animal pays 4.0K against 7.7K on The Moon; the average is still x2.2.
- Loading screen: the logo waited fully transparent for `IsLoaded`. A picture that is never drawn may never report it, so the logo stayed away. It is now visible from the first frame, pops when the download is confirmed (or after 2 s), is asked for up to four times, and the name of the game stands there as text if the picture does not come. `LOGO_FAIL=1 lune run tools/sim/cover.luau` shows that case.
- A pet that an old server does not know waits in `Profile.Odd` and comes back on a new server, so old servers may run on.
- Rebirth 8 now asks for the Crystal Rift (75 km) instead of Myth Temple; rebirths 7 to 8 follow the same rule as the others: each opens the zone right after the one it asks for. Coins unchanged (1T). `ladder.luau` checks it up to 8. In 4 simulated lives Storybook opens after 8.7 to 10.1 hours of play.
- Voice chat support switched on for the experience (setting, not code). Only players Roblox allows can talk.
- Published as place version 89 on 2027-01-01, store text updated. Full suite (known leftovers only), 24 of 24 cloud checks, 16 of 16 pictures approved.

## Version 54
- Storybook pictures in the index, pens and trade were shot darker than all older pages (average brightness 0.40 against 0.56 to 0.58 on the older pages, now 0.62). All 121 were rendered again with the light of the older ones.
- Grip text: `%.4g` turns into `1.305e+04` from 10000 up. `Util.brief` writes short numbers everywhere that format was used (Index, Hud, Reel, Odds, Raise), and the total reads as `x131 Grip` from x10 up. Display only: `profile.Tails` is written in `Runs` after a checked catch and in `Admin`, nowhere else. `tools/sim/richindex.luau` opens the Index with every tail in every look.
- The five Storybook films were rebuilt from scratch, see `docs/ideas/storybook/README.md`. Flying bricks in them go away from the camera (`s.Gentle`).
- Published as place version 90 on 2027-01-01. Full suite (known leftovers only), 24 of 24 cloud checks, 23 of 23 pictures approved.

## Version 55
- Entering a zone with too little grip: still allowed from a quarter of the zone's need, but the grip now drains faster, `(need / grip) ^ 1.5`, at most four times (`Grip.strain`, `Config.Power.Strict, Steep, Worst`). From the zone's need upward nothing changes. Meadow and City are left out, new players live there. Half the needed grip goes 300 to 500 m now instead of 390 to 600, a quarter 215 to 330 instead of 330 to 530 (`tools/sim/weakgate.luau`; the launch itself carries about 200 m). Two lives of 8 hours are the same as before.
- "1 in N" stays the chance inside the zone where the animal was caught, so equal numbers from two zones are not equal animals: a later zone pays more.
- Published as place version 91 on 2027-01-01. Full suite (known leftovers only), 24 of 24 cloud checks.

## Ad plan (not started, the owner decides)
- 8 January 2027 18:00 to 11 January 18:00 Istanbul, All plays, All Players, no targeting, lifetime budget from 16 ad credits. Read the result on 13 January.
- Four thumbnails: Galaxy tiger "1 in 8,000" (image 86160594659575, the number is the real Galaxy rate), blue dragon 99486349106537, doodle man 109915543844352, red T-Rex 72922887497258.
- Test campaign, approved by the owner, created 1 January 17:15 Istanbul: 1 ad credit lifetime, ends 23:59 the same day, All plays, All Players, one picture: blue dragon "YOU" 99486349106537. Campaign a4fba4aa-7c55-4de4-aedc-74ace157d311. It checks delivery and whether strangers stay; 1 credit is too little to compare pictures.
- Result of that test: 342 impressions, 2 clicks, $0.04 spent when it ended; impressions only started to climb in its last hour.
- Second test, approved by the owner, created 2 January 00:33 Istanbul: 2 ad credits lifetime, 2 days, ends 3 January 23:59, All plays, All Players, Galaxy tiger 90350463517275 (no text) against blue dragon 99486349106537. Campaign 66aaf36a-7071-44d8-9cd4-df49fe66dcc5.
- New ad pictures: upload as `Image` to the owner's own account (the billing account), then pass the asset id. Group assets may need Open Use.
- Goals: Only longer plays reaches mostly 18+ and costs more per play. Kids and Select costs more and needs several days. A game that has not qualified for Kids and Select is open to 16+ only in the first phase: check Audience Reach in Creator Hub before the big campaign.
- Confirmed by the owner's Creator Hub on 2 January: the game is open to 16+ only. Every step for under 16 is done except 100 highly engaged players (3 on 1 January 22:00). Read the number again on 4 January; its rise decides the goal of the 8 January campaign.
- 2 January: the owner raised the second test from 2 to 4 credits, one campaign with both pictures. Roblox shows thumbnails evenly and there is no budget per picture, so on 3 January the weaker ad is paused only if the difference is clear.
- Minimum budget is 0.95 per day of the schedule, lifetime budgets too.
- Real numbers of earlier ads on this account: Caravan 14,678 impressions, 246 clicks (1.68%), $3.98. By picture: "YOU" with an animal running at the viewer 1.78%, "KM 60" 1.69%, "FASTER!" 1.51% (too close to call a winner). Grand Library pictures 0.40% to 1.00%.
- Galaxy tiger 86160594659575 is refused by ads until it is Open Use. The new triceratops picture (1 in 25, 150, 800) has true numbers; "1 in 15K" on the chest picture matches no mutation.
- Asked the Ads API on 1 January (read only): minimum $0.95 a day, Earnings goal not available yet. Its range for 3 days: 16 credits 340 to 3,700 plays, 30 credits 630 to 6,700, 50 credits 990 to 10,000. Its own suggestion is 16 a day for 5 to 10 days.

## Version 56 (place version 92)
- Lobby camera: first person allowed (min zoom 0.5) and max zoom 70 instead of 45. Only in the lobby: `Camera.near` runs from the lobby tick, and `Camera.hold` (ride, crate, films) always puts the minimum back to 6, frees the mouse and makes the body visible again. An open window frees the mouse through the shade button (`Modal`).
- Worn tail sparkles stop when the camera is closer than 4 studs, so they do not cover first person.
- Roblox menu open: "PLEASE DON'T LEAVE!" and the coins your pen earns in 4 hours (12 with the Night pass), from the same numbers as `Pens.away` (lasting perks are not counted, so it can only be too low). No pets yet: "Your next pet is waiting on the road!". `src/client/UI/Stay.luau`, client only, no remote.
- Catch screen: a mutated Common pet no longer says "Common" under "1 in 740"; income has the coin icon.
- Why reviewers are cold (data 18 Dec to 1 Jan, 54 joins): 47 of 52 testers are 16+, PC loses 6 of 21 in the first ride and 4 more before the second, 26 and 27 Dec were the worst days, better since 29 Dec. Small numbers, can include the team.
- Not built from the playtest: speed lines and shake (owner rule).
- Test: `tools/sim/stay.luau` (PC and phone). Untested: how Roblox's own menu covers the text, real first person on devices.

## Version 57 (place version 94)
From one Discord review (played on a laptop): joining feels flat, slow motion while leaping annoys, models and UI weak, crate text small, crate sound weak, top UI tiny.
- First-leaps slow motion is gone (`Ease.luau` removed). New players get aim help instead: `Sim` moves the leap toward the tail, `Config.Leap.Aid = 30` x (1 - `Luck.Ease`). Measured (`tools/sim/ease.luau`, reaction 0.25, 0.45, 0.65 s): no help 77, 50, 39% caught; old slow motion 84, 73, 66% with about 10 s of it per ride; help of 25 gives 87, 75, 66% with none. The single pause of the first leap lesson stays. Rare animal dive 1.15 to 0.6 s and at most once a minute; fall slow motion for 2 falls, 0.5 speed.
- `UI/Spot.luau`: everything but the target goes dark, in the lobby before the first ride and while the leap is taught. It fades by itself when nobody calls `Spot.aim`.
- `Kit`: PC and tablet HUD about 45% bigger (1366x690: 0.42 to 0.61), panels 0.72 to 0.8 of the base, new kind "Show" for the crate text. Rarity is a coloured plate.
- Crate: camera lower and closer, the animal stands under the text. Sounds `Thud` (each shake, rising) and `Bloom` (opening), ours, from `tools/audio/curio.py`; lobby music steps back while a crate shakes.
- Duck, Pig, Sheep, Goat, Cow redone for the view from behind; their pictures too: `PICK=1,2,3,4,5 python3 icons.py animals` redraws only those cells.
- Tests: `coach` checks that the light comes and goes. Untested: real devices, how the new sounds feel on a phone speaker.
- Light, second look: in the ride it is only on while the game stands still for the leap lesson (at most 4.4 s at once; before, 8.8 s at once and 20.8 s in all for a player who never presses) and lighter there (0.42), lobby 0.46. Test `tools/sim/spot.luau`.
- Published 2 January 2027. Full suite ran before this last change; after it the tutorial, hack, monkey and light tests and the 24 cloud checks.

## Version 58 (place version 96)

- Glove offer: when the next glove can be paid, a card with its icon and Buy comes at the top for 9 s (`UI/Nudge.luau`). Buy brings the player to the shop, where the normal price button buys; once per glove, again after 4 minutes at most, never over a lesson, a ride or a window.
- Sell window: one tap picks one animal. The Multi button next to Pick weak (off each time the window opens) lets several be picked; Pick weak switches it on.
- Lobby: all 7 benches, the trees, rocks and lamps in front of the portals and the 11 trees on the wall between them are gone. `tools/vox/hubprops.py` writes props and solids after a change in `hub.PLACES`.
- Creek: a small fish leaps now and then near a player at the water (`Fish.luau`, every 7 to 15 s, 2 studs long). A click within 26 studs makes it roll and say "Yahoo" (own synth voice, `tools/audio/voices.py`). Client only, no reward, no message to the server.
- Test `tools/sim/lobbyfix.luau` (pc and phone).
