# Fix list

Every fix, change or addition the user asks for goes on this list **before** any work on it starts.
Long sessions summarize the older chat, and a fix said once drops out; this file doesn't. It wins over memory and over any plan.
The hooks in `.claude/settings.json` show the open lines with every user message and after every compaction.

## How to use it
1. **Log first.** One line per ask under Open, newest first: the date, the user's words in quotes, then **Check:** how you
   will see it working. A message with three asks gets three lines.
2. **Done means seen working.** Move a line to Done only after you saw it work in a Studio playtest. Add the proof
   (screenshot path or what the playtest showed) and the commit. Code alone is not proof.
3. **Never drop a line.** If you can't do one, or it clashes with another ask, keep it under Open with **Blocked:** and
   the reason, and tell the user. Only the user cancels a line (move it to Done as "Cancelled by the user").
4. **End every reply with one line:** `Still open: N (short names)`.
5. **Subagents can't see the chat.** Paste the lines a subagent works on into its prompt. Only the main session edits this file.
6. **Both sessions use it.** The cloud session adds lines here too; treat them the same.

## Open
- [ ] **2026-12-15** "what about my previous prompts that it didnt fix, can we get it do to them?": find every earlier ask that isn't done and put it on this list, as `docs/RECOVER-ASKS.md` says. The cloud chat is checked (its open asks are on this list). **Check:** `python tools/collect_asks.py --check` says every message is accounted for.
- [ ] **2026-12-15** "please test all of the strong turrets. they should all be able to clear any round within grasslands increidbly fast": the change is in (D8 MinFireRate, Spill, Rush), but the rerun of all 37 Legendary+ turrets on Grasslands wave 99 + the boss isn't done. **Check:** each turret's clear time listed in `docs/design-review/turret-hordes/NOTE.md`.
- [ ] **2026-12-15** "the more rare the structure, generally the bigger it is ... the monster need to get through each room to actually topple it": built (D19), but the visual review isn't. **Check:** desktop and phone screenshots of every fortress tier and a room collapse in `docs/design-review/fortresses/` with a NOTE.md.
- [ ] **2026-12-15** "i want this sound [KACHING] when landing on a luck multiplier, and can u pitch it up each time it stacks": built. **Check:** a playtest log showing the KACHING plays on each badge with a rising PlaybackSpeed; the user confirms by ear. **Log done** (2026-12-15): `docs/design-review/sound-logs/NOTE.md` (every multiplier plays it, a stacked one 1.00 → 1.08). Waiting on the user's ear check.
- [ ] **2026-12-15** "there should be sound effects for turrets getting built, the more rare it is, the more extreme the sound effect": built. **Check:** a playtest log of the layers played per tier when placing a Common, an Epic and an Infinite turret; the user confirms by ear. **Log done** (2026-12-15): `docs/design-review/sound-logs/NOTE.md` (Common, Rare, Epic, Infinite layers). Waiting on the user's ear check.
- [ ] **2026-12-15** "it just ... ignores or forgets prompts and fixes i tell it": this list, the hooks in `.claude/settings.json` and a CLAUDE.md cut from 226K to 70K characters (commit 43ad250). **Check:** on the PC, after the pull and a restart, every user message comes with "Open lines in docs/FIXES.md" and every reply ends with "Still open: ...".
- [ ] **2026-12-13** "this one is a example of how i want an arena to look in terms of consistency of assets and lighting and mood": the art direction pass for worlds 6-8 (Ocean Islands, Haunted Forest, Sky Realm); 1-5 are done. Paused by the user until 2026-12-16 1 PM EST. **Check:** review shots and a note in `docs/design-review/<world>-arena/` for each.

## Done
- [x] **2026-12-15** "when in the turrets menu, show the dps and rarity of the turret": tier in its colours, role, and a DPS (structures: HEALTH) readout on every bag card. Proof: desktop `docs/design-review/bag-stats/02-turrets-round2.jpg`, `03-structures-round2.jpg`, phone `04-turrets-phone.jpg` (Studio, iPhone 17 Pro size, 2026-12-15), NOTE.md there; commit a2665d0.
- [x] **2026-12-15** "the most dramatic animation u can think of 1 in 1000, and then a even crazier one for 1 in 10 000" (then "go ahead with the cutscenes"): the SURGE (1 in 1K, 4.6 s) and the CATACLYSM (1 in 10K, 9.3 s+) from BRIEF.md, 3 review rounds. Seen working in Studio: every beat at desktop and phone, both skips, Skip Reveals 1 in 10K, 60 monsters frozen and thrown 20 → 45 studs with no damage taken, death mid-ritual restores everything, Infinite tear, no Output errors. Proof: `docs/design-review/roll-cutscene/NOTE.md` and its 23 screenshots; commits 6762653, 6abb301. Left for the user: the sounds by ear, and a 2-player check of the column other players see.
- [x] **2026-12-15** "intiial load in screen is low quality and obviously ai generated, please look at other loading screens online for inspiration": a night-sky boot screen with real 3D dice over the wordmark, a hairline loader and one tip, then a camera glide from the lobby's establishing shot into your camera. References in PLAN.md, 3 review rounds, a 3-font type study (Montserrat Heavy picked). Proof: `docs/design-review/loading-screen/final-desktop.jpg`, `final-phone.jpg`, `reveal-start-desktop.jpg`, `reveal-start-phone.jpg`, NOTE.md there; commit 24c7b4e.
- [x] **2026-12-15** "lobby light up is so delayed" (asked which: "Lights pop on late"): the lights already in the world at join only drew ~18 s later (engine); the loading screen now switches every light off for a frame and on again before it reveals the world. Proof: `docs/design-review/lobby-lights/fixed-6s.jpg` (lit the moment the loading screen lands, 5.7 s) and `fixed-23s.jpg` (nothing more switched on), NOTE.md there; commit f9c498c.
- [x] **2026-12-15** "i literally told u to not fucking sell when ur inventory is full and it should be deleted": a full bag deletes the weakest item, no Coins (D11). Proof: `docs/design-review/auto-sell/deleted-desktop.jpg`, commit d5fcec4.
- [x] **2026-12-15** "there shouldn't be the lamps with linking chrsitmas lights for where the player leads to from the lobby. the player should walk forward into no obstacles till he gets to the tower": the spawn walk's light gate is gone (kept in `ServerStorage.LobbySpawnGateBackup`). Proof: `docs/design-review/lobby-lights/lit-21s.jpg` (playtest 2026-12-15, clear walk from the spawn to the fountain), commit 7daa553.
- [x] **2026-12-15** "make it 1 in 1000": the rare-pull cutscene plays from 1 in 1K for the player (D18). Proof: commit c9a70eb, copied into Studio in commit 421622a.
