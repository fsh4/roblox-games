# Grab A Tail: short handoff

Roblox game, universe 6019046692, place 17581720949. Reply in Turkish, in-game text in English. Phone first, PC and gamepad too.

## Before you start
- Fresh machine: `bash tools/setup.sh` once (seconds), then `bash tools/build.sh`. Work folder is `$SP`, by default `/tmp/gatwork`.
- Read this file and `docs/HANDOFF.md` (map of the code, events, decisions, taste of the owner). Then `tail -60 docs/PLAN.md`. The full plan is long: search it, do not print it.
- Private notes and the owner's skills are in the vault, not here: this repository is public.
- Never print the `props = {` line of `src/shared/Data/World.luau`, `ids.json` or `media.json`.
- No subagents unless the owner asks. Keep tool output short. Run the full suite once per release, single tests while working.

## Roblox key
The key is a network secret of the cloud environment (host `apis.roblox.com`, header `x-api-key`). The scripts send a dummy value and the environment puts in the real one. Check: `python3 tools/run/vers.py`. On 401 the secret is missing: tell the owner where to add it, never ask for the key in chat. If a key file exists instead, set `RBX_KEY_FILE`.

## Commands (run in this folder)
- Build: `bash tools/build.sh`, must end with `lint lines: 0`
- One test or some: `bash tools/run/par.sh "zonedots" "extras"`
- Full suite (about 8 minutes, in background): `bash tools/run/all.sh`, log in `$SP/v40/all.log`
- Long balance run: `lune run tools/sim/life.luau <skill 0.6> <hours> <seed from> <seed to>`
- Models for renders: `bash tools/run/models.sh` (five minutes, in background). Effect pictures in renders: unpack `vfx-tex` of the vault's `araclar-vfx-*.zip` into `$SP/v18/tex`
- Commit and push: `bash tools/run/ship.sh "message" "trailer"`, stops if it sees a key
- Render: `ONLY="regex" node tools/view/shoot.js <json> <outdir> 1`
- Versions, pass prices, save, publish: `tools/run/vers.py`, `tools/run/prices.py [set]`, `tools/cloud.py`
- Known harmless: `reveals` and `weather` problems 1, `ropes` and `sights` need arguments, `blank` faults 2, `curio phone skin` sometimes misses once

## Release
Players online 0 or few, live version still ours, save, cloud test, publish, commit, vault note and Canvas card (project folder of Grab A Tail in Obsidian/Vault).

## Rules
- Player saves are live. Lists saved by index (variants, rarities, worlds, gloves, stations, eggs, goals) are only appended to or changed in place. Never write to the old store `tails_v1`.
- Every new message to the server needs a check of type, range, owner and cooldown, plus a case in `tools/sim/hack.luau`. Luck and money are server decisions, `Herd.pick` must give the same result on both sides.
- Admin panel: only the Admin role of the group, checked on the server.
- Keys never go into the repo, chat, notes or output. Check for them before every commit.
- No wind, speed or rain lines on screen, no loud or scary sounds, thin music. No generic UI. No emoji or needless comments in code.
- Ask before new cutscenes, paid generation, ads, or deleting anything the owner made.
- Not approved: shared rare animal every 5 minutes, remodel of the 12 most seen animals.
- Progress ladder: `Rebirth.luau` and `Rebirth =` in `Worlds.luau` belong together. Each rebirth must open the zone right after the one it asks for.
