# Roll a Defense — Project Guide

This file is the single source of truth for the design, structure and build progress of **Roll a Defense**.
Work inside Roblox Studio is done with the Roblox_Studio MCP tools. The place open in Studio is the game.

## Read first: the fix list (`docs/FIXES.md`)
The user's asks were getting lost: in a long session the older chat is summarized, and a fix said once drops out. So:
- **Every ask goes on `docs/FIXES.md` before you start on it:** one line per ask, the user's words in quotes, and how you'll check it. The list wins over memory and over any plan.
- **Done means seen working in Studio,** with the proof (screenshot path or what the playtest showed) and the commit. Code alone is not proof.
- **Never drop a line.** If you can't do one, mark it **Blocked:** with the reason and tell the user. Only the user cancels a line.
- **End every reply with one line:** `Still open: N (short names)`.
- **Subagents can't see the chat:** paste the lines a subagent works on into its prompt. Subagents read the list; only the main session edits it.
- Hooks in `.claude/settings.json` (`.claude/hooks/fixlist.py`) show the open lines with every user message and after every compaction, and ask once at the end of a turn if the list wasn't checked.

## Where things live
- `docs/FIXES.md`: every user ask and its status.
- `docs/BUILT.md`: what is built in Studio and where it lives, the checklists of the build phases and passes, and the Phase 20 QA report (with its known issues). Moved out of this file on 2026-12-15 to keep it small: Claude Code warns above 40,000 characters, and this file had grown to 226,000. Read a system's entry there before you change it, and add new entries there, not here.
- `docs/TESTING.md`: how to test each feature in Studio. New test steps go there.
- `docs/design-review/<area>/`: plans, review notes and screenshots per area.

## Working agreement
- Work through the phases continuously. For each phase: build it, playtest it with the MCP, fix any errors in the Output, check it off (Progress in `docs/BUILT.md`), add its "how to test it" steps to `docs/TESTING.md` (not in chat), back up to `src/`, commit and push. Then immediately start the next unchecked phase. Keep going until Phase 20 is done. Only stop if truly blocked or a decision only the user can make is needed. Things only the user can do (Studio settings, publishing) go in "Needs the user" near the end of this file and don't block progress.
- If the user describes a bug or a change, log it in `docs/FIXES.md` first (see "Read first" above), then fix it before moving on.
- For big phases, split work into subagents named for their job (e.g. item-data-writer, enemy-ai-builder). Use a cheaper, faster model only for simple non-visual tasks like data tables, and the strongest model for complex systems like networking, saving and combat. Visual work (UI, models, maps, lighting, VFX) is never given to a cheaper model (see Design quality bar).
- **Work in parallel** (user request 2026-12-18, "also u should create sub agents so u can do these tasks at the same time"): when a request or a brief has independent tasks, hand them to subagents that run at the same time (in the background), each with its FIXES lines pasted in, and do your own part meanwhile; a fresh-eyes review or a check of your own work counts too. The main session merges their work, edits `docs/FIXES.md`, commits and pushes. Studio work stays one at a time (one Studio, one playtest): do the Studio part yourself and give subagents what doesn't need Studio (code, data, docs, the balance model).
- **One manager** (user decision 2026-12-31, "ur now the manager by the way and u direct the other chats and create/close them"): the cloud session that writes `src/` and the day briefs directs the game's other chats, opens new ones and closes finished ones. The other chats take their work from it and from the brief, push what they finish, and don't start work of their own. The user's word always comes first, in whichever chat they say it. One chat in Studio at a time.
- After each phase, copy every script from Studio into `src/` in this repo (backup only; Studio stays the source of truth), verify with `python tools/verify_export.py`, then commit and push. Layout mirrors the Studio tree: `src/<Service>/<Folder>/<Name>.lua` for ModuleScripts, `.server.lua` for Scripts, `.client.lua` for LocalScripts (Rojo naming). Delete files for scripts that no longer exist in Studio.

## Design quality bar (user decision 2026-12-13; applies to ALL future work)
The old result looked cheap and obviously AI-generated. Quality matters more than speed or credits. Take the extra time, use the strongest model for every visual decision, and never hand visual work to cheaper subagents.

### Process (mandatory for every visual change)
- **Before building:** study the references (`docs/reference/`, `docs/reference-notes.md`) and write down what specifically makes them look premium (hierarchy, contrast, spacing, materials, motion). Then write a short plan for the screen or asset.
- **After building:** take MCP screenshots at desktop size AND phone size (Device emulator). Look at them critically and write an honest critique: what looks cheap, generic, misaligned, cluttered, low-contrast or inconsistent. Fix it and screenshot again. Repeat until it would pass in a top-10 Roblox game: at least 2 revision rounds per screen, more if needed.
- **Save the final screenshots** in `docs/design-review/<area>/` with a short note on what changed, and commit them, so the user can review without opening Studio.
- **Never mark visual work done based on code alone.** Only screenshots count.

### UI rules
- **Ban the AI look:** no FredokaOne, no default BuilderSans everywhere, no generic navy/purple gradient panels, no emoji as icons, no identical rounded boxes for every element, no walls of small text.
- **Typography:** pick fonts on purpose. Do a type study: try 3 candidate pairings (a display font for titles and numbers, a clean font for labels) on the real HUD, screenshot each, pick the best and explain why. Big bold numbers for currencies, a clear size hierarchy, and text strokes and shadows tuned for readability over the 3D scene.
- **One coherent visual language** that fits Roll a Defense (chunky, tactile, game-like: thick outlines, bevel or 3D-feel buttons, strong colour coding). Define it once as tokens in `UIKit`:
  - colour palette (exact hex values)
  - corner radii
  - stroke widths
  - spacing grid (8 px)
  - shadow style
  - motion timings

  Every screen uses only those tokens.
- **Layout:** clear hierarchy (the eye goes to Roll, Coins and player health first; there is no Core, see D7), consistent margins, aligned to the grid, nothing crammed, generous negative space. Safe areas on phones; touch targets at least 44 px.
- **Icons:** one consistent icon style across the whole game (same stroke weight, perspective and colour treatment). If the Creator Store pack doesn't match, find a better one or generate custom PNGs into `assets/ui/` and add bulk-import steps to "Needs the user".
- **Motion:** every panel and button animates with intent (spring/back easing, 0.15–0.3 s), but nothing is busy or distracting.

### Asset rules
- **Check every Creator Store asset before use:** look at it in a screenshot, in context, next to our other assets. Try several candidates, pick the best, and write down why in the review note. Reject anything that:
  - clashes in style, scale, colour, poly level or texture detail
  - has realistic textures in a stylized world
  - looks dated or has bad topology
- **One asset family per world:** prefer one consistent family over mixing many sources. If no good asset exists, build it carefully (consistent bevels, proportions, palette) instead of using a bad one.
- **Follow `docs/art-direction.md`.** Consistency beats quantity: remove props that don't fit rather than leave them.
- **Check the whole scene** from the player's real camera angle and on a phone, not just up close.

### Order of work after this reset
1. Audit everything (HUD, every menu, the roll reveal, the lobby, every world's assets) → `docs/design-review/audit.md`, worst first.
2. Fix in that order: HUD + typography/visual language first, then menus, roll reveal, lobby, then each world's assets.
3. After each area: playtest, fix Output errors, back up to `src/`, commit and push the code plus the screenshots.

==================== DESIGN ====================

# Roll a Defense

## Core loop
Players control their own character in a 3D world. Enemies attack in waves and hunt the players (there is no Core, see D7). During a run, players earn Coins and spend them to roll random items: turrets, structures and weapons. Survive to wave 100 to clear the world and unlock the next one.

## Item categories
1. Turrets: the main source of damage. Placed on the ground or mounted on fortress rooms. They aim and fire automatically.
2. Structures: range from a single wall that attracts nearby enemies (they attack it instead of the players) up to fortress rooms. Rooms snap together to build large fortresses. Turrets can be placed on room roofs and walls. Rooms also count as shelter from weather (see Worlds).
3. Weapons: held and used by the player's character, melee and ranged. Players fight alongside their turrets.

There should be a huge number of unique items. Start with at least 10 per category to build the systems, all defined in data modules, with a goal of 150+ items total. Each world also has items that can only be rolled in that world.

## Rarity (10 tiers)
Each item has its own rarity written as "1 in N". Tiers and their ranges:
1. Common: 1 in 2 to 1 in 10
2. Uncommon: up to 1 in 100
3. Rare: up to 1 in 10K
4. Epic: up to 1 in 1M
5. Legendary: up to 1 in 1B
6. Mythic: up to 1 in 1T
7. Divine: up to 1 in 1Qa (quadrillion)
8. Celestial: up to 1 in 1Qi (quintillion)
9. Cosmic: up to 1 in 1Sx (sextillion)
10. Infinite: up to 1 in 1Sp (septillion)
Each tier has its own color and look. Show big numbers with suffixes: K, M, B, T, Qa, Qi, Sx, Sp.

## Mutations
Every roll also has a separate small chance for a mutation that multiplies the item's stats: Golden x2 (1 in 20), Rainbow x3 (1 in 100), Shadow x5 (1 in 1,000), Void x10 (1 in 100,000). Mutations show as a visible effect on the item.

## Traits
Every rolled item also gets a random Trait, for example Swift (+20% fire rate), Sharp (+25% damage), Sturdy (+30% health), Lucky (+10% Coins from its kills). Traits can be rerolled with Trait Rerolls.

## How a roll works
- Total Luck = dice multiplier x upgrade tree Luck bonus x rebirth multiplier x any active potions.
- To roll: go through the item pool from rarest to most common. For each item, the chance is Luck divided by N (capped at 1). The first one that succeeds is the result. If none succeed, give a random Common.
- Chances can be smaller than 1e-16, which normal random numbers cannot represent. Use a method that still works at those sizes, for example rolling in two stages.
- (Superseded by D1: rolls show the item's base "1 in N", never Luck-adjusted.) The UI shows each item's odds as "1 in N" adjusted for the player's current Luck.

## Roll reveal
Like the Roblox game Anime Dice: after every roll, show the item name, tier, mutation, trait and its "1 in N" odds. The animation size depends on how rare the pull was for that player's current Luck (N divided by their Luck), not only the item's tier:
- Easy pulls: a quick pop.
- 1 in 1K or rarer for that player: a glow and a sound.
- 1 in 1M or rarer: a full-screen cutscene with screen shake, plus an announcement to everyone in the server.
- 1 in 1B or rarer: an announcement in every server (use MessagingService).
Players can choose to skip animations below a threshold they set. Auto Roll rolls automatically whenever the player has enough Coins.

## Currencies
(Superseded by D17 below: there is one currency, Coins, kept forever; Cash is gone.)
- Coins: earned during a run from kills and waves. Spent on rolls. Reset at the end of every run.
- Cash: earned at checkpoints and at the end of each run, based on waves survived and the world number. Permanent. Spent on dice and the upgrade tree.
- Unwanted items can be sold for Coins during a run.

## Dice (permanent, bought with Coins in a Dice Shop since D17)
The player equips their best die. Each die has a name, a rarity color, a Luck multiplier and a Cash price. About 25 dice, starting with Wooden (1x Luck, free), then Stone (2x), Iron (5x), Gold (12x), and climbing until the top dice reach around 1Qi Luck, so the highest rarity tiers are possible but extremely rare. Prices rise steeply. All dice go in a data module. A new profile owns and has equipped only Wooden (D20, 2027-01-01).

## Upgrade tree (permanent, bought with Coins since D17)
Nodes, each with levels that get more expensive:
- Luck: +60% to +360% Luck per hex, x17.5 with all ten (3x stronger since 2026-12-17, "luck upgrades should be 3x stronger"; was +20% to +120%)
- Money: +25% Cash earned per level
- Roll Speed: faster roll animation per level
- Storage: +5 inventory slots per level
- Starting Coins: +100 starting Coins per run per level
All nodes go in a data module.

## Rebirth
(Superseded by D14 below: the first rebirths come much sooner.) Unlocks only after clearing world 8. Resets Cash, dice and the upgrade tree. Each rebirth gives a permanent +50% Luck and +50% Cash multiplier that stacks.

## Lucky Spin
One free spin per day on a prize wheel. Prizes: Cash, Luck potions, Trait Rerolls.

## Augments
After every boss wave (every 10 waves), the run pauses and each player picks 1 of 3 random augments that last for the rest of the run. Examples: +1 free roll per wave, structures heal over time, turrets gain range for each nearby turret, +50% Luck for the rest of the run. All augments go in a data module.

## Worlds
8 worlds, unlocked in order. Reaching wave 100 clears a world and unlocks the next. Each world has its own biome, enemies, a boss every 10 waves, and environmental mechanics that affect gameplay:
1. Grasslands: day and night cycle. Enemies are stronger at night. Tutorial world.
2. Desert: sandstorms cut turret range. Heat drains player health in direct sun unless they are in shade or inside a room.
3. Snow: blizzards build up Frost on players who stay outside. Frost slows them, then damages them. Standing inside a fortress room thaws them.
4. Swamp: poison fog rolls in. Structures slowly sink and lose health unless built on raised platforms.
5. Volcano: eruptions launch lava rocks that damage structures. Lava rivers shift between waves.
6. Ocean islands: tides rise and flood low ground, destroying low structures. Build high.
7. Haunted forest: darkness limits turret vision unless lanterns are placed nearby. Ghost enemies pass through walls.
8. Sky realm: low gravity, wind gusts push players, and meteors strike random spots.
Each world's settings (enemies, mechanics, exclusive items, difficulty, co-op presets) go in a data module.

## Runs and checkpoints
A 100-wave run is long, so solo runs save a checkpoint every 25 waves. A player can leave and continue later from their last checkpoint.

## Progression
- Permanent (carries between runs and worlds): Cash, dice, upgrade tree, rebirths, unlocked worlds, the item Index.
- Per run (always starts empty): rolled items, Coins, placed structures, augments.
- Solo: the player's own permanent dice and upgrades apply.
- Co-op: personal dice and upgrades do NOT apply. Every player starts the same, with a preset dice and upgrade level set for that world's difficulty. Players still earn Cash and Index entries.
- Clearing a world in co-op counts as cleared for every party member.

## Item Index
A collection book of every item, mutation and trait the player has ever rolled. Completing sections gives permanent rewards like Luck boosts.

## Lobby and parties
- The lobby has party pads (squares on the ground). The first player to step on a pad becomes the leader and sets the max party size, from 1 to 4.
- Other players join by stepping on the pad. Stepping off removes them.
- The leader picks the world. Only worlds that every party member has unlocked can be picked. Example: if three players are on world 8 and one is on world 2, they can only pick world 1 or 2.
- When the leader starts, everyone teleports to a reserved server for that run.
- Teleporting does not work in Studio playtests, so a solo run must also be startable directly in Studio for testing.

## Difficulty scaling
Each extra player adds 75% difficulty, not 100%. Difficulty multiplier = 1 + 0.75 x (players - 1). So 2 players = 1.75x, 3 players = 2.5x, 4 players = 3.25x. Apply it to enemy health. Keep the 0.75 in a data module so it can be tuned.

## Monetization
Use MarketplaceService with placeholder IDs in one clearly marked config module. Game passes: 2x Cash, Auto Roll, Quick Roll, +20 inventory slots. Developer products: Luck potion (2x Luck for 15 minutes), Trait Reroll packs, revive once per run. Handle purchases safely on the server with ProcessReceipt.

## Saving
Use DataStores with session locking and safe retries. Save everything listed as permanent, plus solo checkpoints.

## Code rules
- The server decides everything. Clients only send requests (roll, place, sell, attack) and the server checks them.
- All stats live in data ModuleScripts in ReplicatedStorage. Balancing should never require editing game logic.
- Use ModuleScripts, keep each script small, use clear names.
- Everything must work on mobile touch, not just mouse and keyboard.

## Visual style
Bright, low-poly, chunky shapes. Each world has its own color palette. Each rarity tier has its own color.

## Folder structure
- ReplicatedStorage > Shared > Data (all data modules)
- ReplicatedStorage > Shared > Util (shared helpers like number formatting)
- ServerScriptService > Services (server game logic)
- StarterPlayer > StarterPlayerScripts > Controllers (client code)
- StarterGui (UI)

==================== BUILD PHASES ====================

Phase 1: Foundation. Number formatting with suffixes, all data modules with starter content (rarities, 10 items per category, mutations, traits, dice, upgrade tree, augments, world 1 settings), and DataStore saving with a player profile.
Phase 2: World 1 map and combat basics. Grasslands map, the Core, a basic enemy that walks toward the Core with pathfinding, waves, a boss every 10 waves, base health and a game over screen.
Phase 3: Rolling. Coins, the roll formula, inventory, the roll reveal animations scaled by luck, Auto Roll and selling.
Phase 4: Turrets and structures. Placing turrets, walls that attract enemies, fortress rooms that snap together, and turrets mounted on rooms.
Phase 5: Weapons. Player melee and ranged weapons, player health and respawning.
Phase 6: Permanent progression. Cash, the Dice Shop, the upgrade tree, the Item Index, checkpoints, clearing a world at wave 100, and world unlocks.
Phase 7: Augments, mutations, traits, Trait Rerolls and the Lucky Spin.
Phase 8: Lobby and co-op. Party pads, world selection limits, teleporting to reserved servers, co-op presets and difficulty scaling.
Phase 9 to 15: Worlds 2 to 8, one per phase, each with its map, enemies, boss, environmental mechanic and exclusive items.
Phase 16: Item expansion to 150+ items across all categories and worlds.
Phase 17: Polish. Animations, particles, sound effects and music from the free Creator Store audio library.
Phase 18: Monetization and shop UI.
Phase 19: Rebirth.
Phase 20: Full QA. Playtest everything, find bugs, exploits and balance problems, fix them and write a report in CLAUDE.md.

==================== END OF DESIGN ====================

## Design decisions (agreed with the user — these OVERRIDE the design above where they conflict)

### D1. Roll algorithm (no floor) — based on how Sol's RNG does it
- Effective odds of an item = N / Total Luck ("1 in N/Luck"). They decide which reveal plays (D18), but are **never shown when you roll** (user request 2026-12-16, "never put the luck adjusted rate when ur rolling. always puit what it would be when u have 0 luck"): the roll slot, the ticker previews, the cutscene's build-up counter (it climbs to them) and odds stamp, and the server/global roll messages show the item's base "1 in N" (`result.Chance`). The Index shows base odds too unless its Luck toggle is on.
- Go through the pool from rarest to most common, but **skip every item whose effective odds are 1 in 1 or better (Luck >= N)**. Those items would be guaranteed, so they are taken out of the rarest-first check instead of becoming a floor.
- For each remaining item, chance = Luck / N. The first success is the result.
- If nothing succeeds, give a random item from the skipped/easiest items (at low Luck this is a random Common).
- Result: with 300x Luck a 1-in-1,000 item is about 1 in 3.3 (very easy), but common items still show up and Luck never locks you onto a single item.
- Very small chances use a two-stage (mantissa/exponent) roll so odds below 1e-16 still work.

### D2. Multiplier chain rolls
- Any roll can land on a **Luck multiplier** instead of an item (e.g. x2, x3, x5, x10 … with rarer, bigger ones). Outcomes and chances live in a data module (`RollMultipliers`).
- Multipliers stack multiplicatively and apply to the player's **next** roll: x2 then x3 = x6 Luck on the next roll. The player can keep chaining.
- The chain resets as soon as the player lands on an item, which is rolled at the full chained Luck. This is how players hit really rare items.
- Each roll in the chain costs a normal roll. The current chain multiplier is always visible in the roll UI. The reveal threshold (D1 odds / Luck) uses the chained Luck.

### D3a. Free rolls and the bloom pop (user decisions 2026-12-13, 2026-12-14)
- **Rolls are free** (`GameConfig.RollCost.Base = 0`); there is no ROLL button (Auto Roll rolls, AUTO pauses). Coins are spent on Dice and the upgrade tree; the Wave Gift / Clearance Sale augments are retired. While rolling waits for a wave, a dark pill above the roll bar says when it resumes ("Rolling resumes next wave" / "in Ns" / "at wave N", the next wave once the First Round Buff is used up); now and then (user request 2026-12-17, "shouldn't be on the screen permanently. it can pop up sometimes, with an X on the top right to remove it": 40 s after joining, then at most every 210 s, for 14 s or until the break ends; its red X hides it for 10 minutes; `UI.RollGate.Status.Promo`) a gold KEEP ROLLING tag pops up in it and opens the SHOP at Nonstop Rolling (`RollGateController`, `Data.UI.RollGate`). There is no FOCUS button any more (user request 2026-12-17, "just remove the focus button").
- **Bloom pop** (replaced the reel on 2026-12-14, "use that sort of blooming pop up one"; review `docs/design-review/roll-pop/`): each result appears in place in the top-centre slot, blooms from 0.7 past full size and settles, while a soft glow in its tier colour swells behind the gem (`RollPresentation.Slot.Bloom`). The next result replaces it in place. There is no reel and no stand any more. `Reveal.BaseSeconds` is back to 1.2. Items land **silently** (user request 2026-12-16, "the ding needs to be removed. keep it for the luck rolls though"; `Audio.Landing.Sound` false): no ding, no tier sound, also for skipped results, the Double Roll twin and the bag-full poof; the ticker's clicks, the Luck badge sounds and the cutscenes stay.
- **Luck badges as in the reference recording** (`RollPresentation.Badges`, `RevealController.Clover`): a scalloped clover in the multiplier's colour (x2 green, x3 blue, x5 violet, x10 gold, x25 teal, x100 red, x1000 rainbow) with leaves whose seams draw an X, and "X2" in a bright shade with a heavy dark stroke.
  - The first badge of a chain bursts in: a big glow with faint rays and a big "X2" that shrinks, then the badge snaps in. Later ones land 1.45x big where the item was and shrink to size.
  - Every landing scatters little clovers across the screen.
  - The newest badge sits in the slot. With the next result it slides left into the row, and the row plus the slot stay centred on screen together.
  - An item blooms in beside the badges; after `UseDelay` they fly into it, it flashes, and the slot slides back to the centre. A rare-pull cutscene pops them away before it zooms in.
- **Ticker** (user request 2026-12-14, "it should pop up the rolls that its rolling past... ticking sound"; `RollPresentation.Slot.Spin`, `RevealController` spinThen): before each result lands, 5–9 other items of this world flick through the slot with a crisp click each (`Audio.Sfx.RollTick`, steady pitch) and a light haptic tick (`Haptics.RollTick`), slowing down (`Growth`) over `Seconds` (0.7 × the reveal speed). Previews are weighted towards what your Luck can hit (`Flatten`), so rare ones sometimes tease. Then the real result blooms in. A Luck badge waiting in the slot slides into the row first, so the ticker plays beside it. No ticker for cutscene pulls or results below Skip reveal.
  - **Model always matches its name** (fixed 2026-12-15; the model used to trail the name by a few frames, then showed blank):
    - **Rack:** the slot keeps a rack of `Slot.ViewRack` (10) item views, transparent until shown (`RevealController` views).
    - **Previews:** the ticker only shows items whose view has drawn, i.e. has been in the rack for a round (see Notes).
    - **Result:** its view joins the rack when the result arrives. At low frame rates the ticker ticks on (up to `Spin.MaxExtraTicks`) until it has drawn.
    - **Other views:** kept outside the gui (`ViewCache`).
    - **Sway:** the shown model sways as a 2D tilt (`Slot.TiltDeg`).
- Enemies have 10x health (`GameConfig.EnemyHealthMult`).

### D3. Auto Roll
- **Auto Roll is free: on by default, pausable, server-paced (user decision 2026-12-13).** There is no Auto Roll pass or product; the Nonstop Rolling pass below only lets it roll between waves.
- **Rolls happen only during waves** (user requests 2026-12-16, review `docs/design-review/roll-gating/`): from the moment a wave starts until its last monster dies (RunState `WaveLive`), the server rolls for each player once per reveal (`RevealSeconds` + `GameConfig.AutoRoll.GapSeconds`, so Roll Speed and Quick Roll speed it up). In the break between waves it waits. Every roll path asks `RollService:CanRoll` (`Shared.Util.RollGate`); a Jackpot already on its way still finishes.
  - **First Round Buff:** before the first wave of a run (a checkpoint continue too) each player gets `AutoRoll.FirstRoundRolls` (20) rolls. A small FIRST ROUND BUFF counter left of the Claim pill (under the top row on phones) counts them down (player attribute `FirstRoundRolls`). The first wave waits until every player's buff is used (user request 2026-12-18, "the start of every map needs 20 rolls or else how tf will someone play"; RunState `BuffHold`, START WAVE reads "N FREE ROLLS LEFT", AUTO WAVE counts `Run.FirstWaveDelay` 15 s after it, safety cap `AutoRoll.FirstRoundHoldMax` 120 s); buff rolls roll with AUTO paused, and co-op players away from the ROLL STATION and Nonstop Rolling owners don't hold the others. A Jackpot during the buff uses 2.
  - **Nonstop Rolling** (game pass, R$ 1,000, the first and biggest card in the SHOP): Auto Roll keeps rolling between waves too, in solo and co-op.
- The AUTO button in the roll bar pauses/resumes it (profile `Settings.AutoRollOn`, player attribute `AutoRollOn`).
- Rare pulls still get their moment: after a pull of 1 in 1K+ for the player (the cutscene since D18; there is no glow step any more), the auto roller pauses `GameConfig.AutoRoll.RarePauseSeconds` and the client plays the full build-up. A full bag pauses auto rolling with a "Bag full" toast every `FullWarnSeconds`.
- Co-op: auto rolls only happen while the player is within the roll station's range (same as manual rolls); otherwise the bar shows "Auto Roll paused: go to the ROLL STATION".

### D4. Turrets (revised 2026-12-13)
- **No per-type rule:** any number of the same turret, up to the player's cap.
- **Placement caps** (`GameConfig.Placement.Limits`, `LuckService:PlaceLimits`): turrets = 3 + 1 per rebirth; structures = 3 + 1 every 2 rebirths. Co-op uses `Worlds.<w>.CoopPreset.Rebirths` (default 0). Player attributes `TurretsPlaced/TurretLimit`, `StructuresPlaced/StructureLimit`.
- **A slot every 25 waves** (user request 2026-12-18, "make it so that u can unlock 1 new turret and 1 new structure every 25 rounds. so 3 becomes 4 turrets allowed to palce"): in a run, every `Limits.WaveStep` (25) waves cleared adds 1 to both caps, at most `WaveSlotsMax` (3): waves 26–50 +1, 51–75 +2, 76–100 +3, on top of the rebirths (`LuckService:WaveSlots`, from RunState Wave and WaveLive). Solo and co-op alike; a checkpoint CONTINUE or an admin start at a later wave starts with what its wave has earned. `PlacementService` resyncs the caps when the wave changes. The turret hotbar grows the slot with a NEW SLOT pop and fills it with your next best turret (`UI.Hotbar.Unlock`, at most 6 slots; also when the bar was empty), EQUIP BEST bounces, and the cap message says which wave gives the next slot. The balance model counts them (`sim.wave_slots`).
- Placed items leave the bag; picking up returns them. **Destroyed turrets/structures are gone for good.**
- **Structures never heal** (user request 2026-12-19, "remove regen on structures"): every structure's `Regen` is 0, `Util.ItemStats` gives structures none from traits or mutations, Mending doesn't roll on them (Ironclad and Immortal show their health part only, `Traits.DescriptionFor`), and Living Walls is retired. Turrets with Mending or Immortal and resting barracks soldiers still heal.
- **EQUIP BEST** (big gold button in the roll bar centre): fills the **turret hotbar** above the roll bar (`TurretHotbarController`, `Data.UI.Hotbar`, 3–6 slots = turret cap) with your strongest bag turrets (rarity, quirk tag, DPS, mutation chip, green ▲ when better than your weakest placed one). Drag a card onto the map to place it (`BuildController.BeginDrag/Drop`); drop it on one of your placed turrets to **swap** them (`PlaceRequest` `SwapId` → `PlacementService:Swap`, the old one returns to the bag). Tap a card (or keys 1–6) for normal build mode. The old server `EquipBestRequest` is unused.
- **Turret power** (user request 2026-12-19, "turrets should say their quriks, like splash damage, vs electric, stuff like that so they know why a lower dps turret is placed above a higher one"): every turret ranking (the hotbar and EQUIP BEST, SELL UNUSED, the server's EquipBest) sorts by power = DPS × the monsters one shot hits in a crowd (`Util.TurretPower`: a blast, a pierce line or an aura by the balance model's crowd densities (`TurretRoles.Balance.Crowd`), a chain by `ChainFalloff` per jump). Hotbar cards and TURRETS panel cards show the main quirk with that crowd factor ("SPLASH x5.3", "PIERCE x9.7", "CHAIN x2.3", "AURA x12", "FROST x3.4", "SINGLE"), and their tooltips say what each quirk does and "Ranked by its damage in a crowd: X DPS x5.3 = Y".
- **Your best are placed** (user request 2026-12-19, "also if the 3 best turrets are already in the field, it should say that"): once every turret slot holds a turret, the hotbar keeps only bag turrets that beat your weakest placed one (`UI.Hotbar.UpgradeMargin`), and its empty slots hide. EQUIP BEST with none to offer shows "YOUR BEST 3 ARE PLACED" where the bar goes ("NO TURRETS IN YOUR BAG" with an empty bag); its line reads "Best 3 placed · Structures 2/3" and its glow stops (client player attribute `BestTurretsPlaced`). A turret you roll that beats your weakest placed one comes onto the bar by itself, with its ▲.
- Turret stats are fixed and scale with rarity. As players roll rarer turrets, the older ones become useless and get one-shot by late enemies, so players replace them.
- Walls and fortress rooms count toward the structure cap.
- **Any turret on any platform** (user request 2026-12-14): every turret can go on a roof slot (`Roof` is in every turret's `Mounts`). Platforms have a grid of roof slots (`ItemModels` buildPlatform): 2 × 2 under 19 studs, 3 × 3 from 19, plus a centre slot when the grid is even (for one big turret). A slot next to turrets that are already mounted says "Too close to another turret".
- **Turrets on wall sides and tops** (user request 2026-12-31, "make sure u add palces to actually put the turrets, let turrets stick to sides of walls"): any turret, any size, on any outer side of a wall, barricade, room or fortress room at the height pointed at (on a bracket), or anywhere on the top; the slots stay and pull it in. Never over a door. It lives with its structure (moves, falls, is saved with it). `GameConfig.Placement.Mounts`, `docs/design-review/castle/BUILD.md` part A.

### D5. Co-op
- Every player starts with a preset Luck (and other preset values) set by the world in the world data module. **All personal boosts are ignored in co-op**: dice, upgrade tree, rebirth, Index boosts and potions.
- **Coins in co-op** (since D17): there is no shared pile any more. Every player has their own Coins (kept after the run) and earns the full kill and wave Coins.
- **Co-op roll station (the base terminal, was the base shop):** a small chunky wooden hut / market stall with a counter and a "ROLL STATION" sign, near the map centre (`Map.CoopShopSpot`, ~46 studs out, counter facing the centre). It exists **only in multiplayer runs (2+ players)**; solo runs never spawn it. Model: `ServerStorage.CoopShops.<style>` (style from the world's `Map.CoopShopStyle`, one variant per world, styled to fit it), with a `Terminal` attachment on the counter. `RunManager` spawns it at run start when the run has 2+ players. Co-op players roll only near it (D3). A ROLL STATION billboard sits over its counter; near it a RUN STATS button above the roll bar opens Run Stats (`BaseShopController`).
- Co-op runs have no checkpoints. If a co-op run ends early (someone leaves, server shuts down), players keep the Coins and Index entries they earned so far; the run itself is lost.

### D6. Other defaults
- Item Index Luck rewards are an extra multiplier in Total Luck (solo only).
- Rebirth keeps unlocked worlds and the Item Index.
- Solo checkpoints save the run state (wave, items, placed structures, augments). This is the only exception to "per run always starts empty". Since D17 they don't save Coins (Coins live in the profile).
- **(Superseded by D17: kills pay Coins, by the same idea.)** **Cash comes from kills** (user decision 2026-12-14, "cash should be paid out depending on the monster"): every enemy killed gave every player in the run Cash = (`CashReward` or `CoinReward` × `GameConfig.Cash.PerCoin`) × `KillGrowthPerWave`^(wave−1) × `WorldMultiplier`^(world−1) × `WaveMath.RewardMult` × the player's Cash multiplier (`ProgressionService:KillCashBase/GiveCash`, fractional accumulator, profile snapshot pushed once a second). `Cash.PerWave` is 0, so checkpoint / end-of-run payouts add nothing; the world-clear card shows the run's kill Cash.
- Roll cost in Coins lives in a data module and scales with the wave number.
- Difficulty scaling applies to enemy health only (factor 0.75 in a data module).
- Weather shelter: being inside a fortress room or under a world's shade parts. A single wall does not count.
- Roll Speed upgrade and Quick Roll pass stack.
- A reference roll game is used for feel, layout and menu formats (user decision 2026-12-13, "Reference pass" below): roll placement and luck stacking, HUD placement, Daily / Rebirth / Rebirth Stats / Index / hex Upgrades menu formats. No copied names, characters, logos or art assets.
- Before the lobby exists (Phases 2–7), a Studio-only command/button starts a solo run directly.

### D7. No Core — enemies hunt the players (user decision 2026-12-13)
- There is no Core. `workspace.Map.Core`, `CoreService`, `CoreHealthBarController` and RunState `CoreHealth`/`CoreMaxHealth` are gone. The map centre is the plaza (`workspace.Map.Plaza`, origin).
- Enemies spawn at the rifts of the open sides (D41) and walk in along the cached pathfinding route legs toward the map centre (`GameConfig.Hunt.RouteEndRadius`). Once a living player is within `Hunt.ChaseRadius`, or the route is done, they hunt the nearest living player: re-path every `Hunt.RepathSeconds` (+ random `RepathJitter`, at most `MaxRepathsPerFrame` re-evaluations per frame and `MaxPathsInFlight` path requests at once), or walk straight when within `Hunt.DirectRadius` with line of sight. Flyers and "Phase" ghosts always go straight. A dead target is dropped and the next nearest living player is picked. A monster heads for that player the moment it starts hunting, straight until its first path arrives (until 2026-12-16 it stood still until its turn among the capped re-evaluations, and a 300-monster horde froze 60–170 studs out).
- Enemies still attack a placed structure that blocks their way, and decoy walls with an `AttractRadius` still pull them in (now away from the players). Flyers ignore structures. Players within `Combat.AggroRadius` (kept until `LeashRadius`, within `ReachHeight`) are attacked.
- **Monsters can't get into rooms** (user request 2026-12-15, "make it so that monsters cant actually enter the rooms"): every placed blocker is a solid box to monsters (`PlacementService` solidProvider, rebuilt at most every 0.2 s; a fortress gives one box per standing room). `EnemyService` pushOut moves a monster that would step inside one back out along the shortest way, holds it there for 0.5 s and makes the blocker its target, so it attacks the room from outside. A player standing in a room is safe until the room is destroyed.
  - Flyers are only blocked by rooms and fortresses (not walls), ghosts with "Phase" walk through everything, and ground turrets are solid too.
- Player damage taken = enemy Damage × `WaveMath.PlayerHitMult` (`Combat.DamageTakenMult`; bosses `BossDamageTakenMult`; the wave-100 boss `FinalBossDamageTakenMult`, so it takes 2 hits to kill a player with no Health upgrades in every world: user request 2026-12-16, value from the balance model, targets `FinalBossHits`) × (1 − Iron Skin reduction, capped at `MaxDamageReduction`). Player max health = `Combat.PlayerMaxHealth` × `PlayerHealthGrowthPerWave`^(wave−1) × `Worlds.<w>.PlayerHealthMult` × the Health bonuses (upgrade tree "Health", Rebirth Stats "Health" (solo); their data ids stay `CoreHealth` for saves).
- Respawning is done by `CombatService` (`Players.CharacterAutoLoads` off): a dead player respawns after `Combat.RespawnSeconds`.
- **Game over** when every player in the run is dead at the same time (solo: dying ends the run), or when the wave clock runs out (D36: no Second Wind, no revive). Then, in order: the Second Wind augment (once per run) revives everyone; a banked Revive (developer product) is used automatically (once per run); otherwise the "You were defeated!" revive offer shows for `Monetization.ReviveOfferSeconds` (respawns are held meanwhile), then GameOver. Revived players come back at the spawn with a ForceField for `Combat.ReviveShieldSeconds`.
- HUD: the wave card's bar shows your own health (and "N/M alive" in co-op, RunState `PlayersAlive`/`PlayersInRun`); the red screen edge and the heartbeat alarm follow your health.

### D8. Turret roles: different play styles, DPS by rarity (user decision 2026-12-13)
- Every turret has a `Role` in `Data.Turrets`; `Data.TurretRoles` defines each role's Range, FireRate, Targeting and effect. `ItemCatalog` fills them into the item at load (server, client and UI all read the same numbers).
- **Roles** (base range, base fire rate before `FireRateMult`, how it hits):

  | Role | Range | Rate | Hits |
  |---|---|---|---|
  | Gatling | 28 | 5/s | one enemy |
  | Blaster | 36 | 2/s | one enemy |
  | Archer | 52 | 1.5/s | one enemy |
  | Ballista | 70 | 1/s | **Pierce**: everything in a line to the end of its range |
  | Sniper | 95 | 1/s | **Pierce** + a blast (`Splash`) where the shot lands; "Pack" targeting (the biggest crowd) |
  | Laser | 60 | 3/s | one enemy |
  | Beam | 26 | 4/s | **Aura**: every enemy in range takes the full hit (short range, melts what walks in) |
  | Cannon / Rocket / Mortar | 40 / 58 / 75 | 1.2 / 1.2 / 1/s | splash 7 / 6 / 11 (Mortar: "Pack" targeting, lobs over walls, D38) |
  | Tesla | 36 | 1.2/s | lightning chains 3+ |
  | Frost | 32 | 1.2/s | splash 6 that slows 45% |

- **Range grows with rarity** (user request 2026-12-15, "make their ranges much much larger"): range × (1 + `RangePerTier` × tiers above Common), e.g. Sniper +30% a tier (Infinite TheLastShot 352 studs), Beam only +10% (Infinite 49). Pierce width (`PierceWidth` + `PierceWidthPerTier`) and splash grow too.
- **DPS comes from rarity:** DPS = `Balance.BaseDps` (11) × Chance^`Balance.Exponent` (0.45) × role `DpsMult` × `Balance.TierDpsMult` (5 for Legendary and rarer); damage per shot = DPS / FireRate. Area, chain and slow roles have a lower DpsMult because they hit many enemies, but the enemy a shot is aimed at takes the full single-target hit (`PrimaryMult` = 1 / DpsMult, at most `PrimaryMax` 3), so they don't fall apart against a lone boss.
- **Strong turrets never shoot slow** (user request 2026-12-15, "no turrets should shoot slow... it should be a laser that just cuts through things"): every turret fires at least `MinFireRate` (2/s), Legendary+ at least `TierMinFireRate` (3/s Legendary … 6/s Infinite); DPS is kept, so shots hit softer.
- **Overkill carries on** (`Spill`, `Balance.Spill`): when a single-target, splash or chain shot kills its target, the leftover damage jumps to the nearest enemy within `HopRange` (22) of it, which may die and pass it on, up to 1.5 hops a tier above Common (Legendary 6, Infinite 13). Clients draw the hops as ricochets. Pierce and Aura already hit everything in their reach.
- **Targeting with hordes** (strong-turrets rerun 2026-12-16): "First" ranks a monster hunting a player (D7) ahead of every monster still on its route, nearest to that player first; "Closest" (Cannon, Tesla, Frost) aims at a boss in range first (`Balance.ClosestBossFirst`; its blast, chains and slow still hit the crowd round it). A chain shot (Tesla) chains first, then passes its target's overkill on (`Spill`); until 2026-12-16 Teslas from Uncommon up never chained.
- **Measured** (Grasslands wave 99 + the wave-100 boss, one turret at the plaza): on 2026-12-15, before this change, the weakest Legendaries (Magma Mortar, Hexbolt Arbalest) never finished the wave and the boss stood pinned at its rift. On 2026-12-16 all 37 Legendary+ turrets clear wave 99 (900 monsters) in 27–49 s and the wave-100 boss dies 0–26 s into its wave: long range is held by the spawn pace, short range by the walk in (table and limits in `docs/design-review/turret-hordes/NOTE.md`). Since 2026-12-18 (D20) only Divine and rarer turrets are meant to clear Grasslands alone: from wave 26 its monsters climb, and Legendary and Mythic turrets no longer kill them in one shot.
- **Global turret buff** (user request 2026-12-14): `Balance.FireRateMult` 2 doubles every role's fire rate (the role rates above are the base rates) and `Balance.DamageMult` 1.5 raises every shot, so DPS ×3. `TurretService` checks turrets 30 times a second and schedules shots on an exact clock (the next shot is one period after the last was due), so fast turrets keep their full rate; idle turrets look for targets every 0.1 s, mines are checked every 0.1 s. Rarer tiers widen splash (`SplashPerTier`) and add chain jumps (one per `ChainEvery` tiers) without raising DPS.
- Optional per-item `RangeMult` / `FireRateMult` (DPS kept). Per-item Damage/FireRate/Range/Splash/Chains/Slow/Targeting no longer exist in `Data.Turrets`.

### D9. Universal structure connections (user decision 2026-12-13)
- Every structure of `GameConfig.Placement.Connect.Kinds` (Wall, Barricade, Room, Platform, Barracks; a barracks never stacks, D28) snaps flush against a side of any placed one (`PlacementRules.Snap`, used by the build preview and re-run by the server): straight or a quarter turn (closest to the player's rotation), magnets at the flush corners and the side's centre (`Connect.Magnet`), else grid steps; within `Connect.Distance` of a side. Among close spots the one touching the most structures wins (`Connect.ContactBonus`), blocked spots are skipped. Connected pieces share the neighbour's floor height (`GroundPlacement` `baseY`, kept in checkpoints as `BaseY`).
- Placed things block placement only with their hitbox (PrimaryPart). Seams (`PlacementService` refreshSeams): decoration parts inside a neighbour's footprint are hidden (attributes `SeamT`/`SeamC`) and restored when it goes; the later of two pieces drops a post that doubles its neighbour's (`obj.Order`) (side by side at the same height only: a stacked piece keeps its own posts). Wall slots blocked by a neighbour refuse turrets.
- **Stacking** (user request 2026-12-13): pointing inside a placed structure's footprint puts the piece on top of it (on a fortress: on its deck, over at least one standing room, D19) (`Snap` Info.Stack, `GroundPlacement(..., baseY, stacked)`: no foundation, top of the stack at most `Connect.MaxStackHeight` above the ground). Stacked pieces don't block enemies on the ground; roof slots covered by a stacked piece refuse turrets. Checkpoints keep `Stacked`.
- **Falling stacks** (user request 2026-12-15, review `docs/design-review/falling-stacks/`): a stacked piece stands on every structure under its footprint whose top meets its floor (`GameConfig.Placement.Fall` Tolerance, MinOverlapArea), so a big piece across two small ones needs both.
  - **When it falls:** once the last of them is gone (destroyed, sold, picked up, moved).
  - **Where it lands:** straight down onto the highest structure below it, or the ground (with a foundation). Whatever stood only on it falls after it.
  - **What it takes along:** mounted turrets are mounted again on the landed piece (to the bag if their slot no longer fits).
  - **Damage:** `DamagePerStud` of max health per stud, at most `MaxDamageFrac`, so only a damaged piece breaks ("fell and broke" toast).
  - **No trapping:** players where it lands are moved just outside its nearest free side (`PlayerPad`, `PushMargin`; out of the whole model's bounds), or onto its roof if every side is blocked. Players inside it drop with it.
  - **Turrets on a destroyed structure** (user request 2026-12-15, "the turret just lands onto the next thing underneath it", review `docs/design-review/falling-stacks/`): when a structure is destroyed (enemies, tides, eruptions, lava, a fall that breaks it), the turrets mounted on it don't die with it.
    - Each drops onto the nearest free roof slot of your structure under it.
    - With no free slot, it lands on the ground there, or the nearest free spot within `Fall.TurretSearch` (24) studs.
    - With no spot at all, it goes back to your bag.
    - It falls with the same drop animation and the same fall damage as a falling stack, and players where it lands are moved out (`PlacementService:DestroyAndDrop/DropTurret`).
    - Selling or picking up a structure drops its turrets the same way (user request 2026-12-19, "i just sold an item with turrets on top and the turrets just disappeared. as mentioned beofer they need ot just fall down"; `PlacementService:TakeOff/RemoveAndDrop`), and so does RECALL ALL in the STRUCTURES panel (D16). Moving a structure carries its turrets along.
    - **Nothing stays in the air** (user report 2026-12-19, "there''s three turrets in the skym remove them"; `docs/design-review/sky-turrets/`): Swamp mud takes a sinking structure's turrets and the pieces stacked on it down with it (`PlacementService:Sink`), and a check at every wave start puts down any turret left floating (`PlacementService:FloatingTurrets`, admin TOOLS "Floating turrets").
  - **How:** `PlacementService:Fall/Settle`. The server rebuilds the piece where it lands with `FallDrop`/`FallAt`. `PlaceAssemblyController` drops a copy from the old height under `Fall.Gravity` with a thud, a dip (`Squash`, `SettleSeconds`), and for your own pieces a haptic thump and a small shake. `Remove` defers the settle of the pieces above to the end of the frame, because callers loop over the placed list.
  - **Checkpoints:** on restore, stacked pieces find their supports again and drop if none is left.
- This replaces the old room-only `SnapRoom` and `Placement.RoomSnapDistance`; the `Snap` field in `Data.Structures` is unused.

### D10. PLAY menu instead of party pads (user decision 2026-12-14)
- There are no party pads. In the lobby a big **PLAY** button sits bottom-centre and opens the PLAY menu (`PlayMenuController`): **SOLO** (pick a world, fresh start or continue the checkpoint, PLAY SOLO) or **WITH OTHERS** (list of open parties in this server with JOIN, or CREATE PARTY with 2–4 players). In a party the leader picks the world (only worlds every member unlocked) and size and presses START (needs 2+, countdown); members can INVITE friends (Roblox invite prompt) or LEAVE.
- This replaces the pad rules under "Lobby and parties" above; the rest (world limits, reserved-server teleport, solo in place in Studio) is unchanged. World portals' PLAY button opens the menu with that world picked.

### D11. Run tuning and building (user requests 2026-12-14)
- **Hordes:** 10x as many enemies, each 2.5x weaker (`GameConfig.Horde`: CountMult 10, Health/Damage/Reward ×0.4 for non-bosses, `WaveMath`; was 20x at ×0.2 until 2026-12-16, "waves should be half the but twice as strong"); at most `MaxAlive` (300) alive, spawned `GroupSize` at a time with `Spread`; spawning stops after `MaxWaveSeconds` except on the last wave. Enemy damage ×3 (`GameConfig.EnemyDamageMult`).
- **Strong defences get the wave sooner** (user request 2026-12-15, strong turrets "should all be able to clear any round ... incredibly fast"; `GameConfig.Horde.Rush`): while fewer than `Below` (30) monsters have stayed `Linger` (4) s or longer within `Radius` (60 studs) of the map centre or a player (piling up at the base; monsters walking in to a short-range turret and dying there don't count, 2026-12-16), groups spawn `IntervalMult` (0.2) as far apart (`MaxAlive` still caps them) and monsters farther than `FarDistance` (100) from every player walk `FarSpeedMult` (2) as fast (bosses don't). A struggling defence keeps the normal pace.
- **Shorter waves:** `BreakSeconds` 5, `MaxWaveSeconds` 60 in every world. Since D13, `MaxWaveSeconds` only stops spawning: the wave still ends when every enemy is dead, and `BreakSeconds` is the AUTO WAVE countdown.
- **Closer spawns:** enemies appear at a glowing **rift** where their route first comes within `GameConfig.Hunt.SpawnDistance` (240) of the centre (`EnemyService` trimPath, `Services.SpawnRifts` in `workspace.SpawnRifts`, colours of the gate's portal, burst on each spawn; tuning `Hunt.Rift`). The gates at the map edge stay as scenery. Only open sides have a rift (D41).
- **No traps** (user request 2026-12-14, "remove traps from the game"): the 9 mines (Kind "Mine"), the Chain Reaction augment, `Placement.TrapKinds`, the Traps bag tab, `TrapsPlaced` and the mine code in `TurretService` / `ItemModels` are gone. Items were then 81 turrets + 63 structures = 144 (151 since "Expansion 3", see Built so far; 167 since D26: 88 turrets + 79 structures; 181 since D28: 88 turrets + 93 structures; 191 since D29: 88 turrets + 103 structures; 206 since D30: 88 turrets + 118 structures; 187 since D39: 88 turrets + 99 structures). The "Mine" explosion FX stays: world `Impacts` (eruptions, meteors) use it.
- **Monsters keep their own space** (user request 2026-12-14): `EnemyService` separate() pushes overlapping enemies apart every step (spatial grid, ground and flyers apart; `GameConfig.Horde.Separation`: radius = size × RadiusMult + Padding, Strength, MaxPushSpeed). Smaller enemies give way to bigger ones, and bosses are never pushed by non-bosses (a boss stood pinned at its rift by the crowd until 2026-12-15). A 60-enemy pack keeps ~4 studs between neighbours. Because of that push a monster can't always stand on its next waypoint (several bosses sharing one, or small monsters next to a boss), so a waypoint counts as reached within the monster's spacing radius, or once it has been pushed past it (closer to the next point than the waypoint is). Before this, a mixed group with bosses stalled at its rift for good.
- **Full bag:** rolling never stops; `RollService:DiscardOverflow` **deletes** the weakest item (rarity × mutation; the new one if it is the weakest) with a throttled toast (RollResult `Discarded`). **Nothing is sold and no Coins are paid** (user decision 2026-12-15, "not sell when ur inventory is full and it should be deleted"; a gold "turns into Coins" version built earlier that day misread the request and was taken out; review `docs/design-review/auto-sell/`). `RevealController` discardFx:
  - **The new roll is deleted:** it shows for `RollPresentation.Slot.DiscardDelay` (0.55 s × reveal speed). Then a grey puff swells over the gem while the item shrinks away, and "BAG FULL · DELETED" rises in grey, with a soft poof.
  - **An older bag item is deleted:** the new one stays, and "<name> deleted (bag full)" rises under it.
  - Selling stays a choice: the TURRETS / STRUCTURES panels (select and Sell, SELL UNUSED).
- **Rarity everywhere:** tags over every placed turret (tier + DPS) and structure (`TurretTagController`), tier names on bag cards, build tray cards, the build bar, Index tiles, the roll slot (tier line under the name) and the turret card.
  - **Tags don't pile up** (2026-12-15, review `docs/design-review/request-check/`): every frame the tags are ranked (damaged first, then rarer, then turrets before structures, then nearer). One that overlaps a shown tag on screen by more than `Declutter.Hide` fades out until the overlap drops under `Declutter.Show` (`UI.TurretTag.Declutter`). A tag's box is as wide as its widest text line. A platform or room carrying turrets hides its own tag while it is undamaged; when it is hit, its tag rises to its turrets' tag height and wins the spot. (A CanvasGroup doesn't draw inside an AlwaysOnTop billboard, so the tags can't use AlwaysOnTop.)
- **Attack slots:** at most `GameConfig.Horde.MaxAttackersPerPlayer` (5) enemies can hit one player within `AttackerWindow` (1.6 s); bosses always hit (`CombatService` takeSlot). Without it a horde killed an idle player in ~15 s.
- **Ways between rooms:** rooms that touch get a way through (`PlacementService` refreshPassages, `GameConfig.Placement.Passages`): side-by-side rooms on the same floor get a doorway through both shared walls (lined up with a front door when one faces the other); a room stacked on a room gets a hatch through the roof and floor and a ladder (invisible TrussPart to climb, wooden rails and rungs). The original wall/roof/floor part is hidden (`PassT`/`PassC`) and rebuilt with gaps in the room's `Passages` folder; it comes back when the neighbour goes.

### D12. Coins vs Cash and the Run Shop (user request 2026-12-14, review `docs/design-review/coins-cash/`; removed)
**Removed 2026-12-16** (user: "the run shop is ridiculously broken. that needs to be removed asap"). The Coins/Cash split had already gone with D17 (one currency). The Run Shop, its tile, the Coin-chip shortcut, the co-op terminal button, all its upgrades (Hot Ammo, Rapid Fire, Long Barrels, Vitality, Field Repair, Extra Turret, Extra Wall, Fortune Boost, Coin Magnet, the roll discount) and their saves are gone. Old checkpoints still hold `RunUpgrades`; it is ignored. Its place in the left rail and on the Coin chip is Run Stats (D24).

### D13. Waves wait for you (user request 2026-12-14)
- **A wave ends when every enemy is dead, or the run is lost when its wave clock runs out first (D36).** If the enemy count doesn't change for `GameConfig.Run.StuckSeconds` (90), `EnemyService:ClearStragglers()` removes the stuck non-boss enemies without rewards.
- **The next wave waits for approval.** A green **START WAVE N** strip opens at the foot of the wave card during the break (`HUDController` WaveCtl; `RunRequest("NextWave")`; D33). In co-op the wave starts when every living player has pressed it or has AUTO WAVE on: the button shows "READY r/n" after you press.
- **AUTO** switch in the wave card's head row (profile `Settings.AutoWaveOn`, player attribute `AutoWaveOn`, default `Run.AutoWaveDefault` false, saved via `SettingsRequest`). When everyone is on auto, the strip counts down "WAVE N IN Xs" over the world's `BreakSeconds` with a light fill sweeping across it, and pressing it starts the wave at once.
- RunState `WaveWaiting`, `WaveReady`/`WaveReadyNeed`, `NextWaveAt` (0 while waiting). Augment picks still pause the break.

### D14. Rebirth steps (user request 2026-12-14)
- "Rebirths should be much easier to achieve than to complete the entire 8": each rebirth has its own requirement, `GameConfig.Rebirth.Steps` (checked by shared `Util.RebirthRules.Next(profile)` on the server and in the Rebirth menu):

  | Rebirth | Needs |
  |---|---|
  | 1st | reach wave 50 (`Stats.HighestWave`) |
  | 2nd | clear world 1 (wave 100) |
  | 3rd | clear world 2 |
  | 4th | clear world 4 |
  | 5th | clear world 8 |
  | 6th and later | a fresh world 8 clear each time (`RebirthReady`, as before) |

  "And so on" was read as doubling the worlds each step. When a step becomes met, a "Rebirth unlocked!" toast shows and the Upgrade tile and its Rebirth tab get a red dot (snapshot `RebirthCan`, player attribute `RebirthReady`; Rebirth is the Upgrade menu's third tab since 2026-12-18, D33). The Rebirth menu shows the requirement in gold and a progress bar (e.g. "Solo: wave 0/50").
- **Solo runs only** (user decision 2026-12-16, "count only solo rebirths"): the steps read solo records (`Stats.HighestSoloWave`, `HighestSoloClearedWorld`; `RebirthReady` is set by a solo clear only), so a party can't carry a new player to a rebirth. A co-op clear still unlocks the next world for the whole party (`HighestClearedWorld`). The texts say "solo" ("Reach wave 50 solo"); a co-op run that would have met the step toasts "Rebirth steps count solo runs only". Older saves' records were copied into the solo ones once (`SoloRecordsVersion`).

### D15. HUD and roll slot placement (user requests 2026-12-14)
- **Wave card top-left:** the wave card (START WAVE and AUTO inside it, D33) sits just right of the Roblox menu buttons (`GuiService.TopbarInset.Min.X` + gap, `HUDController` layout), not under them.
- **Roll slot at the very top centre** (`RollPresentation.Slot` TopY, HudAnchors TopPills, MaxTopFrac 0.26), so it covers less of the middle of the screen. It moves right when it would touch the wave card (`AvoidLeft`). On phones, toasts drop below the slot when they would overlap it (`UI.Toasts` SlotHalfWidth / SlotGap / SlotMemory). They also drop below the First Round Buff counter (tag `ToastAvoid`). While a menu is open they also drop below any visible close button (a button named `Close`) they would cover, and they hide while the boss name card is up (player attribute `BossCardUp`, set by `BannerController`).
- **No name over your head in solo runs:** `ProgressService` hides the `TitleTag` while RunState Mode is "Run" with 1 player in it.

### D16. TURRETS and STRUCTURES buttons (user request 2026-12-14, review `docs/design-review/turrets-structures/`)
- "Instead of bag, just have turrets, and instead of build just have structures": the roll bar's BAG button is now **TURRETS** (orange) and BUILD is **STRUCTURES** (blue), each with a count badge of that kind in the bag.
- Each opens the item panel for its kind only (`InventoryController.Toggle(kind)`; tap again or X to close). The panel has no tab row and a header per kind. The bag's capacity is shared ("Bag 7/30 · Rerolls 0" in the header).
- **Selling** (bottom bar): tap cards to select them, then "Sell N (+X)". Beside it, **SELL UNUSED** (user request 2026-12-15, "have an option to sell unused turrets and structures"; replaced "Sell Common"):
  - **What it sells:** every bag item of the panel's kind outside your best N of that kind, N = your placement cap (`TurretLimit` / `StructureLimit`).
  - **Ranking:** placed ones count and are never sold. Turrets rank by power (`Util.TurretPower`, as the turret hotbar does, D4), structures by rarity, then health.
  - **Confirm:** the first tap outlines the cards it would sell in red and turns the button gold ("Confirm: +X Coins"). A second tap within 4 s sells them.
  - **Nothing to sell:** the button reads "None unused", dimmed.
- Beside SELL UNUSED, **RECALL ALL** (tap twice; user request 2026-12-19, "also within the structures and turrets tab, there should be a butotn to recall all structures") brings every placed item of the panel's kind back into the bag, as many as it fits (turrets most valuable first, structures from the top of each stack down so nothing of yours falls), while the turrets on recalled structures fall to the ground or onto your structure below (`PlacementService:RecallAll`, `RecallAllRequest`, `UI.Bag.BottomBar` / `Recall`). The bottom bar is Sell selected | Sell unused | Recall all; a panel narrower than `BottomBar.TwoRowsBelow` puts Sell selected on a row of its own.
- The icon pack has no turret or structure picture, so both buttons and both headers show a live 3D model of a real item (`UIKit.modelIcon`: Pebble Shooter and Stone Keep, picked for contrast on their colours; `RollPresentation.Bar` TurretsModel / StructuresModel / ModelIcon). The model sways slowly and spins once on a press. The buttons are 80 px wide (`Bar.ButtonWidth`) so "STRUCTURES" reads on phones.
- The B key / gamepad DPad up still open the quick build tray. EQUIP BEST reads "Turrets 0/3 · Structures 0/3".
- The turret hotbar hides while a menu is open (it rides on the roll bar, which slides away).
- **Item pictures** (user request 2026-12-14, "the items when u click into building or turret should show an image of that item"; review `docs/design-review/bag-images/`):
  - **Stage:** every card in the two panels shows the item's 3D model on a stage in its tier colour (darker towards the bottom, soft light behind). Divine has a gold stage and Infinite a dark rainbow one (`Bag.StageTint`).
  - **Card:** the mutation chip sits top-left and the trait chip bottom-left on the stage, with the Trait reroll button bottom-right; the sell value is a coin chip top-right. Cards are 150 × 176 px.
  - **Under the stage** (user request 2026-12-15, "show the dps and rarity of the turret", review `docs/design-review/bag-stats/`):
    - The name.
    - The tier in its colours (`RarityText`), then "· Role" for turrets, "· Wall" / "Room" / ... for structures.
    - Turrets: the quirk tag on a row of its own (D4 "Turret power"; turret cards are 150 × 194, `Bag.TurretCard`, `Bag.Quirk`).
    - Bottom-left, beside PLACE: a small DPS caption (structures: HEALTH; spiked rings: SPIKE DPS; barracks: SQUAD DPS) over a big number. The number counts the item's mutation and trait (`ItemStats.Compute`) and shrinks only if a very long one doesn't fit (`Bag.Stat`).
  - **Framing:** each model is fitted by its outline as the camera sees it (`Fit`, `DepthMargin`).
  - **Reuse:** one model per item and mutation is built and cloned (`KeepModels`). Unchanged cards are kept when the bag updates, so Auto Roll only adds the new card.
  - **Tuning:** `Data.UI.Bag`.

### D17. One currency: Coins (user decision 2026-12-15, review `docs/design-review/coins-merge/`)
- "upgrades should be coins. not cash. theres not reliable source of cash", then "i dont even understand what coins and cash are used for that are different", and the user picked "Dice move to Coins too".
- **Coins are the only money.** They live in the profile (`d.Coins`, `TotalCoinsEarned`) and are kept after every run. Only Rebirth resets them. A new profile starts with 300; runs no longer hand out starting Coins.
- **One place for the balance:** `Services.Wallet` (`Get`, `Add`, `Spend`, `Set`, `Sync`, `Migrate`) mirrors it to the player attribute `Coins`. `Migrate` moves an old save's `Cash` (and `TotalCashEarned`) into Coins once, on load.
- **Spent on:** Dice (Dice Shop and lobby pedestals), the Upgrade tree, and rolls if `RollCost` is ever above 0.
- **Earned from:**

  | Source | Amount |
  |---|---|
  | Every kill (every player in the run gets it; dropped as gold to pick up, D21) | `CoinReward` × `Coins.KillGrowthPerWave` (1.04)^(wave−1) × `Coins.WorldMultiplier` (4)^(world−1) × horde `RewardMult` × the Coin multiplier |
  | Boss kill | the same × `Coins.BossBounty` (3), "Boss bounty!" toast |
  | Wave clear | `Coins.WaveClearBonus` (30) × 1.045^(wave−1) × world scale × Coin multiplier × Wave Bonus |
  | World clear | `Coins.ClearBonusFrac` (0.5) × the run's kill Coins |
  | Selling items, daily rewards, quests, Lucky Spin | as before, paid in Coins |

- **Coin multiplier** (`LuckService:CoinMultiplier`): upgrade branch "Coins" (save id `Money`) × rebirths (`Rebirth.CoinsPerRebirth` 0.5 each) × Rebirth Stat "Coins" (save id `Cash`) × the 2x Coins pass (id `DoubleCash`) × Coin Potion (id `Cash2x`, field `CoinMult`), plus augments. **Wave Bonus** (`LuckService:WaveBonusMult`): the upgrade branch and Rebirth Stat that used to give starting Coins (save id `StartingCoins`) now raise wave-clear Coins by a percentage.
- **HUD:** the bottom-left block is a gold coin and a gold number, shown outside runs only, with your lobby Luck and rebirths under it. In a run the roll bar's Coin chip is the only Coins number. Every menu shows coin icons and "Coins" (no "$").
- **Checkpoints** no longer save or restore Coins, so CONTINUE can't be repeated for free Coins.

### D18. Rare-pull cutscenes from 1 in 1K (user decision 2026-12-15)
- "make it 1 in 1000", then "the most dramatic animation u can think of 1 in 1000, and then a even crazier one for 1 in 10 000".
- **Thresholds** (`GameConfig.Reveal`; odds for the player = N / Luck on that roll, chain included):

  | From | What plays |
  |---|---|
  | `CutsceneAt` 1e3 (was 1e6) | the full-screen cutscene (SURGE) |
  | `MegaAt` 1e4 | the bigger one (CATACLYSM) |
  | `ServerAnnounceAt` 1e6 | the message to everyone in the server (where it was) |
  | `GlobalAnnounceAt` 1e9 | the message in every server |

  `GlowAt` equals `CutsceneAt`, so there is no glow step any more. `SkipOptions` gained "1 in 10K" (skip the SURGE, keep the CATACLYSM). `RollPresentation.Buildup.From` matches `CutsceneAt`.
- **Why:** at 1 in 1M the cutscene played about once every 9–20 days of nonstop Auto Roll (estimate from the item pool), so nobody saw it. Now the SURGE plays about every 7–35 minutes and the CATACLYSM about every 1–5 hours.
- **The two cutscenes** (built 2026-12-15, specified in `docs/design-review/roll-cutscene/BRIEF.md`, review in `NOTE.md` there, systems in `docs/BUILT.md`): the SURGE (about 4.6 s) and the CATACLYSM (about 9.3 s at 1 in 10K, longer for rarer pulls: world camera, light column, frozen and knocked-back monsters, glass shatter, the giant item in the world). You can't be hurt during either. Tap to skip.
- **Landing** (user request 2026-12-18, "...a splash animation in either the turret or structures at the bottom, and it's literally like just a freeze frame of a bunch of lines"): `Controllers.BagCatch` flies the pull into its TURRETS / STRUCTURES button (a glowing spark with a ribbon trail) and the button catches it (dip and pop, flash, glow, ring, sparkles, a tier tag; tuning `RollPresentation.BagCatch`). The cutscene's own tweens play out before its screen goes: its end used to cancel them, so its burst shards hung frozen for a second.

### D19. Fortresses: rare structures are big, with rooms to break through (user request 2026-12-15)
- "The more rare the structure, generally the bigger it is. No more tiny walls that are infinite tier. It should be a large structure with multiple rooms, and the monster need to get through each room to actually topple it."
- **Which:** walls, barricades and rooms of Epic and rarer (`GameConfig.Placement.Fortress`) are built as a grid of rooms. `ItemCatalog` (applyFortress) sets `item.Fortress` and the footprint from the grid; the `Footprint` in `Data.Structures` only counts for Common–Rare.

  | Tier | Wall | Barricade | Room | Room width |
  |---|---|---|---|---|
  | Epic | 2 × 1 | 2 × 1 | 2 × 2 | 11 |
  | Legendary | 3 × 1 | 2 × 1 | 2 × 2 | 12 |
  | Mythic | 3 × 1 | 2 × 2 | 3 × 2 | 13 |
  | Divine | 4 × 1 | 2 × 2 | 3 × 3 | 14 |
  | Celestial | 4 × 1 | 3 × 2 | 3 × 3 | 15 |
  | Cosmic | 4 × 2 | 3 × 2 | 3 × 3 | 16 |
  | Infinite | 5 × 2 | 3 × 3 | 3 × 3 | 17 |

  (rooms across × deep). An Infinite room is a 51 × 51 stud fortress of 9 rooms.
- **Look** (`ItemModels` buildFortress): every room is a `buildRoom` room in its own Folder `Cell_<n>`, doors facing out (inner rooms open into the front ones). In grids 3+ wide or deep the corner rooms are towers (`TowerHeight` 1.35 × taller) and a room boxed in on every side is the keep (`KeepHeight` 1.6 ×). Only the keep and towers (else the last room) carry flags and sparkles, and one room carries the light. Since the fortress review (2026-12-16, `docs/design-review/fortresses/`): towers and the keep get an overhanging gold parapet on corbels and hanging banners in the bright tier colour on a dark backing (Infinite: rainbow stripes), the lit room a crown of crystals from Celestial up, the whole grid one stepped skirt; fortress rooms carry no pillar crystals.
- **Health per room:** the structure's health is split over its rooms (the keep takes `InnerWeight` 2 shares); `obj.Health` is the sum of the standing ones, so health bars, tags and checkpoints work as before (`CellFracs` in bag entries and checkpoints keep each room's health).
  - An enemy damages the standing room nearest to it; hazards with no position (eruptions, lava, sinking, falls) spread over all of them. A hit bigger than a room's health doesn't carry on into the next room.
  - Enemies attacking a fortress walk to its nearest standing room (`PlacementService` closest), so they walk through the rubble of a fallen room to the next one.
  - Nothing heals a room (structures never heal, D4): fallen rooms stay down for the rest of the run.
- **A room falls** (`PlacementService:CollapseCell`): the model's `CellFell` attribute ("index|server time") makes clients crumble it (`FortressFxController`: copies of its blocks tip away from the room's centre, fall and sink as they fade, dust, a crash, for your own a thump and a shake; tuning `Fortress.Collapse`). After `HideDelay` (0.3 s) the server puts the room's parts away (kept on the cell for a repair) and leaves a mound of rubble on its floor slab (`Rubble_<n>`). A toast says "A room of your X fell! n of m left" (at most every 4 s). Turrets on that room drop onto the nearest standing room's roof (`DropTurret`; fallen rooms' roof slots carry `Down` and refuse turrets). The last room falling topples the structure ("was toppled! It is gone for good").
- **Rules:** fortresses stack like other pieces (user request 2026-12-16, "i cant place large fortresses ontop of eacother. but i should be able to"; review `docs/design-review/fortress-stacking/`): a fortress carries pieces on its deck (the plain rooms' roof, `item.Fortress.Deck`) and stands on anything itself, within `Connect.MaxStackHeight` (Infinite on Infinite tops out at 31). Its rooms under a piece are built again cut down to the deck with a flat roof (`ItemModels.FortressCell`) and grow back when the piece goes; turrets on those rooms slide down or up with them, and a slot under a piece refuses turrets. A piece on a fortress stands while a standing room is under it and falls when the last one falls; a stacked fortress falls as a whole with its rooms' health. They get no wall slots (one roof slot per room); they shelter like rooms (`ShelterService`); `refreshPassages` leaves them alone.
- DEBUG **Hit structure 30%** (`HitStructure` frac) hits your nearest structure from where you stand. `SetWave` n jumps straight to wave n (for balance tests).

### D20. Balance model: each rebirth unlocks the next dice (user request 2026-12-16, review `docs/design-review/balance/`)
- "a system thats genuinely smart to balance the strength of monsters against the strenght of turrets ... where u need to rebirth in order to stay in teh game", plus "additional turets and structures as they start doing better and better".
- **The model** (`tools/balance/`, how it works in `MODEL.md`) runs the game's own data with Lune, plays a reference player from a fresh profile, and tunes the numbers to `tools/balance/targets.json` (rebirths 3, 4 and 5 at 7, 14 and 28 h of play; a wall if you skip one). `apply.py` writes the results into `src/`, `REPORT.md` explains them. Don't hand-edit tuned numbers: change a target and re-run.
- **Play log** (user question 2026-12-18, "what kind of stats can i collect for u to balance change this stuff"): in Studio playtests `Services.PlayLog` writes one row a wave per player (how hard the wave was and what the player had, admin flags; Output `PLAYLOG,` and ServerStorage.PlayLog, columns at the top of the script). `tools/balance/playlog_extract.py` saves it to `tools/balance/measured/` for the model.
- **Grasslands climbs from wave 26** (user decision 2026-12-18, "yes i agree, with that rule but i still think the divine to infinite turrets shuold be able to solo clear"): the 2026-12-15 rule that every Legendary or rarer turret clears any Grasslands round fast is gone. **Waves 1–25 are harder** (user request 2026-12-18, "make waves 1-25 harder now"; `Early` in `targets.json`, which replaced `Keep`): the model's new player, who also buys between the waves of a run, uses 30% of its damage on wave 1, 40% on wave 24 and 50% on the wave-10 boss, which gives Grasslands `Waves.HealthMult` 0.584, 13.1% a wave and bosses x1.4 (2027-01-01, for the new turrets, one side first and the Wooden start; 1.7, 9.1% and x2.15 before). **New players start on the Wooden die** (user request 2027-01-01, "i thinik u just gotta decrease their starting luck buddy"; `Data.Dice.Start`; it replaces the Iron start of 2026-12-18): x1 Luck, so the Common turrets come up (about 3 of the 5 in the 20 free rolls, nearly all in the first run). The 300 starting Coins buy no Luck: Luck I costs 400, Stone 500, Iron 1,500 (set by hand, `StarterDice` in `targets.json`). A rebirth resets to Wooden; older saves keep every die they have (`ProgressionService:EnsureStartDice` only ever gives). **Nights count:** the model counts every Grasslands wave as 40% night (monsters spawned at night have 1.25x health and walk 1.1x as fast, 40% of the 240 s day). With real dice (`tools/balance/first_run.py`) a first run ends at wave 31 on average for a player who buys between waves (8% lose at the wave-10 boss) and at wave 16 for one who doesn't (31%): as hard as on the Iron start. From wave 26 monsters grow `Waves.LateGrowthPerWave` (10.2%) a wave after `LateGrowthFrom` (25) (`WaveMath` strength), so a player who never rebirths gets stuck around wave 90 even with the slot every 25 waves (D4); the first two rebirths come at about 0.4 and 3.1 h. One Divine or rarer turret alone (the weakest of each tier, no mutation, trait, upgrade or rebirth, at night) still clears every Grasslands wave and the wave-100 boss: the tuner caps the climb by it (`SoloClear`, load at most 0.8), and each still kills any regular wave-99 monster in one shot (an elite, D35, takes a few). Legendary and Mythic turrets no longer do.
- **Dice need rebirths** (`Data.Dice` `Rebirths`, checked by `ProgressionService` BuyDie; DicePanel and LobbyDiceShop show a grey REBIRTH N): none up to Ruby, 1 Amethyst–Platinum, 2 Diamond–Sunfire, 3 Aurora–Quasar, 4 Pulsar–Astral, 5 Omniverse and Infinity. Without a rebirth your Luck stops growing while monsters keep growing.
- **Monster strength per world** (`WaveMath.Health`): `Waves.HealthMult` and `FinalBossMult` (new), `HealthGrowthPerWave` (5% a wave from Desert on; Grasslands 3%, then `LateGrowthPerWave`), `BossHealthMult`.
- **Hits on structures grow with the monsters** (`WaveMath.StructureDamage`): Damage x the world's monster strength x `Combat.StructureDamageMult` (0.032 since the switch of 2026-12-31), never less than the old hit (so early Grasslands hits are as before).
- Roll Speed hexes cost 80 to 600K (the tuner moved them with the Luck 3x re-run, 2026-12-17); each world's `CoopPreset.Luck` is what a pair needs to clear it, never lower than before; 7 turrets and 5 structures ("Expansion 4") fill the gaps of the item ladder.

### D21. Gold on the ground (user request 2026-12-16, review `docs/design-review/gold-drops/`)
- "money shouldn't go directly into ur pocket. u should have to go collect the gold on the ground."
- Kill Coins (and the Lucky trait bonus) drop as a pile of gold where the monster fell, one pile per player (each sees only theirs). Close drops merge (`Data.CoinDrops.MergeRadius`). Walking within `PickupRadius` pays it (the gold flies into you). Piles last `LifeSeconds` after their last drop. A world clear pays what is left; any other end of a run loses it. With the Collect All pass (D31) one tap after a wave pays every pile at once.
- **Sound** (user request 2026-12-18, "picking up cash on the ground should be a money sound", "like a coins clinking sound"): each pile clinks as its gold reaches you (real coins clinking, `Audio.Sfx.GoldPickup`; a quick run climbs a little in pitch, a bigger pile is louder, `CoinDrops.Sound`); the Coins chime doesn't play for picked-up gold. The admin TOOLS "Gold sound" card tries the other candidates (`Audio.GoldPickupCandidates`).
- Everything else (wave clear, world clear, selling, daily, quests, spins) still pays at once. D17's table is otherwise unchanged.
- **Magnet** (user request 2026-12-16, "add upgrade for magnet - which is the pick up area for coins"): an upgrade tree branch after Sell I; each hex widens your pickup radius (9 → 18, 27, 36, 48, 60, 72 studs since the user's 2026-12-17 "magnet upgrades should be 3 x stronger, same with speed upgrades", was 12 … 30; `CoinDropService:PickupRadius`); far gold flies longer and arcs higher (`CoinDrops.Fly`). The Walkspeed hexes tripled with it (+3, +3, +3, +3, +6 studs/s). Solo only, like every upgrade (D5): co-op uses 9.

### D22. Hit flash and stop (user request 2026-12-16, review `docs/design-review/hit-react/`)
- "enemies when hit should flash white and stop for 0.2 seconds": every hit from a turret (or anything with a player as its source) stops the monster for `Data.HitReact.StopSeconds` (0.2): no walking, no new swing (its attack timer waits out the stop), and the crowd doesn't push it. Hazards with no source never stop monsters.
- **A horde under fire still moves:** after a stop the monster can't be stopped again for `ImmuneSeconds` (0.4; bosses `BossImmuneSeconds` 1.2). Under steady fire it stands at most 1/3 of the time (bosses 1/7), so it walks and swings at least 2/3 as fast (bosses 6/7). The balance model (D20) doesn't count this yet.
- **Flash (each client, `EnemyHitReactController`):** the monster's own parts turn white (Neon) for 0.1 s and fade back over 0.1 s (the whole stop; it was 0.05 + 0.06 s until 2026-12-18); at most about 2.3 flashes a second per monster (`Flash.Gap`), at most `MaxStartsPerFrame` (6) new flashes a frame, only on screen within 220 studs; no Highlight instances. It doesn't follow the Hit-stop setting (that is the camera freeze on boss hits); Settings > Performance lowers the budget and drops the glow.
- **How clients know:** a drop in the monster's `Health` attribute is a hit; each client runs the same rule (`Util.HitReactRules`) to hold the walk and rock the body back while the monster stands (`EnemyAnimController`). New ways of hurting monsters must pass a source (`Player` or a `StopKinds` kind).
- **Kills flash too** (user request 2026-12-18, "they don't flash white and pause for 0.2 seconds when hit right now"; strong turrets kill with nearly every hit, and kills never flashed): a killed monster stands white where it was hit for `Kill.PauseSeconds` (0.2; bosses 0.3), then its ragdoll eases back from white (`EnemyRagdollController`); a far kill with no ragdoll fades out white where it stood. The death poof and sound wait for it. Every kill counts, whatever killed it.
- **Monsters always step** (user request 2026-12-19, "half the time i see the monsters gliding instead of walking"; `Util.MonsterGait`, tuning `Data.Fx.MonsterWalk`): every monster that moves on screen steps, its legs in time with its speed. Monsters in view walk out to 400 studs (past 150 only their walking joints: legs, arms, wings, a hop, a hover, a serpent's wave); until then everything past 150 studs slid along in its rest pose, and the rifts are 240 studs out. Speed is read over the bursts its positions arrive in, so fast walkers (the Rush speed-up, charges) read their real speed. The walk cycle moves at most a third of a cycle per update, so legs never look still or step backwards; fast walkers take longer strides instead. A hit stop this client holds while the server keeps the monster moving ends at once (`EnemyHitReactController.Release`), and legs hold mid-stride while no new position comes.

### D23. Potion drops and the buff tray (user request 2026-12-16, review `docs/design-review/potion-drops/`)
- "allow for a 0.1% chance for mobs to drop like a quick 60 second luck potion, or a 60 second roll speed potion that auto applies", and "it should flash in the user's face that that's being applied".
- Every kill gives every player in the run their own 0.1% chance (`Data.PotionDrops`): half a Luck potion (2x Luck), half a Roll Speed potion (2x roll speed), 60 s of real time, applied at once. Another drop of the same kind adds its 60 s, up to 5 minutes. They end with the run and are never saved.
- **Drop buffs work in co-op too, unlike the potions you buy (D5):** they are run bonuses (`RunBuffService`, read by `LuckService:GetLuck` and `RevealSeconds`).
- **The moment, on that player's screen only:** the bottle pops out of the monster, flies into you, flashes in your face (name, "2x Luck · 60s", a sound and a buzz) and shrinks into its slot in the buff tray. It waits for a rare-pull cutscene.
- **Buff tray:** run buffs (dropped potions, manning a turret) show in the bottom-right tray through `Controllers.BuffTray` (`Set(id, spec)` / `Clear(id)`), with a countdown when they have one.

### D24. Run Stats (user request 2026-12-16, review `docs/design-review/run-stats/`)
- "replace runshjop with current stats, like how much ur luck is currently at, how much uve made. ur strongest turret so far in terms of amage done, how many mobs u killed. stuff like that".
- The RUN STATS window shows this run's numbers, live while it is open: your Luck right now (its parts in the tooltip, and the chain of Luck badges waiting), Coins made (and gold still on the ground), your strongest turret by damage done (3D model, tier, mutation, damage, kills, and the next two), kills (co-op: and the team's), bosses, total turret damage, rolls, deaths, wave reached, time, and your best pull with its own "1 in N".
- The server counts everything (`RunStatsService`; turret damage is the damage that landed, no overkill, and a turret keeps its numbers when moved, picked up, sold or destroyed). Numbers start from zero when a run starts.
- It is the STATS tab of the Index window, shown only during a run (D33), opened there by the Index tile, the Coin chip and the co-op ROLL STATION. DEBUG `RunStats` prints them to the Output. Tuning: `Data.RunStats`.
- **On the turret card** (user request 2026-12-19, "wyhen u click a turret to see it's stats, remove the range stat and replace wiht total damage delt"): the card of a placed turret shows the damage it has dealt this run ("1.2M dealt", trophy icon) where its Range was, the same number as its Run Stats line, counting up while the card is open (model attribute `DamageDealt`, written by `RunStatsService` at most every `RunStats.DealtSyncSeconds` 0.3 s). The range ring on the ground still shows the range.

### D25. Upgrades screen controls (user requests 2026-12-16, review `docs/design-review/upgrades-screen/`)
- "i should be able to drag the upgrade screen to move it", "also the upgrade screen is wonky and doesnt always work when i double click", "and also its not aligned".
- The tree drags 1:1 (mouse, finger, gamepad sticks) and glides; wheel and pinch zoom. A tap shows a hex's card, docked in a bottom corner away from the hex; a second tap on it (a double click) or BUY buys it. Buys show at once and go to the server one at a time ("Slow down" retried). Every hex face uses one layout and one name size; the tree is fitted and centred on open. There are no connector lines: a branch is a chain of touching hexes.

### D26. No lanterns; spiked rings hurt monsters (user requests 2026-12-16, review `docs/design-review/spike-rings/`)
- "remove the fucking lanterns. genuinely wtf": the 11 lanterns are gone (no roll, no placing, not in the Index, bag, build tray or world lists), and so is their turret boost. Old saves load: `ProgressionService:MigrateRemovedItems` clears removed items from checkpoint bags, the Index and the rarest pull once (`RemovedItemsVersion`); restores skip unknown items. Haunted Forest darkness: full turret range within `Darkness.LightRadius` (35) of a room or fortress (this overrides "unless lanterns are placed nearby" in the design above). Map decor lanterns stay; the turret ids `ChillLantern` / `PhantomLanternGun` stay for saves (Chill Blaster, Phantom Brazier Gun).
- "u can add some structures that might damage them though, like a large spiked ring": 15 spiked rings (structure Kind "Spikes", `GameConfig.Spikes`), Common Thorn Ring to Infinite Endless Thornwheel, 5 of them world exclusives; rarer ones pull monsters from farther past their rim (18 → 40 studs).
  - **Size by each ring's own odds** (user request 2026-12-17, "also as the rarity goes up,the thorn rings should get bigger"; until then each tier had one size, 12 → 36 studs): `DiameterCurve` / `HeightCurve` give the size at each tier's commonest odds, log-linear in between (`ItemCatalog` applySpikes), so every rarer ring is bigger: Thorn Ring 14 studs across, Iron Spike Ring 22, Bone Spike Ring 29, Cinderspike 36, Sunspike 46, Starthorn 55, Voidfang 65, Endless Thornwheel 75 (spikes 5 → 14 studs tall). It hurts `TargetsPerStud` (0.42) monsters at once per stud across (at least 6: 6 → 31). Big rings get thicker spikes, more of them (up to 40) and a deeper plinth (`ItemModels` buildSpikes).
  - To monsters a ring is a solid disc: they can't get in (a gap at the front lets players in) and attack it instead (D7). A player inside is safe from ground monsters until it breaks.
  - Every 0.25 s it hurts up to `SpikeTargets` ground monsters touching it for `Stats.Damage` a second each = `DpsFrac` (0.35) x the DPS of a turret of the same Chance (`FireRateMult` included); mutations and traits count, turret buffs don't; flyers fly over. Kills pay and count like turret kills (source: the owner, Kind "Spikes", the ring), so D22's stop applies.
  - `StructureEffectService` runs structure effects with handlers keyed by Kind (shared Near / Hurt / Fx); `StructureFxController` draws them (bursts from the spikes, `Audio.Sfx.SpikeHit`). New effect structures plug in as handlers (D29, D30).
  - Rings don't snap, stack, carry turrets or shelter (a falling stack can come to rest on one); they count toward the structure cap.
  - **Turrets inside** (user request 2026-12-17, "i should be able to place turrets withjin spike rings"): a ground turret can stand in a ring's open middle (`ItemModels.SpikeClear`: inside the base ring and the spikes' feet, less `Spikes.InnerMargin`) on the ring's floor, and a ring can go round such turrets (`PlacementRules.InRing`, both ways, the server checks the same). Monsters never pick a turret inside a standing ring (`PlacementService` `InRing`); when the ring goes, the turrets stay. The build cursor looks through rings, a tap on a turret inside picks the turret, and the Divine+ crystals float over the rim.

### D27. Manning a turret (user requests 2026-12-16, review `docs/design-review/turret-manning/`)
- "u should be able to press e on a turret to man that turret. and press e to dismount", "when manning -ur automatically and only in first person, u shoot 1.5x faster and do 1.5x more damage", "make sure taht's written as a buffer somewhere on the screen that makes sense".
- **Getting on:** right beside one of your own placed turrets (3 studs from its side; a roof turret from right under it: inside its room, or at the wall within 4.5 studs; user request 2026-12-17, "requeires u to literally be right next to the turret") a small MAN TURRET card shows (a gold key and one line on see-through dark glass): E, gamepad X, tap on phones. Only your own turrets, one gunner per turret, only during a run (`Services.ManningService`, `Controllers.ManningController`, tuning `Data.Manning`).
- **On the gun:** first person, locked, behind the barrel; no jumping. The gun is hidden on your own screen (user request 2026-12-17, "it should just be a marker thing in the middle when ur manning it"): only the crosshair marks the middle; others still see it. You stand lifted by the turret's height, on a step everyone sees (`Seat.Lift` 1, at most `MaxLift` 16 studs), and the building under the turret turns see-through on your own screen (`SeeThrough.Alpha` 0.72: the structure it is mounted on and the ones under it; the ones joined to them only with `Sight.Joined`, D38) (user request 2026-12-17, "the turret goes double in height so ur able to see past the structure ur on"); shots pass through what turns see-through and no other structure (D38), so what you see through it, you hit. Lifted 12 studs or more, ground monsters can't reach you (`Combat.ReachHeight`). The turret fires only while you hold left click / R2 / FIRE, at what you aim at (aim assist 3.5°), `FireRateMult` (1.5) as often and `DamageMult` (1.5) as hard; it never picks its own targets. Blasts land where you aim, pierce lines run along your aim, Beam still hits everything in range. Solo and co-op alike. The server checks the aim and picks what is hit.
- **The buff on screen:** the MANNING caption under the crosshair ("1.5x FIRE RATE · 1.5x DAMAGE" and the keys) and a Manning slot in the buff tray (D23).
- **Menus** keep you on the gun with the mouse freed and no firing; in a break Space (gamepad Y) starts the wave.
- **Getting off:** E / X / GET OFF, or by itself: death, the turret going (also when its fortress room is cut down or grows back, D19, which mounts it again), the run ending, build or photo mode, being moved off the gun. You are put down beside the turret. Gold only comes to you within your pickup radius of the gun (D21); piles farther away wait for you to walk to them (user decision 2026-12-17, "keep it so u have to walk to the gold").
- **Each new turret (D40) is piloted its own way** (user request 2026-12-31, "its unique per turret. each turret has a different way the player pilots it"; contract `docs/design-review/piloting/PLAN.md`, the way of each turret in `docs/DIRECTION.md`): a turret with `Act.Pilot` isn't aimed in first person; its pilot plays it with a pointer and at most one button, seen from a camera of its own (steer the snowball and burst it, let the toast go when it is golden, swing the Tube Man left and right). Getting on and off, safety and menus are as above. The buff is 1.5x for being on it, up to 2.25x played well (`Data.Piloting`): total damage against the same turret with nobody on it (`tools/turrets/bench.luau <Id> -pAll`), not only the gauge; after 3 seconds of nothing the turret fights by itself at 1.5x. Bad timing is funny, never a penalty. No two ways may feel the same. All 54 have their way (2027-01-01; a turret without one keeps first person).

### D28. Barracks (user request 2026-12-16, review `docs/design-review/barracks/`)
- "Add the Barracks": 14 barracks (structure Kind "Barracks", `Data.Barracks`), Common Militia Camp to Infinite Eternal Legion Citadel, 4 world exclusives. Rarer ones are bigger (13 × 10 → 28 × 21 studs) and train more and stronger soldiers with better gear: Militia (2, spear), Footman (3, sword and shield), Knight (3–4, longsword and shield), Paladin (4, warhammer), Champion (5, greatsword).
- **Squad** (`BarracksService`): a new barracks sends its squad out `MusterSeconds` apart; after that it trains one soldier at a time (`Train` 12 s Common → 5 s Infinite). Soldiers line up `Rally.Out` (6) studs in front, fight ground monsters within the engage radius (`Stats.Range`, 36–56; Keen widens it), chase up to `LeashExtra` (16) studs past it and walk back (user request 2026-12-17, "barracks should have bigger range for the soldiers to walk up to enemies and fight them": both doubled, were 18–28 and 8). Flyers are ignored. Idle soldiers heal. World hazards and turrets never touch them. Checkpoints keep the barracks, not the soldiers.
- **Strength:** squad DPS = `DpsFrac` (1.2; 0.6 until the user's 2026-12-17 "barrack soldiers should also do more damage") × the DPS of a single-target turret of the same Chance (D8, `FireRateMult` × `DamageMult` included), split over the soldiers; each soldier has the building's health / squad size (`SquadHealthFrac` 1). Mutations and traits count (own trait list, `item.TraitGroup`); turret buffs don't. Kills pay and count like turret kills (source: the owner, Kind "Soldier", the barracks), so D22's stop applies.
- **Monsters fight them** (`EnemyService` Barracks block): a monster picks a structure it touches > a soldier within `Fight.MonsterAggro` (at most `MaxEngaged` 3 per soldier, bosses always) > a structure luring it > a player in reach > the nearest player. Monsters hit soldiers for their `StructureDamage` (D20).
- **Smooth:** at most `MaxPerPlayer` (15) soldiers a player and `MaxPerServer` (40), shared fairly (never under 6 each); a capped barracks shows LIMIT. 16–20 parts each on an anchored Root, one `BulkMoveTo` a frame; clients pose them with `Motor6D.Transform` (`SoldierController`, `Util.SoldierPoses`).
- **On screen:** soldiers step out with a clang, swing with a spark and a thud, flinch, show a health bar when hurt and fall over in a puff of dust. The tag shows squad DPS and a SQUAD a/n pill that fills while one trains.
- **Placing:** counts toward the structure cap; snaps like D9 with its gate facing away from what it joins; never stacked and nothing stacks on it; solid to walking monsters (D7; flyers pass over), no shelter, no turrets.

### D29. War bells and launch pads (user request 2026-12-16, review `docs/design-review/creative-structures/`)
- "i just need u to come up with more creative ideas thatn just blocks of buildings u know?": structures that move monsters or players where you can see it, no silent % boosts. 10 items in `Data.Gadgets` (`Util.GadgetMath` stats, `Util.GadgetModels` looks); both count toward the structure cap and don't snap, stack, carry turrets or shelter.
- **War bells** (Kind "Bell": Watch Bell Uncommon to Starfall Bell Celestial, Dune Caller Desert-only): while ground monsters are near, a bell rings every `Every` s (6.5 → 3.8): it swings, a gold shockwave runs out to its lure radius (32 → 70 studs), it tolls, "!" pops over the nearest monsters. Every ground monster in the radius (at most `MaxLured` 150) turns on it for `Lure` s (4.7 → 5.9); Mythic and rarer also stop them (0.5 → 1 s, no damage, once per `StopImmune` 2.5 s). Bosses turn for `BossLure` (0.35) of that and are never stopped; flyers and "Phase" ghosts don't hear it.
  - In D28's order a ringing bell is the structure luring the monster (`EnemyService:Lure`, ranked in PlacementService's structure provider): after a structure it touches and a soldier next to it, before a player in reach; it beats a decoy wall's `AttractRadius` while the lure lasts. A monster answering one bell only follows another that is nearer. Bells are solid (D7) and tanky.
- **Launch pads: removed 2026-12-31 (D39);** their code is still there, unused. They were: (Kind "LaunchPad": Spring Board Common to Comet Pad Divine, Eruption Pad Volcano-only): a flat spring pad with arrows. A player who steps on one flies in a high arc onto the nearest free roof (rooms, fortress rooms, platform decks) within `ConeDeg` (40°) of its arrows and its `Range` (40 → 76 studs), else `GroundFrac` (0.6) × Range ahead; a dotted arc shows the landing near a pad and while placing one. The player's own client flies the character (`LaunchPadController`, `Util.LaunchPadMath`); `Remotes.LaunchPad` checks distance and ignores reports closer than `MinReportGap` (0.25 s, shorter than any flight). No launch while placing, manning or sitting.
  - **No cooldown** (user request 2026-12-17, "for launch board structures, anyone who steps on it getse launched, no cool down"; it was 0.9 s after you land): land on a pad or walk back onto one and it throws you at once, anyone's pad. Only a flight knocked off its arc waits `BlockedRetry` (0.5 s), so a blocked arc can't bounce you every frame.
  - Monsters walk over pads (not solid, never attacked, `item.WalkOver`). Every ground monster on a pad is thrown back towards their rift (`EnemyService:Fling`, 16 → 33 studs, a backflip), only onto a safe spot (`LaunchPadMath.FlingLanding`), and takes a landing hit = `DpsFrac` (0.6) × a same-odds turret's DPS (source: the owner, Kind "LaunchPad", so D22's stop applies). The pad checks every 0.1 s and never recharges (until 2026-12-17: at most 3 to 8 at a time, then 1.1 to 2.2 s of recharge); only a monster that just landed waits `FlingImmune` (1 s). Bosses and flyers are never thrown.
  - Roofs 9 studs up or more are out of reach of ground monsters (`Combat.ReachHeight` 12); lower roofs (8-stud rooms, Epic and Legendary fortresses) and platform decks aren't; flyers reach every roof.

### D30. Axe arches, lightning fences, flame braziers (user request 2026-12-16, review `docs/design-review/creative-structures/`)
- "i just need u to come up with more creative ideas thatn just blocks of buildings": 15 structures that hurt monsters by doing something you can see (`Data.Traps`, tuning `GameConfig.Traps`, 5 per kind from Common or Uncommon up to Cosmic or Infinite; world exclusives: Sunforge Brazier Desert, Aurora Pylons Snow, Cinder Cleaver Arch Volcano). They are structures (Category "Structure"), not the mines D11 removed: "Trap" is only in the code names.
  - **Pendulum axe arch** (Kind "AxeArch"): monsters walk under it; a blade swings across the opening on a server-time clock (no network while it swings) and chops each ground monster the head passes, once a pass, up to `Targets` a pass. Two blades from Mythic. Only the legs are solid.
  - **Lightning fence** (Kind "ShockFence"): two pylons with arcs between them; a monster on the line or crossing it (fliers too) is zapped, again after `Zap` seconds, and the zap jumps on to `Chains` more within 12 studs (x0.7 each). Only the pylons are solid.
  - **Flame brazier: removed 2026-12-31 (D39);** its code is still there, unused. It was: (Kind "Brazier") when a monster on foot is within reach it bursts; a ring of fire runs out over the ground and burns each monster it reaches once (a second, half ring from Mythic). It doesn't pull monsters in. Its stand is a solid disc.
- One hit = `DpsFrac` (arch 0.8, fence 0.6, brazier 0.3) x the DPS of a turret of the same Chance x the time between hits; mutations and traits count, turret buffs don't. Hits go through `StructureEffectService.Hurt` (source: the owner), so kills pay, D22's stop applies and damage numbers are orange.
- Rarer ones are bigger and stronger (wider openings and gaps, longer reach, faster swings, zaps and bursts, more targets and jumps). They don't snap, stack, carry turrets or shelter; they count toward the structure cap.
- Code: `Util.TrapRules` (shapes, clocks, texts), `Util.TrapModels` (models), `StructureEffectService` and `StructureFxController` sections.

### D31. Collect All (user request 2026-12-17, game pass, R$ 299)
- "add a collect all button that the palyer should be able to purchase. show it after every round on the top right as one those animated icons. it should be 299 robux. that unlocks it permanetnly."
- **The icon:** after every wave (in a run, wave 1 or later, no wave live) while gold of yours lies on the ground (D21), a COLLECT ALL icon springs in at the top of the right column, under the Claim pill, made like the featured offer (`HUDController` burstButton, teal art, turning rays): a coin bag rocks, coins hop out of it, and the gold waiting sits on a tilted tag ("+1.2K"). It hides when the next wave starts or the ground is empty. Phones too. Toasts drop below it (`ToastAvoid`).
- **With the pass** (player attribute `Pass_CollectAll`) a tap pays every pile of yours (`MonetizationRequest` "CollectAll" → `CoinDropService:CollectFor`, which checks the same rule: in a run, no wave live): the piles fly in from all over the map in a stream (`CoinDrops.Fly.All`, a low whoosh `Audio.Sfx.CollectAll`). **Without it** the line under the title shows the price (TEST in Studio while the id is 0) and a tap prompts the pass (`ShopPanel.Buy`); bought within `AutoAfterBuy` (120 s) of that tap, the gold is collected at once.
- It is also a card in the SHOP's Passes (`Data.Monetization.GamePasses.CollectAll`, a short last row is centred). Solo and co-op alike: it only moves your own gold. Code: `Controllers.CollectAllController`, tuning `Data.UI.Hud.CollectAll`.

### D32. Admin panel (user request 2026-12-17, for testing)
- "for the sake of testing, give me a button to press for admina ccess that lets me have finitite gold, use any turret i want/only use turrets i roll at a certain upgrade level, play whatever level i desire, etc. also let me set my gold to whatever amount fo gold i wouldve earned by that level".
- **Who:** everyone in a Studio playtest (`Data.Admin.Studio`); live, the game's owner (rank `GroupRank` of the owning group) and `Data.Admin.UserIds`. `Services.AdminAuth` decides (player attribute `IsAdmin`); `Services.AdminService` checks every `Remotes.AdminRequest` again, rate-limits it and refuses the rest (Output line).
- **The ADMIN pill** (`Controllers.AdminController`) sits under the left tile rail and opens a window with six tabs:
  - **COINS:** Infinite Coins (`Wallet`: the Coins read ∞ = `Admin.InfiniteCoins` 1e300, spending takes nothing, the real balance stays underneath; saved as `AdminInfinite`), set or add any amount (`NumberFormat.Parse`), and what a run of a world pays up to a wave (`Util.CoinsByWave`: kill Coins and wave-clear bonuses with your Coin multipliers, Cleared adds the clear bonus, optionally the earlier worlds), set with one tap.
  - **ITEMS:** any turret or structure with a mutation, trait and count into the bag (during a run), CLEAR BAG.
  - **PROGRESS:** upgrade branches to a level, any die, rebirths, unlock every world, set as new player, RESTORE (`AdminBackup`, taken before the first change).
  - **PLAY:** a solo run in any world at any wave (`PartyService:AdminStart`; `RunManager:StartRun` `StartWave` opens the break before it; live it goes through the teleport data and the run server checks the admin again), jump to a wave, back to the lobby, god mode (`AdminGod`: an invisible ForceField, health kept full), heal, kill all, next boss.
  - **MONSTERS** (user request 2026-12-18, "i should get a slider for monster damage and health, whatever i set it to should be the new strenght for that round in admin. i';ll prompt the terminal when i want it to be applied and saved."): HEALTH and DAMAGE sliders (x0.1 to x20, chips x0.5 to x10, a typed value x0.05 to x50; `Admin.MonsterStrength`), each a multiplier on every monster of the server from that moment (`EnemyService:SetAdminMults`, applied in `RunManager` statsFor: waves, bosses, elites, splits and summons). Monsters alive are rescaled at once and keep their share of health. Nothing is saved: it lasts until moved back or the server ends. Each change prints `[Admin] Monster strength: ...` with the world and wave, and the play log has `m_hp` / `m_dmg` (a wave's start) and `m_hp_end` / `m_dmg_end` (its end) columns, so the user can tell the terminal which values to make the game's own (the balance model then re-fits to them). While either isn't x1 the ADMIN pill shows "HP x5  DMG x2" under it.
  - **TOOLS:** the Studio debug actions (`Data.Admin.Tools`, run by `RunManager:Debug` for the admin only), live too.
- Admin runs count for records like any run.

### D33. Menus as tabs and a slim wave card (user requests 2026-12-17, reviews `docs/design-review/menu-tabs/`, `wave-card/`)
- "put ur stats information into index", "put quests into a tab in index as well", "boosts and spin should be in the same icon, different tabs", "same with dice and upgrades", "we shouldn't have lucky spin twice", "the wave block on the top is too large and blocky", "autowave should be within the same block".
- **Tabs in the title bar** (`PanelKit.tabStrip`, `Data.UI.Theme.GroupTabs`; `ProgressMenuController` groups): the Index tile opens Index | Stats (runs only) | Quests; Upgrade opens Upgrades | Dice | Rebirth (pills on the tree's dark top bar beside the Coins chip; Rebirth since 2026-12-18, "where do i even rebirth anymore? it should be a tab in upgrades": it shows in runs too, its button reading "Finish run"); Spin opens Lucky Spin | Boosts. Each pill has the red "!" of its page. The Stats, Quests, Boosts, Dice and Rebirth tiles and the second Lucky Spin button are gone; the rail centres an unfull last row (`placeTiles`). Old names still open their tab (`Open("Quests")`, the Claim pill, the Coin chip). The lobby's Dice pill still walks you to the Dice Shop cave, whose pedestals buy and equip on the spot.
- **Wave card** (`Data.UI.Hud.WaveCard`): 264 × 61, head row (icon, WAVE N, AUTO switch) and a thin health bar with enemies left and day / night. In a break a START strip opens at its foot (about 100 tall then). A boss wave shows the skull, red WAVE N, a red outline and the boss bar under the card. Phones never scale it under `TouchMinScale` (0.85); the strip is `TouchHeight` (40) there.

### D34. No pop-up notifications until the tutorial (user request 2026-12-18)
- "no more notifications taht pop up. we'll do all that stuff when we make thje tutorial so they understand": no toasts (`Data.UI.Toasts.Enabled = false`; `NotifyController.Toast` drops them unless `opts.Force`) and no explaining text banners (`Banners = false`: weather, night and day, second wind, revived). Wherever a decision above says a toast shows (Boss bounty, Rebirth unlocked, a room fell, bag full, fell and broke, ...), it no longer does; the sounds that go with them still play. Other players' big pulls are a gold line in the chat (`ChatPulls`).
- Not notifications, so kept: the WAVE banner, the boss name card, the rare-pull cutscenes, the potion flash (D23), the KEEP ROLLING tag (D3a), the texts in the roll slot, the MAN TURRET card. What the toasts explained goes into the tutorial (not built yet).

### D35. Monster variety: acts, powers, twists, elites (user requests 2026-12-18, plan `docs/design-review/monster-variety/PLAN.md`, shared names `CONTRACT.md`)
- "also i need more monster variance, playing against the same monsters for 100 rounds is so boring", then "please bal;ance accordingly".
- **Four acts per world** (worlds 1–5): waves 1–25, 26–50, 51–75 and 76–100 each have their own cast. Roster entries have a `LastWave`, so old monsters leave while 2 or 3 new ones join each act; by wave 80 none of the first act is left. A roster `Weight` is the monster's share of the monsters that come (a Swarm pack is picked Weight / Pack as often: `WaveMath.PickWeight`, `MixShares`).
- **Powers do what they say** (`Data.MonsterPowers`; server `Services.MonsterPowers` and the modules in the Folder `Services.Powers`; client `Controllers.MonsterFxController` and the Folder `Controllers.MonsterFx`, `Data.MonsterFx`): Charge, Leap, Split, Explode (bombers run at structures), Heal, Ward, Shielded (a front shield: single shots from the front do 60% less), Tank (no hit stop; pads and bells can't move it), Ranged (shots reach roofs), Swarm (packs), Burrow (underground nothing can target or hurt it), and for bosses Summon, Enrage and Slam; Phase as before. Shields take their share of a hit first, and a turret's overkill (D8 Spill) carries on only what got past them. A monster's `Abilities` names them, its `Power` overrides the defaults. Telegraphs a player must react to are model attributes (`ChargeAt`, `FuseAt`, `SlamAt`, ...), the rest goes in `Remotes.MonsterFx` batches. A `NoStop` monster still flashes white (D22) but isn't stopped.
- **A different boss every boss wave:** eight bosses, one wave with two earlier ones at once (`Bosses` entry `EnemyIds`, `HealthMult` 0.6 each, `WaveMath.BossesFor`; the boss bar shows both names and their summed health), then the final boss.
- **Wave twists** (`Data.WaveTwists`): waves 15, 25, … 95 (`From`; wave 5 had one until 2027-01-01, its STAMPEDE broke a new player's Common turrets) rotate through STAMPEDE, SWARM, SIEGE, BRUTES and ELITE WAVE (the next one whose monsters are in the act). A twist changes what comes, not how much: the count is x `WaveMath.TwistCountMult` (0.3–3) so the wave brings a normal wave's monster health, what that clamp cuts off goes into each monster's health (`TwistHealthMult`), and they spawn that much faster. The WAVE banner's second line and a tag on the wave card name it (RunState `Twist`).
- **Elites** (`Data.Elites`): from wave 21, 1% of regular spawns rising to 3% at wave 100 (15% in an ELITE WAVE): 1.3x size, 4x health, 1.5x hits, 4x Coins, one kind you can see (Swift, Armored, Regenerating, Explosive; model attribute `Elite`); an elite's health bar always shows.
- **A new cast doesn't make difficulty jump** (`Waves.MixFrom` 25): from wave 26 a regular monster's health is x `WaveMath.MixScale` (wave 25's cast's average health, split copies and elites counted, over this wave's), so the world's curve (D20) sets the climb.
- **Balance** (D20): `tools/balance/monsters.py` mirrors these rules (`python3 tools/balance/monsters.py --check` compares every wave of worlds 1–5 with the game's `WaveMath` through Lune) and counts what each power adds to the damage a wave takes to kill (split copies, heals, wards, front shields, burrowing, elites, boss minions; first guesses in `monsters.DEFAULT_POWERS`, measured values go in `calibration.json` "Powers"). The tuner re-fit every world to the same targets. Bombers', ranged and slam hits on structures and players aren't in the model yet (listed in `REPORT.md`).
- Worlds 6–8 (paused) keep their monsters; only retired power names changed (`SummonMinions` is `Summon`, `Thorns` is gone).


### D36. Wave clock (user request 2026-12-19, plan `docs/design-review/wave-clock/PLAN.md`)
- "timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are alive in red and visible through walls".
- **The clock:** every wave has `GameConfig.Run.WaveClock.Seconds` (120) from the moment it starts (RunState `WaveLive`) to kill all its monsters; the last wave of a world gets `LastWaveSeconds` (150), because its monsters take about 110 s just to arrive. `Services.WaveClock` keeps it (RunState `WaveClockTotal`, `WaveClockEnd` (server time), `WaveClockLeft`, `WaveClockAlert`, `WaveClockOn`).
- **On the wave card** (`HUDController`, `UI.Hud.WaveCard.Clock`): while a wave is live the card's foot (where START opens in a break) shows m:ss and a bar that drains. From `AlertLeft` (30) seconds left both turn red; the number punches as it turns and ticks each second. Paused, they dim and PAUSED sits over the bar. No icon, toast, banner or new sound.
- **The red glow** (`MonsterAlertController`, `UI.MonsterAlert`): from 0:30 left every monster still alive glows red and shows through walls, buildings and hills: one Highlight (AlwaysOnTop) on the monsters' container `workspace.Enemies`, a Model since this change (Nonatomic streaming). An enraged boss's own glow draws on top too while the alert is on; the glow fades during your own rare-pull cutscene. Fallback `Mode = "PerMonster"`: the 24 monsters nearest the camera.
- **Fair play:** the clock stops while a rare-pull cutscene plays (anyone's; overlapping ones don't add up) and while every player is down and a revive is being decided. At 0:00, monsters that haven't moved `StuckStuds` (4) in `StuckSeconds` (20) while not attacking, shooting, being hit, held, frozen, thrown or burrowed are removed without rewards (`EnemyService:ClearStuck`; never bosses); if that leaves none and none are still to come, the wave counts as cleared.
- **Time up:** otherwise the run is lost at once: GameOver with RunState `EndReason` "TimeUp", no Second Wind, no revive offer. The defeat card reads TIME'S UP, "Wave N wasn't cleared in 2:00".
- **Admin** TOOLS (Run): "Wave clock on/off" (for the server, nothing saved; the ADMIN pill shows NO CLOCK), "Clock to 0:35", "Clock to 0:05". **Play log:** `clock_left` (seconds left when the wave ended) and `time_up` (1 when it ran out).
- **Balance:** the balance model (D20) counts a wave as held only when its monsters die within the spawn window (at most 60 s) plus `Slack` × `HitStopSlack` (24 s), about 84 s, and a boss within about 29 s (`BossSeconds` × `HitStopBoss`), so the clock only ends runs the model already counts as lost; the model needs no change (checked 2026-12-19).
### D37. Wave gamble: jump 5 ahead, lose and go back 10 (user requests 2026-12-19 and 2026-12-31, plan `docs/design-review/wave-gamble/PLAN.md`)
- "wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back 10.": no coin and no odds (the 50/50 flip of 2026-12-19 is gone). In a solo run's break two presses on the JUMP chip under the wave card make the next wave W + `Forward` (5), at most wave 99. Beat it: the run goes on from there. Lose it: the run goes on at wave W − `Back` (10).
- **Losing:** down with monsters left or to come, the wave clock out, down in the break after the press, or leaving. No Second Wind, revive or game over in a jump. Turrets and structures stay as they are at that moment.
- **Leaving is losing:** the press moves this run's own checkpoint to where a loss lands; a win puts it back. An older run's checkpoint is never touched.
- **When:** from the break after wave 11 (`FromWave`) to the one after 97; solo only; not in the augment pick, the First Round Buff hold or the last second of an AUTO countdown. 5:00 cooldown (`CooldownSeconds`) from the press and again from the wave's end, kept in the save (`GambleReadyAt`).
- **Counts:** only waves you beat count for records, slots and rebirth steps. Skipped waves pay nothing and give no pick; replayed waves pay again; a boss wave gives its pick once a run.
- **Chip:** "JUMP TO WAVE 25 / LOSE: BACK TO 10"; the first press turns it gold for 4 s; then a small tag stays through the wave; the wave card turns green or red for a moment. Admin TOOLS: "Gamble: ready now / lose this wave / beat this wave". Play log `gamble`: jumped, beat, lost.

### D38. Turrets need a clear line (user request 2026-12-19, review `docs/design-review/turret-sight/`)
- "make it so that turrets cant shoot through walls, except for the structure they're standing on, make sure their range indicator shows their blind spots".
- **The rule** (`Util.TurretSight`, the same maths for the server and the range ring): a turret targets and hits a monster only when the straight line from its eye (hitbox centre + `Sight.EyeUp` 1, where its range is measured from) to the monster's centre or its head (`Head` 0.8 of its root height above the centre; flyers `FlyerHead` 0.8 of their radius) passes through no structure. A head showing over a wall can be hit, and so can a flyer above it. Terrain and map decor still don't block.
- **What blocks** (`GameConfig.Placement.Sight.Kinds`), anyone's:
  - walls, barricades, rooms and barracks: their hitbox;
  - fortresses, room by room: a fallen room and its rubble don't block, and a room cut down under a stacked piece blocks only up to the deck;
  - platforms: only their deck (shots pass under it);
  - axe arches and lightning fences: only their legs and pylons.
  - Spiked rings, launch pads, war bells, braziers and turrets never block.
- **What a turret shoots past:** the structure it stands on and everything holding that one up (the "rests on" rule of falling stacks, D9). So a roof turret shoots down past its own building and the stack under it, a wall-slot turret through its wall, and a turret inside a spiked ring out over it. A structure joined beside its own still blocks (`Sight.Joined` false; true lets it shoot past those too). The gunner's see-through (D27) fades only what shots pass through.
- **Shots:**
  - a pierce line stops at the first wall (its target is still hit);
  - a blast still spreads where it lands, and lightning still jumps from monster to monster;
  - overkill (D8 `Spill`) only hops to monsters the turret sees, and an Aura hits only what it sees;
  - a manned turret (D27) follows the same rule: aim assist only picks monsters the gun sees, and a shot at a wall lands on the wall.
- **Mortars lob** (`TurretRoles` Mortar `Lob = true`): they fire over walls and have no blind spots, list LOBS among their quirks (tooltips, `TurretPower.Quirks`), and their shells fly in a high arc (about 52°, `Data.Fx.Lob`). Every other role fires straight; making Cannons lob too is one line (`Lob = true` on the Cannon role).
- **Range ring** (`Controllers.SightShade`: placing a turret, dragging one from the hotbar, clicking a placed one): the parts of its range the turret can't hit are shaded dark, worked out for a 5-stud monster on flat ground (`Sight.Ring`). A Mortar's ring has no shade.
- **Cost:** a turret keeps its view (the structures near it, in 2° buckets) until a structure changes (`PlacementService:SightVersion`: placed, removed, a fortress room falling, cut down or growing back, every 0.5 studs of Swamp mud), and tests each monster only against the structures in its bucket. `Sight.Enabled = false` turns it all off.
- **Balance:** the balance model (D20), `Util.TurretPower` and EQUIP BEST don't count walls; nothing was re-tuned for this.

### D39. Boring structures are gone; the castle rework is proposed (user requests 2026-12-31)
- "please remove all boring structures like the barrells and lamps and jump pads, all of those are stupid as fuck": 19 structures left the game (no roll, no placing, not in the Index, bag, build tray or ADMIN items):
  - **props:** Barrel Barricade, Crate Stack, Sandbag Wall, Hay Bale Barricade, Wooden Fence, Rope Fence, Picket Fence, Snowman Sentinel, Tent Camp;
  - **"lamps":** the 5 flame braziers (the lanterns went with D26);
  - **jump pads:** the 5 launch pads.
- Saves: `RemovedItemsVersion` 2 clears them from old checkpoint bags and the Index once; a CONTINUE skips placed ones and gives their turrets back. Never add junk props like these again.
- The brazier and launch pad code (handlers, `LaunchPadController`, `LaunchPadMath`, `GameConfig.Traps.Brazier`) stays unused until the castle rework, which rewrites those files.
- **The castle rework** ("i want it to feel like a gaem where u can actualyl build a sick looking castle", "propose them to me") is planned in `docs/design-review/castle/PROPOSAL.md`; building started 2026-12-31 with `docs/design-review/castle/BUILD.md` (turret mounts and a cube test first). The cloud session writes it; in Studio, do only what the day brief lists. It must leave players free to build their own shape and look (user, 2026-12-31: "what i also want to give the players is freedom. where they can build their unique looking castles as well"): looks stay apart from strength, and nothing may push everyone to the same castle. Parts are made of cubes that crumble with their health, block monsters until the last cube, open into each other inside and build back up (user, 2026-12-31).
  - **Step 1, the rules, is in `src/` behind `GameConfig.Castle.On = false`** (2026-12-31; `castle/BUILD.md` Part F): eight shapes (wall, slanted wall, gate, room, round and square tower, bridge, stairs) on one lattice of 4.5 studs that join on any side or on top, open into each other with doorways, hatches and ladders by themselves, hold monsters over their whole width until health 0, fall when nothing holds them and are whole again when the wave ends, free. Castle size 12 parts, +1 every 2 waves cleared, at most 60; toughness from the best structure rolled in the run; looks never change strength. Monsters go round and in, else to the gate, else to the weakest wall on their side. While it is off nothing changes. **Step 2, the build screen** (place, rows, move, turn, doors, take down, undo; doors and ladders shown before one places; a camera from above; rolled rings, fences, arches, bells and barracks on the same shelf; three saved castles; friends' ghosts) is in `src/` behind the same switch (`castle/build-screen/NOTE.md`). With the switch on, rolled walls, barricades, rooms and platforms aren't placed any more: the best one is the castle's toughness. **Step 3, the cube looks** of all eight shapes, is in `src/` too (Part H; `Castle.Plain = true` shows plain boxes again). **LOOK** (Part G): walls, battlements or roofs, colours and signs for a part, its row, its kind or everything, free and at any time; each rolled structure brings an outfit and a sign. **Special rooms** (`castle/COMBOS.md` part 11; need `GameConfig.Combos` too): the 55 rolled walls, barricades, rooms and platforms are eight kinds; all eight are in `src/`, and so are the little pictures on the bag cards that say what works together. **Balance:** the game with castles has its own monster strength and four dice prices in `Data.CastleNumbers` (written by `tools/balance/apply.py castle`, never by hand), read only while `Castle.On` is true; a wall of your best structure takes about 1,200 hits (`docs/design-review/balance/REPORT-CASTLE.md`). Before the switch: waves 5 to 10 with a castle are still too hard for a new player who buys nothing (their turrets are too weak or destroyed; measured, not because monsters hide), and Studio.

### D40. All turrets are being replaced (user request 2026-12-31, `docs/design-review/castle/TURRET-BUILD.md`)
- "make turrets unique. they're all just electrionics", then "yes i love thjese ideas come up with more. replace all previous turrets with these ideas. make them all unique and fun and crazy": 54 new turrets, each its own thing (a goat, a ghost train, a giant cat, the moon on a chain), take the place of the 88 old ones and their 12 roles (D8). Each is one data module, one model, one server act and one client show; the list, the rules and the names are in TURRET-BUILD.md. **The switch is on in `src/`** (2026-12-31, `GameConfig.NewTurrets`, `castle/SWITCH.md`): old turrets roll and show nowhere, those standing in a checkpoint come back as the new one of the nearest odds.
- "make sure they don't get too op, liuke for example being able to chain CC enimies later on wil make the game unfair": **Grit** (`Data.Grit`), one shared limit per monster for everything that stops, slows or moves it, tighter in later waves and for bosses. Never add a way of holding or moving monsters that doesn't pay from it. Strength still follows the odds (D8 formula, D20 model).
- **Rarity, DPS, no instant kills** (user requests 2026-12-31, "some should be commons and other swill be mythics right. i need u to distinguish taht", "i see some of the options here just isntakill any mob", "every turret needs a dps as well"; `Data.TurretActRules`, TURRET-BUILD.md "Rarity" and "Damage"): every turret has one DPS from its odds, all its damage a second over everything it hits, and a rarer one always has more (Tube Man 86, Dice Thrower 12.4M, Boss on a Leash 49.5T; `tools/turrets/dps_table.luau`; the factor per tier, `Dps.Crowd`, is fitted by the balance model). The engine pays every hit from that DPS, and one hit does at most 1.5 s of it to one monster (elite 3, boss 6). Eaten, binned, abducted or crushed is a hit, never a kill: who has health left comes back out. A Common's show is a toy; only Mythics and up shake the lane.
- No slot machines or betting: Roblox prohibits simulated gambling.

### D41. Monsters start from one side (user request 2026-12-31, plan `docs/design-review/wave-sides/PLAN.md`)
- "it's just kind of brain dead with no strategy", then "sure we cna do that": waves 1 to 25 come from one side, a second opens at wave 26, a third at 51, the fourth at 76 (`GameConfig.Sides.OpenAt`, per world `Waves.SidesOpenAt`), each with your new slots (D4) and the new cast (D35).
- The first side is random each run, each next one is a neighbour of the open ones. An open side stays open, also after a lost jump (D37); checkpoints keep them. Bosses, flyers and ghosts use open sides too; co-op alike.
- Only open sides have a rift (with a pillar of light) and a lit gate. A side opens in the break before its wave, with a burst and a red pin that points at it for 6 s. No text (D34).
- `Util.SideRules`, `Services.SpawnSides`, `Controllers.SideMarkerController`, `Data.UI.SideMarker`. Pick spawns with `SpawnSides:Open()`, never `EnemyService:GetSpawns()` (all four).

## Map rules (all worlds)

- **Size:** every world map is **3x the original Phase 2 map in width and length** (9x area): Phase 2 was 400 x 400 studs, so maps are **1200 x 1200 studs**, centered on the origin. Sizes live in `Worlds.MapRules` and each world's `Map.Width` / `Map.Length`.
- **Terrain:** smooth Terrain with varied height (hills, peaks, valleys, dips) and impassable mountains (or the world's equivalent) at the edges, generated by `ServerStorage.MapTools.TerrainGenerator` from the world's `Map` settings. No tall spire in the middle (there is no Core since D7).
- **Buildable flat area** around the map centre: terrain top exactly at Y = 0 within `Map.CoreFlatRadius` (110 studs), blending into hills by `Map.CoreBlendRadius`. Decor keeps collidable objects out of this area.
- **Placement on slopes:** anything players place (Phase 4) sits level: it is aligned upright and raised onto a foundation that fills the gap down to the terrain, never tilted with the slope.
- **Spawns at the edges:** (since D11 enemies appear at rifts `Hunt.SpawnDistance` 240 out along these routes) `Map.SpawnDistance` (480) from the map centre at `Map.SpawnAngles`, each on a flat pad with a gate. Enemy routes use pathfinding split into ~160-stud legs (optional manual nodes in `<spawn>.Route`); the route from every spawn must be tested to reach the map centre after any map change. Sides open one by one during a run (D41); all four routes are still worked out at the start and must be tested.
- **Plaza per world** at the map centre (`MapTools.ArenaPlaza`, stored in `WorldMaps.<Id>.Plaza`, see `docs/BUILT.md`): flat and low (tops under 0.7 studs), because placing raycasts only terrain. `workspace.Map.Plaza` must stay a Folder: enemies and the cameras use the origin as the map centre when it isn't a Model or BasePart.
- **Co-op roll station** near the map centre, co-op runs only, styled per world (see D5).
- **Performance:** `Workspace.StreamingEnabled` on (min radius 128, target 640); gates/enemies are Atomic, decor is grouped in Models by region. Aim for smooth mobile play.
- **Pacing knobs (data):** `Waves.EnemySpeedMult`, `Waves.MaxWaveSeconds`, `Waves.BreakSeconds`, `GameConfig.Run.FirstWaveDelay`, `GameConfig.Player.WalkSpeed` / `SprintSpeed`.

### Where these land in the build phases
- Phase 1: data modules also include `RollMultipliers`; world data includes co-op Luck presets.
- Phase 3: D1 roll algorithm, D2 multiplier chain, D3 free Auto Roll.
- Phase 4: D4 placement rules (now caps by rebirth, see D4).
- Phase 8: D5 co-op roll station (the base terminal).

## Studio folder structure (status)

Target layout in the open Studio place:

```
ReplicatedStorage
└── Shared            (Folder)
    ├── Data          (Folder)  — all data ModuleScripts
    └── Util          (Folder)  — shared helpers (NumberFormat, etc.)
ServerScriptService
└── Services          (Folder)  — server game logic
StarterPlayer
└── StarterPlayerScripts
    └── Controllers   (Folder)  — client code
StarterGui                      — UI
```

**Status: CREATED in Studio (2026-12-12)** via the Roblox_Studio MCP. StarterGui is a built-in service, so it needed no folder.

## Notes (rules learned in Studio)
- DataStores only work once the place is **published** and **Game Settings > Security > Enable Studio Access to API Services** is on. Until then DataService uses in-memory saves (warning in Output) and data resets each playtest. Session locking can only be truly tested on a published place.
- When testing modules from the MCP/command bar, `require` returns a separate copy from the one the game runs. Check live state via attributes (e.g. `Player.DataLoaded`).
- **ViewportFrames draw in turn** (measured in Studio 2026-12-15):
  - **What draws:** Roblox redraws about one ViewportFrame per frame, in turn, over every ViewportFrame in a shown ScreenGui. That includes transparent, off-screen and unchanged ones; it doesn't skip those that haven't changed.
  - **The cost:** each shown ViewportFrame slows every other one. A new model or a moved camera shows only after a full round, and a camera moved every frame only updates once a round (choppy).
  - **What keeps a drawing:** ImageTransparency 1 → 0 shows a drawn view at once, and so does reparenting a drawn view within shown guis.
  - **What doesn't:** `Visible = false`, a disabled ScreenGui and parent nil cost nothing, but the view has to draw again when it comes back.
  - **Rules:**
    - Keep few ViewportFrames shown.
    - Hide off-screen ones (`Visible = false`).
    - Animate 3D icons with 2D Rotation, Position and UIScale, never by moving the camera every frame.
    - The roll slot, `UIKit.modelIcon` (TURRETS / STRUCTURES; a press is a 2D wiggle, `UI.ModelIcon`) and the Index tiles follow these rules.
- **Lights present at join draw late** (measured in Studio 2026-12-15, `docs/design-review/lobby-lights/NOTE.md`): the lights already in the world when a player joins only start to light it ~18 s later (no property changes), while a light switched on afterwards draws at once. The loading screen switches every Light off for one frame and on again before it shows the world. Anything else that shows the world right after joining must do the same.
- **Performance rules** (measured in Studio 2026-12-15, `docs/design-review/perf-pass/`):
  - **Pose joints with `Motor6D.Transform`, never `C0`:** a C0 write costs ~13 µs, a Transform write ~0.4 µs. An Animator overwrites Transform only on joints of tracks that are playing.
  - **Parts cost every frame:** moving an anchored assembly costs about 1 µs per part on the server, plus physics and drawing on every client. Keep moving models (monsters, animated props) to few parts: merge with unions, weld to one root and move only the root (`BulkMoveTo`), never `PivotTo` a many-part model every frame.
  - **Ragdoll pieces must not collide with each other:** pieces joined at a joint overlap and the physics solver fights them (~1 ms a ragdoll).
  - **Measuring:** Studio sometimes holds the play window at exactly 15 fps (66.7 ms frames, even with nothing in the scene), so compare the script profiler (`ScriptProfilerService` from the MCP) and `Stats` (PhysicsStepTimeMs, RenderCPUFrameTime, HeartbeatTimeMs) instead of whole frame times. `@rbx/LibMP` only keeps a frame or two under heavy load.

## Progress

All 20 build phases are done. Their checklist and the Quality, Luxury, Reference and Feel pass checklists are in `docs/BUILT.md`.
Open work: the fix list (`docs/FIXES.md`) and the Art direction pass below.

## Art direction pass (requested 2026-12-13)

Hand-crafted world art to `docs/art-direction.md` and the Design quality bar: an asset kit per world, composed vignettes per lane, edge framing, lighting day + night, phone check, review screenshots in `docs/design-review/<world>-arena/`.

- [x] World 1: Grasslands
- [x] World 2: Desert
- [x] World 3: Snow
- [x] World 4: Swamp
- [x] World 5: Volcano
- [ ] World 6: Ocean islands (worlds 6-8 paused by the user 2026-12-16; they show COMING SOON in game, `Data.Lobby.ComingSoon`)
- [ ] World 7: Haunted forest
- [ ] World 8: Sky realm

## Needs the user

- **Save the place** in Studio (File > Save to File) regularly. The map and UI are not in the `src/` backup.
- **Real saving:** publish the place and turn on Game Settings > Security > Enable Studio Access to API Services. Until then DataService uses in-memory saves.
- **Lighting technology:** select Lighting in the Explorer and set **Technology = Future** in Properties (scripts can't set it). The Quality-pass lighting is tuned for it.
- **Monetization ids:** create the game passes (Nonstop Rolling 1,000, Double Roll 799, 3x Luck 499, Collect All 299, 1.5x Luck 199, 2x Coins 199, 2x Roll Speed 249, +20 Slots 199) and developer products (Jackpot 1 / 5 / 10 spins 49 / 239 / 499, Mega Jackpot 1 / 5 / 10 spins 466 / 2,271 / 4,741, Luck Potion, 3 Luck Potions, 5 / 20 Trait Rerolls, Revive) on the Creator Dashboard, at those Robux prices; there is no Auto Roll pass or product any more (Auto Roll is free). Do this after publishing and put their ids in `ReplicatedStorage.Shared.Data.Monetization` (all are 0 now; the shop shows TEST buttons in Studio and "Coming soon" live until then).
- **Nonstop Rolling pass:** create the game pass "Nonstop Rolling" at 1,000 Robux on the Creator Dashboard after publishing and put its id in `ReplicatedStorage.Shared.Data.Monetization` `GamePasses.NonstopRolling.Id` (0 now: the shop shows a TEST grant in Studio and "Coming soon" live).
- **Admin panel live check** (D32): after publishing, check that you (the owner) see the ADMIN pill and that START in its PLAY tab teleports you to a run at the picked world and wave, and that a second account sees no pill and its requests are refused (`docs/TESTING.md` "Admin panel" steps 10 and 11). Studio can't test the owner and teleport paths.
- **Teleporting to run servers** only works in a published game (Studio playtests start the run in place). Test co-op teleports in a live server with friends after publishing.
- **Badges:** create these 13 badges on the Creator Dashboard after publishing and put their ids in `ReplicatedStorage.Shared.Data.Badges` (all 0 now = skipped; already-earned ones are awarded on the player's next join): Welcome ("Welcome, Defender": first join), FirstBlood (defeat 100 enemies), Slayer (defeat 10,000 enemies), Roller ("High Roller": roll 1,000 times), EpicPull (roll an Epic item), MythicPull (roll a Mythic item), CosmicPull (roll a Cosmic item), Survivor (reach wave 50), FirstClear ("World Breaker": clear world 1), AllClear ("Realm Conqueror": clear all 8 worlds), Reborn (first rebirth), Collector (complete 50% of the Item Index), Loyal ("Loyal Defender": 7-day login streak).
- **Character Controller Library (recommended by Roblox for movement):** after saving, select it in Avatar Settings > Movement. Until then walking/sprint speed uses Humanoid.WalkSpeed with values from `GameConfig.Player`.
