# Roll a Defense — Project Guide

This file is the single source of truth for the design, structure and build progress of **Roll a Defense**.
Work inside Roblox Studio is done with the Roblox_Studio MCP tools. The place open in Studio is the game.

## Working agreement
- Work through the phases continuously. For each phase: build it, playtest it with the MCP, fix any errors in the Output, check it off below, add its "how to test it" steps to the Testing section at the end of this file (not in chat), back up to `src/`, commit and push. Then immediately start the next unchecked phase. Keep going until Phase 20 is done. Only stop if truly blocked or a decision only the user can make is needed. Things only the user can do (Studio settings, publishing) go in "Needs the user" at the end of this file and don't block progress.
- If the user describes a bug or a change, fix that first before moving on.
- For big phases, split work into subagents named for their job (e.g. item-data-writer, enemy-ai-builder). Use a cheaper, faster model only for simple non-visual tasks like data tables, and the strongest model for complex systems like networking, saving and combat. Visual work (UI, models, maps, lighting, VFX) is never given to a cheaper model (see Design quality bar).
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
- The UI shows each item's odds as "1 in N" adjusted for the player's current Luck.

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
The player equips their best die. Each die has a name, a rarity color, a Luck multiplier and a Cash price. About 25 dice, starting with Wooden (1x Luck, free), then Stone (2x), Iron (5x), Gold (12x), and climbing until the top dice reach around 1Qi Luck, so the highest rarity tiers are possible but extremely rare. Prices rise steeply. All dice go in a data module.

## Upgrade tree (permanent, bought with Coins since D17)
Nodes, each with levels that get more expensive:
- Luck: +20% Luck per level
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
- Effective odds of an item = N / Total Luck ("1 in N/Luck"). Shown in the UI.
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
- **Rolls are free** (`GameConfig.RollCost.Base = 0`); there is no ROLL button (Auto Roll rolls, AUTO pauses). Coins are spent on run upgrades; the Wave Gift / Clearance Sale augments and the RollDiscount run upgrade are retired.
- **Bloom pop** (replaced the reel on 2026-12-14, "use that sort of blooming pop up one"; review `docs/design-review/roll-pop/`): each result appears in place in the top-centre slot, blooms from 0.7 past full size and settles, while a soft glow in its tier colour swells behind the gem (`RollPresentation.Slot.Bloom`). The next result replaces it in place. There is no reel and no stand any more. `Reveal.BaseSeconds` is back to 1.2.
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
- **Auto Roll is free: on by default, pausable, server-paced; no Auto Roll result, pass or product (user decision 2026-12-13).**
- During a run the server rolls for each player whenever they can afford a roll, one roll per reveal (`RevealSeconds` + `GameConfig.AutoRoll.GapSeconds`, so Roll Speed and Quick Roll speed it up). The AUTO button in the roll bar pauses/resumes it (profile `Settings.AutoRollOn`, player attribute `AutoRollOn`). Manual ROLL still works.
- Rare pulls still get their moment: after a pull of 1 in 1K+ for the player (the cutscene since D18; there is no glow step any more), the auto roller pauses `GameConfig.AutoRoll.RarePauseSeconds` and the client plays the full build-up. A full bag pauses auto rolling with a "Bag full" toast every `FullWarnSeconds`.
- Co-op: auto rolls only happen while the player is within the base shop range (same as manual rolls); otherwise the bar shows "Auto Roll paused: go to the BASE SHOP".

### D4. Turrets (revised 2026-12-13)
- **No per-type rule:** any number of the same turret, up to the player's cap.
- **Placement caps** (`GameConfig.Placement.Limits`, `LuckService:PlaceLimits`): turrets = 3 + 1 per rebirth; structures = 3 + 1 every 2 rebirths. Co-op uses `Worlds.<w>.CoopPreset.Rebirths` (default 0). Player attributes `TurretsPlaced/TurretLimit`, `StructuresPlaced/StructureLimit`.
- Placed items leave the bag; picking up returns them. **Destroyed turrets/structures are gone for good.**
- **EQUIP BEST** (big gold button in the roll bar centre): fills the **turret hotbar** above the roll bar (`TurretHotbarController`, `Data.UI.Hotbar`, 3–6 slots = turret cap) with your strongest bag turrets (rarity, DPS, mutation chip, green ▲ when better than your weakest placed one). Drag a card onto the map to place it (`BuildController.BeginDrag/Drop`); drop it on one of your placed turrets to **swap** them (`PlaceRequest` `SwapId` → `PlacementService:Swap`, the old one returns to the bag). Tap a card (or keys 1–6) for normal build mode. The old server `EquipBestRequest` is unused.
- Turret stats are fixed and scale with rarity. As players roll rarer turrets, the older ones become useless and get one-shot by late enemies, so players replace them.
- Walls and fortress rooms count toward the structure cap.
- **Any turret on any platform** (user request 2026-12-14): every turret can go on a roof slot (`Roof` is in every turret's `Mounts`). Platforms have a grid of roof slots (`ItemModels` buildPlatform): 2 × 2 under 19 studs, 3 × 3 from 19, plus a centre slot when the grid is even (for one big turret). A slot next to turrets that are already mounted says "Too close to another turret".

### D5. Co-op
- Every player starts with a preset Luck (and other preset values) set by the world in the world data module. **All personal boosts are ignored in co-op**: dice, upgrade tree, rebirth, Index boosts and potions.
- **Coins in co-op** (since D17): there is no shared pile any more. Every player has their own Coins (kept after the run) and earns the full kill and wave Coins. Run Shop levels are still shared by the run; the player who buys one pays for it at the base terminal. In solo, the Run Shop opens anywhere.
- **Co-op base shop (the base terminal):** a small chunky wooden hut / market stall with a counter and a "BASE SHOP" sign, near the map centre (`Map.CoopShopSpot`, ~46 studs out, counter facing the centre). It exists **only in multiplayer runs (2+ players)**; solo runs never spawn it. Model: `ServerStorage.CoopShops.<style>` (style from the world's `Map.CoopShopStyle`, one variant per world, styled to fit it), with a `Terminal` attachment on the counter. `RunManager` spawns it at run start when the run has 2+ players. The shop's buttons (rolls from the shared pile, run upgrades) are wired up in Phase 8.
- Co-op runs have no checkpoints. If a co-op run ends early (someone leaves, server shuts down), players keep the Coins and Index entries they earned so far; the run itself is lost.

### D6. Other defaults
- Item Index Luck rewards are an extra multiplier in Total Luck (solo only).
- Rebirth keeps unlocked worlds and the Item Index.
- Solo checkpoints save the run state (wave, items, placed structures, augments, Run Shop levels). This is the only exception to "per run always starts empty". Since D17 they don't save Coins (Coins live in the profile).
- **(Superseded by D17: kills pay Coins, by the same idea.)** **Cash comes from kills** (user decision 2026-12-14, "cash should be paid out depending on the monster"): every enemy killed gave every player in the run Cash = (`CashReward` or `CoinReward` × `GameConfig.Cash.PerCoin`) × `KillGrowthPerWave`^(wave−1) × `WorldMultiplier`^(world−1) × `WaveMath.RewardMult` × the player's Cash multiplier (`ProgressionService:KillCashBase/GiveCash`, fractional accumulator, profile snapshot pushed once a second). `Cash.PerWave` is 0, so checkpoint / end-of-run payouts add nothing; the world-clear card shows the run's kill Cash.
- Roll cost in Coins lives in a data module and scales with the wave number.
- Difficulty scaling applies to enemy health only (factor 0.75 in a data module).
- Weather shelter: being inside a fortress room or under a world's shade parts. A single wall does not count.
- Roll Speed upgrade and Quick Roll pass stack.
- A reference roll game is used for feel, layout and menu formats (user decision 2026-12-13, "Reference pass" below): roll placement and luck stacking, HUD placement, Daily / Rebirth / Rebirth Stats / Index / hex Upgrades menu formats. No copied names, characters, logos or art assets.
- Before the lobby exists (Phases 2–7), a Studio-only command/button starts a solo run directly.

### D7. No Core — enemies hunt the players (user decision 2026-12-13)
- There is no Core. `workspace.Map.Core`, `CoreService`, `CoreHealthBarController` and RunState `CoreHealth`/`CoreMaxHealth` are gone. The map centre is the plaza (`workspace.Map.Plaza`, origin).
- Enemies spawn at the gates and walk in along the cached pathfinding route legs toward the map centre (`GameConfig.Hunt.RouteEndRadius`). Once a living player is within `Hunt.ChaseRadius`, or the route is done, they hunt the nearest living player: re-path every `Hunt.RepathSeconds` (+ random `RepathJitter`, at most `MaxRepathsPerFrame` re-evaluations per frame and `MaxPathsInFlight` path requests at once), or walk straight when within `Hunt.DirectRadius` with line of sight. Flyers and "Phase" ghosts always go straight. A dead target is dropped and the next nearest living player is picked.
- Enemies still attack a placed structure that blocks their way, and decoy walls with an `AttractRadius` still pull them in (now away from the players). Flyers ignore structures. Players within `Combat.AggroRadius` (kept until `LeashRadius`, within `ReachHeight`) are attacked.
- **Monsters can't get into rooms** (user request 2026-12-15, "make it so that monsters cant actually enter the rooms"): every placed blocker is a solid box to monsters (`PlacementService` solidProvider, rebuilt at most every 0.2 s; a fortress gives one box per standing room). `EnemyService` pushOut moves a monster that would step inside one back out along the shortest way, holds it there for 0.5 s and makes the blocker its target, so it attacks the room from outside. A player standing in a room is safe until the room is destroyed.
  - Flyers are only blocked by rooms and fortresses (not walls), ghosts with "Phase" walk through everything, and ground turrets are solid too.
- Player damage taken = enemy Damage × `Combat.DamageTakenMult` (bosses `BossDamageTakenMult`) × (1 − Iron Skin reduction, capped at `MaxDamageReduction`). Player max health = `Combat.PlayerMaxHealth` × `PlayerHealthGrowthPerWave`^(wave−1) × `Worlds.<w>.PlayerHealthMult` × the Health bonuses (upgrade tree "Health", Rebirth Stats "Health" (solo), run upgrade "Vitality"; their data ids stay `CoreHealth` for saves).
- Respawning is done by `CombatService` (`Players.CharacterAutoLoads` off): a dead player respawns after `Combat.RespawnSeconds`.
- **Game over** when every player in the run is dead at the same time (solo: dying ends the run). Then, in order: the Second Wind augment (once per run) revives everyone; a banked Revive (developer product) is used automatically (once per run); otherwise the "You were defeated!" revive offer shows for `Monetization.ReviveOfferSeconds` (respawns are held meanwhile), then GameOver. Revived players come back at the spawn with a ForceField for `Combat.ReviveShieldSeconds`.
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
  | Cannon / Rocket / Mortar | 40 / 58 / 75 | 1.2 / 1.2 / 1/s | splash 7 / 6 / 11 (Mortar: "Pack" targeting) |
  | Tesla | 36 | 1.2/s | lightning chains 3+ |
  | Frost | 32 | 1.2/s | splash 6 that slows 45% |

- **Range grows with rarity** (user request 2026-12-15, "make their ranges much much larger"): range × (1 + `RangePerTier` × tiers above Common), e.g. Sniper +30% a tier (Infinite TheLastShot 352 studs), Beam only +10% (Infinite 49). Pierce width (`PierceWidth` + `PierceWidthPerTier`) and splash grow too.
- **DPS comes from rarity:** DPS = `Balance.BaseDps` (11) × Chance^`Balance.Exponent` (0.45) × role `DpsMult` × `Balance.TierDpsMult` (5 for Legendary and rarer); damage per shot = DPS / FireRate. Area, chain and slow roles have a lower DpsMult because they hit many enemies, but the enemy a shot is aimed at takes the full single-target hit (`PrimaryMult` = 1 / DpsMult, at most `PrimaryMax` 3), so they don't fall apart against a lone boss.
- **Strong turrets never shoot slow** (user request 2026-12-15, "no turrets should shoot slow... it should be a laser that just cuts through things"): every turret fires at least `MinFireRate` (2/s), Legendary+ at least `TierMinFireRate` (3/s Legendary … 6/s Infinite); DPS is kept, so shots hit softer.
- **Overkill carries on** (`Spill`, `Balance.Spill`): when a single-target, splash or chain shot kills its target, the leftover damage jumps to the nearest enemy within `HopRange` (22) of it, which may die and pass it on, up to 1.5 hops a tier above Common (Legendary 6, Infinite 13). Clients draw the hops as ricochets. Pierce and Aura already hit everything in their reach.
- **Measured 2026-12-15** (Grasslands wave 99 + the wave-100 boss, one turret at the plaza): before the change the weakest Legendaries (Magma Mortar, Hexbolt Arbalest) never finished the wave, and the boss stood pinned at its rift. Since: see `docs/design-review/turret-hordes/NOTE.md`.
- **Global turret buff** (user request 2026-12-14): `Balance.FireRateMult` 2 doubles every role's fire rate (the role rates above are the base rates) and `Balance.DamageMult` 1.5 raises every shot, so DPS ×3. `TurretService` checks turrets 30 times a second and schedules shots on an exact clock (the next shot is one period after the last was due), so fast turrets keep their full rate; idle turrets look for targets every 0.1 s, mines are checked every 0.1 s. Rarer tiers widen splash (`SplashPerTier`) and add chain jumps (one per `ChainEvery` tiers) without raising DPS.
- Optional per-item `RangeMult` / `FireRateMult` (DPS kept). Per-item Damage/FireRate/Range/Splash/Chains/Slow/Targeting no longer exist in `Data.Turrets`.

### D9. Universal structure connections (user decision 2026-12-13)
- Every structure of `GameConfig.Placement.Connect.Kinds` (Wall, Barricade, Room, Platform, Lantern) snaps flush against a side of any placed one (`PlacementRules.Snap`, used by the build preview and re-run by the server): straight or a quarter turn (closest to the player's rotation), magnets at the flush corners and the side's centre (`Connect.Magnet`), else grid steps; within `Connect.Distance` of a side. Among close spots the one touching the most structures wins (`Connect.ContactBonus`), blocked spots are skipped. Connected pieces share the neighbour's floor height (`GroundPlacement` `baseY`, kept in checkpoints as `BaseY`).
- Placed things block placement only with their hitbox (PrimaryPart). Seams (`PlacementService` refreshSeams): decoration parts inside a neighbour's footprint are hidden (attributes `SeamT`/`SeamC`) and restored when it goes; the later of two pieces drops a post that doubles its neighbour's (`obj.Order`). Wall slots blocked by a neighbour refuse turrets.
- **Stacking** (user request 2026-12-13): pointing inside a placed structure's footprint puts the piece on top of it (`Snap` Info.Stack, `GroundPlacement(..., baseY, stacked)`: no foundation, top of the stack at most `Connect.MaxStackHeight` above the ground). Stacked pieces don't block enemies on the ground; roof slots covered by a stacked piece refuse turrets. Checkpoints keep `Stacked`.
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
    - Selling, picking up or moving a structure still returns its turrets to the bag.
  - **How:** `PlacementService:Fall/Settle`. The server rebuilds the piece where it lands with `FallDrop`/`FallAt`. `PlaceAssemblyController` drops a copy from the old height under `Fall.Gravity` with a thud, a dip (`Squash`, `SettleSeconds`), and for your own pieces a haptic thump and a small shake. `Remove` defers the settle of the pieces above to the end of the frame, because callers loop over the placed list.
  - **Checkpoints:** on restore, stacked pieces find their supports again and drop if none is left.
- This replaces the old room-only `SnapRoom` and `Placement.RoomSnapDistance`; the `Snap` field in `Data.Structures` is unused.

### D10. PLAY menu instead of party pads (user decision 2026-12-14)
- There are no party pads. In the lobby a big **PLAY** button sits bottom-centre and opens the PLAY menu (`PlayMenuController`): **SOLO** (pick a world, fresh start or continue the checkpoint, PLAY SOLO) or **WITH OTHERS** (list of open parties in this server with JOIN, or CREATE PARTY with 2–4 players). In a party the leader picks the world (only worlds every member unlocked) and size and presses START (needs 2+, countdown); members can INVITE friends (Roblox invite prompt) or LEAVE.
- This replaces the pad rules under "Lobby and parties" above; the rest (world limits, reserved-server teleport, solo in place in Studio) is unchanged. World portals' PLAY button opens the menu with that world picked.

### D11. Run tuning and building (user requests 2026-12-14)
- **Hordes:** 20x as many enemies, each 5x weaker (`GameConfig.Horde`: CountMult 20, Health/Damage/Reward ×0.2 for non-bosses, `WaveMath`); at most `MaxAlive` (300) alive, spawned `GroupSize` at a time with `Spread`; spawning stops after `MaxWaveSeconds` except on the last wave. Enemy damage ×3 (`GameConfig.EnemyDamageMult`).
- **Strong defences get the wave sooner** (user request 2026-12-15, strong turrets "should all be able to clear any round ... incredibly fast"; `GameConfig.Horde.Rush`): while fewer than `Below` (30) monsters are within `Radius` (60 studs) of the map centre or a player (piling up at the base), groups spawn `IntervalMult` (0.2) as far apart (`MaxAlive` still caps them) and monsters farther than `FarDistance` (100) from every player walk `FarSpeedMult` (2) as fast (bosses don't). A struggling defence keeps the normal pace.
- **Shorter waves:** `BreakSeconds` 5, `MaxWaveSeconds` 60 in every world. Since D13, `MaxWaveSeconds` only stops spawning: the wave still ends when every enemy is dead, and `BreakSeconds` is the AUTO WAVE countdown.
- **Closer spawns:** enemies appear at a glowing **rift** where their route first comes within `GameConfig.Hunt.SpawnDistance` (240) of the centre (`EnemyService` trimPath, `Services.SpawnRifts` in `workspace.SpawnRifts`, colours of the gate's portal, burst on each spawn; tuning `Hunt.Rift`). The gates at the map edge stay as scenery.
- **No traps** (user request 2026-12-14, "remove traps from the game"): the 9 mines (Kind "Mine"), the Chain Reaction augment, `Placement.TrapKinds`, the Traps bag tab, `TrapsPlaced` and the mine code in `TurretService` / `ItemModels` are gone. Items were then 81 turrets + 63 structures = 144 (151 since "Expansion 3", see Built so far). The "Mine" explosion FX stays: world `Impacts` (eruptions, meteors) use it.
- **Monsters keep their own space** (user request 2026-12-14): `EnemyService` separate() pushes overlapping enemies apart every step (spatial grid, ground and flyers apart; `GameConfig.Horde.Separation`: radius = size × RadiusMult + Padding, Strength, MaxPushSpeed). Smaller enemies give way to bigger ones, and bosses are never pushed by non-bosses (a boss stood pinned at its rift by the crowd until 2026-12-15). A 60-enemy pack keeps ~4 studs between neighbours. Because of that push a monster can't always stand on its next waypoint (several bosses sharing one, or small monsters next to a boss), so a waypoint counts as reached within the monster's spacing radius, or once it has been pushed past it (closer to the next point than the waypoint is). Before this, a mixed group with bosses stalled at its rift for good.
- **Full bag:** rolling never stops; `RollService:DiscardOverflow` **deletes** the weakest item (rarity × mutation; the new one if it is the weakest) with a throttled toast (RollResult `Discarded`). **Nothing is sold and no Coins are paid** (user decision 2026-12-15, "not sell when ur inventory is full and it should be deleted"; a gold "turns into Coins" version built earlier that day misread the request and was taken out; review `docs/design-review/auto-sell/`). `RevealController` discardFx:
  - **The new roll is deleted:** it shows for `RollPresentation.Slot.DiscardDelay` (0.55 s × reveal speed). Then a grey puff swells over the gem while the item shrinks away, and "BAG FULL · DELETED" rises in grey, with a soft poof.
  - **An older bag item is deleted:** the new one stays, and "<name> deleted (bag full)" rises under it.
  - Selling stays a choice: the TURRETS / STRUCTURES panels (select and Sell, SELL UNUSED).
- **Rarity everywhere:** tags over every placed turret (tier + DPS) and structure (`TurretTagController`), tier names on bag cards, build tray cards, the build bar, Index tiles, the roll slot (tier line under the name) and the turret card.
  - **Tags don't pile up** (2026-12-15, review `docs/design-review/request-check/`): every frame the tags are ranked (damaged first, then rarer, then turrets before structures, then nearer). One that overlaps a shown tag on screen by more than `Declutter.Hide` fades out until the overlap drops under `Declutter.Show` (`UI.TurretTag.Declutter`). A tag's box is as wide as its widest text line. A platform or room carrying turrets hides its own tag while it is undamaged; when it is hit, its tag rises to its turrets' tag height and wins the spot. (A CanvasGroup doesn't draw inside an AlwaysOnTop billboard, so the tags can't use AlwaysOnTop.)
- **Attack slots:** at most `GameConfig.Horde.MaxAttackersPerPlayer` (5) enemies can hit one player within `AttackerWindow` (1.6 s); bosses always hit (`CombatService` takeSlot). Without it a horde killed an idle player in ~15 s.
- **Ways between rooms:** rooms that touch get a way through (`PlacementService` refreshPassages, `GameConfig.Placement.Passages`): side-by-side rooms on the same floor get a doorway through both shared walls (lined up with a front door when one faces the other); a room stacked on a room gets a hatch through the roof and floor and a ladder (invisible TrussPart to climb, wooden rails and rungs). The original wall/roof/floor part is hidden (`PassT`/`PassC`) and rebuilt with gaps in the room's `Passages` folder; it comes back when the neighbour goes.

### D12. Coins vs Cash (user request 2026-12-14, review `docs/design-review/coins-cash/`)
**Superseded by D17 (one currency).** The RUN SHOP groups, where it opens and the tile badge below still hold; the Coins/Cash split does not.

**Old rule: does it last after the run? Cash. Only this run? Coins.**
- **Coins (gold) = run money.**
  - Earned from every kill, wave clears and selling items (manual and auto-sell).
  - Spent in the **RUN SHOP** (`Data.RunUpgrades`, `RunUpgradeService`, client `RunShopPanel`).
  - Gone when the run ends; solo checkpoints keep the Coins and the Run Shop levels (`RunUpgradeService:Serialize/Restore`).
- **Cash (green $) = account money.**
  - Kills pay by monster (D6).
  - Bosses pay a bounty: `GameConfig.Cash.BossBounty` (3) × their kill Cash, with a "Boss bounty!" toast.
  - Clearing a world pays `Cash.ClearBonusFrac` (0.5) × the run's kill Cash.
  - Also from daily rewards and the Lucky Spin.
  - Spent on Dice and the upgrade tree. Only Rebirth resets it.
- **RUN SHOP groups (levels shared by the run, co-op from the shared pile at the terminal):**

  | Group | Upgrades |
  |---|---|
  | Turrets | Hot Ammo (+10% damage), Rapid Fire (+6% fire rate), Long Barrels (+5% range) |
  | Defense | Vitality (+20% max health), Field Repair (instant: fixes all placed things; cost grows with the wave; refused if nothing is damaged) |
  | Build | Extra Turret (+1 turret cap, max 2), Extra Wall (+1 structure cap, max 3) (`LuckService:PlaceLimits` adds them) |
  | Fortune | Fortune Boost (+10% Luck), Coin Magnet (+10% Coins) |

  First levels cost 200–350, so the 300 starting Coins buy one at once.
- **Where to open it:**
  - A gold **Run Shop** tile tops the left rail during a run. It replaces the Rebirth tile (tiles with `Show` in `ProgressMenuController`) and has a red badge while something is affordable.
  - Tapping the Coin chip on the roll bar opens it too.
  - In co-op, the BASE SHOP button at the terminal opens the same menu (`BaseShopController`).
- **Teaching:**
  - Coin chip and Cash tooltips explain both currencies.
  - The first run of a session shows a toast: "Coins are for this run: spend them in the RUN SHOP. Cash is kept for Dice and Upgrades."
  - Two loading tips say the same.
- **Overlap with the upgrade tree:** the tree also has Damage and Health branches. Those are small and permanent (Cash); the Run Shop ones are big and only last the run (Coins). The tree's Start Coins is the bridge from Cash to Coins.

### D13. Waves wait for you (user request 2026-12-14)
- **A wave ends only when every enemy is dead.** There is no time-out. If the enemy count doesn't change for `GameConfig.Run.StuckSeconds` (90), `EnemyService:ClearStragglers()` removes the stuck non-boss enemies without rewards.
- **The next wave waits for approval.** A green **START WAVE N** button sits under the wave card during the break (`HUDController` WaveCtl; `RunRequest("NextWave")`). In co-op the wave starts when every living player has pressed it or has AUTO WAVE on: the button shows "READY r/n" after you press.
- **AUTO WAVE** check box beside it (profile `Settings.AutoWaveOn`, player attribute `AutoWaveOn`, default `Run.AutoWaveDefault` false, saved via `SettingsRequest`). When everyone is on auto, the button counts down "WAVE N IN Xs" over the world's `BreakSeconds`, and pressing it starts the wave at once.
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

  "And so on" was read as doubling the worlds each step. When a step becomes met, a "Rebirth unlocked!" toast shows and the Rebirth tile gets a red dot (snapshot `RebirthCan`, player attribute `RebirthReady`). The Rebirth menu shows the requirement in gold and a progress bar (e.g. "Wave 0/50").

### D15. HUD and roll slot placement (user requests 2026-12-14)
- **Wave card top-left:** the wave card and the START WAVE / AUTO WAVE row sit just right of the Roblox menu buttons (`GuiService.TopbarInset.Min.X` + gap, `HUDController` layout), not under them.
- **Roll slot at the very top centre** (`RollPresentation.Slot` TopY, HudAnchors TopPills, MaxTopFrac 0.26), so it covers less of the middle of the screen. It moves right when it would touch the wave card (`AvoidLeft`). On phones, toasts drop below the slot when they would overlap it (`UI.Toasts` SlotHalfWidth / SlotGap / SlotMemory). While a menu is open they also drop below any visible close button (a button named `Close`) they would cover, and they hide while the boss name card is up (player attribute `BossCardUp`, set by `BannerController`).
- **No name over your head in solo runs:** `ProgressService` hides the `TitleTag` while RunState Mode is "Run" with 1 player in it.

### D16. TURRETS and STRUCTURES buttons (user request 2026-12-14, review `docs/design-review/turrets-structures/`)
- "Instead of bag, just have turrets, and instead of build just have structures": the roll bar's BAG button is now **TURRETS** (orange) and BUILD is **STRUCTURES** (blue), each with a count badge of that kind in the bag.
- Each opens the item panel for its kind only (`InventoryController.Toggle(kind)`; tap again or X to close). The panel has no tab row and a header per kind. The bag's capacity is shared ("Bag 7/30 · Rerolls 0" in the header).
- **Selling** (bottom bar): tap cards to select them, then "Sell N (+X)". Beside it, **SELL UNUSED** (user request 2026-12-15, "have an option to sell unused turrets and structures"; replaced "Sell Common"):
  - **What it sells:** every bag item of the panel's kind outside your best N of that kind, N = your placement cap (`TurretLimit` / `StructureLimit`).
  - **Ranking:** placed ones count and are never sold. Turrets rank by DPS with mutation, trait and splash (as the turret hotbar does), structures by rarity, then health.
  - **Confirm:** the first tap outlines the cards it would sell in red and turns the button gold ("Confirm: +X Coins"). A second tap within 4 s sells them.
  - **Nothing to sell:** the button reads "None unused", dimmed.
- The icon pack has no turret or structure picture, so both buttons and both headers show a live 3D model of a real item (`UIKit.modelIcon`: Pebble Shooter and Stone Keep, picked for contrast on their colours; `RollPresentation.Bar` TurretsModel / StructuresModel / ModelIcon). The model sways slowly and spins once on a press. The buttons are 80 px wide (`Bar.ButtonWidth`) so "STRUCTURES" reads on phones.
- The B key / gamepad DPad up still open the quick build tray. EQUIP BEST reads "Turrets 0/3 · Structures 0/3".
- The turret hotbar hides while a menu is open (it rides on the roll bar, which slides away).
- **Item pictures** (user request 2026-12-14, "the items when u click into building or turret should show an image of that item"; review `docs/design-review/bag-images/`):
  - **Stage:** every card in the two panels shows the item's 3D model on a stage in its tier colour (darker towards the bottom, soft light behind). Divine has a gold stage and Infinite a dark rainbow one (`Bag.StageTint`).
  - **Card:** the mutation chip sits top-left and the trait chip bottom-left on the stage, with the Trait reroll button bottom-right; the sell value is a coin chip top-right. Cards are 150 × 176 px.
  - **Under the stage** (user request 2026-12-15, "show the dps and rarity of the turret", review `docs/design-review/bag-stats/`):
    - The name.
    - The tier in its colours (`RarityText`), then "· Role" for turrets, "· Wall" / "Room" / ... for structures, or "· Lantern +N%".
    - Bottom-left, beside PLACE: a small DPS caption (structures: HEALTH) over a big number. The number counts the item's mutation and trait (`ItemStats.Compute`) and shrinks only if a very long one doesn't fit (`Bag.Stat`).
  - **Framing:** each model is fitted by its outline as the camera sees it (`Fit`, `DepthMargin`).
  - **Reuse:** one model per item and mutation is built and cloned (`KeepModels`). Unchanged cards are kept when the bag updates, so Auto Roll only adds the new card.
  - **Tuning:** `Data.UI.Bag`.

### D17. One currency: Coins (user decision 2026-12-15, review `docs/design-review/coins-merge/`)
- "upgrades should be coins. not cash. theres not reliable source of cash", then "i dont even understand what coins and cash are used for that are different", and the user picked "Dice move to Coins too".
- **Coins are the only money.** They live in the profile (`d.Coins`, `TotalCoinsEarned`) and are kept after every run. Only Rebirth resets them. A new profile starts with 300; runs no longer hand out starting Coins.
- **One place for the balance:** `Services.Wallet` (`Get`, `Add`, `Spend`, `Set`, `Sync`, `Migrate`) mirrors it to the player attribute `Coins`. `Migrate` moves an old save's `Cash` (and `TotalCashEarned`) into Coins once, on load.
- **Spent on:** Dice (Dice Shop and lobby pedestals), the Upgrade tree, the Run Shop, and rolls if `RollCost` is ever above 0.
- **Earned from:**

  | Source | Amount |
  |---|---|
  | Every kill (every player in the run gets it) | `CoinReward` × `Coins.KillGrowthPerWave` (1.04)^(wave−1) × `Coins.WorldMultiplier` (4)^(world−1) × horde `RewardMult` × the Coin multiplier |
  | Boss kill | the same × `Coins.BossBounty` (3), "Boss bounty!" toast |
  | Wave clear | `Coins.WaveClearBonus` (30) × 1.045^(wave−1) × world scale × Coin multiplier × Wave Bonus |
  | World clear | `Coins.ClearBonusFrac` (0.5) × the run's kill Coins |
  | Selling items, daily rewards, quests, Lucky Spin | as before, paid in Coins |

- **Coin multiplier** (`LuckService:CoinMultiplier`): upgrade branch "Coins" (save id `Money`) × rebirths (`Rebirth.CoinsPerRebirth` 0.5 each) × Rebirth Stat "Coins" (save id `Cash`) × the 2x Coins pass (id `DoubleCash`) × Coin Potion (id `Cash2x`, field `CoinMult`), plus augments and the Run Shop's Coin Magnet. **Wave Bonus** (`LuckService:WaveBonusMult`): the upgrade branch and Rebirth Stat that used to give starting Coins (save id `StartingCoins`) now raise wave-clear Coins by a percentage.
- **Run Shop prices** × `Coins.WorldMultiplier`^(world−1) (`RunUpgrades.CostFor(id, level, wave, worldOrder)`), so Coins from later worlds don't make the Run Shop trivial.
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
- **The two cutscenes** are specified beat by beat in `docs/design-review/roll-cutscene/BRIEF.md`, to be built in Studio. Until then the old cutscene plays from 1 in 1K.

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
- **Look** (`ItemModels` buildFortress): every room is a `buildRoom` room in its own Folder `Cell_<n>`, doors facing out (inner rooms open into the front ones). In grids 3+ wide or deep the corner rooms are towers (`TowerHeight` 1.35 × taller) and a room boxed in on every side is the keep (`KeepHeight` 1.6 ×). Only the keep and towers (else the last room) carry banners, sparkles and halos, and one room carries the light.
- **Health per room:** the structure's health is split over its rooms (the keep takes `InnerWeight` 2 shares); `obj.Health` is the sum of the standing ones, so health bars, tags, Field Repair and checkpoints work as before (`CellFracs` in bag entries and checkpoints keep each room's health).
  - An enemy damages the standing room nearest to it; hazards with no position (eruptions, lava, sinking, falls) spread over all of them. A hit bigger than a room's health doesn't carry on into the next room.
  - Enemies attacking a fortress walk to its nearest standing room (`PlacementService` closest), so they walk through the rubble of a fallen room to the next one.
  - Regeneration heals standing rooms only; Field Repair raises fallen rooms again.
- **A room falls** (`PlacementService:CollapseCell`): the model's `CellFell` attribute ("index|server time") makes clients crumble it (`FortressFxController`: copies of its blocks tip away from the room's centre, fall and sink as they fade, dust, a crash, for your own a thump and a shake; tuning `Fortress.Collapse`). After `HideDelay` (0.3 s) the server puts the room's parts away (kept on the cell for a repair) and leaves a mound of rubble on its floor slab (`Rubble_<n>`). A toast says "A room of your X fell! n of m left" (at most every 4 s). Turrets on that room drop onto the nearest standing room's roof (`DropTurret`; fallen rooms' roof slots carry `Down` and refuse turrets). The last room falling topples the structure ("was toppled! It is gone for good").
- **Rules:** fortresses can't be stacked on and aren't stacked themselves (rooms of different heights); they get no wall slots (one roof slot per room); they shelter like rooms (`ShelterService`); `refreshPassages` leaves them alone.
- **Lanterns** grow with rarity too: `Placement.LanternScale` (1 → 1.85), the model built at `item.BaseFootprint` and scaled (`ItemModels.Build`).
- DEBUG **Hit structure 30%** (`HitStructure` frac) hits your nearest structure from where you stand. `SetWave` n jumps straight to wave n (for balance tests).

## Map rules (all worlds)

- **Size:** every world map is **3x the original Phase 2 map in width and length** (9x area): Phase 2 was 400 x 400 studs, so maps are **1200 x 1200 studs**, centered on the origin. Sizes live in `Worlds.MapRules` and each world's `Map.Width` / `Map.Length`.
- **Terrain:** smooth Terrain with varied height (hills, peaks, valleys, dips) and impassable mountains (or the world's equivalent) at the edges, generated by `ServerStorage.MapTools.TerrainGenerator` from the world's `Map` settings. No tall spire in the middle (there is no Core since D7).
- **Buildable flat area** around the map centre: terrain top exactly at Y = 0 within `Map.CoreFlatRadius` (110 studs), blending into hills by `Map.CoreBlendRadius`. Decor keeps collidable objects out of this area.
- **Placement on slopes:** anything players place (Phase 4) sits level: it is aligned upright and raised onto a foundation that fills the gap down to the terrain, never tilted with the slope.
- **Spawns at the edges:** (since D11 enemies appear at rifts `Hunt.SpawnDistance` 240 out along these routes) `Map.SpawnDistance` (480) from the map centre at `Map.SpawnAngles`, each on a flat pad with a gate. Enemy routes use pathfinding split into ~160-stud legs (optional manual nodes in `<spawn>.Route`); the route from every spawn must be tested to reach the map centre after any map change.
- **Plaza per world** at the map centre (`MapTools.ArenaPlaza`, stored in `WorldMaps.<Id>.Plaza`, see Built so far): flat and low (tops under 0.7 studs), because placing raycasts only terrain. `workspace.Map.Plaza` must stay a Folder: enemies and the cameras use the origin as the map centre when it isn't a Model or BasePart.
- **Co-op base shop** near the map centre, co-op runs only, styled per world (see D5).
- **Performance:** `Workspace.StreamingEnabled` on (min radius 128, target 640); gates/enemies are Atomic, decor is grouped in Models by region. Aim for smooth mobile play.
- **Pacing knobs (data):** `Waves.EnemySpeedMult`, `Waves.MaxWaveSeconds`, `Waves.BreakSeconds`, `GameConfig.Run.FirstWaveDelay`, `GameConfig.Player.WalkSpeed` / `SprintSpeed`.

### Where these land in the build phases
- Phase 1: data modules also include `RollMultipliers` and `RunUpgrades`; world data includes co-op Luck presets.
- Phase 3: D1 roll algorithm, D2 multiplier chain, D3 free Auto Roll.
- Phase 4: D4 placement rules (now caps by rebirth, see D4).
- Phase 8: D5 shared Coins pile and base terminal.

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

## Built so far (in Studio)

- `ReplicatedStorage.Shared.Util`: `NumberFormat` (Short / Commas / Odds / Multiplier; K…Sp, Oc/No/De, then scientific), `ItemCatalog` (merges item modules, adds Rarity from Chance, `PoolForWorld(n)` rarest first).
- `ReplicatedStorage.Shared.Data`: `Rarities`, `GameConfig` (difficulty 0.75, roll cost, selling, Cash payout, reveal thresholds, run/rebirth/spin numbers), `Turrets`, `Structures`, `Weapons` (10 each, one World=1 exclusive each), `Mutations`, `Traits` (15), `Dice` (25, Wooden 1x → Infinity 1e18), `UpgradeTree`, `Augments` (16), `RollMultipliers`, `RunUpgrades`, `Enemies` (Grasslands roster + 3 bosses), `Worlds` (8; only Grasslands enabled).
- `ServerScriptService.Main` (bootstraps services in order), `Services.DataService` (session-locked profiles, key `User_<UserId>`, retries, 60 s autosave, BindToClose), `Services.ProfileTemplate`.
- Phase 2 (reworked to the Map rules): `Workspace.Map` = smooth Terrain (generated by `ServerStorage.MapTools.TerrainGenerator` from `Worlds.<world>.Map`; 1200 x 1200, flat Y=0 within 110 studs of the centre; old map was 400 x 400 with a ~413 x 409 ground part), Plaza, `EnemySpawns` Spawn1–4 at 480 studs on flat pads with Gates, PlayerSpawn, `CoopShopSpot`, Decor (28 `Cell_x_z` models, ~3.9K parts), Boundary walls at ±602. `ServerStorage.CoopShops.Grasslands` = co-op base shop model. `Workspace.Enemies` holds live enemies. Shared `Util.WaveMath`. Services: `EnemyModels`, `EnemyService` (routes split into ≤160-stud pathfinding legs with sideways nudges, snapped to the ground; flyers follow the contour; `InvalidatePaths()` for Phase 4; since D7 enemies hunt players), `DayNightService`, `MovementService` (WalkSpeed/sprint from `GameConfig.Player`), `RunManager` (Idle → Intermission ↔ Wave → GameOver/Cleared; spawns the co-op shop only with 2+ players; Studio debug commands). Sprint: Input Action System `ReplicatedStorage.Inputs.PlayContext.Sprint` (Shift / L3 / touch RUN button) + `SprintController`.
- Phase 3: `Util.RollMath` (staged `Chance()` exact below 1e-16, D1 `RollItem`, D2 `RollMultiplier`, mutation, weighted trait). Services: `LuckService` (Total Luck = die × upgrade Luck × rebirth × Index × potion × run bonus; co-op uses `Worlds.<w>.CoopPreset`; reveal seconds, slots, starting Coins), `RunPlayerService` (per-run Coins, inventory, chain; kill rewards and wave-clear bonus), `RollService` (roll/sell/settings remotes, D3 free Auto Roll loop: rolls for players with `AutoRollOn` every `RevealSeconds` + `GameConfig.AutoRoll.GapSeconds`, saved in `Settings.AutoRollOn` via `SettingsRequest`, Index + TotalRolls recorded, BigPull announce to the server ≥1M and via MessagingService ≥1B). Player attributes: Coins, Luck, LuckChain, RollCost, InventoryCount/Max, AutoRollOn, RevealSeconds, SkipRevealBelow. UI: `RollUI`, `RevealUI`, `InventoryUI`, `OddsUI`, `NotifyUI` built at runtime by `RollController`, `RevealController`, `InventoryController`, `OddsController`, `NotifyController` (shared styling in `UIKit`). Debug panel adds "+1K coins" and "Luck x1M" (toggle).
- Phase 4: shared `Util.ItemStats` (mutation x Damage/Health/Regen, trait modifiers), `Util.ItemModels` (procedural turret/structure models; `Hitbox` PrimaryPart; turret `Head` + `Muzzle`; room/platform slot attachments `Slot_Roof_n` / `Slot_Wall_n`), `Util.PlacementRules` (level placement on the highest ground + foundation, bounds/gate/steepness/overlap checks, slot mounting, room snapping; used by server and client preview). `GameConfig.Placement` holds the tuning. Services: `PlacementService` (PlaceRequest/PickupRequest, D4 placement caps (any number of the same turret), placed items leave the inventory and return on pickup, destroyed ones are lost, regen, enemy target provider: enemies attack ground structures in their way or within a wall's AttractRadius), `TurretService` (First/Closest/Strongest targeting, splash, slow, lightning chains, mines; shots drawn on clients via `TurretFx`). Placed models live in `workspace.Placed` with attributes PlacedId, Owner, ItemId, Category, Kind, Health, MaxHealth. Kills credit the item's owner with its Lucky/Prosperous Coin bonus. Client: `BuildController` (+ `BuildGhost`, `BuildUI`; ghost preview, slot snapping, room snapping, ROTATE/PLACE/CANCEL buttons, keys R / Q / click via `ReplicatedStorage.Inputs.BuildContext`), `SelectController` (tap your own placed thing → Pick up), `FxController` (shot visuals), `PlacedHealthController` (health bars). Studio debug commands added: `GiveItem <id>`, `SpawnAt <SpawnName>` (5 ground enemies at a gate).
- Phase 5: `ItemModels.BuildWeaponTool` (weapon Tools). Services: `WeaponService` (EquipRequest/UnequipRequest/AttackRequest; up to `GameConfig.Weapons.MaxEquipped` weapons in the hotbar, kept through respawns; the server checks cooldown, range and held tool; melee hits in an arc (Cleave = all, else nearest) with Knockback, ranged hits the first enemy along the aim ray (+Splash)), `CombatService` (player max health grows with the wave like enemy damage, out-of-combat regen, respawn time, enemies within `Combat.AggroRadius` attack players and give up past `LeashRadius`). EnemyService supports several target providers (`AddTargetProvider`): structures first, then players. Client: `WeaponController` (attack on Tool activation, mouse aim or auto-aim on touch/gamepad), EQUIP/UNEQUIP in the bag, "Slash" FX, respawn countdown.
- Phase 6: `Data.IndexRewards` (Index sections → permanent Luck, multiplicative, solo only). `ProgressionService`: Cash payouts for waves since the last payout at every checkpoint and at run end (`floor(PerWave × waves × WorldMultiplier^(world−1) × CashMultiplier)`; `LuckService:CashMultiplier` = Money upgrade × rebirths × 2x Cash pass, co-op uses the preset Money level), Dice Shop / upgrade purchases (`ShopRequest` RemoteFunction: BuyDie, EquipDie, BuyUpgrade), Index reward claims (`data.IndexLuckMult`), world clear → next world unlocked for everyone in the run, solo checkpoints every 25 waves (`data.Checkpoints["<world order>"]` = wave, Coins, inventory, placed things via `PlacementService:Serialize/Restore`, weapons via `WeaponService:Serialize/Restore`). Profile snapshot to clients via `ProfileUpdate` (request with `ProfileRequest`). `RunRequest("StartSolo"/"Restart", {World, Continue})` picks an unlocked world and can continue from the checkpoint. Client: Cash readout, DICE / UPGRADES / INDEX panels, world picker and CONTINUE buttons on the start and game-over screens.
- Phase 7: `AugmentService` (after every boss wave the run pauses — RunState `AugmentPick` — and each player picks 1 of `GameConfig.AugmentChoices`; random pick after `AugmentPickSeconds`; query helpers Mult/ParamMult/Sum/Has/AnySum/AnyHas used by RunPlayerService (Luck, roll cost, Coins, free rolls), RollService (sell value, mutation chance), TurretService (damage, fire rate, range synergy, boss damage, mine chains), PlacementService (structure regen), CombatService (Iron Skin player damage reduction, D7), WeaponService/CombatService (Hero's Might), RunManager (Second Wind revive of all players, D7); saved in checkpoints). `MetaService` (`MetaRequest` RemoteFunction: daily Lucky Spin from `GameConfig.LuckySpin.Prizes`, `UsePotion` (Luck2x for `GameConfig.Potions` seconds, online time only), `RerollTrait` on a bag item). Mutations (stat multiplier + particle look) and traits (stat modifiers) were already applied since Phases 3–4 via `ItemStats`. Client: augment picker cards + owned-augment pill, SPIN wheel panel, potion button with timer, Trait Reroll button on bag cards, FREE rolls on the ROLL button.
- Phase 8: `workspace.Lobby` (floating island at (0, 60, 1700), Persistent; `LobbySpawn`; the party pads were removed by D10, kept in `ServerStorage.LobbyPadsBackup`). `PartyService`: RunState `Mode` = "Lobby" (public servers and Studio) or "Run" (reserved servers). Since D10: `PartyRequest` "Solo" {World, Continue} starts a solo run at once; parties ("Create" {World, MaxSize 2–4}, "Join" id, "Leave", leader "SetSize"/"SetWorld"/"Start"/"Cancel") are replicated as `ReplicatedStorage.Parties.<id>` attributes (Leader, Members, MaxSize, World, AllowedMaxWorld = highest world every member unlocked, StartAt), player attribute `PartyId`; START → countdown → `TeleportService:ReserveServer` + `TeleportAsync` with TeleportData {World, Party, Continue}; run servers wait for the party (or `ArrivalTimeout`) then start. In Studio the run starts in place (Mode "Run"), and `RunRequest("ReturnToLobby")` brings everyone back (`RunManager:StopToIdle`); outside Studio it teleports back to a lobby server. Spawns switch between LobbySpawn and `Map.PlayerSpawn`. `CoopService` (co-op = 2+ players: manual rolls and run upgrades only within `GameConfig.Coop.TerminalRange` of the base shop `Terminal`). `RunPlayerService` shared Coins pile in co-op (RunState `SharedCoins`, everyone's Coins mirror it). `RunUpgradeService` (`RunUpgradeRequest`; levels in RunState `RunUpgrade_<Id>`; RunLuck, CoreHealth ("Vitality": player max health via `CombatService:RefreshMaxHealth`, D7), TurretDamage, CoinGain, RollDiscount; since D12 the RUN SHOP list). Difficulty scaling (1 + 0.75 × extra players, enemy health) and co-op presets were in place since Phases 2–3. The pre-lobby auto start is off (`GameConfig.Run.AutoStartOutsideStudio = false`). Client: `PlayMenuController` (lobby PLAY button + PLAY menu, D10; replaced the pad panel `PartyController`), `BaseShopController` (co-op shop billboard + panel, solo UPGRADES button; since D12 both open the RUN SHOP menu), LOBBY button on the game-over screen.
- Multi-world maps: `MapService` swaps the world-specific parts of `workspace.Map` at run start from `ServerStorage.WorldMaps.<WorldId>` (Terrain as a TerrainRegion pasted at voxel (-152,-16,-152), Decor, EnemySpawns, Gates, Lighting config, and since the arena plaza pass the Plaza); PlayerSpawn, CoopShopSpot and Boundary are shared (the Core was removed, D7). Edit-time tool `ServerStorage.MapTools.WorldMapCapture` (Capture / Restore). The Edit-mode map is Grasslands (`workspace.Map` attribute World).
- World data for worlds 2–8 is filled in (enemies, bosses, waves, map settings, Mechanics, co-op presets, 3 exclusive items each); each world is switched on (`Enabled = true`) when its phase is done.
- Phase 9 (Desert): `WorldMaps.Desert` (dunes, cacti, mesas, ruins, oases, 12 shade canopies with `Shade = true`), `CoopShops.Desert`. `ShelterService` (inside a placed Room, or under a part with attribute Shade). `WeatherService` runs `Services.Mechanics.<Name>` modules from the world's Mechanics (Start/Stop/Tick/TurretRangeMult; `:Cycle()` random storms set RunState Weather/WeatherUntil/WeatherFog; player attribute Sheltered; environment damage blocks regen via EnvHurtAt). Mechanics: `Sandstorm` (turret range x0.6 during storms), `Heat` (player attribute HeatExposed, damage in the sun). Client `WeatherController` (fog + particles, hazard pill) and weather banners. DEBUG > **Unlock worlds**.
- Phase 10 (Snow): `WorldMaps.Snow` (tall peaks, pines, frozen ponds, cabins, 7 log lean-to shelters with `Shade = true`; replaced by the Snow arena pass below), `CoopShops.Snow`. Mechanics `Blizzard` (storm cycle) and `Frost` (player attribute Frost 0–1 builds outside, faster in blizzards, thaws in shelter; SpeedMult slow at SlowAt, damage at DamageAt). `SprintController` multiplies WalkSpeed by the player attribute SpeedMult. All later world mechanics are written too (Services.Mechanics: PoisonFog, Sinking, Impacts helper, Eruption, LavaRivers, Tides, Darkness, LowGravity, WindGusts, Meteors); ghosts with the "Phase" ability ignore structures; Lantern structures get a lamp + light.
- Phase 11 (Swamp): `WorldMaps.Swamp` (flat bog, 26 ponds + channels off-route, cypress/mangroves, mushrooms, stilt huts, 8 shelters with `Shade = true`; replaced by the Swamp arena pass below), `CoopShops.Swamp`. Mechanics `PoisonFog` (fog banks hurt players outside shelter, attribute Poisoned) and `Sinking` (ground structures sink up to MaxSink and lose health; platforms and anything mounted are safe). `TerrainGenerator.Generate` now fills the whole map (the last chunk row is cut to fit; `FillArea` patched the +X/+Z edge strips of the stored Grasslands/Desert/Snow maps).
- Phase 12 (Volcano): `WorldMaps.Volcano` (rugged basalt, caldera on the east edge, decorative lava only on the outer slopes, 8 rock shelters with `Shade = true`), `CoopShops.Volcano`. Mechanics `Eruption` (lava rocks via the `Impacts` helper: warning ring, falling rock, damage to placed things and players in Radius; about half aimed at placed things) and `LavaRivers` (Neon strips in `workspace.Hazards`, 180–380 studs out, moved every wave; burn players and placed things standing on them). Stored Snow gates were re-placed at the standard offset (spawn CFrame * (0, 11.5, 6)). Map builders must require fresh clones of MapTools modules (cached requires are stale).
- Phase 13 (Ocean Islands): `WorldMaps.OceanIslands` (hand-written voxels, not reproducible by the generator: main island flat at Y 0, raised land at Y 4–30, low beaches at Y −10…−3 that flood, sea filled with terrain Water to Y −12, spawn islands joined by causeways with manual `Route` nodes, lighthouse, shipwreck, 6 thatch shelters), `CoopShops.OceanIslands`. Mechanic `Tides` (sea plane `Hazards.TideWater` at LowY; every RiseEveryWaves waves a warning, then high tide for HighSeconds destroys placed things whose base is below HighY; platforms and things mounted on them are safe).
- Phase 14 (Haunted Forest): `WorldMaps.HauntedForest` (always night: `Mechanics.ClockTime = 0`; dead trees, graveyard, ruined chapel, glowing mushrooms, wisps, 29 lights, 8 shelters), `CoopShops.HauntedForest`. Mechanic `Darkness` (turrets see TurretRangeMult of their range unless a Lantern structure is within its LightRadius); ghost enemies with the "Phase" ability walk through structures.
- Phase 15 (Sky Realm): `WorldMaps.SkyRealm` (hand-written floating islands: Core island r≈215, spawn and route islands joined by 50-stud bridges with manual `Route` nodes, open sky gaps, cloud layer at Y −120, edge spires, marble railings, temples, 8 shelters), `CoopShops.SkyRealm`. Mechanics `LowGravity` (workspace.Gravity 80 during the run), `WindGusts` (Announce "Weather" Wind with Dir/Force/Duration; each client pushes its own character with a VectorForce), `Meteors` (Impacts helper strikes). Players who fall into a gap die and respawn.
- Phase 16: item pool expanded to 155 items (52 turrets, 50 structures, 53 weapons) across all 10 tiers, 2 world exclusives per category per world. Room slot counts are capped at Roof 4 / Wall 6 (what `ItemModels` builds).
- Phase 17: `Data.Audio` (all asset ids: Sfx with Volume/Gap, weather Ambience, Music per world + Lobby + Boss), `AudioController` (Audio API: AudioPlayer → Wire → faders → AudioDeviceOutput for 2D, AudioEmitter for 3D; `SoundService.DefaultListenerLocation = Camera` is set in Studio because clients can't write it; music by Mode/World/Boss with crossfade; SFX hooked to rolls, reveals, coins, placement, TurretFx, Announce, augments, spin, UI clicks; MUSIC/SFX toggles bottom-right), `PolishFxController` (enemy bob, death puffs, "+N" coin pops, placement dust), muzzle flash + recoil in `FxController`, `UIKit.pressFx` on buttons.
- Phase 18: `Data.Monetization` (**placeholder ids = 0**; game passes DoubleCash, QuickRoll, ExtraSlots; products LuckPotion(3), TraitRerolls5/20, Revive; the Auto Roll pass and AutoRoll10 product were removed when Auto Roll became free, old `OwnedPasses.AutoRoll` / `data.AutoRollSeconds` fields are ignored). `MonetizationService`: idempotent `ProcessReceipt` (receipt ids in `data.ProcessedReceipts`, saved before granting), pass ownership in `data.OwnedPasses` (checked with `UserOwnsGamePassAsync` on load and on `PromptGamePassPurchaseFinished`), `MonetizationRequest` ("TestGrant" Studio-only for Id 0 items). Effects: 2x Cash in `LuckService:CashMultiplier`, Quick Roll halves reveal time (stacks with Roll Speed), +20 slots, Revive: banked revives (`data.Revives`) revive everyone once per run when all players are down (D7); otherwise RunState `ReviveOfferUntil` gives `Monetization.ReviveOfferSeconds` to buy one. Client: `ShopPanel` (SHOP menu, Passes/Items tabs, BUY / OWNED / TEST), `MonetizationController` (free AUTO pause/resume toggle by the roll bar via `SettingsRequest("AutoRollOn")`, revive overlay), "REVIVED by X" banner.
- Phase 19: `ShopRequest("Rebirth")` in ProgressionService: needs `HighestClearedWorld >= GameConfig.Rebirth.RequiredWorldCleared` and no run in progress; resets Cash, dice (Wooden) and upgrades, keeps worlds, Index and checkpoints; each rebirth +50% Luck and +50% Cash (already in LuckService). Client `RebirthPanel` (REBIRTH menu, tap twice to confirm). DEBUG > Unlock worlds also marks every world cleared and adds 100K Cash (Studio only) for testing.
- Quality pass 1 (lighting): `Services.LightingService` applies `Worlds.<w>.Lighting` (Lighting props + Atmosphere, Sky, Bloom, ColorCorrection, SunRays, DepthOfField; `Night` overrides) at run start, in the lobby and in Edit; worlds without a Lighting table reset the effects and use the stored `WorldMaps.<Id>.Lighting` config. `DayNightService` tweens day ↔ night via `LightingService:TweenNight`. Grasslands sky: Creator Store "Cartoon Skybox" (model 9352074733).
- Quality pass 2 (models, built; visual review pending): `ItemModels` rewritten (turret archetypes per Projectile with a static base, `Head` (PrimaryPart `YawPivot`) and `Head.Barrel` (PrimaryPart `PitchPivot`, `Muzzle` on the head PrimaryPart); 11 material styles from Id/Name keywords or `item.Style`; tier decoration from trim up to particles/halo; rooms, platforms, walls, barricades, mines, lanterns and ~22 weapon types). `TurretService` sets model attributes `AimAt`/`AimTime` instead of moving heads; client `TurretAimController` eases yaw/pitch, recoils on shots, idle-scans. `EnemyModels` rewritten with archetypes per `Enemies.<e>.Look` (Grasslands roster and bosses unique), Motor6D joints tagged for client `EnemyAnimController` (walk/hop/fly/float/slither, within 150 studs). New Core (Gem kept), sandstone plaza, Grasslands decor (6 tree kinds, rocks, bushes, flowers, fences, windmills; tools `MapTools.GrasslandsProps` / `GrasslandsDecor`), stone-arch gates, wooden `CoopShops.Grasslands` stall. Preview gallery parked in `ServerStorage.ModelPreview` for review (delete after).
- Quality pass 3 (build mode): BUILD button on the roll bar + B / DPad up (`PlayContext.ToggleBuild`) open a build tray (3D icons, counts, rarity colors); gliding ghost with pulsing green/red highlight, grid snap (`GameConfig.Placement.GridSize`, G / GRID toggle), range/attract/light/blast ring under the ghost, glowing slot pads and room snap edges, ROTATE / PLACE (xN) / CANCEL, stays in build mode for more copies of a structure. Place sound and dust play once per PlacedId.
- Quality pass 4 (range and info): `SelectController` card (rarity-colored name, tier, mutation, trait, live health, stats, live Kills, MOVE / SELL with confirm / PICK UP; read-only for others' items) + range ring; **MOVE** (user request 2026-12-14) starts build mode for that thing (`BuildController.BeginMove`: the original fades, the preview looks through it and turrets mounted on it via the `ignore` lists of `PlacementRules.Snap/GroundPlacement/SlotPlacement`) and sends `PlaceRequest` with `MoveId` → `PlacementService:Move` (keeps health and kills, mounted turrets move with their room, no cap or bag checks; refused while something is stacked on it); `SellPlacedRequest` → `PlacementService:Sell` (owner only, bag sell value, mounted items return to bags). `TurretService` counts kills (`Kills` attribute). Damage numbers: `EnemyService` batches damage on the `DamageFx` UnreliableRemoteEvent → `DamageNumbersController`. Health bars: `EnemyHealthBarController` (shown once damaged, bosses always), polished `PlacedHealthController` (the world-space Core bar was removed with D7). Tuning in `GameConfig.DamageNumbers` / `HealthBars` / `Selling.PlacedSellFrac`.
- Quality pass 5 (UI): theme in `UIKit` (navy/purple gradient panels, UICorner + UIStroke, FredokaOne / BuilderSansBold, helpers icon/tooltip/popIn/popOut/pressFx/listIn/chip/hudScale), icons in `Data.Icons` (free Creator Store "Game UI Icon Pack - 400+ Icons", asset 109088114704442), top-centre HUD stack (wave card with Core bar, boss bar, weather pill), left icon rail (Cash, Dice, Upgrades, Index, Spin, Shop, Rebirth, Settings), restyled roll bar (Coin/Luck chips, CHAIN badge), every panel restyled; new `SettingsPanel` (Music/SFX sliders, Skip reveal).
- Quality pass 6 (VFX): `Data.Fx` tunables; `FxController` pooled travelling projectiles with trails, beams, lightning, hit sparks, splash rings/debris, muzzle flash + light; `PolishFxController` death poof, coin burst to the camera, red vignette when you are hit, boss shockwave and footstep shake; `BannerController` slam-in WAVE banner and boss entrance card (`FxBanner`); `RevealController.PlayTierFx` rarity rays/rings/sparkles; `CameraShakeController` (`CameraShakeOn` player attribute).
- Quality pass 7 (audio): `Data.Audio` (65 verified free ids: UI click/hover, a sound per rarity tier, per-projectile shots, economy, run events, ambience, low-health heartbeat, music per world + lobby + boss; Grasslands music replaced with "Fun Mission"; lobby music "Sparkle Breeze (b)", an upbeat synth-pop track, since 2026-12-15 (user: "lobby music needs to be changed"; it was a slow ambient track)); `AudioController` API Play/PlayAt/PlayTier/PlayShot/Duck/SetVolume/GetVolume; volumes saved via `SettingsRequest` MusicVolume/SfxVolume (profile Settings).
- Luxury 1 (roll presentation): `Data.RollPresentation` (build-up timings scaled by N/Luck, burst, teases, chain, per-tier styles, Infinite tear). `RevealController` rewritten: dim + climbing "?" orb + heartbeats + riser → white/tier flash, tier particles and banner; near-miss teases flicker rarer tiers; Infinite = rainbow void, screen cracks, glitch jolts, RGB-split text; compressed for Auto Roll and never blocks the server's roll timing. `RollController`: roll-bar glow (RollUI Buildup* attributes) and a big pulsing chain multiplier that shatters on reset. `AudioController`: PlayReveal/PlayHeartbeat/PlayBuildUp/PlayBurst/SetMusicPitch (music pitch rises with the chain).
- Luxury 2 (premium lobby): `workspace.Lobby` rebuilt by `MapTools.LobbyBuilder` (floating island, fountain, pads on plinths at radius 44, Dice Shop with all 25 dice on pedestals, Index museum with 10 terraced tier rows, 3 leaderboards, 8 world portals). `Data.Lobby` tunables. `LeaderboardService` (OrderedDataStores `LB_HighestWave_v1`, `LB_RarestPull_v1`, `LB_Rebirths_v1`; top 10 in `ReplicatedStorage.Leaderboards`), `LobbyService` (`LobbyRequest`, no actions since D10). Client: `LobbyController`, `LobbyCard`, `LobbyDiceShop` (spinning dice, walk-up card with BUY/EQUIP and a tier-effect preview), `LobbyMuseum` (per-player stands, silhouettes for missing items), `LobbyPortals` (biome art, sealed when locked, PLAY opens the PLAY menu), `LeaderboardController`. Profile `Stats.RarestPullN/RarestPullId`.
- Luxury 3 (combat feel): `HitStopController` (client-only visual clock slowdown, camera hold, FOV punch, white flash on boss hits / big kills / boss death; `HitStopOn` attribute), `TurretAimController` scan-and-pause idle, punchier recoil, pulsing glow ring on turrets with model attribute `Powered`/`PoweredBy` (set by `TurretService.syncPowered` from turret augments), a persistent red edge pulse below 25% of your health (`PolishFxController`; the Core cracks were removed with D7), `WaveCameraController` sweep over the map to the gates at wave start (skippable, `WaveCameraOn`, skipped on boss waves / in build mode / near enemies), boss name card with silhouette portrait, epithet (`Fx.BossCard.Titles`) and HP bar (`BannerController`). Tunables in `Data.Fx` (HitStop, TurretLife, Powered, CoreCracks, CoreLow, WaveCamera, BossCard).
- Luxury 4 (UI polish): `Data.UI` tunables; `UIKit.numberTo/tweenNumber` (Coins, Luck, Cash, shared Coins, run upgrade costs), `UIKit.rarityFrame` (tier strokes on every item card, rotating gradient Mythic+, rainbow Infinite); `CoinFlyController` (kill coins fly into the Coin chip, one ching on landing; `AudioController.SetCoinSoundFilter`); `NotifyController` rewritten (stacked slide-in toasts, kinds with icons, tap to dismiss, "+1 Index entry!" from RollResult `New`/`NewMutation`/`NewTrait`); error buzz on failed panel actions; `ReplicatedFirst.LoadingScreen` (logo, spinning die, tips, preload progress).
- Luxury 5 (progress you can feel): data `DailyRewards` (7-day cycle, GraceDays, WeekBonus, CashWorldScale, AutoPopup), `Quests` (daily pool, DailyCount 3, 29 achievements), `Titles` (19 titles, tag tuning), `RollSkins` (Default + 6), `Badges` (placeholder ids 0), `Ceremony` (clear ceremony + portal unlock). `Services.Stats` (dependency-free event hub `Stats.Add(player, key, n)`, fed by RunPlayerService kills/boss kills/Coins, RollService rolls + RolledTier, PlacementService places (re-placed pickups don't count: `WasPlaced`), ProgressionService Wave/WorldCleared/Rebirth). `Services.ProgressService`: profile `data.Progress` (Daily, Quests, Achievements, Lifetime, Titles/Title, Skins/Skin, Badges, SeenUnlockedWorld; old profiles carry over TotalRolls/Kills/RarestPull once via `Version`), UTC-day login streak + daily quests (seeded per user and day), achievements → `BadgeService:AwardBadge` (id 0 = skipped, retried on join), title/skin unlocks, server BillboardGui `TitleTag` on every Head (name + styled title; "TitleShimmer" tag animated by clients). `Remotes.ProgressRequest` (Get / ClaimDaily / ClaimQuest slot / ClaimAchievement id / EquipTitle id|"" / EquipSkin id / SeenWorld n; returns ok, msg, snapshot), `Remotes.ProgressUpdate` (snapshot push, batched 1 s), `Remotes.WorldCleared` (ProgressionService:RunEnded → {WorldOrder, WorldName, Cash, NextWorldName}; `PayOut` now returns {[player]=amount}). Player attributes DailyClaimable, ProgressClaimable, Title, RollSkin, SeenUnlockedWorld. Client: `ProgressController` (snapshot, Request, RewardText, StyleTitle, shimmer, daily popup in the lobby), `DailyPanel` (DAILY rail tile, 7-day calendar, CLAIM), `QuestsPanel` (QUESTS rail tile: DAILY / ACHIEVE / TITLES / SKINS tabs), rail tile red dots (`ProgressMenuController` defs `Dot`, `.Open(name)`), `RevealController.SkinOf/SkinAura/SkinBurst` (skin aura around the build-up orb + extra burst particles; tier colors unchanged), `ClearCeremonyController` (State Cleared → `HitStopController.SlowMo`, camera orbit of the map centre, fireworks, letterbox + WORLD CLEARED card with Cash and unlock line; LocalPlayer `CeremonyActive` holds back the GameOver overlay), `LobbyPortals` unlock animation (seal trembles, shatters, light burst, then "SeenWorld").
- Luxury 6 (small details): `FootstepController` (steps by FloorMaterial, sprint stride, nearby players in 3D, default Running sound muted; `Audio.Footsteps`), world ambience beds + random one-shots per world and lobby (`Audio.WorldAmbience`, ducked under weather), music intensity levels Lobby/Intermission/Wave/Busy/Boss with `MusicEQ` low-pass in intermission and a boss stinger (`Audio.MusicIntensity`), build-mode camera ease out/back (`Fx.BuildCamera`, in `BuildController`), `PhotoModeController` (PHOTO button for 8 s after Legendary+ pulls, hides UI, free camera on PC/touch/gamepad, filters; `UI.PhotoMode`), SettingsPanel toggles Camera shake / Wave camera / Hit-stop (saved via `SettingsRequest`) and Photo mode.
- Reference pass (built and screenshot-checked in Studio: lobby, Daily, Index, hex Upgrades, Rebirth, Rebirth Stats, roll slot, luck badges, FOCUS, tier VFX). Fixes from that check: the roll slot measured the HUD card without the top-bar inset (positions in IgnoreGuiInset guis are reported below the top bar), DEBUG toggle moved top-left, PHOTO button lowered, PanelKit close shows "X", tooltips close themselves when their button hides or the mouse leaves, the upgrade tree hides the HUD (HudHidden also hides the left rail and Cash), Studio Start Solo uses `PartyService:StartSoloInPlace` (Mode Run, players moved to the map):
  - **Weapons removed:** `Data.Weapons`, `WeaponService`, `WeaponController`, Equip/Unequip/Attack remotes, the bag's Equipped strip, slash FX, weapon rigs. Augment Hero's Might → **Eagle Eye** (`TurretRange`, +15% turret range); trait Furious → **Ironclad** (structures); the weapons Index reward section is gone; old checkpoints with weapons/unknown ids restore safely. CombatService keeps player health/respawn (hazards and enemies still hurt players).
  - **Items:** "Expansion 2" in `Turrets`/`Structures`: 81 turrets + 72 structures = 153; 3 exclusive turrets + 3 exclusive structures per world. (Since the traps went, 81 + 63 = 144; since Expansion 3, 81 + 70 = 151.)
  - **Roll presentation** (`RevealController`, `RollController`, `Data.RollPresentation` Slot/Badges/Bar/Focus): results pop in a top-centre slot under `HUD.TopStack` (live 3D model in a tier-coloured hexagon gem, "1 in N" tilted −10°, name with tinted mutation); rarer tiers add rays, sparkles, edge tint, shake; ≥1K-for-the-player pulls (D18; was ≥1M) zoom to centre with the build-up then settle back. D2 Luck multipliers pop as clover badges with a clover scatter, then stack in a row left of the slot and fly into the next item (since 2026-12-14 in the reference's exact look, see D3a). Bottom bar `RollUI.Bar`: Coins/Luck chips (AUTO on/off left, solo UPGRADES right), ODDS, TURRETS (was BAG, D16), ROLL hexagon (cost / FREE; green glow while Auto Roll is on), STRUCTURES (was BUILD, D16), FOCUS (player attribute `HudHidden`; centred 2x slot with wings).
  - **HUD** (`HUDController`, `ProgressMenuController`, `Data.UI.Hud`): big Cash bottom-left (top-left on touch) with a Luck/chain line, glossy left tiles (Shop, Rebirth, Index, Dice, Upgrades, Quests, Spin) with badges and shine, lobby top pills (Dice/Index guide beam, Shop), Claim pill + gear top-right, featured offer with spinning rays cycling `Monetization` items (`ShopPanel.Focus`), Lucky Spin ray button, boost timers bottom-right. `DailyPanel` (red header, Day 1–6 grid + tall Day 7) and `SettingsPanel` (pill toggles, yellow sliders, client-only Performance toggle → player attribute `LowFx`) in the reference format.
  - **Rebirth** (`RebirthPanel`, `RebirthStatsPanel`, `Data.RebirthStats`): current ➜ next Luck/Cash, worlds-cleared bar, confirm tap; each rebirth gives `RebirthPoints` (profile `RebirthPoints`, `RebirthStats`), spent on Luck/Cash/Damage/Core Health/Mutation Luck/Starting Coins (solo only) via `ShopRequest` "RebirthStat"/"RebirthStatsReset"; kept through rebirths. DEBUG "+5 rebirth pts".
  - **Upgrade tree** (`Data.UpgradeTree` branches of hexes with axial Q/R, validator; `UpgradesPanel` → own ScreenGui `UpgradeTreeUI`): 10 branches / 72 hexes (Luck, Roll Speed, Money, Storage, Walkspeed, Damage, Start Coins, Sell, Health, Fortune capstone); `BuyUpgrade` buys a branch's next hex; old level saves converted once (`UpgradeTreeVersion`); new effects in TurretService (damage), CombatService (player health, D7), RollService + PlacementService (sell), RollService (Fortune mutation chance), Movement/Sprint (`WalkBonus`). Solo only; co-op presets converted.
  - **Index** (`IndexPanel`, `Data.UI.Index`): 4-column grid of lazily built ViewportFrame models that sway/bob out of phase, rarity frames, "1 in N" (toggle to your Luck), silhouettes for missing items, mutation tabs (profile `Index.ItemMutations`), All/Turrets/Structures/Rewards filters, tooltip card; stacks vertically on portrait screens.
  - **Tier VFX** (`TierVfxController`, `Data.Fx.TierVfx`): client-only effects on placed turrets/structures within 200 studs, growing per tier (rim glow → motes → base ring → gold column and orbs → flame, runes, crystals → light pillar and halo → starfield → galaxy disc and planets → rainbow glitch); mutation ring; place flash; barrel glints on Legendary+; gate portals surge at wave start; `LowFx` trims it.
- No Core (D7): `CoreService`, `workspace.Map.Core` and `CoreHealthBarController` removed. `EnemyService` hunts players (`SetHuntProvider`, `GameConfig.Hunt`; providers with `SkipFlying` are ignored by flyers), `CombatService` owns respawning (`CharacterAutoLoads` off, `SetHold`, `ReviveAll`, `ResetRun`, `HurtAll`, `RefreshMaxHealth`, event `AllDead`; RunState `PlayersAlive`/`PlayersInRun`), `RunManager` turns AllDead into Second Wind → banked/bought revive → GameOver (Announce `SecondWind`). Data: `Worlds.<w>.PlayerHealthMult` replaces `CoreHealth`; Combat `BossDamageTakenMult`, `MaxDamageReduction`, `ReachHeight`, `ReviveShieldSeconds`; `Fx.PlayerHit`/`Fx.LowHealth` (Core cracks gone); `Audio` `PlayerHurt`, `LowHealthAlarm`/`LowHealthAlarmAt`. DEBUG: Hurt me 25% / Kill me (`HurtPlayers`).
- Art direction: Grasslands arena (hand-crafted, `docs/design-review/grasslands-arena/`): asset kit `ServerStorage.ArtKit.Grasslands` (44 models built by `MapTools.ArtKit.Grasslands`: oak/pine/birch/blossom trees, bushes, faceted rocks, cliff, mountain, fence, low wall, planter, lantern post, gate pillar, ground details, props, cottages, windmill, ruined tower; PrimaryPart at the ground centre, `Kit` attribute) and hand-placement helper `MapTools.ArtKit.Place` (lane-relative placement, lane and flat-radius clearance, fence settling; its route data `ServerStorage._ArtRoutes` was deleted after capture, so recompute routes before using it again). `workspace.Map.Decor` = kit clones only (~10.7K parts, vignette Models inside `Cell_x_z`): base rim, gate pillars, N farm road (farmstead, windmill hill, flower field), E forest road (rest stop, birch grove, ridge, dell), S meadow road (orchard, thatched cottage, pond), W ruins road (watchtower hill, campsite, pine wood), near tree line + far snow-capped mountain ring. Lanterns every ~38 studs along the roads (warm, no shadows). `LightingService` applies per-world `TerrainColors`; Grasslands `Lighting`/`Night` retuned (Haze 0.9). `Terrain.GrassLength` 0.45. Stored with `WorldMapCapture.Capture("Grasslands")`.
- Lobby caves: the Dice Shop and the Item Index are carved into the cove's cliff wall as ice-cave mouths (arched faceted rock, icicle fringe, glowing ice vault, snow-capped peaks, floating glowing labels; sides recede so the world portals flank them). Built by `MapTools.LobbyCaves` (`Build`/`Restore`) into `workspace.Lobby.Caves`; the buildings' roofs/signs/awnings are kept in `ServerStorage.LobbyShellBackup`. Review: `docs/design-review/lobby-caves/`.
  - Each area has its own theme (`LobbyCaves` THEMES): the Item Index is a marble museum front (columns, gold keystone, pediment, red banners, gold inscription). The Dice Shop is a deep-plum velvet marquee arch with gold piping and one ring of warm bulbs. A pair of rounded dice (`bigDie`) crowns it, a few more sit at its feet, and inside is a dark velvet vault; the interior takes the plum palette (`Interior`, `CaveOrigColor`). It used to be an arch of 16 tumbled dice; review `docs/design-review/lobby-dice-shop/`. `carveFloor` cuts the meadow terrain out of both building floors. Smooth terrain draws its surface about 2 studs above the filled voxel height, so the fill stops 2.5 studs under the floor part.
  - **Item Index hall = a real museum gallery** (user request 2026-12-14, review `docs/design-review/lobby-museum/`), built by `MapTools.LobbyPremium.Museum` (`require(clone)()` rebuilds `workspace.Lobby.Museum.Hall`; `{Restore=true}` removes it and brings back the old ceiling lamps from `ServerStorage.LobbyMuseumBackup` and the cave glow light):
    - **Room:** a 58 x 43 stud room inside the cave. Oxblood walls on a walnut wainscot with a gold rail, a walnut cornice, and a navy barrel vault with gold transverse arches and a crown spine with rosettes. The floor is a dark polished checker with a red runner from the portico to the centrepiece.
    - **Front:** a stone front wall fills the cave mouth behind the portico columns. It has a marble doorway with a "HALL OF RARITIES" frieze, a glowing half-moon fanlight, two red exhibition banners and two brass sconces.
    - **Exhibits:** a centrepiece under glass on a black marble drum, behind six gold stanchions with velvet rope, with a ceiling spotlight and a lectern label. Six lid-lit glass vitrines hold Legendary → Infinite, rarer the deeper you walk. Eight gold-framed paintings, one per world, use the door art via `LobbyPortals.DrawArt`, each with a picture light and a brass label. There is also a red drape, a two-row rarity-scale panel and two leather benches.
    - **Client `LobbyMuseum`:** fills it all. The centrepiece gets the rarest `Lobby.Museum.ShowcaseCategory` item. Each vitrine gets the rarest item of its tier not shown yet (turrets first), sized to the case's `Slot` `FitW`/`FitH`. Items turn and bob only within `AnimateWithin`, and rainbow tiers cycle their ring or pad colour.
    - **Index menu:** opens a few steps inside the door (`OpenZone.From`) and closes when you walk back out (`OpenZone.LeaveZ`, `ProgressMenuController.Close`).
- **Rarity text** (user request 2026-12-14, review `docs/design-review/rarity-text/`): client `RarityText.Apply(label, tierId, opts)` styles any tier-coloured label from `Data.UI.RarityText`.
  - **Every tier:** its own colour ramp.
  - **From Epic up**, animation per tier:

    | Tier | Animation |
    |---|---|
    | Legendary / Mythic / Divine | Shine band sweeping across |
    | Celestial / Cosmic | Drifting ramp |
    | Infinite | Turning rainbow |

  - **`{ Full = true }`** also adds a breathing soft halo (stacked faint ellipses), a rim glow, stars (Legendary, Divine+), embers (Mythic), smoke (Cosmic, Infinite) and a glitch jolt (Infinite).
  - **Full is used on:** the roll slot's "1 in N", the tier banner, the turret card's name and the museum plaques.
  - **Ramp only:** bag names, Odds rows, Index tooltip, rarity scale.
  - **Implementation:** it measures in the label's own units (ancestor `UIScale`s divided out). The effects have a minimum size (`MinFxHalfHeight`) and fade with the label's `TextTransparency`. `Apply(label, nil)` restores the label.
- Close buttons that used the "✕" glyph (missing from the display font) now say "X" (`Icons.Close`, select card, Odds, Build).
- Odds are always whole numbers (user decision 2026-12-14): `NumberFormat.Odds` rounds ("1 in 4", "1 in 42,400", "1 in 424K", "1 in 12M", past the suffixes "1 in 3e36").
- Lobby portals grown into the landscape (`MapTools.LobbyPortalScapes`, `Build(only)`/`Restore()`, into `workspace.Lobby.PortalScapes`): each world portal has its own landmark around its Screen and Seal (Grasslands tunnel hill with a looping toy train moved by client `LobbyTrain`, Desert sandstone mesa gate, Snow ice arch with crystals, Swamp hollow tree, Volcano basalt mouth with lava fall, Ocean seashell, Haunted crypt mound, Sky marble arch on clouds) and a floating title. Old Frames and cleared props live in `ServerStorage.LobbyPortalBackup`; the Desert/Snow/Ocean/Haunted portals were turned 10° away from the caves and moved 15 studs in, the Volcano portal 8° toward the Swamp (so the Ocean shell doesn't cover it), and the leaderboards scaled to 0.72 and set side by side (old layout in `ServerStorage.LobbyLayoutBackup`). Review: `docs/design-review/lobby-portals/`.
- Lobby luxury pass (review: `docs/design-review/lobby-luxury/`, diagnosis `DIAGNOSIS.md`):
  - **Ground:** the paved floor is now terrain, built by `MapTools.LobbyPremium.Ground`. It has a flat plaza ring and rolling mounds toward the cliffs, and Salt walkways from the plaza to the spawn, Dice Shop, Index, leaderboards and each portal pair. The surface material goes 5 voxel layers deep, or the layer below shows through. The old floor is in `ServerStorage.LobbyFloorBackup` and the part grass tufts in `LobbyTuftsBackup`.
  - **Lights:** the lamp posts and straight string lights are in `LobbyLampsBackup`. They are replaced by light gates at every path mouth but the spawn walk: posts, amber lanterns and saturated bulb strings (`LobbyPremium.Lights`). The spawn walk's gate was taken out (user request 2026-12-15, "the player should walk forward into no obstacles till he gets to the tower"; kept in `ServerStorage.LobbySpawnGateBackup`), so nothing stands between the spawn and the fountain.
  - **Meadow** (`LobbyPremium.Meadow`): glowing chevrons at the start of the Dice and Index paths, and frost-capped boulders, crystal clusters and a flower bush on the meadow flanks. The spawn-path chevrons were removed (user request 2026-12-14).
  - **Materials:** `LobbyPremium.Smooth.Apply/Calm/Restore` turns realistic textures into SmoothPlastic (attribute `OrigMaterial`) and calms block colours (`OrigColor`). The Cove uses SmoothPlastic with night-blue peaks.
  - **Portal doors:** each door is a glowing window into its world (`LobbyPortals.drawArt`, colours `Data.Lobby.Portals.<id>` Top/Horizon/Sil, inside a clipping frame). Locked doors show a dark "LOCKED / Clear World N" pill. The Grasslands/Haunted arch mortar was moved behind the door.
  - **Look:** `Data.Lobby.Lighting` sets softer bloom, cooler ambient, `GrassLength` 0.5 and `TerrainColors` (Grass/Salt/Ground). `LightingService` applies `GrassLength` per mode (default 0.45) and has Salt/Snow terrain defaults.
  - **Terrain safety:** `MapService` no longer clears all terrain at run start. It only pastes the stored map region, so the lobby terrain survives runs. The lobby geometry and terrain live only in the place file.
  - **Volcano door** (`LobbyPortalScapes` `BUILD.Volcano`, review `docs/design-review/lobby-volcano-trees/`): one faceted low-poly cone (triangle fan from the door outline to the silhouette, elliptical cross-section) with a glowing crater, smoke and embers. Two lava seams run down the facet edges, with an entry ring, foot boulders and a lava pool. It replaces the cube pile. `portalFrame` now takes its floor height from the screen, not a raycast (the floor is terrain with mounds). The Grasslands toy-train loop is lifted onto the meadow surface (it was 2.4 studs under the terrain) and sits on a Salt track bed (`trackBed`), so grass doesn't grow through it.
  - **Grove** (`MapTools.LobbyPremium.Grove` → `workspace.Lobby.Grove`): hand-placed tall trees (GrandTree with a tapering bent trunk and a high dark-teal crown, SpirePine with 7 tiers), leaf-blade clumps, bulb strings and fireflies, in three groups:
    - Backdrop: behind the leaderboards.
    - Frame: either side of the spawn walk, crown only, so the shop signs stay readable.
    - Spawn: behind the spawn point.

    The old small trees are in `ServerStorage.LobbyNatureTreesBackup`. `require(clone)({DryRun=true})` lists problems: trunks near walkways, canopies across portal sightlines, trunks inside other objects. `{Restore=true}` undoes it.
- Feel pass (reference recording study in `docs/design-review/feel-pass/STUDY.md`; the recording has no sound, the phone was on silent):
  - **Daily rewards never give only Cash:** `Data.DailyRewards` Days 1–6 give one boost or item each (Luck / Cash / Speed / Mutation potions, Trait Rerolls, Lucky Spins) and Day 7 gives a **FREE REBIRTH** + 2 Super Luck potions + 5 Trait Rerolls. Reward kinds Potion, TraitRerolls, SpinTicket, FreeRebirth, Cash (side only), granted by `MetaService.GrantOne`. `ProgressionService:FreeRebirth` adds a rebirth and its points without resetting anything and without a world clear.
  - **Boosts:** `GameConfig.Potions` has 5 potions (Luck2x, SuperLuck x3, Cash2x, Speed2x, Mutation2x), each with Name/Short/Seconds/Icon/Color and an effect field read by `LuckService:BoostMult(player, field)` (LuckMult, CashMult, RevealMult; RollService MutationMult). It returns 1 in co-op. Timers only count down during a solo run (`GameConfig.BoostTimersOnlyInSoloRuns`, player attribute `BoostsTicking`). Profile `Potions.<id>`, `Boosts.<id>`, `SpinTickets`, `FreeRebirths`. Spin tickets give extra Lucky Spins once the free one is used.
  - **Client:** the `BoostsPanel` Boosts tile lists every potion with its count, USE and a timer bar; it replaces `PotionController`. The HUD tray shows one timer per active boost, dimmed with a pause mark when not ticking. `DailyPanel` is in the reference format: a red checkered header with a red square X, near-black checkered tiles with per-day borders, big glossy icons (`UIKit.glossIcon`, `UIKit.sparkle`, `UIKit.checker` with free checker image 385956923), a green check on claimed days, and a lime "Reward Ready!" footer.
  - **Menu motion:** `UIKit.popIn` springs a window from 55% scale and 36 px low, past full size by 3%, settled by ~0.33 s. `UIKit.trackMenu` registers menus (PanelKit, every rail panel, bag, odds); while one is open, player attribute `MenuOpen` is set, a `MenuBlur` blurs the view, the camera FOV eases in 5° (left alone if another system changed it), the lobby pills and PLAY button hide and the roll bar slides off. `ProgressUI`/`OddsUI`/`BaseShopUI` DisplayOrder is 23 (above the roll slot); rare-pull cutscenes raise `RevealUI` to 30.
  - **HUD look:** rail tiles are saturated and glossy per function (`Data.UI.Hud.Tiles.Colors`, the Shop tile a turning rainbow) with a thick dark outline, faint checker and big icons that break out of the top; red badges have a pulsing halo. The lobby pills are bevelled gold/blue/green (`UIKit.bevelFill`). The featured offer has turning rays, a rocking icon and an "OP!" tag. The Luck line under Cash turns into a sliding rainbow (`UIKit.rainbowSequence`) while a chain or a boost runs. The Index icon is now a scroll (the old id was a teddy bear).
  - DEBUG **Daily day 7** (`DailyDay` n) makes Day n the next claimable day.
- **Turret designs by rarity** (user request 2026-12-14, plan and review `docs/design-review/turret-designs/`):
  - **Size:** rarer turrets are much bigger. `Data.TurretDesigns.Scale` goes from 1 (Common) to 2.6 (Infinite) and is applied with `Model:ScaleTo` (hitbox, pivots, muzzle and emitters scale too). `ItemCatalog` sets `ModelScale`/`Design` and drops the Wall mount above `WallMountMaxScale` (1.35). Tier VFX scale with the hitbox.
  - **Designs:** every Epic+ turret (48) gets a hand-built design from `Util.TurretDesigns`, picked in `Data.TurretDesigns.ById` {Design, Variant}. Steampunk for Epic/Legendary (SteamGatling, BoilerMortar, ClockworkCannon), fantasy and arcane-tech for Mythic/Divine (TeslaTower, ArcaneBallista, CrystalSpire, TimeClock, BeastMaw, SpiritBrazier, AngelLance), cosmic sci-fi for Celestial+ (Railgun, PrismEmitter, MissileBattery, Singularity). Common–Rare keep the `ItemModels` archetypes.
  - **Animation:** groups with a PrimaryPart and `Spin`/`Swing`/`Bob` attributes (+ `SpinAxis`) are animated by `TurretAimController`; heads can set `NoPitch` / `PitchBias`.
- **Placement assembly** (user request 2026-12-14): `PlaceAssemblyController` builds every newly placed turret or structure in front of you.
  - **How:** the real model is hidden for this client (LocalTransparencyModifier, emitters and lights off) while a local clone assembles. The pieces fly in from an exploded view bottom-up and snap home (ease-out-back). A turret's head then drops on spinning, and it locks in with a dip and bounce.
  - **Your placements:** ratchet, a tick per piece with rising pitch, servo whir, metal clunk + the old wood thud, a haptic tick per piece and a thump at the lock, and a small camera shake (bigger for rarer turrets). **Others' placements:** quieter 3D sounds only.
  - **Timing:** `LockDelay(model)` / `Busy(model)`. PolishFx dust and the TierVfx place flash wait for the lock, and TierVfx builds its effects only after the assembly.
  - **Rarer = more extreme** (user request 2026-12-15, "the more rare it is, the more extreme the sound effect"): `Fx.Assemble.StartLayers` / `LockLayers` add sounds by tier, louder and deeper further up:

    | From | When | Sound |
    |---|---|---|
    | Uncommon | lock | the tier's own reveal chime (also fortresses) |
    | Rare | lock | sparkle chime (`RareChime`) |
    | Epic | start / lock | a power-up swell / a low boom that gets deeper (also fortresses) |
    | Legendary | lock | a mid boom (`BossStingerHit`) |
    | Mythic | lock | a deep boom with a rumbling tail (`BossStinger`) |
    | Divine | start | a short riser (`BuildUp`) |
    | Cosmic | lock | the big-pull hit (`RevealBurstBig`) |
    | Infinite | lock | a glitch |

    The booms also vibrate (`Haptics.BySound`). Other players hear them in 3D at `OthersVolume`.
  - **Tuning:** `Data.Fx.Assemble`; sounds `Data.Audio.Sfx` AssembleStart/Tick/Whir/Lock; haptics `Data.Haptics` PlaceTick/PlaceLock/PlaceLockSmall.
- **Haptics:** `HapticController.Play(name)` plays `Data.Haptics.Effects` (HapticEffect: built-in types or a Custom waveform) on phones and gamepads. Settings > **Vibration** toggles player attribute `VibrationOn` (saved via `SettingsRequest`).
  - **Every sound can vibrate** (feel pass F5): `AudioController.Play(name)` also plays `Data.Haptics.BySound[name]`, even with SFX muted. The table pairs sounds with effects:

    | Effect | Sounds |
    |---|---|
    | UIClick | every button press (`UIClick`), photo shutter |
    | Error (two short buzzes) | `Error` |
    | Light | sell, pick up, countdown ticks |
    | RollTick | Lucky Spin wheel ticks |
    | Reward (a swell) | power-up (boost, Run Shop, PLAY SOLO), spin win, upgrade, die, level up, augment pick, revive, Luck jackpot |
    | Notify | checkpoint, augment offer |
    | Lucky (double tick) | a Luck multiplier lands |
    | Burst / BigPull | a rare pull bursts / a cutscene pull; also rebirth, world cleared, game over, boss entrance |
    | Heartbeat | each heartbeat of a rare-pull build-up |
    | Hurt (at most twice a second) / Hit | you take damage / your structure breaks |
    | Wave / BossWave | wave horns |
    | Wind | a wind gust |

    Placing (`PlaceAssemblyController`) and the roll ticker (`RevealController`) call `HapticController` themselves.
  - **Sound gaps filled by the audit:** a soft sweep when a menu opens and a light whoosh when the last one closes (`AudioController` on the `MenuOpen` attribute: `PanelOpen` / `PanelClose`); server reward toasts chime (`gold` and "Rebirth unlocked" play `LevelUp`, `trophy` (quest complete, new title or skin) plays `Checkpoint`); countdown ticks that rise in pitch over the last `Audio.Countdown.WaveLast` (3) seconds of the AUTO WAVE countdown (`HUDController`) and the last `PartyLast` (5) of a party start (`PlayMenuController`), via `AudioController.CountdownTick` and the `CountTick` sound.
- **UI theme pass** (user request 2026-12-14, plan `docs/design-review/ui-theme/PLAN.md`): one window look from the reference recording, tokens in `Data.UI.Theme` and `UIKit.T` (charcoal `2B2B30` windows in thick near-black outlines, Montserrat Heavy/Bold, white text with strokes). `PanelKit.header(win, {Title, Icon, Color, Height, OnClose})` draws every window's header: a bar in the colour of the tile that opens it (`Theme.Headers`), checker, dark lip, glossy breakout icon, stroked title, red square X. Used by every PanelKit menu and by Settings, Rebirth / Rebirth Stats, Index, Bag and Odds. `UIKit.button` = glossy colour block with a lip and a white label stroked in its dark shade; `PanelKit.row` = near-black checkered card; `PanelKit.tabStyle` = grey pills, the active one in the header colour; roll bar BAG / BUILD / ODDS / FOCUS are glossy blocks with breakout icons; the wave card and boss bar are charcoal checkered cards.
  - Later in the pass:
    - Settings uses a real glossy gear (`Icons.Settings`, free decal 109355848827921). `UIKit.icon`'s emoji fallback now maps image properties onto text.
    - The game-over screen is a themed card (DEFEATED / WORLD CLEARED header; PLAY AGAIN, CONTINUE WAVE N, LOBBY).
    - The Lucky Spin is a casino wheel (`Data.UI.Spin`: saturated wedges, rim bulbs, prize icons and amounts, pointer, hub).
    - The wave banner has no box: a GET READY / BOSS WAVE ribbon and a huge gold WAVE N at `Fx.WaveBanner.Y` 0.45, below the roll slot.
    - Review: `docs/design-review/ui-theme/NOTE.md`.
- **Casino roll sounds** (user request 2026-12-14; the reference recording has no audio, so they were picked from the free library by measuring length, loudness envelope and brightness): `Data.Audio` `ReelStop` (slot-machine ding as each result pops in), `LuckLand` (on a Luck multiplier; since 2026-12-15 the user's pick, the free Creator Store "KACHING" 99563349329436, a step higher for every multiplier stacked in the chain: `LuckPitchPerStack` 0.08 up to `LuckMaxPitch` 1.6), `LuckBells` (from x5), `LuckJackpot` (from x10); tuning in `RollPresentation.Badges` (LuckPitchPerStack, BellsAt, JackpotAt). `ReelTick` (the prize-wheel tick per reel card) is unused since the reel went.
- **Monster kit** (user request 2026-12-14, plan and review `docs/design-review/monsters/`): the rig every monster model uses.
  - **Prep:** `require(ServerStorage.MapTools.MonsterKitPrep:Clone())(source, opts)` bakes one into `ServerStorage.MonsterKit.<Name>`: invisible bones at the body-part group pivots, R15-named Motor6Ds under a HumanoidRootPart, AnimationController + Animator when opts.Clips, scaled to `Height`, feet at y = 0, facing −Z. Kit attributes: Rig, RigKind (Walk/Hop/Fly), Clips, Height, Stride, WalkRef (1.25 × height), RunRef (3 × height; Roblox's run is made for 16 studs/s), Puff, Glow, Anim_Walk/Run/Idle/Attack/Attack2, SourceAsset. The kits live only in the place file. Bake a new kit afterwards (see "Performance pass" below).
  - **Use:** `Enemies.<e>.Kit` names the kit. `EnemyModels.buildKit` clones and scales it to `Size`, adds Root/Body, boss FX and the health bar. Only parts at least 0.2 × the monster's height cast shadows (bosses keep all). Without a kit (or if it fails) the old built archetype is used; all 72 enemies have a kit, so it doesn't run.
  - **Animation:** voxel kits use the procedural joint animation (see Voxel monsters). `EnemyAnimController` can still play R15 clips on kits with `Clips` (Walk/Run/Idle by speed, Attack/Attack2 on the `HitAt` attribute; the nearest 36 within 150 studs), but no kit uses clips any more. Kit monsters get no server ground bob (`EnemyService`).
  - **Retired:** Grasslands first used real Creator Store creatures ("cube3D" ProceduralModels: load them with `game:GetObjects("rbxassetid://id")` unparented in Edit; never parent one or run its generator code) with Roblox's R15 animation packs. The user wanted only the voxel monsters (2026-12-15), so those 9 kits were taken out of `MonsterKit`; unbaked copies stay in `ServerStorage.MonsterKitBackup` until it is deleted.
- **Voxel monsters for every world** (user request 2026-12-15, review `docs/design-review/voxel-monsters/`; checked in Studio, `studio/NOTE.md`; Grasslands since the same day, `grasslands/NOTE.md`):
  - **Source:** 55 monsters from the user's three concept sheets (`docs/reference/voxel-monsters/`), drawn in code in `tools/voxel/monsters/*.py`, plus 39 colour variants in the worlds' palettes (`tools/voxel/variants.py`). `python tools/voxel/build.py` writes one data module per monster into `ServerStorage.MapTools.VoxelMonsters` (and `_Variants`); never edit those by hand.
  - **Kits:** `require(ServerStorage.MapTools.VoxelMonsterBuilder:Clone()).KitAll()` builds every monster and variant and rigs it with MonsterKitPrep into `ServerStorage.MonsterKit.Vox<Name>`. The "Vox" prefix kept them apart from the old Grasslands kits. Run it again after any data change, then bake the kits (`MonsterKitBake.BakeAll()`, see "Performance pass" below); the kits live only in the place file.
  - **Enemies:** every world 2–8 enemy has `Kit = "Vox<Name>"` and a matching `Color` in `Data.Enemies` (written by `tools/voxel/worlds.py`). Some got display names that match their monster, e.g. Burrowing Wyrm → Emperor Scorpion, Fen Hydra → Mire Queen, Hollow Horseman → Dread Knight; their `Fx.BossCard.Titles` were updated.
  - **Grasslands** (user request 2026-12-15, "only new voxel ones"): base monsters no other world uses as drawn, so world 1 looks like its own place:

    | Enemy | Monster |
    |---|---|
    | Goblin Raider (basic) | goblin |
    | Wild Boar (fast, was Dash Hare) | boar |
    | Bat Swarm (flying swarm) | bat |
    | Spitter Slime (ranged, was Spitter Toad) | slime_pink (the green one vanished in the grass) |
    | Shield Beetle (shielded) | rhino_beetle |
    | Grizzly Brute (tank, was Boulder Brute) | cave_bear |
    | Elder Treant (boss wave 10, was Hollow Stump) | treant |
    | Orc Warlord (boss wave 60, was Thornback Titan) | `OrcWarlord`: the orc at boss height with a red glow |
    | Verdant Colossus (boss wave 100) | golem |

    Data ids are unchanged.
  - **Animation:** procedural (`EnemyAnimController`), from the per-joint `Anim` and `Chop` in `tools/voxel/kits.py`: legs swing or skitter, wings flap, tentacles sway, slimes hop, serpents slither, ghosts and elementals hover 0.2–0.65 studs × Size above the ground (`FLOAT_LIFT`). On a hit every joint with a Chop swings and the body lunges; upright weapons (axes, staves, clubs) have a negative Chop so they come down in front, long or hopping bodies tip less (`LungePitch` in `kits.py`), so heads and claws stay above the ground, and arms held out to the sides (the scarecrow's) swing forward about Y (joint option `ChopAxis`); tentacles lying on the ground skip the wind-up (`ChopWind` 0).
  - **Death ragdoll** (all kit monsters): `EnemyService` parks a killed enemy in `workspace.DyingEnemies` for `Fx.Ragdoll.ServerLinger` with `DeathFrom`; client `EnemyRagdollController` breaks a local copy apart at its joints, throws it away from the shot and fades it (`Fx.Ragdoll`: within `Radius`, at most `MaxActive` and `MaxParts`). Each ragdoll has at most `MaxChunks` (6) loose pieces (smaller limbs stay on the piece above them), in the `Ragdoll` collision group, which doesn't collide with itself (registered by `EnemyService:Init`).
  - **Fixes from the Studio check:**
    - **Animation rate:** `EnemyAnimController` animates the 32 nearest procedural monsters every tick (`MAX_FULL`), the next 64 every 2nd tick (and any past 150 studs) and the rest every 4th. Only the 16 nearest hoppers squash and stretch (`MAX_SQUASH`).
    - **Boss card portrait:** `BannerController` fits the camera to the outline of the visible parts. The backdrop keeps the boss's hue but never goes darker than 80% brightness, so dark bosses' silhouettes show.
    - **Horde cost:** a 300-monster voxel horde costs about the same as a Grasslands one. `Horde.MaxAlive` is unchanged; test on a real phone after publishing.
- **Loading screen, PLAY button, PLAY menu and start screen** (user request 2026-12-14, plan and review `docs/design-review/play-ui/`):
  - **Loading screen** (`ReplicatedFirst.LoadingScreen`, `Data.UI.Loading`):
    - A painted Grasslands vista: sky, sun rings, drifting clouds, swaying hills, trees and sparkles.
    - A two-line gold logo ("ROLL A / DEFENSE", `TitleTop`/`TitleMain`) with an extrusion and a tumbling die that lands on a six, plus a red `Ribbon`.
    - Three real turrets (`Showcase` ids) turn on the hill in a ViewportFrame. They are placed by the bounds of their visible parts, because the hitbox is smaller than the art and a PrimaryPart ignores `WorldPivot`. Their shadows are opaque, because translucent parts draw over models in a ViewportFrame.
    - A gold striped bar and a TIP pill, stacked in pixels so the status line clears the tip on phones.
    - `ScreenInsets = None`, so it covers the notch area.
    - **Waits for the world to light up** (user report 2026-12-15, "lobby light up is so delayed"). Once your profile and the HUD are ready and your character stands in the world, the screen stays up ("Lighting up the world...") while the world renders behind it. The lobby's lights used to pop on a few seconds after the screen left, while Roblox raised its automatic graphics quality and lit the scene. It leaves after `SettleSeconds` (2.5) once `SteadyFrames` (20) frames in a row run under `SteadyFrameMs` (40), and after `SettleMaxSeconds` (5) at the latest (`UI.Loading`).
    - Exit: a logo punch with the `BuildOpen` whoosh and a `UIClick` haptic.
  - **PLAY button** (`PlayMenuController`, `UI.Hud.PlayMenu.Button`): glossy green, breathing (`Breathe`), with a fire-sword glossIcon breaking out of its left end (`Rock`), a stroked white label and a shine sweep. Teal "PARTY n/m" in a party.
  - **PLAY menu world cards** (`UI.Hud.PlayMenu.Card`):
    - Each card is its world's lobby portal art (`LobbyPortals.DrawArt`, horizon at `LobbyPortals.ArtHorizon`, placed at `HorizonAt` of the card) in a rounded CanvasGroup, with a number badge in the world colour, the name and a status line (difficulty / Saved at wave N / Cleared / Clear world N).
    - Locked cards are tinted (`LockedTint`) with a lock chest in the corner. A tap on one plays `Error` (with its vibration) and a wiggle.
    - The picked card gets a gold outline and a check that pops in, with `Tier_Common` pitched per world and a `UIClick` haptic.
    - Cards scale in (`UIKit.listIn`) with `PanelOpen` when the menu opens.
    - The card height follows the rows that are showing, so the WITH OTHERS and party views fit too.
  - **Under the cards:** a NEW RUN / CONTINUE · N switch and a green PLAY SOLO naming the world, which plays `BuildOpen` + `PowerUp` (with the Reward vibration). The co-op note moved into the subtitle.
  - **Compact mode** (window under `CompactBelow` 420 px or screen under `CompactViewport` 460 px, i.e. phones): no subtitle, slimmer tabs (`CompactTabHeight`) and solo row (`CompactSoloRowHeight`), and the cards in one row you swipe sideways (vertical fill, one per column).
  - `PartyUI` DisplayOrder 24, above the left rail like the other menus.
  - **Start screen** (`StartScreenController`): the old Studio-only "Start Solo Run" panel is retired; the PLAY menu starts every run. The run server's wait for the party is a charcoal card with a tumbling icon, "WAITING FOR YOUR PARTY" and "n of m players are here".
- **Last old-style windows** (feel pass F4, review `docs/design-review/feel-f4/`):
  - **Augment picker** (`AugmentController`, `Data.UI.Augments`): a themed window ("CHOOSE AN AUGMENT", Augments header, countdown pill, gold timer bar that turns red and ticks over the last `Audio.Countdown.AugmentLast` seconds). One card per offer: a band in the augment's group colour (`Augments.Groups`: Turrets, Defense, Fortune, Coins, the Run Shop's families), its own glossy icon (`Augments.<id>.Icon`) breaking out of the band, a group tag, "OWNED xN", the name, the effect and a PICK button. Picking outlines the card in gold with a check and dims the others; the window closes `HoldSeconds` later. `AugmentUI` is full-bleed at DisplayOrder 24 and tracked as a menu (blur, roll bar away).
  - **Owned augments:** a strip under START WAVE in `HUD.TopStack` (LayoutOrder 4): "AUGMENTS" and one coloured icon per augment; tap for a list (in the HUD gui) with icon, name and effect. Replaces the old "Augments (n)" pill that sat on the wave card.
  - **Revive offer** (`MonetizationController`, `Data.UI.Revive`): its own `ReviveUI` ScreenGui (DisplayOrder 26, full bleed) with a dark red dim and blur; red "YOU WERE DEFEATED" header (skull crown), a beating winged heart, a red timer bar ticking over the last `ReviveLast` seconds and a glossy REVIVE with the price.
  - **Lobby walk-up card** (`LobbyCard`): a header bar in the card's `TitleColor` (die tier, world accent) with a Dice / Play icon and the red X; the fit scale moved to a `CardHolder` so the open pop works too.
  - **Build tray** (`BuildUI`): the blue BUILD header bar with the hint beside the title.
- **Arena plaza per world** (audit step 6, review `docs/design-review/arena-plaza/`): `MapTools.ArenaPlaza` builds the plaza at the map centre from each world's palette (`STYLES`: stone, grout, curb, inlay, star, glow, lantern colour, accent, underlay; layout `L`).
  - **Look:** a compass medallion whose main points face the world's four roads; six rings of radial flagstones (trapezoids with lighter inset caps, some weathered or in the world's accent); a curb with a gap at each road, a low stone lantern either side of each gap (warm light at night, no shadows) and sunken broken slabs trailing into the road; an inlaid spawn stone with a soft glowing ring around `Map.PlayerSpawn`, which is hidden (Transparency 1, no collide/query, `OrigColor`/`OrigTransparency` kept).
  - **Physics:** decoration parts don't collide or query; one invisible collider disc (top 0.42) carries players and enemies (`EnemyService:GroundY` raycasts the Plaza), and the curb stones and lantern posts collide.
  - **Tools** (`require(ServerStorage.MapTools.ArenaPlaza:Clone())`): `.Build(worldId)` replaces `workspace.Map.Plaza` (the first time it backs the old one up to `ServerStorage.ArenaPlazaBackup`), `.Store(worldId)` writes `WorldMaps.<Id>.Plaza` from that world's stored spawns, `.StoreAll()` does every world and rebuilds the Edit map's, `.Restore()` brings the old plaza and spawn back. `WorldMapCapture` captures and restores the Plaza too.
  - **Runtime:** `MapService:Load` swaps the stored plaza in, then `MapService.ClearGrassUnder(plaza)` turns the Grass voxels within its `UnderR` into its `UnderMat`, because Roblox draws grass blades on Grass terrain even under thin parts (the Sky Realm plaza was buried).
- Art direction: Desert arena (review `docs/design-review/desert-arena/`, plan `PLAN.md`, note `NOTE.md`):
  - **Kit:** `ServerStorage.ArtKit.Desert` (built by `MapTools.ArtKit.Desert`, `G.BuildOnly(names)` rebuilds some). It has saguaros, palms, agave, sandstone rocks, hoodoos, mesas, three edge cliff shapes (`Cliff`, `Cliff2`, `Cliff3`), far buttes, low walls, gate pillars with braziers, torch posts, cloth tents / stalls / shade pavilions / pergola in one red-cream-teal weave, props, and landmarks (rock arch, temple, obelisks, stone feet, windcatcher, ribcage). Kit stone is SmoothPlastic, not the Sandstone material (realistic texture).
  - **Map:** placed by `MapTools.DesertDecor` (`Init`, `Rim`, `Roads`, `Water`, `Oasis`, `Camp`, `Temple`, `Canyon`, `Clusters`, `Edges`, `Finish`; `ClearGroup(name)`) through `ArtKit.Place`. About 11.1K parts, stored with `WorldMapCapture.Capture("Desert")`.
    - **Base rim:** four shade pavilions at r 146 (`Shade = true`, heat shelter), low walls, planters, and gate pillars at each road.
    - **Roads:** torch posts every 45 studs and a roadside per road (NE canyon, SE palms, SW pilgrim obelisks, NW bones).
    - **Scenes:** oasis E (dug basin at (220, −14, 60) with water), caravan camp S (windcatcher), temple ruins W on the ridge, mesa canyon N (rock arch).
    - **Edges:** clusters between the scenes, a varied banded cliff edge with spires, and far buttes at r 760–860 (Persistent streaming).
  - **Look:** `Worlds.Desert.Lighting` (clock 16.4, warm haze and grade, `TerrainColors`). `LightingService` `TERRAIN_DEFAULTS` now resets Sand, Sandstone and Limestone too.
  - **Sandstorm** (`WeatherController` `LOOK.Sandstorm`): a dust `Atm`. Its `Cover` is a sandy Clouds deck, and under it this client swaps the skybox for one dusty texture on all faces (`Cover.Sky`, free "Sandstorm Skybox"). Atmosphere haze takes its colour from the skybox: the cartoon sky turned the dust teal, and a bare sky left a light-blue band on the horizon. The first storm of a session shows a pale blue rim haze for about 4 s while Roblox relights.
  - **Hazard pill:** it lives in `HUD.TopStack` under START WAVE (LayoutOrder 5), not over the roll slot.
  - **Backup:** `WorldMapCapture.Restore` no longer clears all terrain. `ServerStorage.DesertDecorBackup` holds the old decor; delete it after review.
- Art direction: Snow arena (review `docs/design-review/snow-arena/`, plan `PLAN.md`, note `NOTE.md`):
  - **Kit:** `ServerStorage.ArtKit.Snow` (built by `MapTools.ArtKit.Snow`, `G.BuildOnly(names)` rebuilds some). One faceted family with thick snow caps on every top face:
    - pines in five sizes (`PineFar` for the edge belt), snag, rime tree, juniper;
    - slate rocks, ice blocks and shards, glowing crystal clusters, drifts;
    - two edge crags (three steep snow-capped peaks; they replaced box cliffs that read as skyscrapers) and far peaks;
    - low walls with icicles, gate pillars with runes, lantern posts, braziers;
    - warming huts (`Shade = true`), log cabins with glowing windows and smoking chimneys, a lodge, fishing huts, a jetty, props;
    - landmarks: frozen waterfall between two crag peaks, ice spire, rune stones, monolith, dolmen, cairns.
  - **Warm lights** are yellow-orange, small and dim (`P.light` 255,184,112). Strong orange point lights stained the blue-white snow pink.
  - **Map:** placed by `MapTools.SnowDecor` (`Init`, `Backup`, `Clear`, `Terrain`, `Rim`, `Roads`, `Lake`, `Hamlet`, `Grove`, `Shrine`, `PineHill`, `Clusters`, `Edges`, `Finish`; `ClearGroup(name)`) through `ArtKit.Place`. About 14.5K parts, stored with `WorldMapCapture.Capture("Snow")`.
    - **Terrain** (`D.Terrain`, column rewrites with `reshape`/`pad`): grass to snow, an ice lake in the NE basin (`D.LAKE`), flat pads in the SE hollow (`D.HAMLET_PADS`), and a snow dome with a flat top at `D.SHRINE_Y` 72 for the shrine.
    - **Base rim:** four warming huts at r 146 on the sector mids (−25°, 65°, 155°, 245°) are the Frost shelters. Low walls are tilted onto the slope (`settleWalls`). Gate pillars stand at each road.
    - **Roads:** lantern posts on alternating sides, plus a roadside per road (pines N, fences E, crystals S, cairns and a hunters' camp W).
    - **Scenes:** frozen lake with fishing huts and the frozen falls NE, woodcutters' hamlet with the lodge SE, crystal grove round the ice spire SW, frost shrine with the monolith on the dome NW, and a pine hill N.
    - **Edges:** a tall pine belt, a crag wall, and 16 far peaks (Persistent streaming).
  - **Look:** `Worlds.Snow.Lighting`: clock 15.9, ice-blue haze, cool grade, `TerrainColors` (Snow, Glacier, Ice, Rock, Slate). `LightingService` `TERRAIN_DEFAULTS` reset Glacier and Ice too. The Snow plaza (`ArenaPlaza` STYLES) is blue-grey slate with warm yellow lamps.
  - **Blizzard** (`WeatherController` `LOOK.Blizzard`): an ice-blue whiteout `Atm`, a grey-white cloud `Cover` without a sky swap (a look without `Cover.Sky` keeps the world's sky), and 420 bigger flakes a second (`Size`).
  - **Backups:** `ServerStorage.SnowDecorBackup` (old decor) and `SnowTerrainBackup` (terrain before the reshape); delete after review.
- Art direction: Swamp arena (review `docs/design-review/swamp-arena/`, plan `PLAN.md`, note `NOTE.md`):
  - **Kit:** `ServerStorage.ArtKit.Swamp` (58 models built by `MapTools.ArtKit.Swamp`, `G.BuildOnly(names)` rebuilds some). One faceted family with moss caps and hanging moss strands:
    - bald cypresses in four sizes with flat hexagonal pad crowns (`CypressEdge` is a light build for the far edge belt), mangroves on prop roots, a weeping willow, snags, giant far-edge trees;
    - reeds with cattails, lily pads, ferns, glow-shrooms in lime, violet and teal (clusters and giants);
    - blue-grey slate rocks, broken columns, low walls and planters (a green stone turned lime under the lime lights and merged with the moss);
    - totems and crooked lantern posts with lime lights, braziers;
    - stilt houses, boardwalks, a pirogue, net racks, the lantern tower, two reed-thatched stilt shelters (`Shade = true`);
    - landmarks: sunken temple, frog idol, witch hut on a stump, giant mushroom.
  - **Map:** placed by `MapTools.SwampDecor` (`Init`, `Backup`, `Clear`, `Terrain`, `Ground`, `Rim`, `Roads`, `Village`, `Grove`, `Hollow`, `Temple`, `Ponds`, `Clusters`, `Edges`, `Finish`; `ClearGroup(name)`) through `ArtKit.Place`. About 17.8K parts (the heaviest world; check on a real phone), stored with `WorldMapCapture.Capture("Swamp")`.
    - **Terrain:** dug basins with water at `D.LEVEL` (−1.8) for the lagoon (E), the temple pond (N) and the lily pond (W). `D.Ground` paints the open ground in three tones: deep moss (LeafyGrass) round the plaza and rim, olive sedge meadows (Grass, which grows blades) on the flats, wet mud between; it skips columns that hold water (smooth terrain's filled height sits about 2 studs under the visible surface, so a height test catches flat ground too).
    - **Base rim:** four thatched stilt shelters at r 146 on the sector mids (−15°, 75°, 165°, 255°) are the poison fog shelters, with low walls, planters, and totems at each road.
    - **Roads:** crooked lime lantern posts, plus a roadside per road (cypress avenue NE, fishing SE, glow-shrooms SW, totems and columns NW).
    - **Scenes:** stilt village on the lagoon with the lantern tower E, glow-shroom grove round the giant mushroom S, witch's hollow on the lily pond W, sunken temple in its pond with the frog idol N.
    - **Edges:** mossy banks at the foot of the rock wall, a belt of giant cypresses, and colossal trees beyond the boundary (Persistent streaming).
  - **Look:** `Worlds.Swamp.Lighting`: clock 16.2, an olive haze (a green band on the horizon, a warm glow toward the sun), lifted shadow fill, `TerrainColors` (Mud, LeafyGrass, Grass as olive sedge), murky teal `Water`.
  - **Poison fog** (`WeatherController` `LOOK.PoisonFog`): a dense sickly olive-green `Atm`, a cloud deck without a sky swap, and slow glowing spores. Looks can now set the particle lifetime (`Life`, so slow particles reach eye level from 25 studs up) and `Glow` (LightEmission).
  - **Backups:** `ServerStorage.SwampDecorBackup` (old decor) and `SwampTerrainBackup` (old terrain); delete after review.
- Art direction: Volcano arena (review `docs/design-review/volcano-arena/`, plan `PLAN.md`, note `NOTE.md`):
  - **Kit:** `ServerStorage.ArtKit.Volcano` (64 models built by `MapTools.ArtKit.Volcano`, `G.BuildOnly(names)` rebuilds some). One faceted family:
    - basalt column clusters with ash caps, faceted rocks with glowing seams, obsidian spires and shards, crags, volcanic plugs;
    - lava pools, vents, cracked slabs, steam vents, a geyser cone, sulphur mounds, fire crystals growing out of rock;
    - charred trees with ember cracks, ash shrubs, ember grass, ember-bloom planters;
    - basalt low walls, braziers, caged lava lantern posts, fire pillars, basalt-column rim shelters (`Shade = true`);
    - the Great Forge, smithy, anvils and casting trough; the fire temple, rune obelisks and banners; the dragon skull, ribs, vertebrae and bones;
    - concave far volcanoes with lava streams down the ridges.
  - **Map:** placed by `MapTools.VolcanoDecor` (`Init`, `Backup`, `Clear`, `Terrain`, `Ground`, `Rim`, `Roads`, `Forge` + `LavaLake`, `Springs` + `PoolSteam`, `Temple`, `Graveyard`, `Clusters`, `Edges`, `Finish`; `ClearGroup(name)`) through `ArtKit.Place`. About 12.4K parts, stored with `WorldMapCapture.Capture("Volcano")`.
    - **Terrain:** a dug lava lake in front of the forge shelf (E), the springs' basin with turquoise water and the geyser terrace (S), the temple plateau (W) and an ash hollow (N). `D.Ground` paints ash flats, basalt slopes, rust on the hills, cooled lava in the low ground and sinter only round the springs. `basin` keeps underwater floors 3 studs under the surface (smooth terrain draws its surface about 2 studs above the fill), and `reshape` keeps water above a repainted surface.
    - **Base rim:** four basalt-column shelters at r 146 on the sector mids (15°, 105°, 195°, 285°), braziers, low walls, planters, and fire pillars at each road mouth.
    - **Roads:** ash tracks with caged lava lanterns on alternating sides.
    - **Scenes:** the Great Forge above a lava lake of concentric glowing rings, crust rafts and a basalt shore (E); a turquoise spring pool in a sinter bowl with steam and a glow, sulphur mounds, steam vents and the geyser (S); the fire temple at the end of an obelisk avenue (W); the dragon graveyard with a 2.6× horned skull in profile (N).
    - **Edges:** obsidian spires and a crag on the mountain wall, a charred belt in front, and five far volcanoes scaled to clear the ridge (Persistent streaming). At Automatic graphics quality the play client draws nothing past about 500 studs, so the wall and the far volcanoes only show at higher settings; lower settings show the red skybox horizon.
  - **Look:** `Worlds.Volcano.Lighting`: dusk at 15.2 under a smoky orange skybox (free Creator Store model 84076764828389), a cool violet ambient, low environment light, near-black `TerrainColors` (Basalt, Rock, Slate, Ground, Asphalt, CrackedLava, Mud, Limestone, Sandstone) and turquoise `Water`. `LightingService` `TERRAIN_DEFAULTS` reset Basalt, CrackedLava and Asphalt too.
  - **Lava rivers** (`Mechanics.LavaRivers`): a thick body sunk into the ground with a broken brighter seam, dark crust banks, tapered ends, lights and embers. Data `MinR`/`MaxR`, `MinLen`/`MaxLen`, `MaxRise` (never over a hill) and `Avoid` (the four scenes); rivers keep 50 studs apart.
  - **Eruption** (`WeatherController` `LOOK.Eruption`, `Mechanics.Eruption` `Duration` 9 s): a grey-brown ash haze and glowing embers; the world's sky is kept.
  - **Backups:** `ServerStorage.VolcanoDecorBackup` (old decor) and `VolcanoTerrainBackup` (old terrain); delete after review.
- `Mechanics.Heat.Stop` clears `HeatExposed`, so the Desert's "Scorching sun!" pill no longer stays up in the next world's run.
- **Expansion 3 and lantern families** (2026-12-15, review `docs/design-review/item-pool/`):
  - **Items:** back above 150 after the traps went: 81 turrets + 70 structures = 151. The seven new structures are:
    - Bogfire Lantern: Legendary, the Swamp's third exclusive.
    - Aurora Deck: a Mythic platform.
    - Sunfall Beacon: a Divine lantern.
    - Prismatic Rampart: a Celestial wall.
    - Nova Lantern: a Cosmic lantern.
    - Nebula Dais: a Cosmic platform.
    - Paradox Barrier: an Infinite barricade.
  - **Lantern shapes:** `ItemModels` picks a family from the name (`lanternFamily`, builders in `LANTERN`):
    - Post: Lantern Post, Spirit Lantern.
    - Mushroom: Glowshroom Lantern.
    - Shrine: Stone Lantern Shrine (stone garden lantern).
    - Jar: Bogfire (crooked post with a firefly jar).
    - Obelisk: Beacon, Obelisk, Sunfall (stepped spire with a fire bowl; sun rays from Divine up).
    - Star: Everlight, Nova (crystal pillar with a caged star).
    - Lighthouse: Lighthouse Beacon (striped tower).
  - **Lamp light:** a soft pool, `LightRadius × GameConfig.Lantern.LightRangeFrac` clamped to `LightMin`–`LightMax`, at `LightBrightness`. The gameplay radius is the build ring; the old 60-stud lights flooded daylight grass.
- **Coins merge (D17):** `Services.Wallet` holds the only currency; `ProgressionService` lost every Cash payout (CashFor, GiveCash, PayOut, BeforeRelease hook) and pays the world-clear bonus in Coins; `RunPlayerService` adds kill / wave Coins through the Wallet (no `SharedCoins` pile, no per-run Coins); `GameConfig.Coins` replaced `GameConfig.Cash` and `Run.StartingCoins`; client `ProfileController.Coins()`, the HUD `CoinsBlock` (`Data.UI.Hud.Coins`), and Coin icons in every menu. `RunPlayerService:Sync` also runs in the lobby (lobby Luck under the Coins).
- **Performance pass** (user request 2026-12-15, "the game is so laggy"; numbers and screenshots in `docs/design-review/perf-pass/`):
  - **Baked monster kits:** `ServerStorage.MapTools.MonsterKitBake` merges each kit's visual parts per bone into unions (Neon apart, so it keeps its glow), then folds the biggest union into its invisible bone (joints rewritten so they don't move, names kept, so clips, procedural animation and ragdolls are unchanged). 9,659 parts over 102 kits became 1,020. Run `require(game.ServerStorage.MapTools.MonsterKitBake:Clone()).BakeAll()` after `VoxelMonsterBuilder.KitAll()` or MonsterKitPrep; baked kits carry `Baked`/`Folded` and are skipped. The unbaked kits are in `ServerStorage.MonsterKitBackup` (`.Restore()` puts them back; delete after review).
  - **Animation:** `EnemyAnimController` poses joints with `Motor6D.Transform` (see Notes) on a tighter budget (see Voxel monsters, Animation rate).
  - **Ragdolls:** at most 6 pieces each, in a collision group that doesn't collide with itself (see Death ragdoll).
  - **Server:**
    - `EnemyService:GroundY` caches ground heights on a 2-stud grid (cleared by `PrecomputePaths` at each run start).
    - Crowd spacing runs at `Horde.Separation.Rate` (30/s).
    - Monsters farther than `Horde.FarMove.Distance` (150) from every player move their model every `Every` (2) frames; they still walk every frame.
  - **Lobby:** the museum exhibits, train cars and dice shop dice are welded to one anchored root each on the client, and only the roots are moved (`BulkMoveTo`). The train stops past 260 studs from the camera, and rarity text on world plaques (SurfaceGui / BillboardGui) stops animating past 140 studs (`RarityText`).
- Client contract: `ReplicatedStorage.RunState` attributes (State, Wave, WorldName, PlayersAlive/PlayersInRun, EnemiesAlive, NextWaveAt, IsNight, BossName/Health/Max, IsStudio, Players). `ReplicatedStorage.Remotes`: `RunRequest` ("StartSolo" Studio-only, "Restart"), `DebugRequest` (Studio-only: KillAll, SkipWaves n, SkipToBoss, HurtPlayers f, ToggleNight, SpawnEnemy "id [count] [spawnName]"), `Announce` (WaveStart, BossSpawn, Night, GameOver, Cleared, SecondWind, ReviveOffer, Revived).
- UI: StarterGui `HUD`, `Banner`, `StartScreen`, `GameOverScreen`, `DebugPanel`; logic in `Controllers/*Controller` started by `StarterPlayerScripts.ClientMain`.
- Outside Studio a run auto-starts on first join (`GameConfig.Run.AutoStartOutsideStudio`) until the lobby exists.
- Universal structure connections (D9): `PlacementRules.Connects/Snap`, seams in `PlacementService`, all connectable sides glow in build mode (`BuildController`).
- Turret DPS = 11 × N^0.45 × role DpsMult × 3 (fire rate ×2, damage ×1.5; D8, `Data.TurretRoles`). Enemy HP at wave w = base × HealthGrowthPerWave^(w−1) (world 1: 1.108); game logic applies boss/night multipliers.

### Notes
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
- **Performance rules** (measured in Studio 2026-12-15, `docs/design-review/perf-pass/`):
  - **Pose joints with `Motor6D.Transform`, never `C0`:** a C0 write costs ~13 µs, a Transform write ~0.4 µs. An Animator overwrites Transform only on joints of tracks that are playing.
  - **Parts cost every frame:** moving an anchored assembly costs about 1 µs per part on the server, plus physics and drawing on every client. Keep moving models (monsters, animated props) to few parts: merge with unions, weld to one root and move only the root (`BulkMoveTo`), never `PivotTo` a many-part model every frame.
  - **Ragdoll pieces must not collide with each other:** pieces joined at a joint overlap and the physics solver fights them (~1 ms a ragdoll).
  - **Measuring:** Studio sometimes holds the play window at exactly 15 fps (66.7 ms frames, even with nothing in the scene), so compare the script profiler (`ScriptProfilerService` from the MCP) and `Stats` (PhysicsStepTimeMs, RenderCPUFrameTime, HeartbeatTimeMs) instead of whole frame times. `@rbx/LibMP` only keeps a frame or two under heavy load.

## Progress

- [x] Setup: Studio folder structure created
- [x] Phase 1: Foundation (number formatting, all data modules with starter content, DataStore player profile)
- [x] Phase 2: World 1 map and combat basics (Grasslands map, Core, pathfinding enemy, waves, boss every 10 waves, base health, game over)
- [x] Phase 3: Rolling (Coins, roll formula D1, multiplier chain D2, inventory, luck-scaled reveal, Auto Roll pity D3, selling)
- [x] Phase 4: Turrets and structures (placing turrets with one-per-type rule D4, attracting walls, snapping fortress rooms, room-mounted turrets)
- [x] Phase 5: Weapons (melee and ranged, player health, respawning)
- [x] Phase 6: Permanent progression (Cash, Dice Shop, upgrade tree, Item Index, checkpoints, wave-100 clear, world unlocks)
- [x] Phase 7: Augments, mutations, traits, Trait Rerolls, Lucky Spin
- [x] Phase 8: Lobby and co-op (party pads, world limits, reserved-server teleport, co-op presets, shared Coins pile + base terminal D5, difficulty scaling)
- [x] Phase 9: World 2 — Desert
- [x] Phase 10: World 3 — Snow
- [x] Phase 11: World 4 — Swamp
- [x] Phase 12: World 5 — Volcano
- [x] Phase 13: World 6 — Ocean islands
- [x] Phase 14: World 7 — Haunted forest
- [x] Phase 15: World 8 — Sky realm
- [x] Phase 16: Item expansion to 150+ items
- [x] Phase 17: Polish (animations, particles, SFX, music)
- [x] Phase 18: Monetization and shop UI
- [x] Phase 19: Rebirth
- [x] Phase 20: Full QA and report

## Quality pass (requested 2026-12-13)

Goal: replace the cheap look with a polished, stylized one. Work through the items in order. After each item: playtest with the MCP, fix Output errors, back up to `src/`, commit and push. **Do World 1 (Grasslands) to a high standard first, then stop for the user's review** before applying the same standard to Worlds 2–8. Subagents by job: ui-builder, vfx-builder, model-builder, audio-designer, lighting-artist (strongest model for build work). Icons: Creator Store images where possible; generated PNGs go in `assets/icons/` (see "Needs the user" for bulk import).

| # | Item | Grasslands | Worlds 2–8 |
|---|---|---|---|
| 1 | Lighting per world: Future lighting, Atmosphere, Sky, Bloom, ColorCorrection, SunRays, subtle DepthOfField, shadows; bright, saturated, stylized, distinct palette; settings stored per world in `Worlds` | | [x] | [ ] |
| 2 | Models: chunky low-poly Core, turrets (base + rotating head + aiming barrel), walls, rooms, enemies with walk animations, distinct bigger bosses, weapons, co-op wooden shop; rarer items fancier (trim, glow, particles by tier); environment props (trees, rocks, flowers, fences, grass) | [ ] | [ ] |
| 3 | Build mode: BUILD button + hotkey B, ghost follows cursor/touch, green/red validity, grid snap, rotate (R + mobile button), turret range ring while placing, room snap points highlighted, mobile confirm/cancel, place sound + dust puff | [ ] | — |
| 4 | Range and info: tap a placed turret → range ring + stats card (name, rarity color, mutation, trait, damage, fire rate, range, kills) + Sell / Pick up; health bars over enemies, structures and the Core; floating damage numbers | [ ] | — |
| 5 | UI overhaul: one theme (rounded panels, UIStroke, gradients, readable font, rarity colors), icon + label on every button, HUD with icons (wave, Coins, Core health, Luck, chain), tooltips (hover / long-press), open/close and press tweens, phone-checked in the Device emulator | [ ] | — |
| 6 | VFX: muzzle flashes, projectiles with trails, hit sparks, enemy death poof + coin burst, Core damage flash, boss entrance, wave start banner, rarity-colored reveal effects, subtle camera shake on big hits | [ ] | [ ] |
| 7 | Audio: SFX for every action (roll, reveal per tier, place, sell, shoot per turret type, hit, enemy death, boss roar, wave start, UI clicks, error buzz), music per world + boss track from the free Creator Store, volume settings | [ ] | [ ] |

## Luxury pass (requested 2026-12-13)

Starts right after the Quality pass for Grasslands (no waiting for review; Worlds 2–8 get the Quality standard after the user reviews Grasslands). Work through the sections in order; after each section: playtest with the MCP, fix Output errors, back up to `src/`, commit and push. Subagents: ui-builder, vfx-builder, lobby-builder, audio-designer, progression-builder. All new numbers (rewards, timings, quest goals) go in data modules. Everything must work on mobile. When done: add test steps to Testing and tell the user it's ready to review.

- [x] **1. Roll presentation (2D/UI, no 3D die):** rarity-scaled build-up (screen dims, roll UI glows in the tier color, music ducks, heartbeat, burst); a color, particles, sound and banner style per tier (Infinite = reality tearing open); near-miss teases that flicker through rarer tiers before landing (visual only); big glowing chain multiplier that grows and pulses per step, music pitch rising with it.
- [x] **2. Premium lobby:** floating island hub plaza with fountain, music and lighting, party pads built in; walk-in Dice Shop (dice spinning on glowing pedestals, walk-up card with name, Luck, price, roll-effect preview); Item Index museum (collected items on stands, rarest at the back, missing ones as dark silhouettes, per-player); glowing leaderboards (rarest pull, highest wave, rebirths; OrderedDataStore); a giant world portal per world showing its biome, locked worlds sealed.
- [x] **3. Combat feel:** hit-stop on boss hits and big kills; coins fly from enemies into the Coin counter with tick-up and "ching"; turrets idle-scan, recoil, glow when augment-powered; Core cracks as health drops, alarm below 25%, red pulsing screen edge; wave transition camera sweep to the enemy spawns, big wave banner, boss name card.
- [x] **4. UI polish:** number tweens for Coins, Cash, Luck; rarity frames on every item (animated gradient borders for Mythic+); slide-in toasts ("+1 Index entry!", "Checkpoint saved"); hover tick, press click, error buzz on every button; loading screen with logo, tips and an animated roll icon.
- [x] **5. Progress you can feel:** daily login streak with escalating rewards and a calendar UI; quests and achievements with rewards and Roblox badges (placeholder badge ids in config, listed in "Needs the user"); titles over the head (from Index completion and achievements) and roll effect skins; world clear ceremony at wave 100 (fireworks, slow motion, "WORLD CLEARED" cinematic, next world's portal unlocks in the lobby).
- [x] **6. Small details:** footstep sounds by surface; ambient sounds per world (birds, wind, waves); music that intensifies on boss waves; smooth camera transitions into and out of build mode; optional photo mode (hide UI, free camera) after a Legendary or rarer pull.

## Reference pass (requested 2026-12-13)

The user sent a phone recording of a popular roll game and asked to match its feel. Copy the layouts and animation feel, not its names or art. Weapons are removed: turrets and structures only.

- [x] **Weapons removed** everywhere (data, services, controllers, UI, augments, quests, checkpoints); item pool refilled to 150+ with new turrets and structures.
- [x] **Roll presentation:** results show top-centre (gem behind the 3D item, tilted "1 in N", name), snappy pop; FOCUS mode (HUD hidden, bigger centred roll); luck multipliers pop as badges and stack in a row beside the roll, used up when an item lands.
- [x] **HUD placement:** bottom BAG / ROLL / BUILD bar, big Cash bottom-left, glossy left tiles, Claim pill + gear top-right, featured offer with spinning rays, boost timers; Settings in the reference format.
- [x] **Daily Rewards** in the reference format (red header, Day 1-6 grid + big Day 7 tile).
- [x] **Rebirth + Rebirth Stats:** current ➜ next multipliers, requirement bar, Rebirth Points spent on stat rows with Reset.
- [x] **Upgrades:** full-screen pannable hex tree (one hex per level, branches from Start, bought / buyable / ? states).
- [x] **Index:** 4-column grid of animated 3D items with rarity borders and "1 in N", mutation tabs, filters, tooltip card.
- [x] **Turret tier VFX:** particles, auras and light that grow with rarity on placed turrets and structures; extra eye candy.

## Art direction pass (requested 2026-12-13)

Hand-crafted world art to `docs/art-direction.md` and the Design quality bar: an asset kit per world, composed vignettes per lane, edge framing, lighting day + night, phone check, review screenshots in `docs/design-review/<world>-arena/`.

- [x] World 1: Grasslands
- [x] World 2: Desert
- [x] World 3: Snow
- [x] World 4: Swamp
- [x] World 5: Volcano
- [ ] World 6: Ocean islands
- [ ] World 7: Haunted forest
- [ ] World 8: Sky realm

## Feel pass (requested 2026-12-14)

The user sent a new recording of the reference roll game. Study its UI, fonts, icons, small animations, sounds and haptics, and make the daily rewards give more than Cash (boosts and a free rebirth on Day 7). Study notes: `docs/design-review/feel-pass/STUDY.md`.

- [x] **F1 Daily rewards:** boosts, rerolls, spins and a Day 7 free rebirth; reference-format calendar.
- [x] **F2 Boosts:** 5 potions, Boosts menu, a HUD timer per boost, timers only in solo runs, spin tickets.
- [x] **F3 Menu motion:** spring open, background blur and camera ease-in, top pills hide, bottom bar slides away.
- [x] **F4 HUD look:** saturated glossy tiles, bevelled pills, rocking offer and a rainbow Luck line; the last old-style windows (augment picker, owned-augments strip, revive offer, lobby walk-up card, build tray) restyled to the reference headers (`docs/design-review/feel-f4/`).
- [x] **F5 Sound and haptics:** every action has a sound; `HapticEffect` feedback on supported devices; a Vibration setting. `HapticController` + `Data.Haptics`, Settings > Vibration, placing; then an audit of every action: vibration for every sound in `Haptics.BySound`, menu open/close sounds, reward toast chimes, countdown ticks.

## Phase 20: QA report (2026-12-13)

How it was tested: MCP playtests of every phase (lobby → pad → run in each of the 8 worlds), Output checked for errors after each, plus two read-only reviews of the exported code: a server exploit audit and a numeric balance model (Python, real data and formulas). Two-player co-op could not be driven from the MCP (one client only), so co-op was tested with a forced co-op flag and by code review.

### Bugs and exploits found and fixed
1. **Rebirth spam (critical):** after one world-8 clear, Rebirth could be called again and again for unlimited Luck/Cash. Now each rebirth needs a fresh last-world clear (`data.RebirthReady`, set on clear, used up by the rebirth).
2. **Pick up + place healed items:** picking up a damaged wall/turret and placing it again restored full health. Items now keep their damage (`HealthFrac` on the bag entry and in checkpoints).
3. **Save race on leave:** a late autosave/checkpoint save could re-lock a profile after the release write, locking the player out for 5 min. Non-release saves are now cancelled once a release starts.
4. **Unpaid Cash on leave / shutdown:** leaving mid-run (or a server closing) lost Cash for the waves since the last payout. `DataService.BeforeRelease` hooks now pay it (matches D5 for co-op leavers).
5. **Late arrivals turned co-op into solo:** a party member arriving after the run started made the run solo (personal boosts, solo checkpoints, 1x difficulty). The party size from the teleport data now counts.
6. **Co-op shared pile could go negative** (late joiner with a stale Coins value) — spending now checks the pile; joiners mirror it.
7. **Co-op Coins were multiplied by the player count** (each kill/wave reward was added to the shared pile once per player). Now added once.
8. **Auto Roll drained the co-op pile from anywhere:** in co-op every roll, auto included, needs the base shop.
9. **Mounting on a teammate's room** locked it in place for its owner; you can now only mount on your own rooms.
10. **Any co-op member could restart / pick the world** after game over; now only the party leader (others when the leader is gone).
11. **Infinite aim vector** made weapons broadcast NaN positions; capped.
12. **No rate limits** on Shop, Profile, Equip/Unequip, Pickup, Meta, RunUpgrade, Monetization requests: shared `Services.RateLimit` added.
13. **ProcessReceipt** returned PurchaseGranted even when the save failed; now returns NotProcessedYet so Roblox retries (no double grant: the receipt id is remembered).
14. **AudioController** tried to set `SoundService.DefaultListenerLocation` from the client (not allowed) and failed to start: set once in Studio instead.
15. **PartyService** crashed starting an in-place run after the party-size change (snapshot had no member list): fixed.

### Balance changes (data only)
The model showed the Core died on the first boss (wave 10) in every world, enemy HP outgrew turret damage from wave ~30, world 5–8 wave 1 killed an undefended Core in 15–35 s, a full run took 3.5 h, and the top 12 dice were unaffordable.
- `Worlds.<w>.Waves.BossHealthMult` 10 → 2.5; `HealthGrowthPerWave` 1.108–1.136 → 1.03–1.044; `BreakSeconds` 20 → 10; `MaxWaveSeconds` 150 → 90; `CoreHealth` ×3.
- `GameConfig`: `Run.StartingCoins` 100 → 300, `Run.FirstWaveDelay` 15 → 40, `RollCost.Growth` 1.04 → 1.025, `Cash.PerWave` 10 → 25, `Cash.WorldMultiplier` 3 → 4.
- Enemies of worlds 5–8: Health ×0.7/0.6/0.5/0.4, CoinReward ×0.3; Damage ×0.8 (Swamp), ×0.5/0.35/0.25/0.2 (worlds 5–8).
- Dice: Stone 150 → 100, Iron 400 → 250, Moonstone…Infinity prices ×0.02.
- Removed the unused `Worlds.<w>.CashMultiplier` keys (the code never read them).
- Model result after the changes: median run reaches wave ~60–70 with bare turrets only (no augments, walls, mines or run upgrades, which add roughly 1.5–3x), so wave 100 should be reachable; this needs real playtesting.

### Verified in playtests
Lobby music and world music; Sky Realm (low gravity 80, enemies reach the Core over the bridges); Haunted Forest ghosts walk past walls without damaging them; darkness: no shots without a lantern, full 30-stud range with one; monetization test grants (slots 50, reveal 0.6 s, Auto Roll toggle rolls, banked revive used once per run, revive offer + purchase); rebirth (refused before a clear, resets Cash/dice/upgrades, Luck x1.5 in the next run, refused again until the next clear).

### Known issues / left for the user to decide
- **Checkpoint Continue can be repeated** after every game over with the same saved bag (the design allows continuing). Since D17 it no longer restores Coins, so it can't be used to farm them.
- **Range checks trust the character position** (weapon range, base shop range, pads, placement anywhere within the buildable radius). A teleport exploiter can bypass them; Roblox's Server Authority mode (Workspace.AuthorityMode = Server) would fix this but needs the user to turn it on and a movement rework.
- **Divine+ items (N ≥ 1e15)** remain practically unobtainable without rebirths stacking Luck; intended as long-term chase items.
- Placed items that stream in may replay the place sound/dust on clients; enemies reaching the Core show a death puff.
- Sky Realm flyers cross gaps at Y≈0. Placing over a sky gap should be refused by PlacementRules (no ground found) but was not playtested.
- Two-player co-op (shared pile, base shop, leader restart) still needs a real multi-client test (Test > Clients and Servers, 2 players).
- Sky Realm check after tuning: Luck 75 (well below a typical world-8 player), 3 turrets from the starting Coins and no further rolls: wave 3 reached with the Core at 73%.

## Needs the user

- **Save the place** in Studio (File > Save to File) regularly. The map and UI are not in the `src/` backup.
- **Real saving:** publish the place and turn on Game Settings > Security > Enable Studio Access to API Services. Until then DataService uses in-memory saves.
- **Lighting technology:** select Lighting in the Explorer and set **Technology = Future** in Properties (scripts can't set it). The Quality-pass lighting is tuned for it.
- **Monetization ids:** create the game passes (2x Coins, Quick Roll, +20 Slots) and developer products (Luck Potion, 3 Luck Potions, 5 / 20 Trait Rerolls, Revive) on the Creator Dashboard; there is no Auto Roll pass or product any more (Auto Roll is free). Do this after publishing and put their ids in `ReplicatedStorage.Shared.Data.Monetization` (all are 0 now; the shop shows TEST buttons in Studio and "Coming soon" live until then).
- **Teleporting to run servers** only works in a published game (Studio playtests start the run in place). Test co-op teleports in a live server with friends after publishing.
- **Badges:** create these 13 badges on the Creator Dashboard after publishing and put their ids in `ReplicatedStorage.Shared.Data.Badges` (all 0 now = skipped; already-earned ones are awarded on the player's next join): Welcome ("Welcome, Defender": first join), FirstBlood (defeat 100 enemies), Slayer (defeat 10,000 enemies), Roller ("High Roller": roll 1,000 times), EpicPull (roll an Epic item), MythicPull (roll a Mythic item), CosmicPull (roll a Cosmic item), Survivor (reach wave 50), FirstClear ("World Breaker": clear world 1), AllClear ("Realm Conqueror": clear all 8 worlds), Reborn (first rebirth), Collector (complete 50% of the Item Index), Loyal ("Loyal Defender": 7-day login streak).
- **Character Controller Library (recommended by Roblox for movement):** after saving, select it in Avatar Settings > Movement. Until then walking/sprint speed uses Humanoid.WalkSpeed with values from `GameConfig.Player`.

## Testing

### Phase 1: Foundation
1. Press Play. Output shows the in-memory save warning, then `[Main] Server started`, no red errors.
2. Explorer > Players > your player > Attributes: `DataLoaded` is checked.
3. Stop, then in the Command Bar: `local u=game.ReplicatedStorage.Shared.Util print(require(u.NumberFormat).Short(1234), require(u.NumberFormat).Odds(2.5e6), #require(u.ItemCatalog).All)` prints `1.23K 1 in 2.5M 30` (item count grows in later phases).

### Phase 2: World 1 map and combat basics
1. Press Play, PLAY > PLAY SOLO. Press START WAVE 1. The countdown runs, then wave 1: enemies leave the gates, walk in and hunt you; your health bar in the wave card drops when they hit you.
2. **DEBUG** panel (left edge): **Kill all** ends the wave and starts the break; **Next boss** jumps to wave 10 (boss banner + red boss bar); **Toggle night** darkens the sky and shows the moon; **Kill me** shows the game over screen (**Hurt me 25%** takes a quarter of your health); **Play Again** restarts.
3. Test > Device: pick a phone; the HUD scales and stays readable.

### Map rework (all-worlds Map rules)
1. Press Play, start a run, fly the camera around: hills, peaks, valleys and edge mountains; the area around the map centre is flat with a stone plaza; dirt paths lead to 4 gates at the edges.
2. Enemies walk on the ground (not floating or buried) along the paths toward the centre and then chase you.
3. Hold Shift (or the RUN button on a phone in Test > Device) to sprint.
4. Solo runs have no BASE SHOP stall near the plaza. To see it: Test > Clients and Servers, 2 players, start a run; the wooden stall appears ~46 studs from the map centre, facing it.

### Phase 3: Rolling
1. Start a solo run. The roll bar shows at the bottom: Coins, Luck, ROLL (cost), bag and Odds.
2. Press ROLL: the item reveal pops up with name, tier, mutation, trait and "1 in N". Coins drop by the cost. With too few Coins a "Not enough Coins" toast shows.
3. Some rolls land on "xN LUCK!": the chain badge shows the multiplier for the next roll; the next item resets it to x1.
4. DEBUG > **+1K coins**, then **Luck x1M** and roll: a "1 in 1K+" pull (for your Luck) plays the full-screen cutscene; from "1 in 1M+" everyone in the server also gets a message. Press Luck x1M again to turn it off.
5. Bag: select items and **Sell selected**, or **Sell all Common**: Coins go up, items disappear.
6. Odds: lists every item's "1 in N" at your current Luck; the Skip setting at the top hides small reveals below the chosen odds.
7. Auto Roll is free and on by default: in a run, Coins are spent and items arrive by themselves, one roll per reveal, whenever you can afford one. The AUTO button at the left of the roll bar (green ON / grey OFF) pauses and resumes it (remembered between sessions); manual ROLL still works while paused. No "Auto Roll" result ever appears and the SHOP has no Auto Roll items. In co-op it only rolls near the BASE SHOP ("Auto Roll paused: go to the BASE SHOP" otherwise).

### Phase 4: Turrets and structures
1. Start a solo run, roll until you have a turret and a structure (DEBUG > +1K coins helps). Open the bag: turret/structure cards have a **PLACE** button.
2. PLACE starts build mode: a see-through ghost follows the mouse (on a phone, tap/drag the ground). Green = OK, red = not allowed, with the reason shown (too far, too steep, in the way, too close to a gate). Press **ROTATE** (or R), then **PLACE** (or click). **CANCEL** (or Q) leaves build mode.
3. On a slope the item stays level and stands on a stone foundation.
4. Place a room (Timber Shack). Place a second room next to it: it snaps edge to edge. While placing a turret, yellow markers show free roof/wall slots on rooms; move onto one to mount the turret there.
5. Place a second turret of the same type: it places too (any number of the same turret, up to your turret cap, D4). The build tray no longer stamps placed types "PLACED".
6. Put a fence on an enemy path and a hay bale near it: enemies stop and attack the fence, and walk over to the hay bale when they pass within its attract range. Health bars show on damaged items; destroyed items are gone.
7. Turrets turn and fire at enemies in range (lightning chains, frost slows, cannon splash).
8. Click/tap one of your placed items: a panel shows its health and a **Pick up** button that returns it to your bag.

### Phase 5: Weapons
1. Start a solo run and roll until you get a weapon (bag shows an **EQUIP** button on weapon cards). Equip it: it appears in the hotbar (up to 3). The bag's Equipped strip has **UNEQUIP** to put it back.
2. Select the weapon in the hotbar and click (PC) or tap (phone) near enemies: melee swings hit enemies in front of you; ranged weapons shoot the enemy under the cursor, or auto-aim on touch.
3. Kills give Coins like turret kills.
4. Stand next to enemies: they attack you (your health bar drops); walk away and they go back to their path. Out of combat your health regenerates after a few seconds.
5. Let enemies kill you: a "Respawning in 5" countdown shows, you respawn at the base and still have your equipped weapons.

### Phase 6: Permanent progression
1. Press Play. The gold Coins readout bottom-left shows 300 (in-memory saves start fresh each playtest until the place is published).
2. Start a solo run, DEBUG > **+5 waves** until wave 25 starts, then **Kill all**: "Checkpoint saved at wave 25" appears.
3. Open **DICE**: buy Stone (100 Coins) → it equips and the line under the Coins reads "Luck x2". Open **UPGRADES**: buy Luck I → Luck goes up 20%.
4. Open **INDEX**: rolled items show with their counts, unrolled ones are "???"; the Rewards tab shows section progress.
5. DEBUG > **Kill me** for game over. The game-over screen shows **CONTINUE FROM WAVE 25**: it restores wave 25 with your bag, placed turrets/structures and Run Shop levels; your Coins are whatever you have now (they are not rolled back).
6. Clearing wave 100 (DEBUG > +5 waves repeatedly, then Kill all at wave 100) shows WORLD CLEARED and unlocks world 2 (worlds 2–8 are built in Phases 9–15).

### Phase 7: Augments, mutations, traits, Trait Rerolls, Lucky Spin
1. Start a solo run, DEBUG > **Next boss**, then **Kill all** (repeat until the wave ends) to clear wave 10: the run pauses and 3 augment cards appear with a countdown. Pick one; it shows in the AUGMENTS strip under START WAVE. Not picking in time picks one at random.
2. Try a few: Fortune's Favor raises Luck in the roll bar; Wave Gift shows FREE (1) on ROLL at each wave start; Clearance Sale lowers the roll cost; Second Wind gets you back up once when you would be defeated ("SECOND WIND!" banner).
3. Mutated items (Golden/Rainbow/Shadow/Void) show particles and tinted models when placed, and their stats are multiplied. Each item card shows its trait.
4. DEBUG > **Rerolls+potion+Coins** gives 3 Trait Rerolls, 1 Luck Potion and 5K Coins for testing. **SPIN** (left menu): spin the wheel once; the prize is added (Coins, Trait Rerolls or potions). The button then shows the time until the next spin.
5. With a Luck Potion, tap the potion button: "2x Luck" timer starts and Luck doubles.
6. With Trait Rerolls, open the bag and tap 🎲 Trait on an item: it gets a new trait.

### Phase 8: Lobby and co-op
1. Press Play: you spawn on the lobby island; a green **PLAY** button sits bottom-centre (no party pads). The roll bar is hidden.
2. PLAY > **SOLO**: pick a world (locked worlds show a lock and "Clear world N"), **Fresh start / Continue · wave N**, **PLAY SOLO**. PLAY > **WITH OTHERS**: open parties in this server with JOIN, or pick 2/3/4 players and **CREATE PARTY**: your party view shows member slots (you with a crown), size, INVITE, LEAVE and START (needs 2+ players).
3. Solo starts right away; a party's **START** runs a 5 s countdown ("CANCEL" stops it). In Studio the run starts on the map right away (a published game teleports the party to a reserved server).
4. In a solo run, the gold **Run Shop** tile in the left rail (or a tap on the Coin chip) opens the RUN SHOP (buy Vitality: your max health goes up).
5. Game over → **LOBBY** button: you are back on the lobby island.
6. Co-op (Test > Clients and Servers, 2 players: one creates a party from PLAY > WITH OTHERS, the other JOINs it, the leader presses START): the BASE SHOP stall appears near the plaza with a billboard. Coins are one shared pile. ROLL only works near the shop ("Roll at the BASE SHOP" hint otherwise); the BASE SHOP button opens the RUN SHOP, paid from the shared pile. Enemies have 1.75x health.

### Phase 9: World 2 — Desert
1. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO, pick world 2 (Desert) and PLAY SOLO. The map changes to sand dunes with cacti, mesas and sandstone gates; the sky is warm and hazy.
2. Stand in the open during a run: the red "Scorching sun!" pill shows and health slowly drops (no regen while it burns). Walk under one of the four shade pavilions on the base rim (e.g. 146 studs north of the centre) or into a placed fortress room: the pill disappears and damage stops.
3. Every 70–130 s a SANDSTORM blows (banner, sandy fog and particles for 25 s): turrets shoot only at 60% range.
4. Desert enemies (Dune Scuttler, ...) walk in from all 4 gates and hunt you; bosses every 10 waves. Desert-only items (Scorpion Stinger, Sandstone Bulwark, Dune Scimitar) show in Odds.
5. Lobby/Game over → a Grasslands run loads the Grasslands map again.

### Phase 10: World 3 — Snow
1. DEBUG > **Unlock worlds**, PLAY > SOLO, pick world 3 (Snow) and PLAY SOLO: snowy peaks, pines, frozen ponds, icy gates with blue portals.
2. Stay outside: the "❄ Frost N%" pill rises slowly; during a BLIZZARD (banner, white fog, snow) it rises fast. At 40% you walk slower, at 80% you take damage.
3. Step under one of the four warming huts on the base rim (between the roads, 146 studs out) or into a placed fortress room: Frost drops back to 0 and the slow ends.

### Phase 11: World 4 — Swamp
1. DEBUG > **Unlock worlds**, pick world 4 (Swamp) and START: a flat murky bog with ponds, mossy trees, mushrooms, stilt huts and green gate portals.
2. Place a wall or fence on the ground: it slowly sinks and its health bar drops. Place a Stilt Platform (or Cypress Raft): it doesn't sink, and things mounted on it are safe.
3. During POISON FOG (banner, green fog) standing outside hurts you ("Poison fog" pill); step under one of the four thatched stilt shelters on the base rim (between the roads, 146 studs out) or into a placed room to stop it.

### Phase 12: World 5 — Volcano
1. DEBUG > **Unlock worlds**, pick world 5 (Volcano) and START: dark basalt land, smoky orange sky, a glowing caldera on the east edge.
2. Three glowing lava rivers with dark crust banks cross the low ground between the plaza and the edge, never through the four scenes; they move to new places every wave. Standing on one burns you fast; structures on them lose health.
3. Every 35–70 s an ERUPTION (banner, a grey-brown ash haze and glowing embers drifting down): red warning rings appear, then lava rocks fall. About half aim at your placed things (a Stone Keep loses a quarter of its health per hit); players in a ring take damage.
4. Volcano enemies hit hard; build defenses quickly (DEBUG > +1K coins helps).

### Phase 13: World 6 — Ocean islands
1. DEBUG > **Unlock worlds**, pick world 6 (Ocean Islands) and START: a main island in a tropical sea, spawn islands joined by causeways, low sandy beaches, a lighthouse and a shipwreck.
2. Place a wall on a low beach (e.g. 220 studs west, 120 north of the centre), one on the main island, and a Stilt Platform on a beach.
3. DEBUG > **+5 waves** to reach wave 5: "HIGH TIDE in 10 s!" banner, then the sea rises. The beach wall is destroyed; the island wall and the platform survive. The water goes back down after ~40 s.

### Phase 14: World 7 — Haunted forest
1. DEBUG > **Unlock worlds**, pick world 7 (Haunted Forest) and START: it is night, with dead purple trees, gravestones, glowing mushrooms, wisps and purple crypt gates.
2. Turrets shoot only at half range. Roll/give a lantern (Glowshroom Lantern or Spirit Lantern) and place it near your turrets: turrets within its light radius get their full range back.
3. Ghost enemies (Wisp Wanderer, Banshee Caller, the Crypt Sovereign boss) walk straight through walls instead of attacking them.

### Phase 15: World 8 — Sky realm
1. DEBUG > **Unlock worlds**, pick world 8 (Sky Realm) and START: floating marble islands above a sea of clouds, joined by wide bridges.
2. Jump: gravity is low (you jump much higher). WIND GUST banners push you sideways for a few seconds; careful near island edges (falling into a gap respawns you).
3. METEOR SHOWER: warning rings, then meteors hit; about half aim at your placed things.

### Phase 16: Item expansion
1. Open **Odds** in a run: 150+ items are listed, in all 10 tiers (Common to Infinite), with this world's exclusives included and other worlds' exclusives left out.
2. DEBUG > **Luck x1M** and roll a few times: high-tier items with the bigger reveal animations.

### Phase 17: Polish
1. Press Play: the lobby plays an upbeat synth-pop track with sleigh bells ("Sparkle Breeze"). Start a run: the world's track plays (crossfade); boss waves switch to the boss track.
2. Sounds: roll whoosh and reveal pop/chime/stinger, coin pickups, placing/picking up, turret shots (pew, cannon, zap), mine explosions, wave horn, boss roar, game over / cleared stingers, weather loops (sandstorm wind, blizzard, swamp ambience).
3. Visuals: enemies bob as they walk, enemy deaths puff in their color with a "+N" coin pop, turrets flash and recoil when firing, buttons squash when pressed, placing makes a dust puff.
4. Bottom-right MUSIC / SFX buttons turn each on or off.

### Phase 18: Monetization and shop UI
1. Press Play, open **SHOP** (left menu): Passes and Items tabs. In Studio every item shows **TEST** (ids are placeholders) and grants it for free.
2. TEST **+20 Slots** → bag max goes up by 20; **Quick Roll** → reveals are twice as fast; **2x Coins** → Coins from kills and waves double (solo). There is no Auto Roll pass or product (Auto Roll is free, see Phase 3 step 7).
3. TEST **Luck Potion** / **Trait Rerolls** → counts go up (potion button, bag reroll button).
4. TEST **Revive**, start a run, DEBUG > **Kill me**: you are revived at once ("REVIVED" banner). Kill me again: game over. Without a banked revive, a "You were defeated!" card with a countdown and a REVIVE button shows for 12 s before game over.

### Phase 19: Rebirth
1. Open **REBIRTH** with a fresh profile: "Reach wave 50 to rebirth" and a "Wave 0/50" bar (steps since D14).
2. DEBUG > **Unlock worlds** (also marks all worlds cleared and gives 100K Coins). Buy a die and an upgrade, then REBIRTH (tap twice): Coins go to 0, dice and upgrades reset, worlds stay unlocked.
3. Start a run: Luck shows x1.5 (x2 after two rebirths). Coins from kills are x1.5 too.

### Phase 20: QA fixes
1. DEBUG > **Unlock worlds**, REBIRTH: works while a D14 step is met. Past the 5th rebirth, REBIRTH again needs a new world 8 clear.
2. Place a wall, let enemies damage it, pick it up and place it again: it keeps its damage.
3. A new run starts with 300 Coins and 40 s before wave 1; boss waves are beatable with a few turrets.
4. Haunted Forest: a turret without a lantern near it doesn't fire at enemies 15+ studs away; with a lantern it uses its full range.

### Quality pass 1: Lighting (Grasslands)
1. Set Lighting > Technology = Future (Properties). Press Play: the lobby has the bright Grasslands look with a cartoon cloud sky.
2. Start a Grasslands run: saturated greens, soft shadows, blue haze on distant hills, gentle bloom; nothing near the plaza is blurred.
3. DEBUG > **Toggle night**: lighting fades over ~2 s to a moonlit blue night that stays readable; toggle again for day.
4. Start a Desert run: the Desert's own look loads (no Grasslands effects left over).

### Quality pass 2–4: Models, build mode, range and info (Grasslands)
1. Start a Grasslands run: sandstone plaza (no Core since D7), stone-arch gates with purple portals, varied trees, rocks, flowers, fences and windmills.
2. Enemies have distinct cartoon models and walk/hop/fly animations; DEBUG > **Next boss** shows a big boss with a crown/aura.
3. Press **B** (or the 🔨 Build button): the build tray lists placeable items with 3D icons. Pick a turret: the ghost glides with the cursor (drag on touch), snaps to a 2-stud grid (G toggles), shows a blue range ring, turns red with a reason where it can't go. ROTATE / R, PLACE / click, CANCEL / Q. Placing walls keeps you in build mode while you have more.
4. With a room placed, placing a turret shows glowing slot pads on its roof/walls; placing a second room shows glowing snap edges.
5. Placed turrets turn and aim their barrels at enemies, recoil when firing and slowly scan when idle.
6. Tap a placed turret: range ring + stats card (rarity-colored name, mutation, trait, damage, fire rate, range, kills counting up). SELL (tap twice) gives Coins; PICK UP returns it to the bag.
7. Enemies show health bars once hit (bosses always), damage numbers pop up when turrets hit.

### Quality pass 5–7: UI, VFX, audio (Grasslands)
1. Press Play: themed UI (navy/purple panels with outlines, icons on every button). Hover a menu tile (or long-press on a phone): a tooltip. Panels pop open and closed.
2. The left rail: Coins at the bottom left, icon tiles for Dice, Upgrades, Index, Spin, Shop, Rebirth and Settings. Settings has Music and SFX volume sliders (saved) and the Skip reveal option.
3. In a run: the top card shows the world, wave (red BOSS tag on boss waves), your health bar and enemies left; the roll bar shows Coins, Luck and the CHAIN badge.
4. Turret shots travel with trails (arrows, cannonballs arcing with smoke, rockets with fire, lightning bolts), sparks on hit, splash rings on explosions; enemies die in a colored poof with coins flying to the camera.
5. Wave start: a big WAVE banner slams in. DEBUG > **Next boss**: the screen darkens, a boss name card slides in, the camera shakes, a shockwave at the boss.
6. Enemy hits on you pulse a red screen edge.
7. Roll a few times: each rarity tier has its own reveal sound and color burst; rarer pulls duck the music.
8. Test > Device > a phone: everything fits without overlapping the jump button.

### Luxury pass 5: Progress you can feel
1. Press Play: in the lobby the DAILY calendar opens by itself after ~4 s (the DAILY tile has a red dot). Day 1 glows gold; CLAIM DAY 1 gives the reward (toast); the button then counts down to the next UTC day.
2. QUESTS tile > DAILY: 3 quests with progress bars. Start a run and kill enemies / roll / place turrets: the bars fill (pushed about once a second), a "Quest complete" toast shows, CLAIM gives the reward. Placing a picked-up turret again doesn't count.
3. ACHIEVE tab: lifetime goals with progress; finished ones are first with CLAIM and a gold toast "Achievement unlocked". Badges with id 0 are skipped (see Needs the user).
4. TITLES tab: unlocked titles (e.g. Rookie from First Blood) can be equipped; your name + title float over your head (Shimmer / Rainbow titles move). REMOVE clears it. SKINS tab: equip an unlocked roll skin (e.g. Ember after 1,000 kills); rolls then show an aura + motes around the build-up orb and extra particles in the skin colors (tier colors stay).
5. DEBUG > **Unlock worlds** is not a clear; to see the ceremony start a run, DEBUG > **+5 waves** up to wave 100 and **Kill all**: slow motion, the camera circles the map centre, fireworks, black bars and a WORLD CLEARED card with the world name, "+N Cash" and "World 2: Desert unlocked!"; tap to skip. The usual WORLD CLEARED screen follows.
6. LOBBY: the newly unlocked world's portal trembles, its chains shatter in a burst of light and a "World 2: Desert unlocked!" toast shows. It plays only once (SeenUnlockedWorld).

### Luxury pass 1–4 and 6
1. Press Play: the loading screen (gold logo over a grassy hill with turrets, gold bar, tips) fades into the lobby island: fountain, PLAY button bottom-centre, Dice Shop (west), Index museum (east), leaderboards (north), 8 world portals (locked ones sealed). Walk up to a die: a card with BUY / EQUIP and an effect preview. Walk up to a portal: info card with PLAY (opens the PLAY menu with that world picked).
2. Start a run, DEBUG > **+1K coins**, **Luck x1M**, roll: rare pulls build up (screen dims, heartbeats, roll bar glows), burst in the tier color with its own sound and banner; some flicker through rarer tiers first. Land a few "xN LUCK" results: a big pulsing chain multiplier grows and the music pitch rises; it shatters when an item lands.
3. Kill enemies: coins fly into the Coin counter, which counts up; "+1 Index entry!" toasts slide in for new items; item cards have rarity borders (animated for Mythic+).
4. Wave start: the camera sweeps over the map to the gates (any key/tap skips), then the WAVE banner. Boss waves: a boss name card with silhouette, title and HP bar; boss hits freeze-frame briefly. DEBUG > **Hurt me 25%** x3: below 25% of your health the screen edge pulses red and a heartbeat alarm plays.
5. With a turret augment (e.g. after wave 10), turrets glow at the base; idle turrets scan and pause.
6. Footsteps change with the ground (grass, stone plaza, wood); each world has its ambient sounds; music is calmer between waves and louder on busy and boss waves.
7. Press B: the camera eases out to a higher view, and back when you leave build mode.
8. After a Legendary or rarer pull, tap PHOTO: UI hides, free camera (WASD/QE + drag, or touch drag/pinch), FILTER and EXIT.
9. Settings: Camera shake, Wave camera and Hit-stop toggles (saved), Photo mode button.

### Reference pass (rolling, HUD, menus, weapons removed, turret effects)
1. Press Play: big gold Coins bottom-left, glossy tiles on the left, coloured pills top-centre (Dice, Index, Shop), Claim pill + gear top-right, a featured offer with spinning rays on the right that changes every 4 s. No weapons or hotbar anywhere.
2. Claim: Daily Rewards with a red header, Day 1–6 tiles and a tall Day 7; today's tile glows gold; "Reward Ready!" claims it (check stamps in). Gear: Settings with ON/OFF pills and yellow sliders.
3. Start a run, DEBUG > +1K coins, roll: each result pops in a small slot top-centre (3D item on a tier-coloured gem, tilted "1 in N", name). Luck multipliers pop as big "X2"/"X3" badges with a scatter, then line up left of the slot and fly into the next item. DEBUG > Luck x1M: rare pulls add rays and sparkles; 1 in 1K+ for you zooms to the centre with the build-up. FOCUS hides the HUD and shows the roll big in the centre.
4. Bottom bar: BAG (count), ROLL hexagon (cost / FREE), AUTO on/off, BUILD (count of placeable items), ODDS, FOCUS; Coins and Luck chips above it.
5. Place turrets of several tiers (DEBUG > Luck x1M): Epic has a spinning ring, Legendary a gold column and orbiting orbs, Mythic flames and runes, Divine a light pillar, Cosmic a galaxy disc, Infinite rainbow glitch. Placing flashes a ring; gates flare at wave start. Settings > Performance trims the effects.
6. UPGRADE tile: full-screen hex map; drag/pinch; tap a grey hex for its tooltip, tap again to buy (turns blue, next hexes reveal from "?"). Health needs Damage I first.
7. INDEX tile: 4-wide grid of slowly swaying 3D items with rarity borders and "1 in N"; mutation tabs left, filters right; tap a tile for its card.
8. REBIRTH tile: "1x ➜ 1.5x Luck/Coins", worlds bar. DEBUG > Unlock worlds, tap Rebirth twice: "Rebirth successful!"; the ⬆ button shows 1 point; Rebirth Stats rows with yellow "+" and Reset.

### No Core (enemies hunt players)
1. Press Play, start a solo Grasslands run. There is no Core in the plaza; the wave card's bar shows your health (e.g. "100 / 100").
2. Wave 1: enemies walk in from the gates toward the centre, then chase you. Run somewhere else on the map: they follow (re-pathing around things), and hit you when they reach you (red screen edge, hurt sound, bar drops). Out of combat your health regenerates.
3. Place a turret: it kills enemies as before. Put a Wooden Fence on an enemy route ~200 studs out: enemies passing within its attract radius stop and attack it. Wall yourself in with structures: enemies attack the structure in their way.
4. Wave 8+: Gnat Swarm flyers fly straight at you and attack. In Haunted Forest ghosts walk straight through walls toward you.
5. DEBUG > **Hurt me 25%** x3: below 25% health the screen edge pulses and a heartbeat plays. **Kill me** in solo: "You were defeated!" revive card for 12 s, then DEFEATED game over (respawn after it).
6. SHOP > TEST **Revive**, restart, **Kill me**: you are revived at once with a ForceField ("REVIVED" banner). **Kill me** again: game over (one revive per run).
7. With the Second Wind augment (pick it after a boss wave), dying once revives everyone ("SECOND WIND!" banner).
8. Co-op (2 players): the bar shows "N/2 alive"; a dead player respawns after 5 s; the run ends only when both are dead at the same time.

### Turret roles (D8)
1. Press Play, start a run, DEBUG > +1K coins, roll a few turrets. Bag cards show the role ("Common · Cannon", "Rare · Tesla").
2. Place a Gatling (e.g. Rivet Gun), a Sniper/Ballista and a Cannon. Tap each: the card header says "RARE GATLING" etc.; ranges differ (Gatling ring small, Sniper ring huge), fire rates differ (Gatling sprays, Sniper fires every ~3 s at the toughest enemy).
3. Cannon/Rocket/Mortar shots hit groups (splash ring); Tesla lightning jumps between enemies (chains in its card); Frost slows everything in its splash.
4. INDEX: tap an owned turret: the tooltip shows its role and blurb, damage, fire rate, range, splash/chains/slow.
5. Command bar: `local C=require(game.ReplicatedStorage.Shared:Clone().Util.ItemCatalog) local a,b=C.Get("PebbleShooter"),C.Get("RivetGun") print(a.Stats.Damage*a.Stats.FireRate, b.Stats.Damage*b.Stats.FireRate)`: DPS grows with rarity, not with role.

### Free rolls, placement caps (2026-12-13)
1. Start a run: no ROLL button; Auto Roll rolls by itself (AUTO pauses). Each result blooms in at the top centre (see "Roll pop and Luck badges" below).
2. The gold EQUIP BEST button shows "Turrets 0/3 · Walls 0/3". DEBUG GiveItem 4x the same turret, press EQUIP BEST: 3 placed near you, the 4th stays in the bag ("Turret limit reached" if placed by hand). Pick one up: it returns to the bag.
3. Let enemies destroy a wall: "gone for good", it never comes back.
4. Bag and Index have no "All" tab. Damage numbers have no "!". Enemies take ~10x longer to kill.

### Structure connections (D9)
0. Stacking: place a Timber Shack, then hold another structure over it: the ghost sits on its roof; place it (a two-storey shack). Pick up the bottom one: the top one drops to the ground (see "Falling stacks" below).
1. Press Play, start a run, DEBUG > +1K coins and roll (or `DebugRequest("GiveItem", id)`) a few walls, rooms, a platform and a lantern.
2. Place a room, then hold a wall near one of its sides: the room's sides glow; the wall slides along the side and clicks to both corners and the centre; press R to turn it across the side (a wall sticking out of the corner).
3. Place walls end to end: a straight line with one post at each joint; turn one with R at the end of a line: an L corner.
4. Place a second room next to the first: flush, same floor height, one post where they meet; the first room's wall-slot ledge on that side disappears (and that slot no longer glows for turrets).
5. Pick up the second room: the ledge and post come back.
6. Leave a one-room gap between two rooms and place a room near it: it fills the gap flush with both.

### Lobby areas (themes, museum)
1. Press Play. Left of the fountain: a marble museum front with "ITEM INDEX" in gold, red banners and columns. Right: the "DICE SHOP", a dark plum marquee arch with gold piping, one ring of warm bulbs, a pair of big rounded dice on top (6 and 1) and a few dice at its feet. It is calm next to the Item Index, not a wall of white dice.
2. Walk into the Index hall: the Index menu opens on the HUD. Inside, two Infinite turrets turn on marble pedestals with name / "1 in N" plaques. Walk out and back in: it opens again.
3. Neither hall has meadow grass growing over its floor; the Dice Shop inside is dark plum with the glowing dice on their pedestals.

### Item Index museum
1. Press Play and look at the Item Index from the plaza. Behind the marble arch and its columns is a darker stone wall with a white marble doorway, a glowing amber fanlight, "HALL OF RARITIES" over the door, two red banners and two warm sconces. Through the door: a red runner leading to a glowing glass case.
2. Walk in. The room is dark: oxblood walls, a navy vault with gold arches, a dark checker floor. Light falls on the exhibits. You see the centrepiece turret turning in a glass cylinder (rainbow ring for Infinite) behind gold posts and red ropes, a lectern label "THE RAREST TURRET · name · INFINITE · 1 in N", and six glass cases (Legendary → Infinite) with black-and-gold labels.
3. Eight gold-framed world paintings with picture lights and brass labels; a red drape behind the centrepiece; a rarity-scale panel above it with all 10 tiers; two leather benches.
4. A few steps past the door the Index menu opens. Walk back out of the door: it closes by itself (and the background blur goes away).

### Rarity text
1. Press Play, PLAY SOLO, DEBUG > **Luck x1M**. Each roll result's "1 in N" above the slot is in its tier's colours:
   - Common grey, Uncommon green, Rare blue.
   - Epic purple with a soft glow.
   - Legendary gold with a white shine sweeping through.
   - Mythic red with embers rising.
   - Divine white-gold with stars.
   - Celestial ice-blue to violet with stars.
   - Cosmic nebula colours with smoke curling up.
   - Infinite rainbow with rainbow smoke and an occasional red/cyan glitch.
2. (The reel cards are gone since the bloom pop.)
3. Tap a placed turret: its name on the card has its tier's ramp (and shine from Legendary). The tier line under it matches.
4. Bag and ODDS: item names and tier names are in their tier's colours. Infinite rows slowly cycle the rainbow.
5. Lobby Item Index museum: the case plaques' tier names glow (stars on Celestial, smoke on Cosmic and Infinite).
6. Close buttons on the turret card, Odds and Build show a plain "X" (no empty box).

### Lobby portals (landmarks, train)
1. Press Play. From the plaza every portal sits inside its own landmark with a floating world title: tunnel hill (Grasslands), sandstone mesa (Desert), ice arch (Snow), hollow tree (Swamp), basalt + lava fall (Volcano), seashell (Ocean), crypt mound (Haunted), marble arch on clouds (Sky). None are hidden behind the Dice Shop or Item Index.
2. On the lawn next to the Grasslands tunnel a little train circles and disappears through two tunnel mouths.
3. Walk up to a locked portal: the seal and info card still show as before.

### PLAY menu (D10)
1. Press Play: no party pads on the plaza; a green PLAY button bottom-centre with a shine sweep.
2. PLAY opens the menu (SOLO / WITH OTHERS, 4x2 world picture cards). PLAY SOLO starts a Grasslands run at once and the PLAY button hides during the run.
3. WITH OTHERS > CREATE PARTY: your party view (headshot + crown, "Waiting..." slot, 2/3/4, INVITE, LEAVE, START greyed until a second player joins); the PLAY button reads "PARTY 1/2" in teal. LEAVE: back to the tabs, the party is gone.
4. Two clients (Test > Clients and Servers): player 2 sees the party under OPEN PARTIES and JOINs; the leader presses START, both see the countdown and the run starts with 2 players (BASE SHOP stall appears).
5. Walk up to a world portal and press PLAY on its card: the menu opens with that world picked.

### Art direction: Grasslands
1. Set Lighting > Technology = Future. Press Play and start a Grasslands run (`RunRequest("StartSolo",{World=1})` or PLAY > SOLO).
2. From the plaza, each road has its own look: North a farm road (farmstead, windmill on the hill, flower field), East a forest road (birch grove, rest stop with a campfire), South a meadow road (blossom orchard, thatched cottage, a pond with reeds south-east), West a ruins road (watchtower on the north-west hill, campsite, pine wood). Stone gate pillars with lanterns mark each road at the plaza edge.
3. Roads stay clear (nothing collidable on them); lanterns line both sides; the edge of the map is a tree line, then rock mountains, then snow-capped peaks.
4. DEBUG > **Toggle night**: warm lantern pools along the roads, blue moonlit surroundings.
5. Enemies from all 4 gates walk in along the roads to the centre.
6. Test > Device > a phone: the ground and enemies are visible above the grass.

### Art direction: Desert
1. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO > Desert. You spawn on a sandstone plaza. Around the base rim are four striped shade pavilions (red and teal) with braziers, low sandstone walls, agave planters and gate pillars at each road.
2. From the plaza each sector has its own scene:
   - East: an oasis with a pond, palms, reeds, a pergola, a well and tents.
   - South: a caravan camp with tents round a fire, market stalls, a tall windcatcher and a corral.
   - West: temple ruins on the ridge, with an avenue of obelisks and giant stone feet.
   - North: a canyon with a great rock arch, mesas, hoodoos and a fossil ribcage.
3. The roads are packed earth lined with torch posts. Each has its own roadside: hoodoos NE, palms SE, obelisk milestones SW, bones NW. Enemies from all 4 gates walk in along them.
4. The map edge is banded sandstone cliffs of different shapes, with spires, and big buttes faded in the haze beyond. Nothing looks grey or snowy, and there is no grass.
5. Stand in the sun: "Scorching sun!" shows under START WAVE (not over the roll result). Step under a pavilion: it goes away.
6. Wait for a SANDSTORM (or set RunState `Weather` = "Sandstorm" on the server): dust rolls in, the sky goes dusty amber and the distance fades into one even amber. The first storm of a session may show a pale blue rim for a few seconds. When it ends, the blue sky and the normal haze come back.
7. Test > Device > iPhone: the scenes read behind the HUD, and the hazard pill fits under START WAVE.

### Art direction: Snow
1. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO > Snow. You spawn on a blue-grey slate plaza with warm yellow lamps at the road gaps.
2. Around the base rim stand four warming huts (two red, two blue) with a fire inside, braziers, low snow-capped walls that follow the ground, and rune gate pillars at each road.
3. From the plaza each sector has its own scene:
   - North-east: a frozen lake with red and blue fishing huts, a jetty and a frozen waterfall between two snowy peaks.
   - South-east: a hamlet in a hollow: a long lodge with banners, log cabins with glowing windows and smoking chimneys, a well and woodpiles.
   - South-west: a crystal grove of glowing cyan crystals round a giant ice spire.
   - North-west: a frost shrine on a snowy dome: a tall rune monolith in a ring of rune stones, with braziers.
4. Roads are trampled snow lined with lantern posts, and each has its own roadside (pines, fences, crystals, cairns). The map edge is a belt of tall pines, then jagged snowy crags, then far peaks in a pale blue haze. Nothing is green and the lit snow is white, not pink.
5. Stand in the open: the Frost pill rises. Step into a warming hut: it drops to 0.
6. Wait for a BLIZZARD (or set RunState `Weather` = "Blizzard" on the server): the distance goes to an ice-blue whiteout under a grey cloud deck, and thick snow streaks past. Frost rises fast. When it ends, the blue sky and normal haze come back.
7. Test > Device > iPhone: the scenes read between the HUD pieces.

### Art direction: Swamp
1. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO > Swamp. Around the plaza the ground is deep green moss with brown mud tracks, under a warm low sun and an olive haze; looking away from the sun a green band hangs on the horizon.
2. Around the base rim stand four reed-thatched stilt shelters (red or purple banners) with low mossy walls, fern planters, and carved totems with lime flames at each road.
3. From the plaza each sector has its own scene:
   - East: a stilt village on a lagoon: stilt houses with glowing windows, boardwalks, a pirogue and a lantern watchtower with a red flag.
   - South: a grove of giant glowing mushrooms in violet, teal and lime round one huge violet mushroom, with a fairy ring.
   - West: a witch's hut on a stump in a lily pond, with a cauldron and two totems in front and willows, mangroves and dead snags round the far bank.
   - North: a stepped slate temple half-sunk in a pond with lime runes and a flame on top, and a big stone frog idol with glowing eyes facing it.
4. Roads are mud tracks lined with crooked lime lantern posts. Open flats between the scenes have olive sedge with grass blades. The map edge is a belt of giant flat-crowned cypresses with mossy banks, and colossal trees fading into the haze beyond.
5. Wait for POISON FOG (or set RunState `Weather` = "PoisonFog" on the server): a sickly olive-green murk rolls in under a cloud deck, glowing spores drift down past you, and "Poison fog! Take shelter" shows under START WAVE. Step under a rim shelter: the pill goes away.
6. Test > Device > iPhone: the scenes read between the HUD pieces, and the hazard pill fits under START WAVE.

### Art direction: Volcano
1. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO > Volcano. A dusk sky of smoky orange clouds hangs over black basalt and pale ash flats. The plaza is basalt with a glowing lava star.
2. Around the base rim stand four basalt-column shelters with braziers, low walls and planters, and fire pillars mark each road mouth. The roads are ash tracks lined with caged lava lanterns.
3. From the plaza each sector has its own scene:
   - East: the Great Forge with a glowing furnace mouth and smoking chimneys, above a lava lake with drifting dark crust and a ring of basalt chunks on its shore.
   - South: a steaming turquoise pool in a cream sinter bowl, with yellow sulphur mounds, steam vents, fire crystals and a geyser behind.
   - West: a red-roofed fire temple on a plateau, at the end of an avenue of rune obelisks and red banners.
   - North: a giant horned dragon skull in profile at the foot of a hill, with ribs and vertebrae arching out of an ash hollow.
4. The map edge is a dark mountain wall with obsidian spires. With graphics quality turned up, far volcano cones with glowing lava streams stand beyond it; on low settings the horizon glows red instead.
5. START WAVE 1: enemies from all four gates walk in along the ash roads. The lava rivers wind over the low ground with dark crust banks and embers, and move each wave.
6. Wait for an ERUPTION (or set RunState `Weather` = "Eruption" on the server): a grey-brown ash haze and glowing embers drift down, and the sky stays.
7. Test > Device > iPhone: the scenes read between the HUD pieces.

### Lobby luxury pass
1. Press Play. The lobby is a frosted night meadow: tall lavender-white grass, curving pale walkways, no paved floor and no lamp posts. No arrows on the walk from the spawn point to the fountain.
2. Every path mouth around the fountain plaza has a light gate (two posts with amber lanterns and a string of coloured bulbs), except the walk from the spawn: from where you spawn you walk straight to the fountain with nothing in the way.
3. Portal doors glow like windows into their worlds (sky, horizon glow, biome silhouettes, path of light). The Grasslands door is not covered by its stone arch. Locked doors show a dark "LOCKED / Clear World N" pill behind the chains, with nothing bleeding past the door frame.
4. The back mountains are night-blue, so the doors and signs stand out. Frost-capped boulders and glowing crystals sit on both sides of the spawn walk.
5. PLAY SOLO, then DEBUG > Kill me, then LOBBY: the run map loads with green grass, and back in the lobby the frosted meadow, walkways and grass length are all restored.

### Lobby volcano and trees
1. Press Play. From the spawn, two tall dark-teal trees frame the walk to the fountain. Their crowns overhang the top of the view, and the DICE SHOP sign and the ITEM INDEX inscription are both readable.
2. Behind the leaderboards, tall trees and pines stand in the middle distance with a string of coloured bulbs between them. Behind the spawn there is a small forest.
3. The Volcano portal is a faceted dark cone with a glowing crater, smoke, two lava seams running down its sides and a glowing ring around the door. It is not covered by the Ocean shell.
4. No tree stands on a walkway, and none hides a portal door from the plaza.

### Feel pass: daily rewards, boosts, menu motion, HUD look
1. Press Play. After ~4 s the Daily Rewards calendar opens with a red checkered header. Day 1 has 2 Luck Potions, Day 2 Trait Rerolls, Day 3 Coin Potions, Day 4 Speed Potions, Day 5 Lucky Spins, Day 6 Mutation Potions, and Day 7 a FREE REBIRTH with Super Luck potions and rerolls. No day gives only Cash.
2. Behind the open calendar the world is blurred and the camera has leaned in a little. The top pills and the PLAY button are gone, and the side tiles stay. Close it: the blur fades and everything comes back.
3. Tap Day 1 (or "Reward Ready!"): a green check stamps in and a "+2 Luck Potions" toast shows. The Boosts tile gets a red dot.
4. Boosts tile: 5 potion rows. USE on Luck Potion: the row lights green with a timer bar that reads "(paused)" in the lobby. The HUD bottom-right shows the potion timer with a pause mark.
5. PLAY SOLO: in the run the timer counts down and Luck shows x2. Coins are hidden in a run; the roll bar's Luck chip shows the boost.
6. DEBUG > **Daily day 7**, then claim Day 7: "Rebirths 1" shows under the Coins and nothing is reset (Coins, dice and upgrades stay).
7. Open any rail tile: the window pops up from small and low, slightly overshoots and settles; switching tiles swaps the menu at once. In a run the roll bar slides down while a menu is open, and the roll result slot never sits on top of a menu.
8. The rail tiles are saturated colours (the Shop tile is a slowly turning rainbow), red badges pulse, and the Dice/Index/Shop pills at the top are gold, blue and green.

### Turret designs by rarity
1. Press Play, PLAY SOLO, DEBUG > **Luck x1M**, and let a few turrets roll (or `DebugRequest("GiveItem", "TheLastShot")`, `"KrakenCannon"`, `"DawnChoirLance"`).
2. Place a Common and an Infinite turret side by side: the Infinite one is about 2.6 times as big.
3. Each Epic+ turret has its own design:
   - Epic and Legendary: brass steampunk gatlings, mortars and cog-wheel cannons.
   - Mythic and Divine: tesla towers, a kraken cannon, angel-wing lances, crystal spires, a clock tower.
   - Celestial and up: railguns with floating coils, missile batteries, black holes, a lying prism.
4. Spinning barrels, rings and orbs move; heads aim at enemies.
5. Place a room and try to mount a Legendary+ turret on its wall: there is no wall pad for it (roof pads still work).

### Placement assembly
1. Press Play, PLAY SOLO, give yourself a turret and a wall, and place the turret.
2. Its pieces fly in from around it, bottom first, and snap into place with ticks that rise in pitch. Then the head drops on, spinning, and locks with a metal clunk, a small camera shake and a dust puff. Rarer turrets take a little longer and shake a little more.
3. On a phone or with a gamepad you feel a light tick per piece and a thump at the lock. Settings > **Vibration** OFF stops it.
4. Place a wall: a shorter, lighter version.
5. After the lock the turret's tier effects (rings, pillars, particles) appear and it fires normally.

### Turret hotbar, swaps, traps, full bag, Coins per kill, hordes, rifts, room passages (2026-12-14)
1. Press Play, PLAY SOLO, DEBUG > **Luck x1M** and let a few turrets roll. Press **EQUIP BEST**: up to 3 turret cards appear above the roll bar (tier name in its colours, a 3D model, DPS). Drag a card onto the ground: it places there. Drag another onto a placed turret: a gold outline shows "Swap with ..."; let go and they swap (the old one goes back to the bag). On PC, 1–3 start normal build mode for that card.
2. Every placed turret has a tag with its tier and DPS; walls have a smaller tag with their tier and what they are.
3. (Traps were removed on 2026-12-14: the bag has only Turrets and Structures tabs.)
4. Fill the bag (30/30): rolling continues; a toast says the weakest items are sold automatically and Coins go up.
5. Kill enemies: Coins (roll bar chip) go up with each kill, more for tougher enemies and later waves, plus a wave-clear bonus.
6. Waves come fast (5 s breaks) with crowds of weak enemies (about 20x as many). They appear at glowing rifts about halfway between the map edge and the centre, never at the edge gates, and the rift bursts as each group comes out.
7. Place two Timber Shacks side by side: a doorway is cut through both shared walls. Stack a shack on another: a square hatch in the floor above and a wooden ladder inside the lower room; climb it. Pick up the upper room: the roof closes again.

### UI theme and casino roll sounds (2026-12-14)
1. Open each menu (Shop, Dice, Upgrades, Index, Quests, Spin, Boosts, Settings, Rebirth, Bag, Odds, PLAY): each has a charcoal body, a coloured checkered header in its tile's colour with a big glossy icon and a white stroked title, and a red square X in the same spot. Tabs are grey pills, the active one in the header colour; buttons are glossy colour blocks with white stroked labels.
2. In a run the wave card and boss bar are charcoal checkered cards; TURRETS (orange) and STRUCTURES (blue) are glossy blocks with a turning 3D model sticking out of the top (D16); ODDS and FOCUS (grey) have their icons.
3. Each roll: a slot-machine ding as the result pops in. Landing on a Luck multiplier plays a jackpot ping (higher for bigger multipliers); x5 and up adds casino bells, x10 and up the jackpot jingle.
4. Open Settings: the gear in the header is a glossy 3D gear. Open the Lucky Spin: a colourful casino wheel with blinking rim bulbs, a prize icon on each wedge, the amounts along the rim and a red pointer at the top. On a phone (Test > Device > iPhone) the pointer stays clear of the "One free spin every day!" line.
5. At each wave start a blue GET READY ribbon and a huge gold WAVE N slam in below the roll result (red BOSS WAVE on boss waves), with no box behind them.
6. DEBUG > Kill me: a themed DEFEATED card with PLAY AGAIN, LOBBY (and CONTINUE WAVE N with a checkpoint).

### Move placed things (2026-12-14)
1. Press Play, PLAY SOLO, place a turret and a Timber Shack with a turret mounted on its roof.
2. Tap the turret: the card has a green MOVE button above SELL / PICK UP. Press it: the turret fades in place and a ghost follows your cursor (touch: drag). Place it somewhere else: it rebuilds there with the same health and kill count, and the turret cap is unchanged.
3. MOVE the shack: the roof turret moves with it. Try to drop the shack overlapping its old spot: allowed (it doesn't block itself).
4. Stack a second shack on the first and press MOVE on the bottom one: "Move the piece on top of it first".
5. Place two of the same turret: both place (no "already placed" message), up to your turret cap.

### Turrets 2x faster, 1.5x stronger (2026-12-14)
1. Press Play, PLAY SOLO, give yourself a Gatling (e.g. `DebugRequest("GiveItem", "RivetGun")`) and a Sniper and place them.
2. Tap each: the card shows twice the old fire rate (Gatling 10/s, Sniper 0.6/s) and 1.5x the old damage per shot; the tag DPS is 3x what it was.
3. The Gatling visibly sprays about 10 shots a second at a crowd; waves still spawn the full horde (20x).

### One currency: Coins and the Run Shop (D12, D17)
1. Press Play. Bottom-left a gold coin and "300", with "Luck x1" under the number. Buy the Stone die in the Dice Shop (100 Coins): the number drops to 200 and the line reads "Luck x2".
2. PLAY SOLO. The bottom-left Coins hide; the roll bar's Coin chip shows the same number. A gold **Run Shop** tile sits at the top of the left rail, where Rebirth was. After a few seconds a toast says to spend Coins in the RUN SHOP and that they are kept for Dice and Upgrades too.
3. Tap the Run Shop tile, or the Coin chip. The RUN SHOP opens with your Coins in a pill in the header, then four sections:
   - Turrets: Hot Ammo, Rapid Fire, Long Barrels.
   - Defense: Vitality, Field Repair.
   - Build: Extra Turret, Extra Wall.
   - Fortune: Fortune Boost, Coin Magnet.

   Each row shows its level and bar, "+10% turret damage   next +20%" and a coin price. Prices are 4x higher in world 2, 16x in world 3 and so on.
4. START WAVE 1 and let turrets kill: the chip counts up with each kill, then jumps with the wave-clear bonus. DEBUG > Next boss, kill it: a "Boss bounty! +N Coins" toast and a big jump.
5. Buy Vitality: the wave card shows 120 / 120 health. Field Repair with nothing damaged says "Nothing needs repairs" and costs nothing.
6. While you can afford something, the Run Shop tile has a red badge. At game over or back in the lobby the tile goes away, Rebirth returns and the bottom-left Coins show your new total (nothing was taken away at the end of the run).
7. Open Dice, Upgrades, Rebirth, Shop, Spin, Daily and Quests: every price and prize is in Coins with a coin icon; no "$" or "Cash" anywhere. Rebirth reads "1x Coins > 1.5x Coins" and "Resets Coins, dice and upgrades".
8. With a checkpoint (wave 25), CONTINUE restores the wave, bag, placed things and Run Shop levels; your Coins stay as they are now.
9. Co-op (2 players): each player has their own Coins and both get the full kill Coins; a Run Shop level bought at the BASE SHOP is paid by the buyer and helps both.

### Waves wait for you: START WAVE and AUTO WAVE (D13)
1. Press Play, PLAY SOLO. Under the wave card a green **START WAVE 1** button breathes, with an **AUTO WAVE** check box beside it. Nothing starts by itself.
2. Press START WAVE 1: wave 1 starts. During the wave the button is hidden (the check box stays).
3. Let the wave's spawning end with enemies still alive: the wave doesn't end until every enemy is dead. Then START WAVE 2 shows and waits.
4. Tick AUTO WAVE (green check): the button reads "WAVE 2 IN 5s" and counts down; the wave starts at 0, or at once if you press it. Untick it: the next break waits again. The choice is remembered.
5. Co-op (2 players): one presses START: the button reads "READY 1/2" until the other presses it or has AUTO WAVE on.

### Roll pop and Luck badges (2026-12-14)
1. Press Play, PLAY SOLO, leave Auto Roll on. Each result appears at the top centre: the item on its tier-coloured crystal blooms from small to full size with a soft glow in its tier colour behind it. No strip of items rolls down any more. The next result replaces it in place, about every 1.5 s.
2. The first Luck multiplier of a chain (e.g. X2): the item disappears, a big soft green glow with faint rays and a big "X2" fills the slot and shrinks, then a green scalloped clover badge with "X2" pops in. Little green clovers scatter across the screen.
3. Another multiplier: the X2 badge slides left and the new badge (e.g. blue X3) lands big where the item was and shrinks. The row and the slot stay centred on screen together.
4. The next item blooms in to the right of the badges. A moment later the badges fly into it, it flashes, and the slot slides back to the centre.
5. Badge look: a thick black outline, a soft shadow, a darker inner band, four leaves meeting in an X, and bright text (lime on green, light blue on blue). x10 is gold, x1000 cycles rainbow.
6. DEBUG > **Luck x1M**: a 1 in 1K+ pull after a chain clears the badges before the cutscene zooms in.
7. Test > Device > iPhone: the slot, three badges and the item fit under the wave card.

### Grasslands monsters (voxel since 2026-12-15)
1. Press Play, PLAY SOLO, START WAVE 1. Green voxel goblins with daggers walk in; their legs swing and their arms pump.
2. Spawn the rest from the command bar on the client, one line at a time: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "DashHare 5 Spawn1")`. Do the same with `GnatSwarm`, `SpitterToad`, `ShieldBeetle`, `BoulderBrute`, `HollowStump`, `ThornbackTitan` and `VerdantColossus`.
   - Brown wild boars charge in.
   - Purple bats flap in the air.
   - Pink slimes hop.
   - Blue-shelled beetles skitter.
   - A big brown bear lumbers in.
3. Stand still near them: on each hit the arm swings and the body lunges.
4. The bosses, each with its name on the boss bar and boss card:
   - Elder Treant: a leafy tree creature with glowing eyes.
   - Orc Warlord: a 22-stud orc with an axe and a red glow.
   - Verdant Colossus: a 33-stud mossy stone golem with glowing cyan runes.
5. Kill them (DEBUG > Kill all): each falls apart into tumbling pieces that fade.
6. No goblin with spiky hair, hare, toad, troll or root monster appears anywhere: `ServerStorage.MonsterKit` holds only `Vox…` kits.
7. Test > Device > iPhone: every monster type is easy to tell apart by its silhouette and colour on the grass.

### Voxel monsters, worlds 2–8 (2026-12-15)
1. In Edit, run in the command bar: `print(#require(game.ServerStorage.MapTools.VoxelMonsterBuilder:Clone()).KitAll())`. It prints 94, and `ServerStorage.MonsterKit` holds only `Vox…` kits. Then bake them: `print(require(game.ServerStorage.MapTools.MonsterKitBake:Clone()).BakeAll())`. Do both again after any change to the VoxelMonsters data.
2. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO, pick world 2 (Desert), START WAVE 1: clay-red voxel scorpions skitter in.
3. Spawn the rest of the world from the client command bar, one id at a time: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "SandJackal 5 Spawn1")`, then ScarabCloud, CactusSpitter, SandstoneGuard, TombBehemoth, BurrowingWyrm, PharaohSentinel, SunscorchedSphinx.
   - Tawny jackals run on long legs; teal-and-gold scarab wasps fly.
   - Tomb archers carry bows; the lapis tomb guard has a sword and shield; the grey mummy shambles with its arms out.
   - Bosses: a black-and-gold emperor scorpion with a glowing stinger, a basalt-and-gold pharaoh golem, a tawny minotaur with a big axe.
4. Stand next to them: on each hit the arm swings and the body lunges. Axes, staves, clubs and swords come down in front of the monster, never behind it.
5. Kill them (turrets or DEBUG > Kill all): each falls apart into tumbling pieces that fade, with a puff in its main colour. Bosses too.
6. Repeat for worlds 3–8 with their ids from `Data.Enemies`. Ground monsters stand on the ground, ghosts and elementals hover just above it and flyers fly. Every monster reads clearly against its world's ground from the normal camera and in Test > Device > iPhone.
7. Desert again: spawn 3 of each of DuneScuttler, SandJackal, CactusSpitter, SandstoneGuard, TombBehemoth and SunscorchedSphinx at `Spawn1`. Within about 40 s all 18 reach you, the three Minotaur bosses last. None stays standing at the rift.
8. DEBUG > **Next boss**: the boss card's portrait shows the whole Emperor Scorpion (claws and raised tail) as a black silhouette on a light grey backdrop. In Test > Device > iPhone no toast covers the card while it is up.
9. Test > Device > iPhone, open the Daily Rewards (or any menu) while toasts are showing: the toasts sit below the window's X, so a tap on the X closes the menu.

### Platforms, no traps, rebirth steps, roll ticker, monster spacing, HUD layout (2026-12-14)
1. Press Play, open REBIRTH in the lobby: "Reach wave 50 to rebirth" in gold and a "Wave 0/50" bar.
2. PLAY SOLO. The wave card and START WAVE sit at the top left, just right of the Roblox menu buttons. The roll slot is at the very top centre, right of the wave card. No name floats over your character.
3. Watch Auto Roll: before each result, 5–9 other items flick through the slot with a crisp click each (no whiny pitch slide), slowing down, then the result blooms in with its ding.
   - Each flicking item shows its own model under its own name, never the previous item's model and never an empty crystal. That holds with the TURRETS panel open too.
   - The TURRETS / STRUCTURES button models and the Index tiles sway smoothly, and a tap on TURRETS gives its model a springy wiggle.
4. Land a Luck multiplier: the badge sits in the slot; when the next roll starts it slides left first, and the flicking items play beside it, never behind it.
5. Give yourself a Stilt Platform and a Dandelion Mortar (`DebugRequest("GiveItem", "StiltPlatform")`, `"DandelionMortar"`). Place the platform; in build mode the mortar shows 5 roof pads on it (4 corners + centre). Mount mortars on the corners. The centre pad then says "Too close to another turret".
6. No mines roll and the Odds list has none.
7. `DebugRequest("SpawnEnemy", "ThistleWalker 25 Spawn1")`: the goblins walk in as a loose crowd with space between them, not stacked into one spot; small ones step aside for trolls.
8. Test > Device > iPhone: the wave card, roll slot and Claim pill share the top row without overlapping; "+1 Index entry!" toasts appear below the roll slot, not on its item name.

### TURRETS and STRUCTURES buttons (D16)
1. Press Play, PLAY SOLO, DEBUG > Luck x1M or give yourself a few turrets and structures (`DebugRequest("GiveItem", "PebbleShooter")`, `"StoneKeep"`).
2. The roll bar shows ODDS, an orange **TURRETS** button with a grey 3D gatling swaying on top, EQUIP BEST ("Turrets 0/3 · Structures 0/3"), a blue **STRUCTURES** button with a grey 3D castle, and FOCUS. Each red badge counts that kind in your bag.
3. Tap TURRETS: the model spins once and the TURRETS panel opens: orange header with the 3D gatling, "TURRETS N", "Bag n/30 · Rerolls n", only turret cards, "Select items to sell" and "Sell N unused". Tap X.
4. Tap STRUCTURES: the blue STRUCTURES panel with only structures and its own "Sell N unused". PLACE on a card starts build mode.
5. Press EQUIP BEST, then open either panel: the turret hotbar disappears with the roll bar and comes back when the panel closes.
6. Press B: the quick build tray still opens.
7. Test > Device > iPhone: "TURRETS" and "STRUCTURES" are readable on the bar; the panel fits the screen.
8. Every card shows a 3D picture of its item on a stage in its tier colour (gold for Divine, a dark rainbow for Infinite), with the mutation top-left and the trait bottom-left. Big turrets fill their stage like small ones.
9. Leave the TURRETS panel open while Auto Roll runs: new items pop in as new cards, and the other cards and pictures stay put (no flicker).
10. Every turret card shows its tier in the tier's colours (Infinite cycles the rainbow) with its role ("Infinite · Sniper"), and a big DPS number with a small "DPS" over it, bottom-left beside PLACE. Rarer turrets have bigger numbers (Common in the tens, Infinite in the trillions: "1.6T"). Structure cards say "HEALTH" and name the kind ("Rare · Platform", "Uncommon · Room"). The sell value is a coin chip in the stage's top-right corner.

### Loading screen and PLAY menu (2026-12-14)
1. Press Play. The loading screen shows a sunny grassy hill with clouds, a big gold "ROLL A / DEFENSE" logo with a die tumbling onto a six, a red "ROLL · BUILD · DEFEND" ribbon and three turrets turning on the hill. The gold striped bar fills, tips change every few seconds. The status line reads "Lighting up the world..." for a few seconds while the bar finishes. Then the logo punches and everything fades into the lobby with a whoosh. The lobby's lanterns, bulb strings and glows are already lit when it appears, and nothing switches on afterwards.
2. In the lobby: a green PLAY button breathes at the bottom centre, with a flaming sword sticking out of its left end that rocks gently. A shine sweeps across it every few seconds.
3. Close the Daily popup and press PLAY. The cards scale in with a sweep sound. Each world is a picture card: Grasslands hills, Desert ruins and cacti, Snow pines, Swamp mushrooms, a volcano, palm islands, a haunted forest and sky clouds. Each has a number badge, its name and a status line.
4. Locked worlds are greyed with a lock chest in the corner and "Clear world N" in red. Tap one: an error buzz and the card wiggles. Grasslands has a gold outline and a gold check.
5. NEW RUN / CONTINUE switch (CONTINUE reads "NO SAVE" without a checkpoint), and a big green PLAY SOLO with "World 1 · Grasslands" under it. Press it: whoosh and power-up, the menu closes and the run starts.
6. WITH OTHERS: the cards get shorter; OPEN PARTIES and 2/3/4 PLAYERS + CREATE PARTY fit under them, and the subtitle says Coins are shared.
7. Test > Device > iPhone: the loading screen fills the whole screen, including behind the notch, and "Ready!" sits above the TIP pill. The PLAY menu covers the left rail, has no subtitle, and shows the worlds as one row you swipe sideways, with PLAY SOLO visible.
8. No "Start Solo Run" box with world numbers appears anywhere, in Studio or live.

### Sound and haptics audit (feel pass F5)
1. Press Play. When the Daily popup opens, a soft sweep plays. Close it: a light whoosh. Open the Shop tile, then the Dice tile straight from it: one sweep only (switching menus doesn't re-sweep).
2. On a phone or with a gamepad (Settings > Vibration ON):
   - Every button press gives a light click vibration.
   - A locked world card gives two short buzzes.
   - PLAY SOLO gives a rising swell.
   - Turn Vibration OFF: all of it stops, and the sounds stay.
3. PLAY SOLO, tick AUTO WAVE. The last 3 seconds of "WAVE 1 IN Xs" tick, each a little higher, then the wave horn plays with a long rumble (a stronger one on boss waves).
4. In a wave, let an enemy hit you (or DEBUG > Hurt me 25%): a bump with each hit, at most twice a second.
5. A Luck multiplier landing gives a quick double tick. A rare pull's build-up heartbeats each thump, and the burst kicks. A cutscene pull (1 in 1K+) rumbles hard.
6. Lucky Spin: each wedge tick vibrates lightly and the prize gives a swell.
7. Finish a daily quest: a "Quest complete" toast with a chime. Unlock an achievement: a gold toast with the level-up sound.
8. Two clients in a party: when the leader presses START, the last 5 seconds tick, rising.
9. Settings > SFX at 0: the vibrations above still play.

### Augment picker, revive offer, lobby card, build tray (feel pass F4)
1. Press Play, PLAY SOLO, DEBUG > **Next boss**, then **Kill all** until the boss wave ends. The world blurs, the roll bar slides away and a window opens: purple "CHOOSE AN AUGMENT" header with a seconds pill, "Boss defeated!" and a gold timer bar.
2. Three cards, each with a coloured band for its group (orange Turrets, red Defense, green Fortune, gold Coins), a big glossy icon of its own bobbing above the band, a small group tag, the name, the effect in the same size on every card, and a PICK button in the band's colour.
3. Wait until 5 seconds are left: the bar and the seconds turn red and tick, rising in pitch.
4. Press PICK on one: it gets a gold outline, a gold check pops in and it reads PICKED; the other two dim and shrink. Half a second later the window closes and the blur goes.
5. Under START WAVE a small "AUGMENTS" strip shows the picked augment's icon. Tap it: a list with its icon, name and effect drops down. Tap again to close.
6. DEBUG > **Kill me**: the world goes dark red and blurred, and a "YOU WERE DEFEATED" window (red header with a skull) shows a beating winged heart, "Keep your run going!", a red timer bar and a big green REVIVE (TEST). The last 5 seconds tick.
7. Back in the lobby, walk up to a die in the Dice Shop: its card has a header bar in the die's tier colour with the dice icon and a red X.
8. In a run with turrets or structures in the bag, press B: the build tray has a blue BUILD header with "Pick an item · B to close".
9. Test > Device > iPhone: the augment window fills the screen with all three cards readable; the strip fits under START WAVE; the revive window and the build tray fit.

### Arena plaza (every world)
1. Press Play, PLAY SOLO (Grasslands). You spawn on a round stone plaza: a gold compass in the middle pointing down the four roads, rings of warm grey flagstones with umber joints, a stone curb with a gap at each road, and a small stone lantern on either side of each gap. You stand on an inlaid spawn stone with a soft gold ring; there is no cyan pad.
2. Walk around: no bumps on the paving; the curb and the lanterns block you. Place a turret on the paving and a wall across the curb: both place level. START WAVE 1: enemies walk onto the plaza and chase you.
3. DEBUG > **Toggle night**: each road gap glows with two warm pools of lantern light, and the plaza centre is moonlit blue.
4. DEBUG > **Unlock worlds**, then play each world: the plaza changes with it (sandstone and teal in the Desert, frosted slate in Snow, mossy slate with green lanterns in the Swamp, basalt with a lava star in the Volcano, limestone and turquoise on the Ocean Islands, violet slate lit warm in the Haunted Forest, white marble with gold joints in the Sky Realm). No grass grows through the stones in any world.
5. Play the Desert (the "Scorching sun!" pill shows in the open), then die and pick another world: the pill is gone.
6. Test > Device > iPhone: the plaza rings and the spawn stone read clearly behind the HUD.

### Falling stacks (2026-12-15)
1. Press Play, PLAY SOLO. From the client command bar, give yourself two Timber Shacks and a Stone Keep, one second apart: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "TimberShack")`, again, then `"StoneKeep"`. Buy Extra Wall in the Run Shop if the structure cap stops you.
2. Place the two shacks side by side, touching. Place the Stone Keep over the seam: it sits on both roofs.
3. Sell (or pick up) one shack: the Keep stays up on the other one.
4. Stand next to the other shack, under the Keep's overhang, and sell it. The Keep drops to the ground with a thud, a small bounce and a camera shake (a haptic thump on a phone). You are moved just outside it, never inside its walls. Tap it: it lost 20% of its health (8 studs × 2.5%).
5. Stack shack, shack and Keep in a tower and sell the bottom shack: the tower comes down one storey. The middle shack lands on the ground and the Keep lands on it.
6. Place a Stilt Platform on a shack and mount a turret on the platform's roof. Sell the shack: the platform drops with the turret still on it, and the TURRETS / STRUCTURES counts on EQUIP BEST don't change.
7. Let enemies hit a shack stacked on another until it is under 20% health, then sell the bottom one: it falls 8 studs and breaks, with "Your Timber Shack fell and broke! It is gone for good."
8. Test > Device > iPhone: the drop and the landing read clearly from the normal camera.
9. Place a Timber Shack, a Stilt Platform on top of it and a turret on the platform's roof (build mode, roof pad). DEBUG > **Break structure** destroys your structure nearest to you; to pick one, run `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("BreakStructure", "StiltPlatform")`. The platform is destroyed ("gone for good"), and the turret drops onto the shack's roof with a thud and a little damage. It is still placed and still fires.
10. Break the shack too: the turret drops to the ground where it stood. EQUIP BEST still reads "Turrets 1/3". Break a lone platform with a turret on it while standing under it: the turret lands next to you, not inside you.
11. Sell a structure with a turret on it: the turret goes back to your bag, as before.

### New structures, lantern shapes, tag declutter (2026-12-15)
1. Press Play, PLAY SOLO. Open ODDS: the list has 151 items, including Aurora Deck, Sunfall Beacon, Prismatic Rampart, Nova Lantern, Nebula Dais and Paradox Barrier. In a Swamp run it also has the Bogfire Lantern.
2. Give yourself lanterns from the client command bar, one id at a time (about a second apart): `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "StoneLanternShrine")`, then `BogfireLantern`, `SunfallBeacon`, `NovaLantern`, `LighthouseBeacon`. Buy Extra Wall in the Run Shop to place more than 3.
3. Place them in a row. Each has its own shape:
   - Stone Lantern Shrine: a stone garden lantern with glowing windows.
   - Bogfire Lantern: a crooked post with a lime jar of fireflies.
   - Sunfall Beacon: a tall marble spire with an amber orb and sun rays.
   - Nova Lantern: a crystal pillar with a spiky star in a gold cage.
   - Lighthouse Beacon: a red and white striped tower with a lamp room.
4. In daylight the grass around them keeps its colour (no yellow-green flood). DEBUG > **Toggle night**: each lantern lights a soft pool around itself.
5. Place a Stilt Platform and mount two turrets side by side on its roof (build mode, roof pads). From the plaza only one tag shows where they overlap, and the platform's own tag is hidden. Move the camera until they separate: both turret tags fade in.
6. Let enemies hit the platform: its tag and health bar appear above the turrets, clear of their models. Field Repair (Run Shop): it hides again and the turret tags come back.
7. Test > Device > iPhone: place two lanterns next to each other; their "LANTERN +N% TURRETS" lines never run into each other (the rarer one stays).

### Performance pass (2026-12-15)
1. In Edit, command bar: `local n = 0 for _, k in ipairs(game.ServerStorage.MonsterKit:GetChildren()) do for _, d in ipairs(k:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end end print(n)` prints about 860 (it was 9,659 before the bake, with the old Grasslands kits; `ServerStorage.MonsterKitBackup` holds the old kits).
2. Press Play, PLAY SOLO, START WAVE 1. Spawn a crowd from the client command bar: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "ThistleWalker 45 Spawn1")`, the same for Spawn2–4, plus a few `BoulderBrute`, `SandstoneGuard`, `PharaohSentinel`. Every monster looks as before (no missing or loose limbs, glowing eyes and runes still glow) and walks, runs and swings as before.
3. Place three turrets and let them kill: each monster breaks into a few pieces (body and head, arms, legs) that tumble apart and fade, and the pieces don't jitter into each other.
4. Walk away from the crowd (150+ studs): the far monsters keep walking smoothly toward you.
5. Lobby: the museum exhibits turn and bob in their cases, the dice in the Dice Shop spin, and the train circles through its tunnel, all in one piece.
6. Test on a real phone after publishing (Studio on a PC can't show phone frame rates): a wave of 200+ monsters should stay playable.

### Strong turrets, lasers, ranges (2026-12-15)
1. Press Play, PLAY SOLO. From the client command bar, give yourself a Legendary turret (`game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "HexboltArbalest")`) and place it on the plaza.
2. Tap it: the card shows a big range ring (132 studs), "pierces" and at least 3 shots a second.
3. Start a wave: each shot is a thick laser that cuts down the line with the most enemies in it. Every goblin on that line dies.
4. Give and place `TheLastShot` (Infinite Sniper): its laser reaches almost to the rifts (352 studs) and blasts the crowd where it lands.
5. Give and place `LavaLance` (Legendary Beam): a short ring (36 studs). Beams reach into the crowd and a pulse ring rolls out on the ground; everything that walks in melts.
6. Give and place `MeteorHammer` (Legendary Cannon): when a cannonball kills its target, little shots bounce on to the enemies near it.
7. DEBUG > Next boss, or `DebugRequest("SetWave", 99)`: the wave-100 boss walks in through the horde (it no longer stands at its rift) and any Legendary turret kills it within about 10 s of reaching its range.
8. With a strong turret (nothing gets near the plaza), the next groups spawn much faster, so the wave ends sooner.

### Fortresses (D19)
1. Press Play, PLAY SOLO. Give yourself `CrystalBastion` (Legendary room) and `WorldsmithFortress` (Infinite room) from the client command bar, about a second apart, and buy Extra Wall in the Run Shop if the structure cap stops you.
2. Place them: the Crystal Bastion is 4 rooms in a 2 × 2 block. The Worldsmith Fortress is a 51-stud castle of 9 rooms: four tall corner towers with banners, four halls with doors facing out, and a taller keep in the middle.
3. In build mode with a turret, each room's roof has a glowing pad. Mount a Pebble Shooter on a front room.
4. Stand in front of the Crystal Bastion and press DEBUG > **Hit structure 30%**. The room nearest you crumbles: its blocks tip outward, fall and fade in a cloud of dust with a crash, and a low mound of rubble stays on its floor. A toast says "A room of your Crystal Bastion fell! 3 of 4 left". The turret on it drops onto the next room's roof.
5. Press it three more times: one more room falls each time, and the last one topples the fortress ("was toppled!"). The turret lands on the ground.
6. Place a fresh one and let a wave of goblins attack it: they chew through the nearest room, walk over its rubble and start on the next one.
7. Field Repair (Run Shop) with a room down: the room stands up again.
8. Rarer walls are long ramparts of rooms (Infinite: 5 × 2 rooms) and rarer lanterns are taller.

### Rarer turrets build louder (2026-12-15)
1. Press Play, PLAY SOLO, and place a Common, a Rare, an Epic, a Legendary, a Mythic and an Infinite turret one after another (`GiveItem` ids: PebbleShooter, any Rare, RivetGun..., MeteorHammer, KrakenCannon, TheLastShot).
2. The Common only ratchets and clunks. Rare adds its tier chime and sparkles. Epic adds a power-up swell as it flies together and a low boom at the lock. Legendary adds a mid boom, Mythic a deep rumbling boom, and Infinite a huge hit and a glitch. On a phone each boom is also a strong vibration.

### KACHING on Luck multipliers (2026-12-15)
1. Press Play, PLAY SOLO, leave Auto Roll on. When a Luck multiplier lands, a cash-register "KACHING" plays.
2. Land a second and a third in the same chain: each KACHING is a step higher.
3. The next item resets the chain; the next multiplier's KACHING is back at the normal pitch.

### Sell unused turrets and structures (2026-12-15)
1. Press Play, PLAY SOLO. From the client command bar give yourself `MeteorHammer`, three `PebbleShooter`, a `RivetGun`, a `StoneKeep`, a `TimberShack` and two `WoodenFence`, about a second apart (`game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "PebbleShooter")`). Place the Meteor Hammer.
2. Open TURRETS: the bottom-right button reads "Sell 2 unused". Your turret cap is 3: the placed Meteor Hammer, the Rivet Gun and one Pebble Shooter make your lineup, and the other two Pebble Shooters are unused.
3. Tap it: those two cards get a red outline and the button turns gold, "Confirm: +2 Coins". Wait 4 s: it goes back to grey and the outlines go.
4. Tap it twice: "Sold 2 items for 2 Coins", the two cards go, and the button reads "None unused", dimmed.
5. Open STRUCTURES: "Sell 1 unused" (one Wooden Fence: the Stone Keep, the Timber Shack and the other fence are your best 3).
6. Buy Extra Turret in the Run Shop: the counts drop by one, because your lineup is one bigger.

### Full bag deletes the weakest item (2026-12-15)
1. Press Play, PLAY SOLO, pause Auto Roll (AUTO OFF). Give yourself four strong turrets from the client command bar, about a second apart: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "MeteorHammer")`.
2. Make the bag tiny from the server command bar: `game.Players:GetPlayers()[1]:SetAttribute("InventoryMax", 4)`.
3. Turn Auto Roll back on. Each roll still flicks through the slot and lands. Because every new roll is weaker than your Meteor Hammers, half a second later a grey puff covers the gem, the item shrinks away and "BAG FULL · DELETED" rises in grey. The Coin chip does not change (no Coins, no coins flying, no cash-register sound), and the bag stays at 4.
4. The first time, a "Bag full: the weakest item is deleted. Place or sell items to make room." toast shows too.
5. Test > Device > iPhone: "BAG FULL · DELETED" reads at the top.

### Monsters can't get into rooms (2026-12-15)
1. Press Play, PLAY SOLO. Give yourself a Timber Shack (`GiveItem`, `TimberShack`) and place it on the plaza. Walk inside it.
2. Spawn goblins and bats from the client command bar: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "ThistleWalker 20 Spawn1")`, then `"GnatSwarm 10 Spawn1"`.
3. They crowd around the shack and hit it from outside; none walks or flies through its walls or door. The shack's health bar drops. Once it is destroyed, they come for you.
4. Place a Wooden Fence across their path: goblins stop at it and chew through it, and bats fly over it.
5. Haunted Forest: ghosts still walk straight through rooms.
