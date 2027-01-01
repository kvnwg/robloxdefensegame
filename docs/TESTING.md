# Roll a Defense: testing

How to test each feature in Studio, moved out of `CLAUDE.md` on 2026-12-15. Add new test steps here.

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
3. Hold Shift (gamepad: click the left stick) to sprint. On a phone (Test > Device) push the thumbstick to its edge to run and ease off to walk (no RUN button since 2026-12-17).
4. Solo runs have no ROLL STATION stall near the plaza. To see it: Test > Clients and Servers, 2 players, start a run; the wooden stall appears ~46 studs from the map centre, facing it.

### Phase 3: Rolling
1. Start a solo run. The roll bar shows at the bottom: Coins, Luck, ROLL (cost), bag and Odds.
2. Press ROLL: the item reveal pops up with name, tier, mutation, trait and "1 in N". Coins drop by the cost. With too few Coins a "Not enough Coins" toast shows.
3. Some rolls land on "xN LUCK!": the chain badge shows the multiplier for the next roll; the next item resets it to x1.
4. DEBUG > **+1K coins**, then **Luck x1M** and roll: a "1 in 1K+" pull (for your Luck) plays the full-screen cutscene; from "1 in 1M+" everyone in the server also gets a message. Press Luck x1M again to turn it off.
5. Bag: select items and **Sell selected**, or **Sell all Common**: Coins go up, items disappear.
6. Odds: lists every item's "1 in N" at your current Luck; the Skip setting at the top hides small reveals below the chosen odds.
7. Auto Roll is free and on by default: in a run, Coins are spent and items arrive by themselves, one roll per reveal, whenever you can afford one. The AUTO button at the left of the roll bar (green ON / grey OFF) pauses and resumes it (remembered between sessions); manual ROLL still works while paused. No "Auto Roll" result ever appears and the SHOP has no Auto Roll items. In co-op it only rolls near the ROLL STATION ("Auto Roll paused: go to the ROLL STATION" otherwise).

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
5. DEBUG > **Kill me** for game over. The game-over screen shows **CONTINUE FROM WAVE 25**: it restores wave 25 with your bag, placed turrets/structures; your Coins are whatever you have now (they are not rolled back).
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
4. In a run, the gold **Stats** tile in the left rail (or a tap on the Coin chip) opens RUN STATS.
5. Game over → **LOBBY** button: you are back on the lobby island.
6. Co-op (Test > Clients and Servers, 2 players: one creates a party from PLAY > WITH OTHERS, the other JOINs it, the leader presses START): the ROLL STATION stall appears near the plaza with a billboard. Each player has their own Coins. Rolls only happen near the stall ("Roll at the ROLL STATION" hint otherwise); the RUN STATS button at the ROLL STATION opens Run Stats. Enemies have 1.75x health.

### Phase 9: World 2 — Desert
1. Press Play, DEBUG > **Unlock worlds**, PLAY > SOLO, pick world 2 (Desert) and PLAY SOLO. The map changes to sand dunes with cacti, mesas and sandstone gates; the sky is warm and hazy.
2. Stand in the open during a run: the orange HEAT pill (sun on a dark disc) shows under the wave card and health slowly drops (no regen while it burns). Walk under one of the four shade pavilions on the base rim (e.g. 146 studs north of the centre) or into a placed fortress room: the pill disappears and damage stops.
3. Every 70–130 s a SANDSTORM blows (banner, sandy fog and particles for 25 s): turrets shoot only at 60% range.
4. Desert enemies (Dune Scuttler, ...) walk in from all 4 gates and hunt you; bosses every 10 waves. Desert-only items (Scorpion Stinger, Sandstone Bulwark, Dune Scimitar) show in Odds.
5. Lobby/Game over → a Grasslands run loads the Grasslands map again.

### Phase 10: World 3 — Snow
1. DEBUG > **Unlock worlds**, PLAY > SOLO, pick world 3 (Snow) and PLAY SOLO: snowy peaks, pines, frozen ponds, icy gates with blue portals.
2. Stay outside: the FROST N% pill fills with ice colour slowly; during a BLIZZARD (banner, white fog, snow) it rises fast. At 40% you walk slower, at 80% you take damage.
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
2. Turrets shoot only at half range. Place a room (or a fortress) near your turrets: turrets within 35 studs of it get their full range back (there are no lanterns since D26).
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
1. Open **REBIRTH** with a fresh profile: "Reach wave 50 solo to rebirth" and a "Solo: wave 0/50" bar (steps since D14, solo only since 2026-12-16).
2. DEBUG > **Unlock worlds** (also marks all worlds cleared and gives 100K Coins). Buy a die and an upgrade, then REBIRTH (tap twice): Coins go to 0, dice and upgrades reset, worlds stay unlocked.
3. Start a run: Luck shows x1.5 (x2 after two rebirths). Coins from kills are x1.5 too.

### Phase 20: QA fixes
1. DEBUG > **Unlock worlds**, REBIRTH: works while a D14 step is met. Past the 5th rebirth, REBIRTH again needs a new world 8 clear.
2. Place a wall, let enemies damage it, pick it up and place it again: it keeps its damage.
3. A new run starts with 300 Coins and 40 s before wave 1; boss waves are beatable with a few turrets.
4. Haunted Forest: a turret with no room within 35 studs doesn't fire at enemies past half its range; with a room within 35 studs it uses its full range.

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
2. QUESTS tile > DAILY: 3 quests with progress bars. Start a run and kill enemies / roll / place turrets: the bars fill (pushed about once a second); no toast pops up (since 2026-12-17), the tile gets its red dot, CLAIM gives the reward. Placing a picked-up turret again doesn't count.
3. ACHIEVE tab: lifetime goals with progress; finished ones are first with CLAIM (no toast since 2026-12-17). Badges with id 0 are skipped (see Needs the user).
4. TITLES tab: unlocked titles (e.g. Rookie from First Blood) can be equipped; your name + title float over your head (Shimmer / Rainbow titles move). REMOVE clears it. SKINS tab: equip an unlocked roll skin (e.g. Ember after 1,000 kills); rolls then show an aura + motes around the build-up orb and extra particles in the skin colors (tier colors stay).
5. DEBUG > **Unlock worlds** is not a clear; to see the ceremony start a run, DEBUG > **+5 waves** up to wave 100 and **Kill all**: slow motion, the camera circles the map centre, fireworks, black bars and a WORLD CLEARED card with the world name, "+N Cash" and "World 2: Desert unlocked!"; tap to skip. The usual WORLD CLEARED screen follows.
6. LOBBY: the newly unlocked world's portal trembles, its chains shatter in a burst of light and a "World 2: Desert unlocked!" toast shows. It plays only once (SeenUnlockedWorld).

### Luxury pass 1–4 and 6
1. Press Play: the loading screen (gold logo over a grassy hill with turrets, gold bar, tips) fades into the lobby island: fountain, PLAY button bottom-centre, Dice Shop (west), Index museum (east), leaderboards (north), 8 world portals (locked ones sealed). Walk up to a die: a card with BUY / EQUIP and an effect preview. Walk up to a portal: info card with PLAY (opens the PLAY menu with that world picked).
2. Start a run, DEBUG > **+1K coins**, **Luck x1M**, roll: rare pulls build up (screen dims, heartbeats, roll bar glows), burst in the tier color with its own sound and banner; some flicker through rarer tiers first. Land a few "xN LUCK" results: a big pulsing chain multiplier grows and the music pitch rises; it shatters when an item lands.
3. Kill enemies: coins fly into the Coin counter, which counts up; new items pop no toast (since 2026-12-17); item cards have rarity borders (animated for Mythic+).
4. Wave start: the camera sweeps over the map to the gates (any key/tap skips), then the WAVE banner. Boss waves: a boss name card with silhouette, title and HP bar; boss hits freeze-frame briefly. DEBUG > **Hurt me 25%** x3: below 25% of your health the screen edge pulses red and a heartbeat alarm plays.
5. With a turret augment (e.g. after wave 10), turrets glow at the base; idle turrets scan and pause.
6. Footsteps change with the ground (grass, stone plaza, wood); each world has its ambient sounds; music is calmer between waves and louder on busy and boss waves.
7. Press B: the camera eases out to a higher view, and back when you leave build mode.
8. After a Legendary or rarer pull, tap PHOTO: UI hides, free camera (WASD/QE + drag, or touch drag/pinch), FILTER and EXIT.
9. Settings: Camera shake, Wave camera and Hit-stop toggles (saved), Photo mode button.

### Reference pass (rolling, HUD, menus, weapons removed, turret effects)
1. Press Play: big gold Coins bottom-left, glossy tiles on the left, coloured pills top-centre (Dice, Index, Shop), Claim pill + gear top-right, a featured offer with spinning rays on the right that changes every 4 s. No weapons or hotbar anywhere.
2. Claim: Daily Rewards with a red header, Day 1–6 tiles and a tall Day 7; today's tile glows gold; "Reward Ready!" claims it (check stamps in). Gear: Settings with ON/OFF pills and yellow sliders.
3. Start a run, DEBUG > +1K coins, roll: each result pops in a small slot top-centre (3D item on a tier-coloured gem, tilted "1 in N", name). Luck multipliers pop as big "X2"/"X3" badges with a scatter, then line up left of the slot and fly into the next item. DEBUG > Luck x1M: rare pulls add rays and sparkles; 1 in 1K+ for you zooms to the centre with the build-up. (There is no FOCUS button since 2026-12-17.)
4. Bottom bar: BAG (count), ROLL hexagon (cost / FREE), AUTO on/off, BUILD (count of placeable items) (no ODDS or FOCUS since 2026-12-17); Coins and Luck chips above it.
5. Place turrets of several tiers (DEBUG > Luck x1M): Epic has a spinning ring, Legendary a gold column and orbiting orbs, Mythic flames and runes, Divine a light pillar, Cosmic a galaxy disc, Infinite rainbow glitch. Placing flashes a ring; gates flare at wave start. Settings > Performance trims the effects.
6. UPGRADE tile: full-screen hex map; drag/pinch; tap a grey hex for its tooltip, tap again to buy (turns blue, next hexes reveal from "?"). Health needs Damage I first.
7. INDEX tile: 4-wide grid of slowly swaying 3D items with rarity borders and "1 in N"; mutation tabs left, filters right; tap a tile for its card.
8. REBIRTH tile: "1x ➜ 1.5x Luck/Coins", worlds bar. DEBUG > Unlock worlds, tap Rebirth twice: "Rebirth successful!"; the ⬆ button shows 1 point; Rebirth Stats rows with yellow "+" and Reset.

### No Core (enemies hunt players)
1. Press Play, start a solo Grasslands run. There is no Core in the plaza; the wave card's bar shows your health (e.g. "100 / 100").
2. Wave 1: enemies walk in from the gates toward the centre, then chase you. Run somewhere else on the map: they follow (re-pathing around things), and hit you when they reach you (red screen edge, hurt sound, bar drops). Out of combat your health regenerates.
3. Place a turret: it kills enemies as before. Put a Clay Brick Wall on an enemy route ~200 studs out: enemies passing within its attract radius stop and attack it. Wall yourself in with structures: enemies attack the structure in their way.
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
1. Press Play, start a run, DEBUG > +1K coins and roll (or `DebugRequest("GiveItem", id)`) a few walls, rooms and a platform.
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
4. Bag and Index: item names and tier names are in their tier's colours. Infinite rows slowly cycle the rainbow.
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
4. Two clients (Test > Clients and Servers): player 2 sees the party under OPEN PARTIES and JOINs; the leader presses START, both see the countdown and the run starts with 2 players (ROLL STATION stall appears).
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
5. Stand in the sun: HEAT shows under the wave card (not over the roll result). Step under a pavilion: it goes away.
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
5. Wait for POISON FOG (or set RunState `Weather` = "PoisonFog" on the server): a sickly olive-green murk rolls in under a cloud deck, glowing spores drift down past you, and the green POISON pill shows under the wave card. Step under a rim shelter: the pill goes away.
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
2. In a run the wave card and boss bar are charcoal checkered cards; TURRETS (orange) and STRUCTURES (blue) are glossy blocks with a turning 3D model sticking out of the top (D16); (ODDS and FOCUS were removed 2026-12-17).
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

### One currency: Coins (D17)
1. Press Play. Bottom-left a gold coin and "300", with "Luck x1" under the number. Buy the Stone die in the Dice Shop (100 Coins): the number drops to 200 and the line reads "Luck x2".
2. PLAY SOLO. The bottom-left Coins hide; the roll bar's Coin chip shows the same number. A gold **Stats** tile sits at the top of the left rail, where Rebirth was. After a few seconds a toast says Coins are kept for Dice and Upgrades.
3. START WAVE 1 and let turrets kill: the chip counts up with each kill, then jumps with the wave-clear bonus. DEBUG > Next boss, kill it: a "Boss bounty! +N Coins" toast and a big jump.
4. At game over or back in the lobby the Stats tile goes away, Rebirth returns and the bottom-left Coins show your new total (nothing was taken away at the end of the run).
5. Open Dice, Upgrades, Rebirth, Shop, Spin, Daily and Quests: every price and prize is in Coins with a coin icon; no "$" or "Cash" anywhere. Rebirth reads "1x Coins > 1.5x Coins" and "Resets Coins, dice and upgrades".
6. With a checkpoint (wave 25), CONTINUE restores the wave, bag and placed things; your Coins stay as they are now.
7. Co-op (2 players): each player has their own Coins and both get the full kill Coins.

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
1. In Edit, run in the command bar: `print(#require(game.ServerStorage.MapTools.VoxelMonsterBuilder:Clone()).KitAll())`. It prints 157 (85 monsters and 72 colour variants since the monster variety of 2026-12-18; 94 before), and `ServerStorage.MonsterKit` holds only `Vox…` kits. Then bake them: `print(require(game.ServerStorage.MapTools.MonsterKitBake:Clone()).BakeAll())`. Do both again after any change to the VoxelMonsters data.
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
8. Test > Device > iPhone: the wave card, roll slot and Claim pill share the top row without overlapping; toasts (e.g. "Bag full") appear below the roll slot, not on its item name.

### TURRETS and STRUCTURES buttons (D16)
1. Press Play, PLAY SOLO, DEBUG > Luck x1M or give yourself a few turrets and structures (`DebugRequest("GiveItem", "PebbleShooter")`, `"StoneKeep"`).
2. The roll bar shows an orange **TURRETS** button with a grey 3D gatling swaying on top, EQUIP BEST ("Turrets 0/3 · Structures 0/3"), a blue **STRUCTURES** button with a grey 3D castle (no ODDS or FOCUS since 2026-12-17; the band ends just past STRUCTURES). Each red badge counts that kind in your bag.
3. Tap TURRETS: the model spins once and the TURRETS panel opens: orange header with the 3D gatling, "TURRETS N", "Bag n/30 · Rerolls n", only turret cards, "Select items to sell" and "Sell N unused". Tap X.
4. Tap STRUCTURES: the blue STRUCTURES panel with only structures and its own "Sell N unused". PLACE on a card starts build mode.
5. Press EQUIP BEST, then open either panel: the turret hotbar disappears with the roll bar and comes back when the panel closes.
6. Press B: the quick build tray still opens.
7. Test > Device > iPhone: "TURRETS" and "STRUCTURES" are readable on the bar; the panel fits the screen.
8. Every card shows a 3D picture of its item on a stage in its tier colour (gold for Divine, a dark rainbow for Infinite), with the mutation top-left and the trait bottom-left. Big turrets fill their stage like small ones.
9. Leave the TURRETS panel open while Auto Roll runs: new items pop in as new cards, and the other cards and pictures stay put (no flicker).
10. Every turret card shows its tier in the tier's colours (Infinite cycles the rainbow) with its role ("Infinite · Sniper"), and a big DPS number with a small "DPS" over it, bottom-left beside PLACE. Rarer turrets have bigger numbers (Common in the tens, Infinite in the trillions: "1.6T"). Structure cards say "HEALTH" and name the kind ("Rare · Platform", "Uncommon · Room"). The sell value is a coin chip in the stage's top-right corner.

### Loading screen and PLAY menu (2026-12-14)
1. Press Play. The loading screen is the lobby's night sky with stars: a pair of 3D dice (ivory and red) over a gold "ROLL A / DEFENSE" wordmark, rolling every few seconds and landing on a six, and at the bottom a thin gold line with the status, the percent and one tip. The status reads "LIGHTING UP THE WORLD" for a few seconds. Then the sky lifts and the camera glides down from above the plaza into your camera behind your character while the logo rises away, with a whoosh; a click cuts it short. When it lands, the lantern pools around the fountain, the Dice Shop's purple and the Hall of Rarities' gold dome are already lit. Watch for 20 s: nothing switches on afterwards. The Daily popup opens about 1.5 s after the landing.
2. In the lobby: a green PLAY button breathes at the bottom centre, with a flaming sword sticking out of its left end that rocks gently. A shine sweeps across it every few seconds.
3. Close the Daily popup and press PLAY. The cards scale in with a sweep sound. Each world is a picture card: Grasslands hills, Desert ruins and cacti, Snow pines, Swamp mushrooms, a volcano, palm islands, a haunted forest and sky clouds. Each has a number badge, its name and a status line.
4. Locked worlds are greyed with a lock chest in the corner and "Clear world N" in red. Tap one: an error buzz and the card wiggles. Grasslands has a gold outline and a gold check.
5. NEW RUN / CONTINUE switch (CONTINUE reads "NO SAVE" without a checkpoint), and a big green PLAY SOLO with "World 1 · Grasslands" under it. Press it: whoosh and power-up, the menu closes and the run starts.
6. WITH OTHERS: the cards get shorter; OPEN PARTIES and 2/3/4 PLAYERS + CREATE PARTY fit under them, and the subtitle says Coins are shared.
7. Test > Device > iPhone: the loading screen fills the whole screen, including behind the notch; the dice and the wordmark fit, and the tip line sits under the progress line. The PLAY menu covers the left rail, has no subtitle, and shows the worlds as one row you swipe sideways, with PLAY SOLO visible.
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
7. Finish a daily quest or unlock an achievement: no toast (user request 2026-12-17, "no random popups"); its tile gets the red dot.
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
5. Play the Desert (the HEAT pill shows in the open), then die and pick another world: the pill is gone.
6. Test > Device > iPhone: the plaza rings and the spawn stone read clearly behind the HUD.

### Falling stacks (2026-12-15)
1. Press Play, PLAY SOLO. From the client command bar, give yourself two Timber Shacks and a Stone Keep, one second apart: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "TimberShack")`, again, then `"StoneKeep"`.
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

### New structures, tag declutter (2026-12-15; lanterns removed 2026-12-16)
1. Press Play, PLAY SOLO. Open the Index: it includes Aurora Deck, Prismatic Rampart, Nebula Dais and Paradox Barrier, and no lantern (206 items in the game since D30).
2. Place a Stilt Platform and mount two turrets side by side on its roof (build mode, roof pads). From the plaza only one tag shows where they overlap, and the platform's own tag is hidden. Move the camera until they separate: both turret tags fade in.
3. Let enemies hit the platform: its tag and health bar appear above the turrets, clear of their models.
4. Test > Device > iPhone: place two spiked rings next to each other; their tags never run into each other (the rarer one stays).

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
1. Press Play, PLAY SOLO. Give yourself `CrystalBastion` (Legendary room) and `WorldsmithFortress` (Infinite room) from the client command bar, about a second apart (place at most 3 structures, or pick one up first).
2. Place them: the Crystal Bastion is 4 rooms in a 2 × 2 block. The Worldsmith Fortress is a 51-stud castle of 9 rooms: four tall corner towers with banners, four halls with doors facing out, and a taller keep in the middle.
3. In build mode with a turret, each room's roof has a glowing pad. Mount a Pebble Shooter on a front room.
4. Stand in front of the Crystal Bastion and press DEBUG > **Hit structure 30%**. The room nearest you crumbles: its blocks tip outward, fall and fade in a cloud of dust with a crash, and a low mound of rubble stays on its floor. A toast says "A room of your Crystal Bastion fell! 3 of 4 left". The turret on it drops onto the next room's roof.
5. Press it three more times: one more room falls each time, and the last one topples the fortress ("was toppled!"). The turret lands on the ground.
6. Place a fresh one and let a wave of goblins attack it: they chew through the nearest room, walk over its rubble and start on the next one.
7. Rarer walls are long ramparts of rooms (Infinite: 5 × 2 rooms).

### Rarer turrets build louder (2026-12-15)
1. Press Play, PLAY SOLO, and place a Common, a Rare, an Epic, a Legendary, a Mythic and an Infinite turret one after another (`GiveItem` ids: PebbleShooter, RivetGun (Rare), PlasmaPinwheel (Epic), MeteorHammer, KrakenCannon, TheLastShot). The bag must have room to pick one back up; a full turret cap needs one sold or picked up first.
2. The Common only ratchets and clunks. Rare adds its tier chime and sparkles. Epic adds a power-up swell as it flies together and a low boom at the lock. Legendary adds a mid boom, Mythic a deep rumbling boom, and Infinite a huge hit and a glitch. On a phone each boom is also a strong vibration.

### KACHING on Luck multipliers (2026-12-15)
1. Press Play, PLAY SOLO, leave Auto Roll on. When a Luck multiplier lands, a cash-register "KACHING" plays.
2. Land a second and a third in the same chain: each KACHING is a step higher.
3. The next item resets the chain; the next multiplier's KACHING is back at the normal pitch.

### Roll slot stays centred (2026-12-16)
Screenshot each step at desktop size and on Test > Device > iPhone into `docs/design-review/roll-slot/`.
1. Press Play, PLAY SOLO, Auto Roll on for 2 minutes: every result blooms around the gem's centre (no diagonal slide
   up-left), and the odds, name and tier line stay fully on screen under the top edge.
2. Settings > "Skip animations below" 1 in 100: quick results arriving while the previous one shrinks away show
   at full size in the slot's centre (they used to keep shrinking into the top-left corner).
3. A Luck chain of 1 to 4 badges, then an item: the item blooms right of the badges, then the slot slides back to the
   centre. Rejoin mid-chain: the row is rebuilt and the slot sits centred with it.
4. A rare pull (DEBUG Luck so a 1 in 1K+ pull comes quickly): after the cutscene the next result lands at the top
   centre, full size.
5. A full bag (BAG FULL · DELETED): the item shrinks into the gem's centre.
6. A Double Roll: the twin card sits right of the slot and stays clear of the top-right HUD.
7. Any step that still shows the result off-centre or cut off: write down exactly what was on screen just before.

### Rolls show base odds, never Luck-adjusted (2026-12-16)
1. Press Play, PLAY SOLO. Raise your Luck a lot (DEBUG Luck, a Luck potion, or a long Luck chain).
2. Every item that lands in the roll slot shows its own "1 in N", the same number its Index tile shows with the Index
   Luck toggle off. The ticker's previews show their own base odds too.
3. A rare pull's cutscene stamps the base "1 in N" (the CATACLYSM's line under it still says "with xN Luck"). Its
   build-up counter climbs towards those odds, never your Luck's: a SURGE's four beats end on the round number at or
   below them ("1 in 2, 1 in 780, 1 in 47,000, 1 in 500K+" for a 1 in 700K item), a CATACLYSM's climb stops a tenth of
   the way and its roll carries the counter on ("... 1 in 50B+" rolling to "1 in 500B+" for a 1 in 550B item); the
   last beat's scramble never shows more than the item's odds. DEBUG Pull 1M (Sky Citadel, 1 in 550B) and a SURGE
   pull both show it.
4. A pull big enough for the server message (1 in 1M for you) says the base odds in the message.
5. Which reveal plays still depends on your Luck: with high Luck, an item with base odds above 1 in 1,000 that is easy
   for you lands as a normal pop.

### Items land silently, Luck badges KACHING (2026-12-16; replaces "Every item landing is heard")
1. Press Play, PLAY SOLO, leave Auto Roll on. Before each result the ticker clicks as before. A turret or structure that
   lands makes no sound at all: no reel-stop ding, no tier pop or chime (`Audio.Landing.Sound` is false).
2. A Luck multiplier still plays the KACHING (higher with each step of a chain, bells from x5, jackpot from x10).
3. A Double Roll twin card, a result that waits behind a big reveal, and a new roll deleted by a full bag are silent too.
4. A rare pull (1 in 1K+ for you) still plays its cutscene with all its sounds.
5. To log it: in the client, wrap `AudioController.Play` / `PlayTier` / `PlayReveal` to print each name with
   `os.clock()`; over 30 rolls the only sounds between ticks are badge sounds and cutscenes.

### Sword icon (2026-12-15)
1. Press Play: the lobby PLAY button, the PLAY menu header and PLAY SOLO show a flat cartoon steel sword (gold guard, brown grip, thick outline), not the fire sword.

### Sell unused turrets and structures (2026-12-15)
1. Press Play, PLAY SOLO. From the client command bar give yourself `MeteorHammer`, three `PebbleShooter`, a `RivetGun`, a `StoneKeep`, a `LogHut` and two `TimberShack`, about a second apart (`game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "PebbleShooter")`). Place the Meteor Hammer.
2. Open TURRETS: the bottom-right button reads "Sell 2 unused". Your turret cap is 3: the placed Meteor Hammer, the Rivet Gun and one Pebble Shooter make your lineup, and the other two Pebble Shooters are unused.
3. Tap it: those two cards get a red outline and the button turns gold, "Confirm: +2 Coins". Wait 4 s: it goes back to grey and the outlines go.
4. Tap it twice: "Sold 2 items for 2 Coins", the two cards go, and the button reads "None unused", dimmed.
5. Open STRUCTURES: "Sell 1 unused" (one Timber Shack: the Stone Keep, the Log Hut and the other shack are your best 3).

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
4. Place a Clay Brick Wall across their path: goblins stop at it and chew through it, and bats fly over it.
5. Haunted Forest: ghosts still walk straight through rooms.

### Rare-pull cutscenes (2026-12-15)
1. Press Play, PLAY SOLO, turn Auto Roll off (AUTO OFF). Open DEBUG and press **Pull 1K**: the ticker stops dead on a Common and judders, then the SURGE plays (about 4.6 s): the card lifts, the orb climbs 1 in 10, 100 ... with four heartbeats, the screen goes still, the orb bursts and the item shows with its odds stamp, then the item's own picture flies into the TURRETS or STRUCTURES button, which catches it (since 2026-12-18, see "Rare pull lands in its bag button" below), and the HUD comes back.
2. **Pull 10K**: it starts the same, then the screen cracks from the orb in three snaps, the music tape-stops, the camera swings up over you, a light column and ground rings rise, the counter climbs, everything implodes to a point, the screen shatters like glass, and the item stands giant in the world (about 9.3 s). Your column stays faint and thin for a few seconds after.
3. Tap during the SURGE after a second: it jumps to the burst and is over in about a second. Tap during the CATACLYSM after the shatter: it goes straight back to your camera.
4. Start a wave and wait until monsters reach you, then **Pull 10K**: they freeze when the screen goes dark, get thrown back at the shatter, and you take no damage until it is over.
5. Settings > "Skip animations below:" tap until it reads "1 in 10K": **Pull 1K** shows no cutscene; **Pull 10K** still plays. Set it back to Off.
6. Test > Device > iPhone: both cutscenes fill the whole screen (no gaps at the sides), and the thumbstick and jump button disappear for the CATACLYSM and come back after.
7. To freeze a beat for a screenshot: in the client command bar `game.Players.LocalPlayer:SetAttribute("CutsceneHoldAt", 2.8)` (seconds from the Jam; clear it with nil). `CutsceneTimeScale` 0.25 slows it down.

### Shop, Jackpot spins, Double Roll and passes (2026-12-15)
1. Press Play and open the Shop tile. An orange "Shop" banner; sections Featured, Jackpot Spins, Mega Jackpot, Passes, Extras, each with a pill title. Every price button is green with the Robux sign. The rays behind Double Roll turn, the pictures bob, one price button at a time gets a light sweep. Tap the tabs right of the window: it scrolls there and the tab lights up; scroll by hand and the lit tab follows.
2. In the Device emulator (a phone), open it again: all five tabs fit beside the window as icons, the active one on a gold pill.
3. In Studio, TEST-buy Double Roll: it turns OWNED, your name in chat gets a gold [VIP], a gold trail follows you, and the HUD Luck reads x1.5.
4. PLAY SOLO. Each item roll now shows a second, smaller item right of the slot with a gold DOUBLE ROLL tag; both go in the bag.
5. TEST-buy 1 Jackpot spin and 1 Mega spin (in the shop). The roll bar shows a gold x1K and a violet x10K button with a "1". Tap x1K: a X1K Luck badge lands in the slot with "Jackpot! x1,000 Luck on this roll", and right after it an item (never another badge) rolled at x1,000 your Luck. The count drops to 0 when the item lands, and the button hides. A hit rarer than 1 in 1K for your normal Luck plays the SURGE (1 in 10K: the CATACLYSM). Same for x10K. In the lobby, USE says "Use it during a run"; in a co-op run it says "SOLO RUNS ONLY" and the roll bar buttons are hidden.
6. TEST-buy 3x Luck, 1.5x Luck, 2x Coins and 2x Roll Speed: in a solo run Luck reads x3 and x1.5 more each, the rolls come twice as fast, and kills pay twice the Coins.
7. **Odds:** every paid random item has a blue ODDS button: the Double Roll card, the Jackpot and Mega bands, x3 and x1.5 Luck, both Luck Potions, both Trait Reroll packs. Tap each: a window lists every outcome with its percentage (they add up to 100%, with a rounding note under them). Jackpot: each tier at your Luck x1,000. Luck boosts: "Now" and "With it" columns that differ, each Luck badge on its own line. Trait Rerolls: each trait. Own a Luck pass and its ODDS shows one column.
8. **Region block:** in the Server view, run `workspace:SetAttribute("ForcePaidRandomRestricted", true)`. The price buttons of those items read UNAVAILABLE, tapping one says "Sorry, this item is unavailable in your region", and TEST-buying a Jackpot is refused; 2x Coins, 2x Speed and +20 Slots still sell. Set it back to false and they return. On the live game, also try Test > Player Emulator with a region where paid random items are restricted.

### HUD restyle (2026-12-16)
1. Press Play. The left tiles are 66 px. The PLAY button is covered in faint studs under its label.
2. Open Quests: an aqua banner wider than the window, outlined in near-black, a Title Case "Quests" title, and a red X with a near-black outline. Each tab's icon hangs over the left end of its pill without covering the tab before it; the active tab is aqua, the rest grey.
3. Open the Index: the None / Golden / Rainbow / Shadow / Void tabs are grey with the active one coloured; the right-hand filters likewise. Tiles are coloured by tier (grey Common, green Uncommon, blue Rare, purple Epic), brighter for items you have rolled.
4. Close it and open Daily Rewards: the X has a near-black outline on the red header.
5. PLAY SOLO and START WAVE have studs under their text, and so does EQUIP BEST on the roll bar.
6. In the Device emulator (a phone), open any menu: the left tiles and the Coins slide off the left edge and the START WAVE row hides; close it and they come back. On desktop they stay.

### Left menu icon motion, grow from centre, label motion (2026-12-16)
1. Play. Watch the left menu for 10 s: the Upgrade arrow bobs, Spin throws out little bursts of stars past its edge, a double shine sweeps across the Quests cup every 2-3 s, the Boosts potion fizzes inside the bottle, and Shop / Dice / Boosts / Stats take turns (wiggle, twirl, slosh, hop). No bubble or star stays on another tile's label.
2. Daily Rewards: the Day 1 tile pulses around its own centre (its middle doesn't move) and draws over the other days while big.
3. Window titles, the left menu names, stud buttons and the wave title get a gold light sweeping across their words now and then, one at a time per group.
4. Open PLAY: the world names type in one after another; picking a world punches its name.
5. Device emulator (a phone): close any window and repeat 1.

### COMING SOON worlds 6-8 (2026-12-16)
1. Open PLAY: Ocean Islands, Haunted Forest and Sky Realm carry a gold COMING SOON tag and "New world on the way"; tapping one buzzes and keeps the current pick.
2. Walk to their lobby portals: sealed, "NEW WORLD / COMING SOON"; the walk-up card's button is a grey COMING SOON.
3. Command bar (client, Play): `game.ReplicatedStorage.Remotes.PartyRequest:FireServer("Solo", {World = "OceanIslands"})` shows "Ocean Islands is coming soon" and nothing starts.

### Gold on the ground (2026-12-16)
1. Start a solo run and wave 1, let monsters come close, DEBUG Kill all.
2. Gold piles (spinning crown coins over a small stack) lie where they died; your Coins don't rise for piles you aren't standing on.
3. Walk over a pile: the coins fly into you, "+N" pops, the Coin chip counts up. Piles farther than 45 studs show a coin marker.
4. Leave a pile alone: it blinks after 82 s and is gone at 90 s. Game over: the piles fade and are lost. World clear: they are paid.

### Waves and Living Walls (2026-12-16)
1. Wave 1 of Grasslands spawns 50 monsters (was 100); a Thistle Walker has 160 health at wave 1 (was 80).
2. (Living Walls is retired since 2026-12-19: structures don't heal. See "No structure regen" below.)

### Label glint everywhere (2026-12-16, round 2)
1. Play and start a solo run. Watch for 10 s: a gold light runs across one label's words about every second (menu names, START WAVE, AUTO WAVE, the right column titles, the Coin and Luck numbers), never more than one or two at once, and the same label not again within 6 s.
2. Open the Shop: "DOUBLE ROLL", section titles, tab names and perk chips take turns. Coloured words (the green badge numbers, "Reward Ready!") get a white light instead of a gold one.
3. Open any menu so the roll bar slides away: its numbers no longer get a turn.
4. Device emulator (a phone): the Daily window's day names and counts glint the same way.

### Fortress look (2026-12-16)
1. Start a solo Grasslands run. In the client command bar run `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "EternityCitadel")` and the same with `"MoonstoneHall"`, then place both from the STRUCTURES panel.
2. Moonstone Hall (3 × 2): the four corner rooms are towers, with gold parapets on corbels, a crimson banner on the outer side wall and a tall one beside the door. The middle rooms are plain.
3. Eternity Citadel (3 × 3): rainbow banners on the four towers and on the keep's front above the front-middle room, a rainbow crown of 8 crystals floating over the keep, rainbow flags, a dark stepped footing around the whole fortress. No crystals on the pillar caps.
4. Stand in front of the Eternity Citadel and press DEBUG "Hit structure 30%" three times (a hit never carries on into the next room): each hit drops the nearest room into rubble ("A room of your Eternity Citadel fell! 8 of 9 left", then 7, then 6). When the front-middle room falls, the keep's banner shows behind it; a falling tower takes its banner and parapet with it; the footing stays.
5. Check a Divine (e.g. Sunken Cathedral) on a light wall: pale gold banners with a dark frame and a dark diamond, never olive.

### Last boss takes 2 hits; rebirth steps count solo runs (2026-12-16)
1. Solo Grasslands run, no Health upgrades, Rebirth Stats or Iron Skin. DEBUG `SetWave 100`, `KillAll`, `SpawnEnemy VerdantColossus 1`, stand by it: its first hit takes about 58% of your health (670 of 1,153) and leaves you alive, the second kills you. In the other worlds the last boss takes 64–86% a hit: 2 hits everywhere.
2. DEBUG `SetWave 90`: the wave-90 boss hits as before (`BossDamageTakenMult`).
3. Fresh profile: REBIRTH shows "Reach wave 50 solo" and "Solo: wave 0/50"; check that the longest text ("Clear World 8: Sky Realm solo again") fits on a phone (Device emulator).
4. Solo run past wave 50: "Rebirth unlocked!" and the bar reads "Wave 50 reached solo".
5. Two players (Test > Local Server, 2 players): a co-op run past wave 50 toasts "Rebirth steps count solo runs only" and the Rebirth menu still says "Solo: wave 0/50". A co-op clear still unlocks the next world for both.
6. DEBUG Unlock worlds: every rebirth step is met (it sets the solo records too).

### Hit flash and stop (2026-12-16)
Full checks with expected numbers: `docs/design-review/hit-react/BRIEF.md`.
1. Press Play, PLAY SOLO, START WAVE 1. When monsters walk in, DEBUG > **Hit stop poke**: the Output logs the nearest monster each frame. Each stop shows about 12 lines at speed 0 (0.2 s), then it walks at its own speed while IMMUNE. The summary says each stop stood 0.183–0.217 s and it stood about 27–34% of the time (at most 33%).
2. DEBUG > **Next boss**, start the wave, then **Hit stop boss** when the boss is close: stops of 0.2 s with 1.2 s of walking between them, about 11–15% standing (at most 14%).
3. Place turrets and let a wave walk into them: every monster turns white for a moment when hit (at most about 3 times a second), its legs freeze mid-step and its body tips back a little, then it walks on. The horde still comes on under fire.
4. Killing hits (since 2026-12-18): a killed monster stands white where it was hit for 0.2 s (bosses 0.3 s), then falls apart and its pieces ease back to their own colours as they tumble (see "Kill flash" below).
5. Settings > Performance on: fewer flashes at once and no glow.

### Potion drops (2026-12-16)
Full checks: `docs/design-review/potion-drops/BRIEF.md`.
1. Solo run, wave 1. DEBUG **Drop Luck potion**: a bottle pops out of the nearest monster, flies into you, flashes "LUCK POTION!" / "2x Luck · 60s", then counts down in a ringed slot in the bottom-right tray. The Luck chip doubles at once and drops back when the timer ends. Output: `[PotionDrops] ... got a Luck Potion (+60s, ...)`.
2. **Drop Speed potion**: "ROLL SPEED POTION!", rolls come faster for 60 s. A second drop of one you have says "+60s" and adds to its timer (at most 5:00); one that fills it to 5:00 says "MAX".
3. **Potion drops 100%**, then fight: kills drop potions until both timers are near 5:00. Press it again for 0.1%: the log shows about 1,000 kills between drops.
4. Drop one right after **Pull 1K**: the flash waits for the cutscene. Game over or the lobby clears the buffs.
5. Co-op: drops work in co-op too, only on the screen of the player who got it.
6. Desktop and phone screenshots of the flash and of the tray with both buffs, saved in `docs/design-review/potion-drops/`. On a phone the flash card stays above the roll bar.
7. Studio's screen capture leaves out AlwaysOnTop billboards (the flying bottle, damage numbers): check those by eye, or switch AlwaysOnTop off on the bottle just for a capture (`potion-drops/NOTE.md`).

### Rolling only during waves, First Round Buff, Nonstop Rolling (2026-12-16)
Full checks: `docs/design-review/roll-gating/BRIEF.md`.
1. DEBUG > **Roll log** (Output "[RollLog] on"). Press Play, PLAY SOLO, keep Auto Roll on and don't press START WAVE 1. Top right, left of the Claim pill (on a phone: under the top row), a small FIRST ROUND BUFF counter reads 20 and ticks down with each roll. The Output shows roll #1 to #20 with via=Buff, then no more rolls.
2. At 0 the number turns grey. Above the roll bar a dark pill says "Rolling resumes at wave 1" (after a checkpoint CONTINUE it names the wave you continue at, e.g. "at wave 26"). About 40 s after joining a gold KEEP ROLLING tag pops into it with a red X on its top right; it tucks away after 14 s, and comes back at most every 3.5 minutes. Press the X: the tag pops away, the text stays, no SHOP opens, and it stays away 10 minutes.
3. Press START WAVE 1: the counter and the pill pop away, the Output shows "wave 1 STARTED (rolling)", and rolls go on (via=Wave).
4. When wave 1 ends ("wave 1 OVER (break: rolling waits)") nothing rolls until START WAVE 2. The pill says "Rolling resumes next wave" (with AUTO WAVE: "Rolling resumes in 5s", counting down).
5. Tap the pill while the KEEP ROLLING tag is up: the SHOP opens at NONSTOP ROLLING, the first and biggest card (rainbow frame, 1,000 Robux), outlined in gold. Press its price button (TEST grant in Studio): OWNED. Back in the run, rolling goes on in breaks (via=Nonstop) and the pill is gone. DEBUG > **Nonstop pass** takes it away and gives it back.
6. DEBUG > **Buff 3** in a break: the counter shows 3, three rolls follow, then rolling waits.
7. Jackpots: USE 1 in a break says "Jackpots roll during waves: start the next wave". During the buff a Jackpot uses 2 buff rolls; with 1 left it says "Not enough First Round Buff rolls left".
8. CONTINUE from a checkpoint: the counter starts at 20 again before the first wave.
9. Co-op (2 players): each player has their own counter; rolls only happen at the ROLL STATION; the pass helps only its owner.
10. Test > Device > iPhone: the counter sits under the top row and touches nothing; the pill sits above the turret hotbar.

### Run Stats (2026-12-16)
1. Press Play. The Output has no error and no "Infinite yield" on `RunStats` or `RunUpgradeRequest`. The lobby's left rail has no Run Shop tile.
2. PLAY SOLO. The Index window's title bar now reads Index | Stats | Quests (Stats only during a run, D33; Rebirth is a tab of the Upgrade menu since 2026-12-18, and in a run its button reads "Finish run"). No toast about it.
3. Open Stats from the Index tile, then with the Coin chip on the roll bar (it opens the Index window on Stats). Before wave 1: Luck equals the roll bar's Luck chip, Coins 0, "No damage yet", tiles 0. Auto Roll runs: ROLLS counts up and BEST PULL shows the rarest item with the same "1 in N" as its Index entry at x1 Luck.
4. Place a turret, START WAVE 1, keep the panel open. KILLS and DAMAGE climb about once a second; the strongest turret card shows its model, name in tier colours, damage and kills. Leave gold on the ground: COINS MADE shows "+N on the ground"; walk over it: the number moves into COINS MADE.
5. Place three turrets: #2 and #3 appear under NEXT STRONGEST. Pick one up: "in bag" (or IN BAG on the big card). Sell it: "gone", its damage stays.
6. When a Luck badge (x2 ...) waits in the roll slot, the Luck card shows "x2 CHAIN". Hover the Luck card: the tooltip lists die, upgrades, rebirths, Index, potions, augments and "your next roll is at xN Luck".
7. Press DEBUG **Run stats** (or from the client command bar `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("RunStats")`). The Output prints `[RunStats] ...` lines: the run, then per player Luck and its parts, Coins made and gold on the ground, kills, rolls, deaths, turret damage, best pull and the top turrets. Every number matches the panel (the panel rounds: 12,345 shows as 12.3K).
8. DEBUG Kill me. The Output stays clean; the Stats tab hides with the run (Index | Quests). DEBUG Run stats still prints the ended run ("ended: GameOver", time frozen). PLAY AGAIN: every number starts from zero.
9. Reach wave 25 (a checkpoint), fire `DebugRequest:FireServer("OldCheckpoint")` (it writes the old Run Shop levels into the checkpoint, as old saves hold them), DEBUG Kill me, CONTINUE: wave 25 comes back, the cap is still 3 and the Output stays clean.
10. Without the Run Shop: the cap reads Turrets 0/3 · Structures 0/3 with no rebirths; a 4th turret says "Turret limit reached (3/3). Rebirth for more, or pick one up." In Grasslands the wave card shows 100 max health at wave 1 with no Health upgrades.
11. Co-op (Test > Clients and Servers, 2 players, a party from PLAY > WITH OTHERS): the hut's billboard says ROLL STATION; away from it the hint says "Roll at the ROLL STATION"; near it a RUN STATS button above the roll bar opens the panel. The header ends "Co-op, 2 players"; the KILLS and DAMAGE captions show the team's totals; the Luck card shows "Co-op start xN".

### Fortress stacking (2026-12-16)
1. Start a solo Grasslands run and press DEBUG **Stack kit** (needs the buttons `Btn_Stack kit` and `Btn_Stack report`, or fire `DebugRequest("StackKit")` from the client command bar). The structure cap is 3: pick pieces up between steps.
2. Place Moonstone Hall, then point Granite Keep at the middle of its roof: the ghost sits on the deck and the four towers show cut down. Place it: the Keep stands on the Hall and the towers under it are pressed down to the deck. **Stack report** prints one line per structure.
3. Pick the Keep up: the towers spring back up with dust and a clunk.
4. Place an Eternity Citadel and another centred on it: the top one stands at 12 studs, the keep and towers under it are cut down.
5. Stack a Timber Shack across the Hall's two middle rooms. In front of one middle door press **Hit structure 30%**: that room falls and the shack stays up. Do the same on the other side: the shack drops to the ground.
6. Hall, Keep on it, Clay Brick Wall on the Keep, Pebble Shooter on a Keep room. Beside the Hall press **Break structure**: the Keep falls with its turret and the wall lands on it again.
7. A Pebble Shooter on a Hall tower, then the shack on the Hall a little toward it: the tower is cut down and the turret slides down with it. Pick the shack up: both come back up.
8. Sunstone Palace on a Timber Shack. Stand inside the shack and START WAVE: monsters walk under the palace and only hit the shack. When the shack goes, the palace falls and blocks them.
9. Build a stack before wave 25, let the checkpoint save, Kill me, CONTINUE: the stack comes back the same (Stack report before and after).
10. With the mouse: point Granite Keep at the Hall's deck, hold still a moment, then move down over the ground to PLACE: the ghost goes back onto the deck as soon as the pointer is on the button, and PLACE puts the Keep there. ROTATE turns it where it rests; a click in the world still places under the pointer.

### Upgrades screen (drag, taps, card) and the Magnet branch (2026-12-16)
1. Open Upgrades. Drag the tree with the mouse (or a finger): it follows the pointer and glides on when let go while
   moving; it can't be dragged away. Wheel or pinch zooms.
2. Click a hex: its card opens in a bottom corner, away from the hex. Click it again (or BUY): it turns blue at once,
   the next hex appears, the Coins chip drops. The Output (Studio) shows `[Upgrades]` lines for every tap and buy.
3. Double-click 10 hexes in a row: 10 buys, each with `-> ok`.
4. Magnet: DEBUG `Magnet 0/3/6` then `Gold ring` in a solo run, standing still: the Output shows the radius (9 / 36
   / 72 studs since 2026-12-17's "3 x stronger"; was 9 / 18 / 30) and which ring piles were picked up (the ring has piles
   at 10, 19, 28 ... 73 studs: none / 10–28 / 10–64 studs). Far piles fly in longer and arc higher (up to 0.7 s).
   Walkspeed: DEBUG or buy all 5 Walkspeed hexes: `Humanoid.WalkSpeed` reads 24 + 18 = 42 walking and 58 sprinting
   (was +6).
5. Click 4 px above and left of a hex's middle in the Start hex's row or column (e.g. Roll Speed I): its card opens
   (until 2026-12-17 such a click logged "click on empty space").
6. Phone (Device emulator, iPhone 17 Pro landscape): tap the tile, then tap Roll Speed I's middle: its card opens, not
   Start's (the gui's corner there is the safe area, 62, 78). Double-tap 5 grey hexes: 5 buys. In the emulator a mouse press is a finger; in `user_mouse_input` the game's px are
   the mouse's x - 62, y - 20.
7. Drag the tree up under the Coins bar: the hexes darken under the top band and the hint stays readable; the bottom
   hexes fade under the band above CLOSE.

### Spiked rings, no lanterns (2026-12-16)
1. Press Play, PLAY SOLO. The Index (206 items) has no lantern tiles; a long Auto Roll never gives one.
2. DEBUG SetWave 20, START WAVE. From the client command bar give a ring: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "ThornRing")` (then `RazorHalo`, `EndlessThornwheel`). Place it on a road about 60 studs out.
3. Monsters near it turn to it and crowd round it (never inside), take orange damage numbers and die; bursts fly off the spikes next to them with a soft stab. Every 5 s the Output prints `[StructureEffectService] <ring> (<tier>) of <you>: X damage/s to N monsters, K kills in 5 s`. Fliers pass over it unhurt.
4. Walk in through the ring's gap: walking monsters can't reach you while it stands (fliers still can). DEBUG Hit structure 30% next to it: the tag's health bar drops, and an Epic+ ring heals back.
5. Rarer rings are wider and taller, with more spikes, metal bands (Epic+), points with glowing ends (Legendary+; only the top of each point glows), shards (Mythic+) and a crystal crown (Divine+); Infinite tips are rainbow.
6. Bag card: SPIKE DPS; tag: tier, N DPS and health; select card: "/s each" and "hits N at once"; Index tooltip: "Hurts every monster touching it".
7. A ring can't be stacked on anything and nothing stacks on it; holding a wall over it shows "Something is in the way".
8. Old save: edit `ProfileTemplate` for one Play as in `docs/design-review/spike-rings/BRIEF.md` (Checks 3: lanterns in the Index, the rarest pull and a checkpoint's bag and placed list). The Output prints `[ProgressionService] <you>: removed items cleared from the save (3 entries)`, the Index shows no lantern, and CONTINUE restores the checkpoint without them. Undo the edit.
9. After a death in a run, damage numbers, structure tags and health bars still show (they used to vanish after the first death).
10. **Bigger rings by odds** (2026-12-17): give all 15 rings (`GiveItem` each id, commonest first: ThornRing, StakeCircle, IronSpikeRing, IcicleRing, BladedRing, BoneSpikeRing, BriarRing, RazorHalo, GravethornRing, CinderspikeRing, DragontoothRing, SunspikeRing, StarthornRing, VoidfangRing, EndlessThornwheel) and place them in a row: each is wider than the one before (14, 17.6, 21.8, 25.4, 26.5, 28.6, 30.6, 32.2, 33.4, 35.8, 39.1, 46.1, 54.9, 64.7, 74.7 studs across), the big ones with thicker spikes set closer round the rim (the Endless Thornwheel about 28 spikes), none with gaps wide enough to look sparse. Their select cards read "hits N at once" (6, 7, 9, 11, 11, 12, 13, 14, 14, 15, 16, 19, 23, 27, 31). In a wave the Endless Thornwheel's Output line shows it hurting up to 31 at once; monsters still never get inside, and players walk in through the gap. Desktop and phone screenshots of the row.
11. **Turrets inside rings** (2026-12-17): place a Thorn Ring, then point a Common turret at its middle: the ghost sits
    under the cursor inside the ring (the cursor looks through rings), green, and it places. An Infinite turret in the
    Thorn Ring is red ("Something is in the way": it doesn't fit). In an Endless Thornwheel, 4 Infinite turrets fit side
    by side (`lune run tools/balance/ring_clear.luau` lists each ring's open middle and what fits). The other way round:
    place two turrets about 6 studs apart, then a Briar Ring centred on them: green, it places round them; a ring whose
    spikes would land on a turret is red. Screenshots from the player's camera, desktop and phone: the turrets clear of
    the spikes and base ring, the Divine+ crystals over the rim, not through a turret.
12. In a wave: monsters stop at the ring, hit the ring (never the turrets inside: their tags' health stays full while
    the ring stands) and the turrets inside shoot them. DEBUG Break structure next to the ring: the ring goes, the
    turrets stay where they are and monsters go for them. Tap a turret inside a ring: its card opens (not the ring's);
    tap the ring's rim: the ring's card. MAN TURRET works from inside the ring (walk in through the gap). Swap a hotbar
    card onto a turret inside: a turret that fits swaps; a bigger one that doesn't says so and the old one stays.
    Checkpoint: save at wave 25 with turrets in a ring, CONTINUE: the ring and the turrets come back in place.

### No collection popups, no ODDS, one Lucky Spin, phone auto-run (2026-12-17)
1. Fresh profile, PLAY SOLO, let Auto Roll find a few new items and finish a daily quest: no "+1 Index entry!",
   "Index complete", "Quest complete", "Achievement unlocked", "New title" or "New roll skin" toast shows. The
   tile of what can be claimed gets its red dot and the Claim pill counts it. Toasts for what you press (a buy, a
   claim) and run events (bag full, checkpoint, rebirth unlocked) still show.
2. The roll bar has no ODDS button; the band still looks balanced at desktop and phone size. Settings still has
   "Skip animations below".
3. The right column (under the featured offer) has no Lucky Spin button; the Spin tile on the left rail opens the
   wheel and shows its red dot when a spin is ready.
4. Test > Device (a phone): no RUN button. Walk with the thumbstick half out: `Humanoid.WalkSpeed` is the walk speed;
   push it to the edge: the sprint speed (with a small buzz); pull it back under 3/4: walk again. On PC Shift still
   sprints, on a gamepad the left stick click.
   - Roblox's dynamic stick has no ring to measure (its `ThumbstickStart` is 0 × 0) and the knob follows the finger,
     so "the edge" is `TouchRun.EdgeThumbs` (1.6) knob widths from where the touch began: 72 px on a phone. Measured
     2026-12-17 in the iPhone 17 Pro emulator (drag with the mouse): 24 → 40 at 85 px out, 40 → 24 at 40 px.
   - Don't press keys in the emulator while testing touch: a key switches `PreferredInput` to keyboard and the HUD
     lays out for desktop until the next tap.

### Menus as tabs and the slim wave card (2026-12-17)
1. Lobby: the left rail has Shop, Index, Upgrade, Spin (no Rebirth tile since 2026-12-18: Rebirth is the Upgrade
   menu's third tab). The right column has no Lucky Spin button.
2. Index tile: Index | Quests in the blue title bar (the active pill white). Quests shows Daily / Achieve / Titles /
   Skins; claim a finished quest: CLAIMED, Coins go up, a "Quest reward" toast. A pill shows "!" while its page has
   something to claim. The tile toggles the window.
3. Spin tile: Lucky Spin | Boosts. SPIN! turns the wheel ("Next spin in 23:59:5x"); on Boosts, USE a Luck Potion
   (DEBUG `GiveMeta` gives one): "Luck Potion active!", Luck x2, the timer in the buff tray. The header doesn't move
   when switching.
4. Upgrade tile: the hex tree with Upgrades | Dice | Rebirth beside the Coins chip on its top bar. Buy a hex, switch to Dice, buy
   a die, switch back and double-click a hex: both buys land. Dragging and zooming only work on the tree tab.
5. In a run: Index | Stats | Quests; the Coin chip opens Stats. The Claim pill opens Daily while the daily is
   waiting, else Quests when only quests are waiting.
6. Wave card in a break: WAVE N, the AUTO switch, the health bar, and the green START WAVE N strip at its foot; START
   works. AUTO on: the strip counts "WAVE N IN Xs" with a light fill; off again: START. In a wave the strip closes and
   the card is about 61 tall. A boss wave (DEBUG `SetWave` 10, and 100 for the widest number): skull icon, red
   WAVE N, a red outline, the boss bar under the card; nothing runs into AUTO.
7. Phone (Test > Device, iPhone landscape; tap, don't press keys): the card scale is 0.85 or more and the strip 34 px
   tall; every window's shadow sits right under it (no dark strip out to the left).

### Manning a turret (2026-12-16)
1. Solo run, place a turret, walk up to it: the small MAN TURRET card (a gold E key and one line on dark glass) shows
   over it only once you stand right beside it (3 studs from its side; walk back to 5 studs and it goes). Gamepad X;
   on phones the card is bigger and you tap it. Other players' turrets get none.
2. Press E: first person behind the gun, no zooming out; the turret fades out of your view as the camera moves in
   (its parts, sparkles and tag), leaving the crosshair, the MANNING caption ("1.5x FIRE RATE · 1.5x DAMAGE") and a
   Manning slot in the buff tray. Try a big gun too (a Mortar or a Legendary): nothing of it blocks the view. A
   second test client still sees the turret and you on it.
3. Hold left click (R2, FIRE on phones): it fires where you aim; it doesn't fire on its own. Gold crosshair on a
   monster, hitmarkers on hits.
4. DEBUG **Man log** before and after manning: the Output shows x1.50 fire rate and x1.50 damage for that turret.
5. E (X, GET OFF) gets you off beside the turret, and it fades back in as it was (sparkles too). Build mode, photo
   mode, dying, the turret going and the run ending get you off too.
6. A roof turret can be manned from right under it, on the ground beside its room (or inside the room); from the far
   side of a big fortress the card doesn't show. Inside the room, with the roof between the camera and the gun, the card still
   shows (under the gun at head height) and E (or a tap on the card) gets you on; it used to stay hidden there. In a break, Space (gamepad Y) starts the wave while
   you man a turret. Menus that open while manning free the mouse and stop firing.
7. On a fortress, man a turret on a room, then stack a piece on that room (a second player or DEBUG): the room is cut
   down, the turret slides down with it and gets you off; you land beside it, not floating, and the Output stays clean.
8. Gold while manning (user decision 2026-12-17, "keep it so u have to walk to the gold"): man a turret and let it kill
   monsters both near the gun and farther out than your pickup radius (player attribute `GoldPickupRadius`). Piles
   within that radius of the gun fly into you; the farther piles stay on the ground. Get off and walk to them: they
   are paid then (unless 90 s passed since their last drop).
9. Lifted and see-through (user request 2026-12-17, "the turret goes double in height so ur able to see past the
   structure ur on"): man a turret on a room's roof during a wave with monsters attacking that room. You stand about
   the turret's height higher than before; the room (and a room it is stacked on) fades see-through as the camera
   moves in, and the monsters at its walls show through it; a room joined beside it stays solid (D38). Aim at one
   through the roof and fire: it gets hit.
   A second test client sees you on a tall step over the turret and the room solid. Get off: the room fades back to
   solid and you stand beside the turret on the roof. Man a ground turret too: lifted by its height, nothing turns
   see-through. With a structure right over a turret (none should allow it, but try a platform edge), the head stops
   under it.

### Barracks (2026-12-16)
1. PLAY SOLO, pause AUTO, DEBUG Barracks kit (buttons `Btn_Barracks kit`, `Btn_Soldier report`, `Btn_Soldier stress`, `Btn_Clear soldiers`, or `DebugRequest:FireServer("BarracksKit")` from the client command bar). The bag holds all 14 barracks (STRUCTURES; bag card SQUAD DPS).
2. Place a Footman Hall facing a road about 60 studs out: 3 footmen step out one by one with a clang and line up 6 studs in front. The tag shows its DPS and SQUAD 0/3 → 3/3. A structure pointed at its roof doesn't stack; it snaps flush to a wall with its gate facing away.
3. Keep your turrets back at the plaza, out of reach of that road, and stay by them. DEBUG SetWave 45, START WAVE. Monsters near the squad stop to fight it (3 at most on one soldier); swings land with sparks and a thud; monsters flash and stop. A hurt soldier shows a health bar; a dead one tips over in dust; the SQUAD pill drops, fills over 10 s and a new footman walks back to the line.
4. Output: `[Barracks] <you>'s Footman Hall lost a Footman to ...`, `... trained a new Footman (3/3)`, and every 10 s `...: N kills, X damage in the last 10 s (total ...)`. Soldier report prints every squad.
5. Frame time: 3 Eternal Legion Citadels (15 soldiers, the solo cap) in a horde, read Workspace attributes SoldierStepMs and SoldiersAlive and Stats; then Soldier stress (40 soldiers, the server cap) and read them again; press it again and Clear soldiers.
6. Move the barracks: the squad follows. Sell it: its soldiers vanish and the Output prints "is gone" with its totals. Bats fly past the squad. Checkpoint CONTINUE: the barracks comes back and musters a new squad.
7. Range and damage (user asks 2026-12-17, "bigger range for the soldiers to walk up to enemies" and "should also do more damage"): a Footman Hall's soldiers walk out for monsters up to 40 studs from their line (Common 36 … Infinite 56; was 18 … 28) and chase 16 studs past that before walking back (was 8). Its tag and bag card read twice the SQUAD DPS they did (`Data.Barracks.DpsFrac` 1.2, was 0.6), and the 10-second Output totals show about twice the damage at the same wave.

### War bells and launch pads (2026-12-16)
(The launch pads were removed on 2026-12-31, D39: skip every step about a Spring Board, a pad or `CometPad`.)
1. Press Play, PLAY SOLO. DEBUG SetWave 20, START WAVE. From the client command bar give items: `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", "WatchBell")` (also `ThunderclapBell`, `StarfallBell`, `SpringBoard`, `CometPad`, `StoneKeep`).
2. Place the Watch Bell on a road about 60 studs out (the ghost shows a 32-stud ring). Every ~6.5 s it swings, a gold ring runs out over the ground, a deep toll sounds and "!" pops over monsters; ground monsters in the ring turn and attack it, flyers don't. Every 5 s the Output prints `[StructureEffectService] Watch Bell (Uncommon) of <you>: rang N times in 5 s, lured M monsters (B bosses briefly), stopped S`. The Thunderclap Bell also stops monsters for half a second; a boss turns for ~1.6 s, then goes on.
3. Monsters touching a wall attack the wall first; monsters fighting a barracks' soldiers keep fighting them; with two bells they go to the nearer one.
4. Place the Stone Keep, then the Spring Board about 20 studs in front of it, turned (R) until the dotted arc ends on the roof. Near the pad a dotted arc and a gold ring show the landing. Step on: you fly onto the roof and land standing; the Output prints `... threw <you> onto a roof, N studs away, +M studs up`. Facing no roof, you land on the ground ahead (white ring). No launch while placing, manning a turret or sitting.
5. A pad on a road in a horde throws every ground monster on it (until 2026-12-17: up to 3 for a Spring Board) back towards their rift with a backflip; they take a hit when they land, never inside a structure. Bosses and flyers walk over it. The Output prints `... threw N monsters back in 5 s, D landing damage, K kills` every 5 s.
6. Bag: pads show LANDING HIT. Tags: WAR BELL / LAUNCH PAD. Select card: bell Lure, Rings every, Stops them (Mythic+); pad Landing hit, Reach, Kills.
7. **No cooldown** (2026-12-17): place two Spring Boards facing each other about 25 studs apart on open ground. Step on one: you land past the other or on it; walk back onto a pad the moment you land: it throws you again at once, ten times in a row, with no pause. Stand where the arc is blocked (a wall right in front of the arrows): the flight lets go and the pad waits half a second before it tries again (no bouncing every frame). The Output prints every launch; the server ignores reports closer than 0.25 s apart (fire `LaunchPad` twice from the command bar: one line).
8. **Every monster thrown** (2026-12-17): put a Spring Board in a busy road in a wave of 300: no ground monster crosses it without being thrown, many at once in a dense pack (step 5 is now "every one, not up to 3"); a thrown monster can't be thrown again for 1 s after it lands. Screenshot of a pad mid-throw with several monsters in the air. Server Heartbeat time stays flat (`Stats` HeartbeatTimeMs before and with the pad).

### Axe arches, lightning fences, flame braziers (2026-12-16)
(The braziers were removed on 2026-12-31, D39: skip every step about them.)
1. Press Play, PLAY SOLO. The Index has 206 items (with the war bells and launch pads).
2. DEBUG SetWave 20, START WAVE. From the client command bar: `for _, id in ipairs({ "ChoppingArch", "CopperCoilFence", "IronFireBowl" }) do game.ReplicatedStorage.Remotes.DebugRequest:FireServer("GiveItem", id) task.wait(0.35) end` (rarer ones: IronPendulumGate, StormPylons, CinderCleaverArch, AuroraPylons, DragonfireBrazier, TwinMoonArch, StarcurrentFence, EternalPendulum, EverflameBrazier).
3. Axe arch: place it across a road so the road runs through the opening. The blade swings side to side; monsters walking under it are chopped as the head passes (sparks, a chop, orange numbers). Every 5 s the Output prints `[StructureEffectService] Chopping Arch (Uncommon) of <you>: X damage/s to N monsters, K kills in 5 s`. Monsters walk through the opening and only attack a leg they walk into. Twin Moon Arch and Eternal Pendulum have two blades a quarter swing apart.
4. Lightning fence: place it across a road. Arcs crackle between the pylons; a monster crossing gets a bolt that jumps on to a monster near it. Starcurrent Fence: 3 jumps, and fliers crossing at arc height are zapped.
5. Flame brazier: place it beside a road (the preview shows its reach). When a monster comes in reach it erupts and a ring of fire runs out over the ground, burning each monster it reaches once. Dragonfire Brazier and rarer send a second, weaker ring. No monster in reach, no burst.
6. Bag card: PER CHOP / PER ZAP / PER BURST; the tag shows tier, the hit and health; the select card lists the hit, how often and the rest; the Index tooltip says what it does.

### Strong turrets on Grasslands (2026-12-16)
1. Start a solo Grasslands run, turn Auto Roll off and AUTO WAVE on. DEBUG GiveItem a Legendary or rarer turret (e.g. `LeviathanMawTurret`, a short-range Beam) and place it at the plaza centre; stand 9 studs south of it.
2. DEBUG `SetWave 99`. Watch the monsters walk in: none should stand still 60–170 studs out (before 2026-12-16 a band of them froze around 130 studs). The wave should end in 27–49 s for every Legendary+ turret (the table in `docs/design-review/turret-hordes/NOTE.md` lists each one's time; repeat runs differ by up to about 4 s).
   - With a Tesla (e.g. `ThunderTotem`, or a Common/Rare one for a closer look) each shot's lightning should jump on to several monsters, not just hit one.
   - With a Laser or Rocket (`PrismLancer`, `GravityWellLauncher`) the shots should land in the crowd at the base, not on the stragglers at the edge of its range.
3. Press START WAVE 100. The Verdant Colossus should walk straight in and die within about 26 s of the wave's start for every Legendary+ turret (a Cannon, Tesla or Frost aims at it as soon as it is in range); the run ends as Cleared.
4. Output stays clean, and the server stays near 30 Hz or more with 300 monsters alive (29–45 Hz measured in Studio; Shift+F5 or the script profiler).

### Collect All (2026-12-17, D31)
1. Press Play, PLAY SOLO, START WAVE. Kill monsters far from where you stand (turrets) so gold piles lie around the map; let the wave end. A COLLECT ALL icon springs in at the top right, under the Claim pill: teal art, turning rays, a rocking coin bag with coins hopping out, a gold tag with the gold waiting ("+1.2K", it matches the piles) and "TEST" under the title (the pass id is 0 in Studio). Desktop and phone screenshots; on a phone it must not cover the roll slot or the wave card, and toasts drop below it.
2. It shows only after a wave: during a wave it is hidden even with gold on the ground; in the lobby never; it hides when you walk up and take every pile, and when the next wave starts.
3. Tap it without the pass: the TEST grant gives the pass and, because you just tapped, the gold is collected at once: every pile flies in from all over the map in a short stream (the far ones last), a low whoosh, the Coins count up by the tag's number. The Output prints `[CoinDrops] Collect All: <you> collected N piles, X Coins`.
4. With the pass, after the next wave: no price line, a tap collects. Command bar during a wave: `game.ReplicatedStorage.Remotes.MonetizationRequest:InvokeServer("CollectAll")` returns false, "Collect All works after the wave".
5. SHOP: a Collect All card in Passes (teal, coin bag, "COLLECT ALL", R$ 299); the Passes grid's last row is centred.
6. Co-op (2 test clients): each sees only their own icon and amount; one collecting leaves the other's piles alone.

### Admin panel (2026-12-17, D32)
Who gets it: everyone in a Studio playtest (`Data.Admin.Studio`); in a live server only the game's owner (rank 255 of
the owning group for a group game) and the user ids in `Data.Admin.UserIds`. The server checks every request.
1. Lobby, desktop: a red ADMIN pill with a crown sits just under the left tile rail. Tap it: the ADMIN window opens over
   the game with six tabs (COINS, ITEMS, PROGRESS, PLAY, MONSTERS, TOOLS) and a status line under them; X or the pill again
   closes it, and the pill hides while another menu is open. The pill holds still (it doesn't flicker between two spots,
   also while you hover it). Phone (Device emulator, iPhone landscape): the pill sits
   under the rail at the top left and a tap just beside it opens the panel too (44 px touch area); the window fills most
   of the screen and every tab's page scrolls to its last card. Desktop and phone screenshots of every tab.
2. COINS, Infinite Coins ON: the Coins chip reads "∞" and the line beside the switch shows the real balance. Buy the
   dearest die your rebirths allow (PROGRESS: rebirths 5 opens them all) and a row of upgrade hexes: the chip stays "∞",
   the real balance doesn't move. OFF: the chip shows the real balance again and buying lowers it. It is saved in the
   profile (`AdminInfinite`), so with real saves it is still on after a rejoin.
3. COINS, Set Coins: type `1.5M` and SET: Coins 1.5M; `2,500` and ADD: +2,500; the quick-add chips add 1K to 1Qa;
   `abc` flashes "Type an amount first".
4. COINS, Coins earned by a wave: in a Grasslands run on wave 82 (in the break before it too: START WAVE 82 showing)
   the picker starts at 82 and reads about 1.11M Coins with Coin multiplier x1 ("waves 1-81: kills … + wave clears …";
   SET COINS TO sets exactly 1,109,828; the balance model's
   `tools/balance/out/coins_by_wave.json` has the same sum). SET COINS TO 1.11M sets them. Pick Cleared: the clear bonus
   is added. Volcano with WITH EARLIER WORLDS adds what clearing Grasslands to Swamp pays. Check one small wave by hand
   too: in a fresh run, play waves 1 to 5 picking up all the gold; the Coins you gained ≈ the panel's number for wave 6
   (within about 10%: the panel counts each wave's average monster mix, a real wave picks its monsters at random, so
   waves 3 to 5 paid 7-14% more kill gold in the 2026-12-17 check; waves 1 and 2 matched to the coin).
5. ITEMS (in a run): search "thorn", filter STRUCTURES and Infinite: the Endless Thornwheel shows; pick Void, a trait and
   x5, GIVE: five land in your bag (the panel's bag count rises; the bag is not overfilled: "Bag full" when it is).
   Give an Infinite turret and place it (screenshot). CLEAR BAG asks "TAP AGAIN" and then empties the bag (tap again
   within 4 s). While you hover a button, the row it sits in stays one row (buttons grow 3% on hover). In the lobby
   the status line says items go to your bag during a run.
6. PROGRESS: every branch to 0, BACK TO IRON, rebirths 0, CLEAR BAG, then let Auto Roll run a few waves: only low tiers
   come and Run Stats' Luck reads x1 from upgrades. Every branch MAX, the best die, 5 rebirths: rarer ones come, and the
   Luck in Run Stats matches (dice × upgrades × rebirths). The turret and structure caps follow the rebirths (`TurretLimit`).
   UNLOCK EVERY WORLD opens worlds 1-5 in the PLAY menu (6-8 stay COMING SOON). SET AS NEW PLAYER asks "TAP AGAIN" and
   gives 300 Coins, the Wooden die, no upgrades, 0 rebirths. RESTORE brings back what you had before your first admin change
   (it shows when that backup was made).
7. PLAY, from the lobby: pick Volcano and wave 82, START: the run starts in Volcano in the break before wave 82 (START WAVE
   reads 82; once started the wave card reads 82 and Volcano monsters come). In the run: pick 40, JUMP TO WAVE: the wave card reads 40.
   BACK TO LOBBY asks "TAP AGAIN" and ends the run. A world whose map isn't in `ServerStorage.WorldMaps` yet has dimmed text and flashes "has no map yet".
8. PLAY, God mode ON during a wave: monsters hit you and your health stays full; you can't die. It stays on after a
   respawn (and, with real saves, a rejoin) until switched off. HEAL fills your health; KILL ALL clears the wave's monsters; NEXT BOSS jumps
   to the next boss wave.
9. TOOLS: every button runs its old Studio debug action for you (e.g. "Pull 1 in 10K" plays the CATACLYSM, "Drop Luck
   potion" flashes the potion, "Hurt me 25%" takes a quarter of your health, "Collect All pass" toggles the pass). Each
   flashes its result in the status line; one that fails says "(see the Output)" and the Output has a
   `[AdminService] … failed` or `[RunManager]` line.
10. Not an admin: in a live server a second account sees no ADMIN pill. (In Studio: set `Data.Admin.Studio` to false,
    play, and set it back afterwards.) From its console,
    `game.ReplicatedStorage.Remotes.AdminRequest:InvokeServer("SetCoins", 1e9)` returns `Ok = false, Msg = "Admins only"`
    and the server Output shows `[AdminService] refused <name> (<id>): not an admin (SetCoins)`; its Coins don't change.
11. Live start (published game, the owner): START in the lobby teleports you to a run server that starts at the picked
    world and wave; a non-admin's teleport data asking for that is ignored (the run server checks again).
Note: admin runs count like normal runs: a run started at wave 82 sets your best wave past 50, which meets the first
rebirth step (D14). Test rebirth steps and records on a test account, or expect them to move.

### Admin MONSTERS tab (2026-12-18, D32)
"i should get a slider for monster damage and health, whatever i set it to should be the new strenght for that round
in admin. i';ll prompt the terminal when i want it to be applied and saved.": two sliders that multiply every monster's
health and damage from that moment, for the whole playtest server; nothing is saved.
1. Admin MONSTERS tab, desktop and phone (Device emulator, iPhone landscape): a "Monster strength" card with HEALTH and
   DAMAGE sliders (track, x1 notch, white knob, value box), a chip row under each (x0.5 x1 x2 x3 x5 x10) and RESET TO
   x1; a "Try it" card with NEXT BOSS, KILL ALL and +1 WAVE. Screenshots of both, at x1 and with HEALTH x5 (the fill
   runs gold from the notch to the knob; at x0.5 it runs teal to the left). Two critique rounds (design bar), saved in
   `docs/design-review/admin-monsters/` with a short NOTE.md.
2. Grasslands run, wave 10 live (admin PLAY wave 10, god mode on): read a monster's `Health` and `MaxHealth`
   attributes, then drag HEALTH to x5 and let go. Every monster alive now has 5x `MaxHealth` and its health bar shows
   the same share as before (a monster at half health is still at half); none of them flashes white or stops when it
   happens. The boss bar's numbers grow 5x too. The Output has
   `[Admin] Monster strength: health x5, damage x1 (was x1, x1) in Grasslands wave 10, N monsters alive`.
3. The next monsters that spawn (and the next wave, a boss wave, an elite, a Split monster's copies) come with 5x
   health: compare with `lune run tools/balance/spot_check.luau`. With HEALTH back at x1 (RESET TO x1) new monsters
   have the game's numbers again and the ones alive shrink back.
4. Shields: at wave 60 with a Ward or Armored monster's bubble up, HEALTH x5 then RESET TO x1: the bubble keeps its
   look both times (it shows its share), and back at x1 it breaks about as fast under the same fire as a new
   monster's (until 2026-12-18 it kept its x5 size and every pulse refilled it to that).
   DAMAGE x3, god mode off (its ForceField blocks the hits, so they can't be read with it on): a monster's hit takes
   3x what it did (read your health before and after one hit); hits on a structure take 3x of its health too (admin TOOLS "Hit structure 30%" is not affected; watch a wall's health bar
   under a monster instead). A Bomber's blast, a Ranged shot and a boss Slam hit 3x as hard.
5. Type `x7.5` in the HEALTH box and press Enter: x7.5. `12.5` shows x12.5 (not x13). Click into the box and out again
   without typing: nothing is sent (no new `[Admin] Monster strength` line). `100` clamps to x50; `abc` keeps the value.
   With a gamepad the slider steps (0.1, 0.15 ... 20).
6. While either isn't x1, a small gold tag centred under the ADMIN pill reads e.g. "HP x5  DMG x3"; at x1 x1 it is
   gone.
7. The play log: with HEALTH x5 for a whole wave, that wave's `PLAYLOG` row ends with `5.00,1.00,5.00,1.00` (`m_hp`,
   `m_dmg` at its start, `m_hp_end`, `m_dmg_end` at its end) and the readable "[PlayLog]" line says the wave was played
   with the admin MONSTERS sliders. Moved to x2 during a wave, that wave's row ends with `1.00,1.00,2.00,1.00`, its
   readable line says "changed to health x2", and `admin` has MonsterStrength. Rows at x1 end with
   `1.00,1.00,1.00,1.00`. Set HEALTH x5 in the lobby, wait a minute, then start a run: every row of that run has
   MonsterStrength in `admin`, and `python tools/balance/playlog_extract.py <log>` ends that run's summary with
   "MONSTERS sliders on N wave(s): HP x5 DMG x1".
8. Lobby: the sliders work there too (they only take effect when monsters spawn); stopping the playtest resets them to
   x1 (nothing is saved).
9. Output stays clean.

### A turret and structure slot every 25 waves (2026-12-18, D4)
"make it so that u can unlock 1 new turret and 1 new structure every 25 rounds. so 3 becomes 4 turrets allowed to
palce": in a run, waves 26 to 50 allow 1 more turret and 1 more structure, 51 to 75 2 more, 76 to 100 3 more, on top of
the rebirths (`GameConfig.Placement.Limits` `WaveStep` 25, `WaveSlotsMax` 3; `LuckService:WaveSlots`).
1. Admin PROGRESS: rebirths 0. Admin PLAY: Grasslands at wave 24, god mode on; admin ITEMS: give 8 different turrets
   and 6 walls. EQUIP BEST reads "Turrets 0/3 · Structures 0/3" and the turret hotbar has 3 slots. Place 3 turrets
   from the hotbar; a 4th (tap a bag turret's PLACE) is refused with "Turret limit reached (3/3). Clear wave 25 or
   rebirth for more, or pick one up." in the build bar.
2. Play waves 24 and 25 (KILL ALL). During wave 25 nothing changes. When wave 25 ends: the hotbar grows a 4th slot
   (it pops in with a gold ring and a gold "NEW SLOT" tag, and a level-up sound) holding your next best turret,
   EQUIP BEST bounces once, and it reads "Turrets 3/4 · Structures 0/4". Place the 4th turret and a 4th wall: both
   work. Desktop and phone screenshots of the moment, saved in `docs/design-review/run-slots/`.
   The roll pill ("Rolling resumes next wave") stays shut while the NEW SLOT tag shows and opens about 0.3 s after the
   tag goes, on a phone too, and never blinks in over the new card before the tag (after a wave that opens a slot it
   waits up to 1.2 s for the tag, 2026-12-18).
   Again from a fresh admin start at wave 24 with every bar turret placed (the bar empty and hidden): when wave 25
   ends the bar shows by itself, with the new 4th slot holding your best bag turret and popping in the same way. With
   no turret in the bag the bar stays hidden and the slot pops the next time it shows (EQUIP BEST).
   EQUIP BEST still squashes when pressed after its bounce, also after a CONTINUE or an admin start at wave 26 or later
   (the bounce and the press share one scale since 2026-12-18).
3. During wave 50 (strong turrets placed), open the Upgrade menu and keep it open until the wave ends; close it: the
   5th slot pops in now (not unseen behind the menu), "Turrets 4/5". (The admin window is not a menu: the hotbar
   stays up under it.)
4. Admin PLAY: Grasslands at wave 60: the run starts with 5 slots ("Turrets 0/5 · Structures 0/5"), without the pop.
   At wave 90: 6. At wave 10: 3.
5. With rebirths 2 (PROGRESS): wave 1 reads 5 turrets / 4 structures, wave 26 6 / 5 (rebirths and wave slots add).
   The hotbar shows at most 6 slots (keys 1 to 6) even when the cap is higher; the cap itself still counts.
6. Checkpoint (real saves, or the in-memory save in one playtest): play to wave 51 in a solo run, leave at the
   checkpoint, CONTINUE: the run starts with "Turrets n/5" and every turret the checkpoint had is back (also if there
   were 5).
7. Co-op (forced co-op flag): both players get the slots at the same waves.
8. Back in the lobby the caps read 3/3 again (`TurretLimit` 3 with no rebirths).
9. Output stays clean.

### Luck hexes 3x (2026-12-17)
1. Upgrades: the Luck hex cards read +60%, +60%, +90%, +90%, +120%, +150%, +180%, +240%, +300%, +360% (Luck I to X);
   the prices are as before.
2. Admin PROGRESS: Luck branch to 2 (others 0, Wooden, 0 rebirths): Run Stats' Luck reads x2.2 (it was x1.4); Luck to
   10: x17.5 (was x6.5).
3. `docs/design-review/balance/REPORT.md` (re-run 2026-12-17): rebirths 3, 4 and 5 at 6.6, 16.9 and 27.9 h of play
   (targets 7, 14 and 28; the 4th is 20% late, as close as the tuner gets with the stronger Luck). Roll Speed hexes now
   cost 30 to 600K (the tuner moved them).

### Kill flash (2026-12-18)
"they don't flash white and pause for 0.2 seconds when hit right now": with strong turrets nearly every hit kills, and
kills never flashed. Tuning: `Data.HitReact` Flash and Kill.
1. Press Play, PLAY SOLO, admin ITEMS: give yourself an Epic turret and a Legendary one, place both by the plaza,
   START WAVE 1 and stand back so the camera sees the monsters walk in.
2. Every monster a turret kills stands where it was hit, white and glowing, for about 0.2 s, then falls apart; its
   pieces start white and ease back to their own colours as they tumble. The death poof and sound come with the fall,
   not before. A boss stands white for about 0.3 s.
3. A monster that takes a hit and lives turns white for 0.1 s and eases back over 0.1 s, stopping for 0.2 s (D22).
4. Hits up to about 220 studs from the camera flash (they stopped at 140 before); monsters off screen don't.
5. Far kills that make no ragdoll (or Settings > Performance on) stand white and fade out where they stood.
6. A wave of 300 (admin PLAY: SetWave 60): no hitch when many die at once (at most 8 kill flashes start a frame; the
   rest fall at once as before). Script profiler: EnemyHitReactController stays under 0.5 ms a frame.
7. Frame captures (desktop and phone): a kill white, then the pieces in colour.

### First wave waits for the 20 First Round Buff rolls (2026-12-18)
"the start of every map needs 20 rolls or else how tf will someone play". Tuning: `GameConfig.Run.FirstWaveDelay` (15 s
of AUTO WAVE countdown after the buff), `GameConfig.AutoRoll.FirstRoundHoldMax` (120 s safety cap).
1. DEBUG > **Roll log**. PLAY SOLO in Grasslands. The FIRST ROUND BUFF counter shows 20 and counts down. The START WAVE
   strip is grey and reads "20 FREE ROLLS LEFT" ... "1 FREE ROLL LEFT", filling as the rolls come.
2. Press it before the counter reaches 0: the wave doesn't start; the strip shakes (a quick no) with a soft error
   sound, and the Output shows the held-back toast "[Toasts] held back (no pop-ups) toast: Your 12 free rolls come
   first" (no toasts since D34). Hovering it (or a long press on a phone) shows "Your free rolls come first: the wave
   can start once they're used". At 0 it turns green (START WAVE 1) and works at once. The Output shows 20 rolls with
   via=Buff before "wave 1 STARTED".
3. AUTO WAVE on from the start: its countdown begins only when the buff is used (15 s), not before.
4. AUTO (Auto Roll) paused before the run: the 20 buff rolls still roll.
5. Desert (admin UnlockWorlds first), an admin START at wave 82, and a checkpoint CONTINUE: each starts with 20 and
   holds the first wave the same way.
6. Co-op (2 players): the strip reads "TEAM IS ROLLING" while a teammate still has rolls; a player away from the ROLL
   STATION doesn't hold the others; neither does a Nonstop Rolling owner.
7. Phone: the grey strip with its text fits the card; screenshots of the strip while it waits (desktop and phone).

### Rebirth tab in the Upgrade menu (2026-12-18)
"where do i even rebirth anymore? it should be a tab in upgrades".
1. Lobby: the left rail has no Rebirth tile. Upgrade tile: Upgrades | Dice | Rebirth on the tree's top bar (each pill
   108 wide; all three fit beside the Coins chip on desktop and phone).
2. Rebirth tab: the Rebirth menu fills the page: the next step's requirement in gold, the progress bar ("Solo: wave
   0/50"), what you keep and lose, REBIRTH. Rebirth Stats opens inside the tab and fits it.
3. A fresh profile (admin PROGRESS: set as new player), a solo run, admin PLAY: jump to wave 50 and clear it: no toast
   (D34; the Output has "[Toasts] held back ... Rebirth unlocked!"); a red dot on the Upgrade tile and on the Rebirth
   pill. Back in the lobby, REBIRTH works.
4. In a run: the tab is there, shows your progress, and its button reads "Finish run" (greyed).
5. Old ways in (the Rebirth Stats button, anything that opened "Rebirth") open the tab.
6. Screenshots of the tab, lobby and run, desktop and phone.
7. On a phone (Device emulator): REBIRTH / "Finish run" and the purple Rebirth Stats button are small there (the tab is
   scaled to fit), but each has a 44 px touch area: a tap just under the visible button still works (REBIRTH shows its
   message, Rebirth Stats opens). On desktop nothing changes.

### Rare pull lands in its bag button (2026-12-18)
"when soemthign rare is rolled, there is like a splash animation in either the turret or structures at the bottom,
and it's literally like just a freeze frame of a bunch of lines": the cutscene's end used to cancel every tween, so its
shards stood still for a second. Now `Controllers.BagCatch` flies the pull into its button and catches it there
(tuning `RollPresentation.BagCatch`), and the cutscene's own tweens play out before its screen goes. Redone on
2026-12-19 ("the splash on the button was awful") with the effect images in `RollPresentation.FxImages`.
1. DEBUG > **Pull 1K** (a turret or a structure): after the SURGE the item's own 3D picture shrinks and flies on a
   curve into the TURRETS (or STRUCTURES) button inside a soft glow, shedding little glints, following the button
   while the roll bar slides back in. (`BagCatchTest` and other pulls fly a glowing star instead.)
2. The catch: the button dips, pops and settles; a white four-point flash opens over it and is gone; a shine sweeps
   across its face; a bloom of light opens behind it; a ring of light runs out past it; nine glints fly out and fall;
   its count badge punches; "+1" in the tier's colours pops out of the button and rises past its top, left of the
   count badge and clear of the ON / Coins / Luck chips. A soft pop sound and a light buzz. Nothing stands still.
3. **Pull 10K**: the same, after the CATACLYSM's return.
4. Frame by frame: in the client command bar `game.Players.LocalPlayer:SetAttribute("CutsceneTimeScale", 0.25)`, or
   play the catch alone with `game.Players.LocalPlayer:SetAttribute("BagCatchTest", "Turret|Legendary")` (or
   "Structure|Infinite": rainbow "+1" and sparks). Capture every 0.05 s on desktop and on a phone; at least two
   critique rounds; captures and note in `docs/design-review/bag-splash/`.
5. Tap to skip a cutscene: no spark is left behind; the scene's leftover shards finish their motion and go.

### Play log (2026-12-18)
"what kind of stats can i collect for u to balance change this stuff": nothing by hand. In Studio playtests the server
writes one line a wave per player (`Services.PlayLog`, `GameConfig.PlayLog`, columns explained at the top of the
script).
1. Press Play: the Output shows `PLAYLOG_HEADER,run,p,t,world,...` once.
2. PLAY SOLO and play a few waves normally. After each wave the Output shows a readable line ("[PlayLog] run 1 p1 ·
   Grasslands wave 3: 30 monsters, all dead in 12.4 s · they lived 1.2 s ...") and the same as CSV after `PLAYLOG,`.
   When the run ends: `PLAYLOG_RUN,...` and "[PlayLog] run 1 ended (GameOver) ...".
3. ServerStorage.PlayLog (a StringValue) holds every wave row of the server so far; ServerStorage.PlayLogRuns one row a
   run.
4. Admin flags: turn on god mode or give an item mid-run: the next rows' admin column reads e.g. "god+Give".
5. Save it: `python tools/balance/playlog_extract.py <Studio log file or saved Output> --out
   tools/balance/measured/play-2026-12-18-1` (Studio's logs: `%LOCALAPPDATA%\Roblox\logs`, newest last). It prints a
   summary a run and writes the two CSVs; commit them.
6. No error or warning starting with "[PlayLog]" in the Output; a wave of 300 shows no hitch from it.

### Grasslands climb and the one-turret clear (2026-12-18)
"yes i agree, with that rule but i still think the divine to infinite turrets shuold be able to solo clear": from
wave 26 Grasslands' monsters grow 10.2% a wave (`Worlds` Grasslands `Waves.LateGrowthFrom` 25, `LateGrowthPerWave`
1.1024, `WaveMath` strength; re-tuned for the new turrets and the Wooden start on 2027-01-01). Numbers to expect: `lune run tools/balance/spot_check.luau`.
1. Admin PLAY: Grasslands at waves 49, 74 and 99 (plain waves: no twist; daytime, TOOLS "Toggle night" makes them
   1.25x). Health (the `Health` attribute or the health bar): at wave 49 a Goblin Raider 20.6K and a Grizzly Brute 92.6K; at
   wave 74 a Timber Wolf 160K; at wave 99 a Timber Wolf 1.51M, a Rusted Knight 4.24M, a Ruin Gargoyle 8.48M. An elite (ring of
   light, badge on its bar) has 4x. Boss wave 50 (Grizzly Alpha) 1.08M; the wave-100 Verdant Colossus 400M.
2. One turret alone (god mode on, admin ITEMS, the turret at the plaza centre, stand 9 studs south of it, TOOLS
   "Toggle night" to night): `StarbinderArbalest` (the weakest Divine) clears wave 99 in about the time the 2026-12-16
   table gives Legendary+ turrets (27–49 s: it still kills every regular monster in one shot; an elite takes a few),
   and the wave-100 boss dies within about 26 s of the wave's start. Repeat with `CometTailPrism` (Celestial): the same
   or faster.
3. For contrast, the same with `NebulaNeedler` (the weakest Mythic) and `HexboltArbalest` (the weakest Legendary):
   at wave 99 monsters pile up and reach you (they no longer kill every monster in one shot; the model says they keep
   up with about a third and a fiftieth of the horde).
4. A new player: see "Harder Grasslands waves 1-25" step 3.
5. Desert wave 1 (admin PLAY): a Dune Scuttler has 311K health (9.12K before 2026-12-18), still less than a late
   Grasslands monster.
6. Co-op (forced co-op flag): Grasslands Run Stats' Luck reads x250K (the preset, was x30).
7. Output stays clean.

### Harder Grasslands waves 1-25 (2026-12-18, D20)
"make waves 1-25 harder now": Grasslands' first 25 waves no longer keep their 2026-12-15 numbers. The balance model
sets them by how hard they are for a new player (`Early` in `tools/balance/targets.json`): since 2027-01-01 a fresh profile on
the Wooden die, who also buys between waves, uses 30% of its damage on wave 1, 40% on wave 24 and 50% on the wave-10 boss.
Grasslands has `Waves.HealthMult` 0.584, `HealthGrowthPerWave` 1.1311 and `BossHealthMult` 1.4. Numbers to expect:
`lune run tools/balance/spot_check.luau`; one monster at one wave: `lune run tools/balance/hp_at.luau Grasslands
ThistleWalker 10` (add `night` for one that spawned at night).
1. Admin PLAY: Grasslands at wave 1, 10 and 24 (daytime). Health (the `Health` attribute or the health bar): a Goblin
   Raider 93 at wave 1 (116 at night), 283 at wave 10, 1.59K at wave 24; at wave 24 a Shield Beetle 3.57K. The wave-10 boss
   (Tusk Matriarch) 14.9K (18.6K at night), the wave-20 boss (Elder Treant) 51K.
2. Hits on you are as before (a regular monster at wave 50: 8.05; the last boss 670.79, 2 hits). Hits on structures
   (`WaveMath.StructureDamage`, x0.032): 6 at wave 1, 24.67 at wave 50, 2.93K at wave 99; Desert wave 1: 317.
3. A new player: admin PROGRESS, SET AS NEW PLAYER, PLAY SOLO Grasslands with Auto Roll and AUTO WAVE on, and let the bot play it
   (or play it yourself without helping) twice: once buying between waves (Roll Speed I and Coins I with the 300 Coins, then
   Stone, Luck I, Iron, Gold as the Coins come), once buying nothing. By the model (real dice) the first ends at wave 31 on
   average, the second at wave 16; single runs differ a lot. The model counts every turret as surviving, so a real run may end
   sooner. Write down its last wave, how it ended and the `night` share of its last 3 waves (play log). Save it as
   `tools/balance/measured/play-<date>-bot-early-wooden.csv` (`tools/balance/playlog_extract.py`); the cloud session works
   out each wave's load from it (the play log has no load column).
4. Then the same player again with the admin MONSTERS HEALTH slider at x0.5 and at x2 (TESTING "Admin MONSTERS tab"):
   note how far each gets. This is for the user to judge the feel; don't change any number from it.
5. Output stays clean.

### Coins clinking pickup (2026-12-18)
"picking up cash on the ground should be a money sound", then "like a coins clinking sound": each pile of your gold
clinks as its gold reaches you (`Audio.Sfx.GoldPickup`, tuning `CoinDrops.Sound`); the old "Coin Collect" chime no
longer plays for gold you pick up (when your Coins go up, or when the coins land in the Coin chip).
1. A run, kill a few monsters (or admin TOOLS "Gold ring": 8 piles 10 to 73 studs round you) and walk over one pile:
   when its gold reaches you, one coins clink. No chime with it, none a moment later when the coins land in the Coin chip.
2. A cluster: TOOLS "Gold ring" twice and walk into the middle (or take Magnet hexes): a quick run of clinks, each a
   little higher (at most about 14 a second, at most 6 waiting), never a wall of noise. A merged, bigger pile is louder.
3. Collect All: TOOLS "Collect All pass" on, finish a wave with gold on the ground, tap COLLECT ALL: the low whoosh,
   then a stream of clinks as the piles land, nearest first.
4. Other Coins gains still chime as before: a wave clear bonus, a sale (the register).
5. TOOLS "Gold sound" (the first card): `<` / `>` steps through the 7 candidates and plays each at once, PLAY plays it
   again, and gold you pick up uses it until you leave. The one the user picks goes into `Audio.Sfx.GoldPickup`.
6. Loudness: with an AudioAnalyzer on the sound bus (as for the ticker), each candidate's length, how many sharp peaks
   in its first 0.5 s, its share of energy above 2 kHz, and its RMS at Volume 0.8. Set `GoldPickup.Volume` so its RMS is
   about 0.3 (the KACHING measured 0.68, the ticker's tick 0.11).
7. Phone: the same; nothing louder than on desktop.

### No pop-up notifications (2026-12-18)
"no more notifications taht pop up. we'll do all that stuff when we make thje tutorial so they understand":
`Data.UI.Toasts.Enabled = false` drops every toast (`NotifyController.Toast`, unless `opts.Force`), `Banners = false`
the explaining text banners (`BannerController`: Weather, Night, SecondWind, Revived), and other players' big pulls are a
line in the chat (`ChatPulls`). In Studio each one held back prints "[Toasts] held back (no pop-ups) ...".
1. A Grasslands run through the wave-10 boss: no card slides in at the top right ("Boss bounty!", "+N Coins", ...). The
   WAVE banner and the boss name card still play. The Output lists what was held back.
2. TOOLS "Toggle night" (twice): no "Night falls..." or "Day breaks" text; the night still comes.
3. Desert, a sandstorm (wait for one, or admin TOOLS if there is a weather button): no "SANDSTORM!" text, the storm
   still comes.
4. A fortress room falling (TOOLS "Hit structure 30%" on an Epic+ wall until a room falls), a checkpoint (wave 25), a
   full bag, a buy without enough Coins (Dice): nothing pops up. A failed buy still plays the error buzz.
5. TOOLS "Pull 1 in 1M": the cutscene plays as before; the chat shows a gold line "<name> rolled <item> (1 in N)!";
   no toast.
6. Kept on purpose: the potion flash (a potion drop), the KEEP ROLLING tag, the rare-pull cutscenes, the texts in the
   roll slot ("BAG FULL · DELETED"), the MAN TURRET card.
7. Phone: the same.

### Monster variety (2026-12-18, D35)
"also i need more monster variance, playing against the same monsters for 100 rounds is so boring" and "please bal;ance
accordingly". Who comes when: `Data.Worlds.<w>.Roster` (`FirstWave` / `LastWave`), drawn per act with the bosses in
`docs/design-review/monster-variety/models/<world>-acts.png`. Powers: `Data.MonsterPowers` (server `Services.MonsterPowers`
and the Folder `Services.Powers`; client `Controllers.MonsterFxController` and the Folder `Controllers.MonsterFx`,
`Data.MonsterFx`); twists `Data.WaveTwists`; elites `Data.Elites`; the names both sides share:
`docs/design-review/monster-variety/CONTRACT.md`. Most steps use the admin panel (D32): PLAY with god mode on, and the
TOOLS groups "Monsters" and "Twists and elites" (a "... monster" button puts one 30 studs in front of you, hunting you;
Heal and Ward bring 4 monsters of the act with them). To count the monsters on the map by name, run in the command bar
(Server view) during a wave:
`local E = require(game.ReplicatedStorage.Shared.Data.Enemies) local c = {} for _, m in workspace.Enemies:GetChildren() do local e = E.ById[m:GetAttribute("EnemyId")] local n = (e and e.Name or "?") .. (m:GetAttribute("Elite") and " (elite)" or "") c[n] = (c[n] or 0) + 1 end print(c)`
1. **Setup:** after syncing `src`, `ServerScriptService.Services.Powers` is a Folder (Movement, Support, Attacks, Body)
   and `StarterPlayerScripts.Controllers.MonsterFx` a Folder (Kit, Shots, Bursts). In Edit,
   `print(#require(game.ServerStorage.MapTools.VoxelMonsterBuilder:Clone()).KitAll())` prints 157, then
   `print(require(game.ServerStorage.MapTools.MonsterKitBake:Clone()).BakeAll())`. Every monster has its kit:
   `local E = require(game.ReplicatedStorage.Shared.Data.Enemies) for _, e in E.List do if e.Kit and not game.ServerStorage.MonsterKit:FindFirstChild(e.Kit) then print("missing", e.Id, e.Kit) end end`
   prints nothing for worlds 1 to 5. Start a solo run: no `[MonsterPowers]`, `[EnemyService] powers` or `[MonsterFx]`
   warnings in the Output.
2. **Acts:** admin PLAY Grasslands at waves 1, 33, 58 and 83 (plain waves: no boss, no twist). 20 s into each wave,
   count the monsters: only that act's cast comes. Grasslands wave 1 only Goblin Raiders; wave 33 Goblin Raider, Wild
   Boar, Bat Swarm, Spitter Slime, Shield Beetle, Grizzly Brute, Goblin Shaman, Goblin Sapper; wave 58 Wild Boar, Shield
   Beetle, Grizzly Brute, Goblin Shaman, Goblin Sapper, Giant Rat, Timber Wolf, Hornet Swarm, Puffcap; wave 83 Timber
   Wolf, Hornet Swarm, Puffcap, Rusted Knight, Barrow Archer, Ruin Gargoyle (no Goblin Raider, Wild Boar or Bat Swarm
   left). The same in Desert, Snow, Swamp and Volcano against their `-acts.png`. A screenshot of each act, desktop and
   phone.
3. **Bosses:** admin PLAY each boss wave (10, 20, ... 100) of Grasslands and Desert (the other worlds if there is time):
   the boss card and the boss bar name a different boss each boss wave (Grasslands: Tusk Matriarch, Elder Treant, Goblin
   Chief, Brood Mother, Grizzly Alpha, Orc Warlord, Slime Monarch, Scarecrow King, the pair, Verdant Colossus). The pair
   wave (Grasslands 90: Orc Warlord & Goblin Chief; wave 80 in Desert, Snow, Swamp and Volcano) brings both at once: the
   boss card reads "2 BOSSES · WAVE 90" with both silhouettes, the boss bar both names on two lines with a gold "&" and
   their summed health inside the bar, and each has 0.6 of its health alone.
4. **Powers** (TOOLS "Monsters"; Grasslands, god mode on):
   - "Slam boss": a red circle fills on the ground for about 1.3 s, then a shockwave, cracks and a shake; stepping out
     of it in time takes no hit. The circle reads clearly from the player camera, also on Desert sand and Snow (admin
     start there).
   - "Charge monster": it stops and paws for about 0.55 s with a glint and a red face light (a lane on the ground when
     it aims near you), dashes with dust and a streak, the first thing it hits takes 2x its hit with dust and chunks,
     then it stands dazed. It can't be hit-stopped while dashing.
   - "Leap monster": nose up, then down; it jumps over a wall you stand behind; dust where it lands.
   - "Burrow monster": when you are 140 studs or more away it dives; a mound with a trail moves along the ground (no
     health bar, turrets don't shoot it); it erupts out of the ground about 26 studs from you.
   - "Explode monster": it runs at your nearest structure, stops in reach, blinks faster with rising beeps over a red
     circle for 1 s, then blows up (structures in the circle lose health). Killed while lit, it only fizzles.
   - "Ranged monster": it stops about 34 studs out and shoots; the shots fly and splat at floor level (not at chest
     height); it hits you on a roof too.
   - "Heal monster": a green ring pulses out from it every 3 s and "+" signs rise from the monsters it healed.
   - "Ward monster": every 6 s the monsters round it get a see-through bubble; a hit flashes the bubble white, it
     shatters at 0, and hits on it show pale cyan numbers.
   - "Shielded monster": shots from its front show steel-blue numbers with a blue spark and a clink and do 60% less;
     from behind, full.
   - "Tank monster": dust under each heavy step; it flashes white when hit but never stops or rocks back; a launch pad
     can't throw it and a war bell can't lure it.
   - "Split monster": a Slime Monarch pops into 2 Slime Princes that hop out spinning; each of those into 3 Spitter
     Slimes.
   - "Swarm pack": a tight pack of 3.
   - "Summon boss": a circle pulses on the ground and 3 Goblin Sappers rise out of it, again every 9 s.
   - "Enrage boss": under half health a ring, steam, a roar and a red pulse; it moves and hits faster; the HUD boss
     bar turns hot (RunState `BossEnraged`).
   - "Power log (Output)": the "[MonsterPowers] Charge 1, ChargeHit 1, ..." line counts every power that went off.
   - "Next monster" / "Previous monster" / "Same monster again" step through the world's roster, then its bosses, then
     every monster, naming each in the Output. Any id, from the client command bar:
     `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("SpawnEnemy", "SandWyrm 3 near")`.
5. **Twists** (TOOLS "Twists and elites"): "Twist: Stampede", then START the next wave that isn't a boss wave: the
   WAVE banner's stamped second line says STAMPEDE in its colour, a tag under the wave card names it during the wave
   (RunState `Twist`) and is gone when the wave ends; only chargers, leapers and fast runners of the act come, more of
   them. The same for Swarm (only packs, up to 3x as many), Siege (bombers and ranged monsters, a few tanks), Brutes
   (tanks and shielded ones, bigger, fewer) and Elites ("ELITE WAVE": the usual mix, about 15% elites). Without the tool,
   waves 15, 25, ... 95 bring them in turn (Grasslands 15 Swarm, 25 Siege, 35 Brutes, 45 Elites, 55 Stampede, then again from 65); wave 5 has none. The play log row of a twist wave names it (column `twist`).
6. **Elites** ("Elite: Swift" ... "Elite: Explosive"): 1.3x as big, 4x the health, a ring of light under it in its
   colour (Swift yellow, Armored blue, Regenerating green, Explosive orange), a soft glow, and a badge with its icon on
   its health bar, which always shows (gold edge). Swift runs 1.5x as fast; Armored carries a shield bubble (60% of its
   health) that comes back 8 s after it breaks; Regenerating heals 3% a second once it hasn't been hit for 2 s; Explosive
   blows up where it dies (structures within 10 studs lose health). An elite pays 4x the Coins. In a normal run they
   start at wave 21 (about 1 regular monster in 100, 3 in 100 by wave 100). The 4 side by side: the badges read at the
   normal camera distance.
7. **Coins:** split copies pay 30% of their Coins and summoned minions 50%; a bomber that blew itself up pays nothing.
   Minions don't count toward the wave's monsters left, but the wave waits for them.
8. **Performance:** admin PLAY Swamp wave 83 (healers, warders, bombers, burrowers, splitters; let it fill to 300
   monsters), then Volcano wave 83, then a Swarm twist at wave 60 or later. Script profiler: `Services.MonsterPowers`
   stays well under 1 ms a frame (Lune measured 0.29 ms on average with 300 powered monsters) and the server heartbeat
   about where `docs/design-review/perf-pass/` has it; on the client, `MonsterFxController` too. Settings > Performance
   (LowFx) lowers the client's share.
9. **Phone** (Test > Device > iPhone): the twist tag doesn't touch the left tile rail; both boss names fit on the pair
   bar and card; the numbers inside the boss bar are readable at the 0.85 scale (else raise `Hud.BossBar.NumberSize`);
   the slam circle, ward bubbles and elite badges read at a glance.
10. **Sounds:** the 31 new power sounds (`Audio.Sfx` SlamRise to MonsterBoltHit) are stand-ins made from sounds the game
    already uses: listen to each during steps 4 to 6 and note any that sound wrong.
11. The Output stays clean through all of it.

### Starting dice (Wooden) (2027-01-01, D20; brief Part 52; replaces the Iron start of 2026-12-18)
"i thinik u just gotta decrease their starting luck buddy". A new profile owns and has equipped only the Wooden die (x1 Luck), so the Common turrets come up; the 300 starting Coins buy no Luck. Studio saves are in memory, so every Play
starts a new profile.
1. Press Play. Lobby: Luck x1 and 300 Coins (bottom left); no "start dice" line in the Output.
2. Upgrade tile, Dice tab: "Die: Wooden   Total Luck: x1"; Wooden EQUIPPED, Stone BUY 500, Iron BUY 1,500, Gold BUY 5,300. The Dice Shop cave shows the same. With 300 Coins neither Stone nor Luck I (400) can be bought.
3. Solo Grasslands: in the 20 free rolls about 3 different Commons of Tube Man, Rock Goat, Spring Glove, Giant Toaster and Giant Mousetrap. Do it with 3 fresh profiles and write down which came.
4. Play on and buy Stone in the break after about wave 5 (Luck x2) and Iron around wave 10 (x5).
5. Admin PROGRESS, SET AS NEW PLAYER: the card says "the Wooden die" and the grey button BACK TO WOODEN. Give yourself Gold, press it: only Wooden is left. RESTORE brings back what you had.
6. A rebirth: DEBUG > **Unlock worlds**, buy the Gold die; the Rebirth tab says "(back to Wooden)"; rebirth: Coins 0, only Wooden, lobby Luck x1.5. An older save keeps its dice: client command bar
   `game.ReplicatedStorage.Remotes.DebugRequest:FireServer("OldSaveDice")`: Output "[Debug] <name>: old save's dice kept: Wooden, Stone, Iron owned, Iron equipped".
7. Play log `night` column: the Output's `PLAYLOG_HEADER,` line ends `m_dmg_end,night`. Play a few Grasslands waves:
   rows of waves fought by day end in `,0.00`. During a wave press admin TOOLS "Toggle night": that wave's row ends in
   the share of it after the press (e.g. `0.62`) and its "[PlayLog]" line says "· 62% at night" after the wave's time; a
   wave fought all at night ends in `1.00`. Desert (no day and night): always `0.00`.
8. `python tools/balance/playlog_extract.py <the log>`: the run's summary line adds "| N of M wave(s) mostly at night"
   when some were; an older log (no `night` column) reads as before, also together with a new one in the same call.
9. Output stays clean.

### No structure regen (2026-12-19)
1. ADMIN > ITEMS: give an Infinite wall, a Divine brazier, a Cosmic war bell, a Common wall with the Ironclad trait and a
   turret with Mending. Place them all (STRUCTURES / TURRETS panels).
2. Stand by each structure and press DEBUG Hit structure 30% (ADMIN > TOOLS). Its health bar drops and stays down for a
   full minute, also between waves. Its card (click it) has no regen line; the Common wall's trait reads
   "Ironclad: +40% health".
3. Admin-give a structure with the Immortal trait: the bag card's tooltip reads "Trait: +100% health".
4. Trait Reroll a structure ten times: Mending never lands. SHOP > Trait Rerolls odds: the Structures list has no Mending,
   Ironclad reads "+40% health" and Immortal "+100% health".
5. DEBUG Skip to boss and pick augments ten times: Living Walls is never offered.
6. Hit the Mending turret (let a monster reach it): its health climbs back, about 1.5% of its health a second.
7. A barracks: a soldier that was hurt heals while it stands idle, as before.
8. An old checkpoint that had Living Walls picked continues fine: the augment shows, structures still don't heal.
9. Output stays clean.

### Turret quirks and best placed (2026-12-19)
"turrets should say their quriks, like splash damage, vs electric, stuff like that so they know why a lower dps turret
is placed above a higher one" and "also if the 3 best turrets are already in the field, it should say that."
1. Solo Grasslands run. ADMIN > ITEMS: give a Rare Mud Flinger (a cannon: SPLASH), a Rare single-target turret with a
   higher DPS number (e.g. an archer or blaster of a rarer tier), a Tesla (CHAIN), a Beam (AURA) and a Ballista (PIERCE).
2. EQUIP BEST: the hotbar cards (82 x 100) show a small pill under each model: "SPLASH x3.4" in orange with the factor
   in white, "CHAIN x2.3" violet, "AURA x12" pink, "PIERCE x5.9" gold, "SINGLE" grey. The cards are ordered by
   power: a splash turret with a lower DPS number sits before a single-target one with a higher DPS when its DPS x its
   factor is higher. Hover a card: the tooltip lists what each quirk does and "Ranked by its damage in a crowd:
   X DPS x3.4 = Y".
3. TURRETS panel: each turret card (150 x 194) has the same pill on a row of its own under "Tier · Role"; hover: the
   quirk lines are in the tooltip. The STRUCTURES panel's cards are unchanged (150 x 176, no pill).
4. B (quick build tray): hover a turret card: its tooltip has the "SPLASH x3.4: ..." line.
5. SELL UNUSED in the TURRETS panel outlines the turrets outside your best 3 by the same power order as the hotbar.
6. Place your 3 best turrets from the hotbar. The bar empties as they go (the weaker bag turrets that were on it leave
   when the third one lands). The EQUIP BEST line reads "Best 3 placed  ·  Structures 0/3" and its gold glow stops.
7. Press EQUIP BEST: a notice pops in where the bar goes: a trophy, "YOUR BEST 3 ARE PLACED", "Roll a stronger turret
   to upgrade"; it goes after about 3 s or on a tap. CLEAR BAG (admin) and press it again: "NO TURRETS IN YOUR BAG",
   teal, with the roll gem.
8. ADMIN > ITEMS: give a turret stronger than your weakest placed one (or roll one): it springs onto the bar by itself
   with the green arrow; the line reads "Turrets 3/3 ..." again and the glow comes back. Drag it onto your weakest
   turret: they swap; the swapped-out one comes back to the bag and is offered only if it beats the new weakest.
9. Phone (Device emulator, iPhone landscape): the pills read at the HUD scale (about 7 px text), nothing clips; the
   notice fits above the roll bar and the "Rolling resumes" pill sits above it, not over it.
10. Screenshots (desktop and phone): the hotbar with mixed quirks, a TURRETS panel page, the notice; write
    `docs/design-review/turret-quirks/NOTE.md`, critique, fix, round 2.

### Recall all (2026-12-19)
"also within the structures and turrets tab, there should be a butotn to recall all structures".
1. Solo run; ADMIN > ITEMS: give 4 turrets and 4 structures.
2. Place 3 turrets (one on a structure's roof) and 3 structures (one stacked 2 high).
3. TURRETS panel: the bottom bar is Sell selected | Sell unused | Recall all. Tap Recall all: it turns blue, "Confirm:
   recall 3"; tap again within 4 s: green "Recalled 3"; all 3 turrets are in the bag; the button reads "None placed";
   EQUIP BEST reads 0/3; Output `[RecallAll] ...`.
4. Put the roof turret back on its structure.
5. STRUCTURES panel: Recall all twice: "Recalled 3"; the stack comes down top first; the roof turret falls with a thud
   onto the ground (TurretsPlaced 1).
6. With one free bag slot: "Bag fits 1 of 3"; the recall brings back 1 (turrets: the most valuable first).
7. Full bag: the button is dimmed ("Bag full").
8. Tap once and wait 4 s: it goes back to "Recall all"; tap once and close the panel: nothing is recalled.
9. Tap twice, then twice again at once: "Slow down".
10. Man a turret, then recall all turrets from the panel: you are put down beside it and it comes back.
11. Phone (portrait or a window under 540 px wide): Sell selected sits on its own row above the other two, no label
    shrinks past reading; screenshots and 2 critique rounds in `docs/design-review/recall-all/`.
12. Co-op (2 clients): A recalls A's structures while B's turret stands on one of them: B's turret falls to the ground.

### Turrets fall off sold and picked-up structures (2026-12-19)
"i just sold an item with turrets on top and the turrets just disappeared. as mentioned beofer they need ot just fall
down."
1. Solo run: place a room, put 2 turrets on its roof. Select the room, SELL (tap twice): the room goes and both turrets
   drop with the fall animation and a thud onto the ground (or the nearest free spot); neither goes to the bag.
2. Stack a room on a room, a turret on each: sell the bottom room: the top room falls onto the ground, its turret
   stays on it; the bottom room's turret falls.
3. PICK UP a room with a turret on its roof (one free bag slot): the room is in the bag, the turret falls.
4. MOVE a room with turrets: they move with it, as before.
5. No turret is left hanging in the air after any of these (look from the side); no pick-up sound plays for the
   falling turrets.

### Damage dealt on the turret card (2026-12-19)
"wyhen u click a turret to see it's stats, remove the range stat and replace wiht total damage delt".
1. Solo run, place a turret, start a wave. Click the turret: the card has no Range row; in its place a trophy and
   "N dealt", counting up while the turret fires.
2. Open Run Stats (Index > STATS): the turret's damage matches the card's number (same rounding).
3. Pick the turret up and place it again: its card starts from the total it had, not 0. Move it: the same.
4. The range ring on the ground still shows when the card is open.
5. A spiked ring, barracks or launch pad: their cards are as before.
6. Phone: the row reads at the HUD scale; screenshots in `docs/design-review/turret-quirks/` (with the quirk tags, 2
   critique rounds).

### Wave clock (2026-12-19)
"timelimit of 2 minutes to beat each round. at 1:30, highligh all mobs that are alive in red and visible through walls".
Every wave has 2:00 (the last wave of a world 2:30); at 0:30 left the clock turns red and every monster still alive
glows red through walls; at 0:00 with monsters alive the run is lost (TIME'S UP).
1. Play, a solo Grasslands run, START WAVE 1. The wave card grows a row at its foot: "2:00" and a full light-grey bar,
   counting down (hover: a tooltip explains it). When the wave is cleared the row goes and the START strip opens there.
2. Place a turret, build a room and stand inside it during a wave. Admin TOOLS > Run > **Clock to 0:35**: 5 s later
   the clock turns red with a punch (a small tick each second after) and every monster outside glows red through the
   room's walls. Walk out and look from far away, behind a hill: they glow through the terrain. Killed monsters lose
   the glow and still flash white.
3. On a boss wave (admin Next boss), Clock to 0:35: an enraged boss also shows through walls.
4. During a wave, admin **Pull 1 in 10K**: the clock dims and reads PAUSED for the whole cutscene, the number doesn't
   move, then it counts on from where it stopped. A red glow that was on fades during the cutscene and comes back.
5. No god mode: let the monsters kill you. While the revive offer is open the clock reads PAUSED. Let the offer run
   out: the card reads DEFEATED as before (not TIME'S UP).
6. God mode on, no turrets: start a wave, **Clock to 0:05**. At 0:00 the run ends: TIME'S UP, "Wave N wasn't cleared
   in 2:00", "Place stronger turrets to clear waves in time!". Output: "[RunManager] Wave N: the wave clock ran out
   with M monster(s) alive (...); the run is lost". PLAY AGAIN starts a new run; the card doesn't flash DEFEATED.
7. Stuck monsters: when the clock runs out with only monsters that haven't moved for 20 s and aren't being hit, the
   Output reads "[EnemyService] Removed N stuck monster(s) ..." and "... the wave counts as cleared", and the break
   starts as usual.
8. Admin TOOLS > Run > **Wave clock on/off**: the panel says "Wave clock off for this server ..."; a gold NO CLOCK tag
   sits under the ADMIN pill; the clock row and the glow go; later waves have no clock. Press again: "Wave clock on:
   it starts with the next wave"; the tag goes.
9. Admin PLAY: Grasslands at wave 100: the clock starts at 2:30.
10. Phone (Device emulator, iPhone landscape): the row is 24 tall with a 20 px number; the card never drops under
    0.85 scale; with a menu open the row closes like the START strip and comes back when the menu closes.
11. Play log: the PLAYLOG rows end with `clock_left,time_up` (e.g. `73.4,0`; after a time-out `0.0,1`); the readable
    line says "· 1:13 left on the clock" or "· the wave clock ran out".
12. Co-op (Test > 2 clients): one clock for both players; either player's cutscene pauses it; both see TIME'S UP.
13. Cost: during the alert with a 300-monster horde, Stats RenderCPUFrameTime and the script profiler stay near what
    they were before it; if the container glow doesn't draw or costs too much, set `Data.UI.MonsterAlert.Mode =
    "PerMonster"` and test again. Screenshots in `docs/design-review/wave-clock/` (the list is in its PLAN.md).

### Turrets in the air (2026-12-19)
1. ADMIN > PLAY: a Grasslands run. Place a room and mount 3 turrets on its roof. Sell the room: all 3 drop to the
   ground where it stood and none stays in the air. Do it again with Pick up, and with STRUCTURES > RECALL ALL (tap
   twice).
2. A room stacked on a room, 2 turrets on the top one: sell the top one, its turrets land on free roof slots of the
   lower room. With turrets on both, sell the bottom one: the upper room falls with its turrets, the lower room's
   turrets drop to the ground.
3. ADMIN > TOOLS > Structures > Floating turrets: the Output reads "[Placement] floating turrets: 0 (listed only)".
4. On the Server view, lift one turret (roof or wall): `for _, m in ipairs(workspace.Placed:GetChildren()) do if
   m:GetAttribute("Category") == "Turret" then m:PivotTo(m:GetPivot() + Vector3.new(0, 20, 0)) break end end`.
   Floating turrets lists it ("its model is 20.0 studs off its spot"). Drop floating turrets: a mounted one is back on
   its slot ("mounted on its slot again"), a ground one falls back to the ground ("dropped"). Floating turrets: 0.
5. Lift one again as in step 4 and press START WAVE: the Output warns "[PlacementService] floating check: ..." and the
   turret is put back. A normal wave start gives no such warning (also with turrets inside a spiked ring, on wall
   slots, on a fortress, and on a fortress room cut down under a stacked piece).
6. ADMIN > PLAY: Swamp. Place a room with 2 roof turrets, a room stacked on another room with a turret on top, and a
   platform with a room on it. Play about 2 minutes (the mud sinks 2.5 studs): every turret stays flush on its roof,
   the stacked room goes down with the room under it, the room on the platform stays put. Floating turrets: 0.
7. In that Swamp run, reach the wave-25 checkpoint, leave and CONTINUE: everything is back at its original height,
   stacked pieces on their supports, turrets on their slots. Floating turrets: 0.
8. A fortress (Epic or rarer) with a turret on each room: DEBUG Hit structure 30% until a room falls. Its turret drops
   onto a standing room's roof. Floating turrets: 0.
9. A CATACLYSM pull (ADMIN > TOOLS > Pull 1 in 10K): no giant item is left in the world afterwards. Then another one,
   tapped to skip once the glass has shattered: the item flies into its bag button once (one catch, one sound), not
   twice.
10. Edit mode: `docs/design-review/sky-turrets/sky_list.luau` lists no turret-looking model in the Workspace (the
    user's three are deleted and the place is saved).
11. The Output has no errors.

### Wave gamble: a fight, not a coin (2026-12-31, D37; replaces the 2026-12-19 steps)
"wait no that was neber the gamble. it was always, u jump ahead 5 levels, and if u lose then u go back 10." Tuning: `GameConfig.WaveGamble`, `Data.UI.WaveGamble`. Look:
`docs/design-review/wave-gamble/fight.jpg`.
1. ADMIN > PLAY, solo Grasslands at wave 21 (opens the break after 20), AUTO off. After the free rolls the chip reads "JUMP TO WAVE 25, LOSE: BACK TO 10". No coin or odds anywhere.
2. One press: gold, "CLICK AGAIN TO JUMP", runs out after 4 s. Two presses: the card counts to 25, START WAVE 25, the chip folds into "LOSE: BACK TO 10".
3. TOOLS "Gamble: beat this wave" during the wave: green card, "WAVE 25 BEATEN", next is 26, the chip counts 5:00.
4. New run, "Gamble: ready now", jump, then die for real: red card, back at the spawn alive, START WAVE 10, no game over card. Repeat with "Clock to 0:05".
5. Lose a normal wave: the run ends as before.
6. Clear wave 25, jump, leave, CONTINUE: it starts at the wave a loss goes back to.
7. No chip in co-op, after wave 10, or after wave 98. Phone too.

### Monsters from one side (2026-12-31, D41)
Tuning: `GameConfig.Sides`, `Data.UI.SideMarker`. Look: `docs/design-review/wave-sides/sides.jpg`.
1. New Grasslands run: one rift with a pillar of light, three dark gates, the pin points at the rift for 6 s (turn round: it follows; down means behind you). Everything in waves 1 to
   5 comes from there.
2. Admin start at wave 25, KILL ALL: in the break a neighbouring side opens (ring, flare, sound, gate lights up, pin). Wave 26 uses both.
3. Jump to 51 and 76: 3, then 4 sides. Jump to 5: one side again.
4. Waves 10 and 30: the boss comes from an open side. The wave camera frames the open rifts.
5. Clear wave 50, back to the lobby, CONTINUE: the same sides.
6. After wave 24, jump to 29 (gamble): the second side opens at once; lose: it stays open.
7. Waves 20 and 25 in each of worlds 1 to 5: no jam on the lane, well inside the clock; note frame times on a phone. Look at pillars and gates by day and by night.

### Turret sight (2026-12-19, D38)
"make it so that turrets cant shoot through walls, except for the structure they're standing on, make sure their range
indicator shows their blind spots". Tuning: `GameConfig.Placement.Sight`.
1. Admin PLAY: a solo Grasslands run at wave 30, MONSTERS HEALTH x5, god mode on. ITEMS: a Legendary Archer (or any
   Gatling, Blaster, Archer or Laser), a Legendary wall (a row of 3 fortress rooms), a Common wall, a Mortar, a
   Ballista, a Cannon, a Tesla, 3 rooms, a platform, a spiked ring.
2. Place the Archer on the plaza and the Legendary wall 6–8 studs north of it, side on. Click the Archer: its range
   ring has a dark shadow fanning out from the wall to the ring's edge; round the wall's ends the ring is clear.
3. Stand 25 studs north of the wall and START WAVE. Monsters crowding round you behind the wall are not shot; each is
   shot as it comes out of the shadow (round an end, or a big one whose head shows over the wall). Where it starts
   firing matches the shadow's edge (film it from above).
4. Swap in the Common wall: small monsters right behind it are hidden; flyers, tall ones (Grizzly Brutes) and those
   close behind it whose heads show are shot over it. The shadow is short only for a turret whose eye (hitbox centre
   + 1) is above the wall's top; a Prism Lancer's eye (5.0) is under a Clay Brick Wall's top (5.2), so its shadow runs
   to the ring's edge, and that is right. The wall breaks within about 20 s at wave 30: hits after that don't count.
5. Ballista behind the wall: its line ends at the wall's face. Cannon with its target at the wall's end: monsters
   behind the wall within the blast take damage. Tesla: lightning jumps over the wall.
6. Mortar where the Archer was: its card tooltip lists LOBS, its ring has no shadow, its shells arc high over the wall
   onto the monsters behind it.
7. A room with the Archer on its roof: monsters hitting the room are shot, also those hugging its walls; no shadow
   from its own room. A room stacked on a room, the Archer on top: it shoots down past both. Snap a third room beside
   the bottom one: a shadow right behind that neighbour (joined rooms block unless `Sight.Joined`).
8. A turret on a wall slot shoots through its own wall.
9. An Epic or rarer fortress between a ground Archer and you: DEBUG Hit structure 30% until a room falls; within a
   second that room's shadow leaves the ring and the turret shoots through the gap.
10. A ground turret beside a platform shoots under its deck; one on the platform shoots off its edge. A turret inside
    a spiked ring shoots out over it. Rings, launch pads, war bells and braziers cast no shadow; an axe arch and a
    lightning fence only behind their legs and pylons.
11. Build tray: move the Archer's ghost round the wall: the shadow moves with the ring, no flicker, nothing left at
    the map centre. Drag a hotbar card onto a room's roof slot: no shadow from that room. (The ghost's ring is made of
    handle adornments, which MCP screen captures don't draw: the shade shows in a capture, the ring only on screen.)
12. Man a ground turret behind the wall: aim assist doesn't snap to monsters behind it; a shot at the wall hits the
    wall. Man a roof turret: its room fades and you shoot down past it; a room joined beside it stays solid.
13. Admin PLAY: Swamp. A room with a roof turret near a wall; 2 minutes of mud: the turret keeps firing at what it
    sees, no errors.
14. Cost: 12 turrets, 6 walls, a horde of 300 monsters. Script profiler: TurretService's time; then
    `GameConfig.Placement.Sight.Enabled = false` in the module before Play (a command-bar require is a separate copy)
    and the same scene. Both numbers go in the NOTE. No "[TurretService] sight: a look reached Sight.MaxTests"
    warning.
15. Phone (Device emulator): the shade reads on the ring and dragging a ghost round walls stays smooth (if not:
    `Sight.Ring.Refresh` 0.2).
16. The Output has no errors.

### Monster walk (no gliding) (2026-12-19, D22 "Monsters always step")
"half the time i see the monsters gliding instead of walking". Tuning: `Data.Fx.MonsterWalk`.
1. Play solo. ADMIN > PLAY: Grasslands at wave 40. Place three Legendary or rarer turrets at the plaza (ADMIN >
   ITEMS).
2. Stand at the plaza and look up a lane. Monsters coming out of the rift, about 240 studs out, step from the moment
   they appear. None slides along standing.
3. Near (under 70 studs), mid (70–150) and far (150–300): legs keep time with the ground. Rush walkers step fast with
   long strides. No legs stand still or step backwards.
4. A monster that is hit flashes white and stands still for 0.2 s, then walks on. It never slides while its legs stand
   still.
5. A Grizzly Brute (a Tank, waves 25–80) is never stopped and always steps. A Wild Boar (waves 5–60) rears back and
   charges with its legs running.
6. With one weak turret, a crowd stands at the base. Standing monsters don't step in place; monsters pushed by the
   crowd step.
7. Turn the camera away and back: the monsters step at once.
8. Bats flap, slimes hop and bears stomp far away too.
9. Cost, old code against new, the same setup each time (measure the old EnemyAnimController before you paste the new
   one): ADMIN > MONSTERS at x1, god mode and AUTO WAVE on, three strong turrets at the plaza (the Rush speed-up on),
   standing still at the plaza looking up one lane; note the frame rate (if Studio holds 15 fps, measure both there).
   30 s mid-wave: the script profiler's time for EnemyAnimController (ms a second), Stats PhysicsStepTimeMs,
   HeartbeatTimeMs and RenderCPUFrameTime. Again with the camera turned to the base, and with one weak turret so a
   crowd stands at the base. Pass: the new time is at most the old (within about 10%) in each setup, and
   PhysicsStepTimeMs is not higher.
10. Film the new code, 10–15 s each: the rift at 150–300 studs; mid range 70–150; near under 70 with monsters flashing
    and pausing; a Grizzly Brute walking in under fire; a Wild Boar charging; the crowd at the base; turning the
    camera away and back. Every moving monster steps, its feet keep pace, none slides in a standing pose.
11. The Output has no errors.

### Boring structures removed (2026-12-31, D39)
1. Press Play. The Output has no errors. ADMIN > ITEMS, Structures: no Barrel Barricade, Crate Stack, Sandbag Wall, Hay
   Bale Barricade, Wooden / Rope / Picket Fence, Snowman Sentinel, Tent Camp, no brazier or fire bowl, no launch pad.
2. INDEX, Structures: none of the 19 has a tile, and the common-pool total is lower. World 1, 2, 3 and 5 exclusives lost
   one or two each.
3. Server command bar: `local C = require(game.ReplicatedStorage.Shared.Util.ItemCatalog) local n = 0 for _, i in C.All do
   if i.Kind == "LaunchPad" or i.Kind == "Brazier" then n += 1 end end print(#C.All, n)` prints `187 0`.
4. PLAY SOLO and let the 20 free rolls and a few waves of Auto Roll run: none of them lands or flicks past in the ticker.
5. Old save: edit `ProfileTemplate` for one Play as in `docs/design-review/spike-rings/BRIEF.md` (Checks 3), with
   `RemovedItemsVersion` 1, `BarrelBarricade` and `SpringBoard` in the Index and in a checkpoint's bag, and a placed `TentCamp`
   with a Pebble Shooter on its roof. The Output prints "removed items cleared from the save", CONTINUE has no error,
   the tent is gone and the Pebble Shooter is in the bag. Undo the edit.

### Cube test: castle parts that crumble and build back up (castle rework, step 0, 2026-12-31, small cubes, bigger rooms)
Admin only (ADMIN > TOOLS > "Cube test"); normal play has no such parts. What it should look like: `docs/design-review/castle/rooms-bigger.jpg`,
the furniture `castle/furniture/bigger.jpg`. Monsters walk through the parts; that comes in step 1.
1. Once, in Edit mode: run `tools/castle/bake_looks.luau` again and again until it says "all baked" (52 looks), then `tools/castle/bake_furniture.luau`
   (1,668 looks: first with `MOST = 100`, write down the time and how much bigger the place file gets, then all), then save the place. Again after
   any change to the looks (out-of-date meshes are left out, with a warning).
2. Start a Grasslands run, leave the middle empty and stand about 80 studs out, looking at the plaza. TOOLS > "Cube test: 60 parts"
   (about 72 s). The Output prints a `[Cubes]` line every second; the first 3 s ("nothing there yet") are the baseline.
3. The "whole" lines say `merged` about 400, `blocks 0`, `0 failed`, up to 52 looks ready, and `0 waiting` before the crumbling starts.
4. Frame time over the baseline, desktop: whole at most 1 ms, crumbling and building up at most 3 ms on average, no frame over
   33 ms; script at most 1 ms on average, 5 ms worst. If Studio holds the window at 15 fps, compare the physics, render and
   heartbeat numbers at the end of the line instead.
5. Phone emulator: the line says `Phone`; whole at most 2 ms over, crumbling at most 5 ms over; at most 700 single cubes, 70 in the air.
6. Settings > Performance on: the line says `Low`; at most 500 single cubes, 50 in the air.
7. "Cube test: baked / merged / boxes" goes round the three ways to draw: compare looks and frame time in each (merged: a wall about 8
   parts, a room 24 to 33). Leave it on baked.
8. "Cube test: rooms to walk in": four furnished rooms in a row, one per style, joined by doorways; behind the third one a room with a ladder up to a room on
   top. Walk through all six, desktop and phone:
   - a real floor, walls and ceiling, nothing flickers, you never stick, also not between the furniture; every way is wide enough;
   - up the ladder and down again without getting stuck in the hatch;
   - the camera stays usable: not pressed against walls, beams or the chandelier;
   - each room is furnished, no two next to each other alike, nothing in front of a doorway, the ladder or under the hatch;
   - frame time while the rooms get furnished, and with all six in view.
8b. Break a furnished room and let it build back up: the furniture tumbles with it and comes back last; nothing floats beside a doorway or hatch.
9. "Cube test: one wall" (about 81 s), filmed on desktop and phone: stones go where it is hit, nothing floats, at 1% the wall's last
   row spans its full width, the lower room's ring and four corner posts stand until 0, everything comes back from the ground up. The
   part doesn't change its look or colour at the moment it starts to break.
10. Stand on a wall that isn't breaking: you don't fall through.
11. The 60 parts again during a wave with about 300 monsters: at most 3 ms over the same wave without them.
12. "Cube test: clear"; then start the test again and end the run: everything goes both times and the `[Cubes]` lines stop.

### New turrets: engine and the first three (2026-12-31, D40)
Only from ADMIN > ITEMS while `GameConfig.NewTurrets` is false. Look: `docs/design-review/castle/turrets/engine-3.jpg`.
1. Start the game: no error, no "infinite yield"; old turrets roll, place and shoot as before; no new turret rolls or shows in the Index.
2. ADMIN > ITEMS, search "Rock Goat", "Snowball Roller", "Disco Ball": each shows its picture and one DPS (70, 481, 254K). Bag, hotbar and
   turret card show that DPS, no "x5.3", and their tag; the card has no fire rate.
3. Grasslands, wave 5, Rock Goat on the ground: it butts boulders that bounce, roll into monsters and break. Put it on a high wall: the
   DPS on its tag goes up (0.8x on the ground to 1.25x from 24 studs) and the boulders go further.
4. Snowball Roller: the ball grows with each monster it picks up and bursts at the end.
5. Disco Ball: it flies out over the crowd, its beams burn what they sweep over, and on the drop everyone in the light dances, then walks on.
6. What you see is where it hits: numbers pop up where the boulder, the ball and the beams are, not beside them.
7. Damage dealt over a wave with enough monsters (HEALTH slider x10) divided by the seconds monsters were in reach: 0.75 to 1.4 of the DPS
   on its tag.
8. No instant kill: HEALTH slider x50, any of the three: no hit takes a whole monster.
9. Not too strong: wave 60, six Disco Balls and two war bells: monsters keep coming and reach the walls, a boss never stands still for
   long. A monster that shrugs it off shakes for a moment.
10. Place each on the ground, a roof and a wall side; man each (E): the act goes where you aim; move, sell, pick up; leave at a checkpoint
    and CONTINUE: they are back.
11. Phone emulator and Settings > Performance: you can tell the three apart from 45 studs.
12. 300 monsters, the three plus nine more of them: at most 2 ms more a frame than twelve old turrets of the same tiers, at most 1.5 ms of
    script on the server; nothing left hanging in the air after the wave.

### Turrets that work together (2026-12-31, `GameConfig.Combos`)
Look: `docs/design-review/castle/combos/*.jpg`. For the test only: `GameConfig.NewTurrets = true`, `GameConfig.Combos = true`; both back afterwards.
1. Snowball Roller beside a Log Roller: monsters turn white, the log breaks the ice in a row. With a Rock Goat, Yo-Yo or Mousetrap it breaks another way each time.
2. Giant Toaster beside a Popcorn Pot, a Chicken Coop, a Tube Man: food beside a burning monster goes off at once; the slap carries the fire on.
3. A coat goes back to its colour after a white hit flash, an elite keeps its mark, the red alert glow (0:30 left) still shows through walls.
4. 300 monsters, half of them coated: frame time and part count, desktop, phone and Performance, with the switch on and off. This is the number we need first.
5. Every new sound by ear (`Combo...` in `Data.Audio`). Both switches off: nothing of it left.

### The castle's special rooms (2027-01-01, D39; brief Parts 48 and 53 to 56)
Look: `docs/design-review/castle/combos/rooms.jpg`, `four.mp4`. For the test only: `Castle.On = true` and `GameConfig.Combos = true`, both back afterwards. Solo run.
1. ADMIN > ITEMS: Timber Shack (Kitchen), Clay Brick Wall (Forge), Log Hut (Windmill), Stone Keep (Water Spout), Rock Goat, Log Roller, Popcorn Pot, Paint Popper. Each structure's card names its room.
2. Place a turret on a wall, hold the Kitchen beside it: a line of cubes runs to the turret and both glow. Place it.
3. In a wave: the cook throws the goat a snack and the goat goes twice; at the Forge logs glow and monsters burn; the sails speed up, then blow paint on; the lions spit and monsters turn wet.
4. Let a room be destroyed: its loose things fall off and its effect stops; when the wave ends it stands again.
5. Take a room down: it is in the bag (also with a full bag). Undo: it stands again. Sell it, then undo: no second one appears.
6. Save at a checkpoint and CONTINUE: the rooms are there. Both switches off and CONTINUE: they are old structures in the bag.
7. The other four (ADMIN > ITEMS: Watchtower Post = Storm Spire, Aurora Deck = Observatory, Scaffold Deck = Ice House, Iron Gate Barricade = Tar Kettle), each beside a turret it serves: the next hit jumps on as lightning; the
   circle from the sky is wider; monsters before the Ice House frost over; tar on the ground, and a spark sets it on fire.
8. All eight rooms and eight turrets in one fight, desktop and phone: can you follow it, or is it too much? Frame time in the script profiler, also with Performance on.
9. Bag: the Kitchen and the Rock Goat show the same picture, bright; alone it is dark. Do you get it without words? No text runs out of a card ("Common · Burning Toast").
10. After a wave click a turret: "... of it with" and the partner's picture, the buttons don't move. Run Stats: BEST PAIR. Both switches off: no pictures, no such line, no BEST PAIR.
11. From 60 studs, also from behind, desktop and phone: can you tell all eight rooms apart (`castle/room-looks/eight-rooms.jpg`)? LOOK > FLAG another colour: awning and sails follow. Damage a castle for a few waves: the
   number of parts at rest goes back to about what it was.
12. Kitchen in the hand, a goat across the yard: the goat has a yellow edge; beside it, a line of cubes. The same with the goat in the hand. Desktop and phone: clear without words?
13. A goat on the grass right against the Kitchen is fed; a few steps away it isn't.
14. All slots taken, another Kitchen in the bag: it comes into the hand, is red on the grass, green over the old Kitchen. Place it: they swap. Undo.
15. STRUCTURES > RECALL ALL between waves: the special rooms are in the bag, plain ones stand there, the turrets stay up. SELL UNUSED counts the rooms that stand.
16. A whole first run as a new player (ADMIN > PROGRESS > set as new player) up to wave 10, then the lobby and a second run.
17. Fire on the ground (brief Part 61; `castle/combos/embers-fight.jpg`): a Forge with a Log Roller beside it: the log leaves a glowing furrow, whoever walks over it later burns. Rock Goat: spots; Spring Glove: a fist print where the
    monster lands; Grave Digger: a crack; Castle Giant: a ring. Flyers don't burn, wet ones only dry, tarred ones flare up. In a horde of 300, at night, on sand and snow, on a phone: can you read the ground? With Performance on a ring
    is whole or not there.

### The castle's balance (2027-01-01, D20, D39; brief Part 62)
With `Castle.On = true` in the test only (before the game starts: `Data.Worlds` reads it as it loads).
1. A new profile, a ring of walls and a gate with the turrets by the gate, waves 1 to 10, without buying anything; then the same with a low castle of rooms. Write down the wave each run ended at and why.
2. **Every wave lost to the clock:** how many monsters were left, whether a turret saw them, how many turrets still stood. Waves 9 and 10 are the ones that look too hard with a castle.
3. When does the first part fall after the first hit (meant: 25 to 45 s)? Does it feel right, too soft, too hard?
4. Switch off again: Output and ADMIN show today's numbers (Grasslands wave 1 health, Amethyst's price).

### Castle: furnished towers and gates, and the rebuild (2026-12-31, D39; brief Part 44)
With `Castle.On = true` in the test only (`Castle.Plain` is false in `src/` now). First `tools/castle/bake_looks.luau` until "all baked", then `tools/castle/bake_furniture.luau`; save the place.
1. Walk through a round tower, a square tower (three storeys, ladder up through each) and a gate, desktop and phone: every one is furnished, no two alike, you never get stuck, the camera doesn't press
   against a wall. No barrel, crate, lamp or lantern anywhere.
2. Break about 20 parts of a 60-part castle in a wave (HEALTH and DAMAGE sliders), then let the wave end: every part comes back in front of you within about 3 s, none stands still and then pops up whole,
   also seen from far away. Film it on desktop, phone and with Performance on.
3. A row of five walls: no two next to each other the same. Brackets under battlements that stick out break and come back with their wall.
4. ADMIN "Cube test" prints what one merge really takes (the simulator guessed 28 ms): into `STUDIO.md`.

### Castle step 3: all shapes in cubes (2026-12-31, D39)
Look: `docs/design-review/castle/looks/*.jpg`. Run `tools/castle/bake_looks.luau` in Studio until it says "all baked" (625 looks), save the place. For the test only: `Castle.On = true`, back afterwards. The Output must not say that the baked looks are out of date. Hang a turret on a side with something sticking out over it: no bracket goes through it.
1. ADMIN > TOOLS "Castle: summit", "ring", "eight sides", each by day and by night, desktop and phone: next to `castles.jpg`. Do the windows glow but not blind? Does a joint shimmer from far away?
2. Walk through the summit from the gate to the top: every doorway, hatch and ladder; nothing to get stuck on, the camera doesn't fight the walls.
3. Let monsters break a wall, a room and the lower storey of a tower: cubes fall where they hit, one last row still holds them, the storey above drops. When the wave ends the cubes fly back.
4. Never a hole or a flicker while something changes, also with the phone emulator and Settings > Performance.
5. Frame times with 60 parts: at rest, with a third half broken, with 300 monsters. RenderCPUFrameTime and part counts into `STUDIO.md`. How big is the place file after the baking?

### Walls of bone, lava and clockwork (2027-01-01, D39; brief Part 59)
Look: `docs/design-review/castle/stonework/` (`castles.jpg`, `from-60-studs-phone.jpg`, `look-sheet-phone.jpg`). `Castle.On = true` in the test only.
1. ADMIN > ITEMS: Dragonbone Barricade, Magma Rampart, Starwheel Hall. LOOK > WALLS: each on a wall, a slanted wall, a gate, a room, both towers, a bridge and stairs; LOOK > TOP shows FANGS, BROKEN ROCK and COG TEETH.
2. Give a castle of 60 parts one of them (LOOK > EVERYTHING): how long until it is all there, and the frame time meanwhile, on this machine and with the script profiler. Numbers into `STUDIO.md`. These walls aren't baked.
3. At night: do the cracks glow nicely, or too bright? From 60 studs on a phone: which is which?
4. Break a few parts in a wave and let the wave end: they crumble and come back in their own stone.
5. A phone 667 wide: with LOOK open nothing lies on the cards, every card can be hit with a thumb.

### The castle's LOOK button (2027-01-01, D39)
Look: `docs/design-review/castle/look-button/*.jpg`. Bake the looks again first (625). For the test only: `Castle.On = true`, back afterwards.
1. Build screen, choose a room, LOOK: WALLS, TOP, FLAG and THIS ROOM. Tap each of the four walls, the roofs, a colour: it changes at once, the part is outlined white. Note how long a new colour really takes to appear.
2. The reach button: THIS ROW, ALL ROOMS, EVERYTHING; the outlines show what will change. One Z takes the whole group back.
3. ADMIN > PROGRESS or ITEMS: roll a few walls and rooms (Index). Their outfits and signs are on the strip, each card shows its picture within a second; horns, dome and spire appear with them.
4. Start a wave: colours, banners and walls still change; a roof doesn't become battlements (the reason stands at the part). Nothing flickers, no doorway changes.
5. Save the castle, take it down, put it up again: same looks. With two players: the friend's ghost wears what they picked; their parts can't be changed by you.
6. Strength: the toughness number at the top right never changes with a look.
7. Three castles as in `three-castles.jpg`, day and night, desktop and phone: does anybody find LOOK without being told? Do the white outlines stay thin on a phone? Frame time with all 60 parts in another colour.

### Castle step 2: the build screen (2026-12-31, D39)
Look: `docs/design-review/castle/build-screen/desktop.jpg`, `phone.jpg`. Set `GameConfig.Castle.On = true` for this test only, and back to false after it.
1. Solo run, STRUCTURES (or B): the shelf comes up, roll bar and side tiles go, the wave card stays. DONE or B closes it and everything is back.
2. Pick a room (3), point beside another: it snaps with a tick, green line, teal door frames. Click: it drops in with a thud, its doorways shine for a moment, the next room is in your hand.
3. Red: point far out ("Too far from the middle"), into another part, up in the air. The words stand at the part, nothing pops up elsewhere.
4. Press on a wall and pull: a row, PARTS LEFT counts down while you pull. Z takes the whole row back, Y brings it again.
5. Empty hand (right click), click a room with another on top: MOVE takes both along, turrets too. TAKE DOWN shows both in red and asks once more. DOORS: wall one up, open it again, walk through.
6. In a wave: only new parts can be placed.
7. Phone (Device emulator, then a real one): the gold grip moves the part above the thumb, the second grip pulls the row, the green tick places. Nothing sits under a thumb, no jump by mistake.
8. Gamepad: R2 places, the d-pad picks floors and shapes.
9. No MAN TURRET card or other prompt while building. Frame time with 60 parts, desktop and phone.
10. How the snap, the drop and the sounds feel is for the user to judge.
11. **First opening, nothing built:** the camera is above, a green wall hangs in the middle of the plaza, red arrows and a pin show where the monsters come from. Click: it stands.
12. **Camera:** fly, turn, zoom, V down and up; the character stands still; DONE: the camera is over you as before. Start a wave while above and get hit: you are on foot again. A rare-pull cutscene while above.
13. **Floors:** two storeys, floor 1: the upper one is see-through, you can point through it.
14. **Toughness:** ADMIN > ITEMS a Rare, then a Legendary structure: the number climbs, the picture changes; roll one that is better: "CASTLE a -> b" under the roll slot.
15. **ROLLED (key 8):** place, move and bag a ring and a bell. A rolled wall can't be placed; SELL UNUSED takes it.
16. CONTINUE an old checkpoint with rolled walls and turrets on them: walls gone, turrets in the bag, rings where they stood.
17. **Saved castles (key 9):** build a few parts, tap an empty card: its picture shows your castle. Take it down, tap the card, turn it, BUILD IT: it goes up part by part; what is beyond the castle size stays
    white and follows after later waves. With other parts in its place it asks twice. Close the screen with a castle in the hand and open it again: no card is gold.
18. **Bridge:** a tower of two rooms, point a bridge at its corner: it clicks on a step in, and you can walk out of the upper room onto it.
19. **Two players** (Test > Clients and Servers), both with the screen open: each sees the other's ghost and name, moving smoothly; it goes when the other closes the screen, leaves, or the run ends.
20. **Switch off again:** the TURRETS and STRUCTURES panels (pictures, numbers, SELL UNUSED), normal placing, dragging from the hotbar and MOVE are exactly as before (their code was moved).

### Castle step 1: the rules (2026-12-31, D39)
Look: `docs/design-review/castle/step1.jpg`. It shows plain boxes on purpose.
1. **Switch off** (`GameConfig.Castle.On = false`, as it comes): walls, rooms, fortresses, rings, turrets on them, checkpoints and monsters are exactly as before.
2. Set `Castle.On = true` for this test only. Solo run, in a break ADMIN > TOOLS > Castle: ring. Walk in through the gate, up its ladder, along the wall through the towers and over the bridge to
   the keep's top: never stuck, the camera behaves, ladders work (desktop and phone).
3. Start a wave: monsters go in through the open gate; close the ring (no gate way) and they break the gate, never the wall beside it. Turrets on top shoot over a stump.
4. TOOLS "Break structure" on a tower's ground floor: the upper floor comes down one storey with its turrets and players, and both are back where they were when the wave ends.
5. A part with a sliver of health left still holds the monsters over its whole width.
6. Eight sides, then leave and CONTINUE from the checkpoint: castle and turrets are back.
7. Frame time with 60 parts and 300 monsters at the walls (ScriptProfiler: EnemyService, CastleHunt), and in the second after a part goes.
8. Two test clients: both build, each only changes their own parts.
9. Set `Castle.On` back to false.

### New turrets: group 3a, second half, the four last Infinites (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-3a-5.jpg` to `-7.jpg`. HEALTH slider so high that a horde lives for 20 seconds, by day and by night.
1. Cards: The Cursor 4T DPS, Pocket Black Hole 8.26T, Instant Replay 35.3T, Boss on a Leash 55.9T.
2. **The Cursor:** drags a box round a crowd, lifts it, drops it in the bin; who lives climbs out. Every third time it hangs: colours fade, windows pop up and fall like dominoes.
   A boss is clicked on, never binned.
3. **Pocket Black Hole:** hops out of the pocket, slurps, gets fatter over three meals, burps out a star. A boss is only squeezed.
4. **Instant Replay** beside a Castle Giant and a Giant Cat: what they just did happens again as light, where it happened. Alone: monsters run into themselves.
5. **Boss on a Leash:** beat two different bosses: the pet is the last one, also after leaving and joining again (needs saving, see "Real saving"). Watch whether the boss's parts stay
   on their joints while it runs, sits and changes size. The bone with its name must not touch the wave card or the roll slot, also on a phone with a notch.
6. The whole-picture moments: own turret only, never two at once, off with Performance; also at night, in a sandstorm, with the wave clock's red glow and while piloting.
7. Put a Dragon Egg, a Giant Cat and a Snow Globe down, look away in the middle of their shows and back: every show goes on (this was a bug).
8. Frame time with all four against 300 monsters, desktop and phone, and with Performance on.
9. **Sounds** (`Cursor...`, `Hole...`, `Replay...`, `Pet...`): picked by name only, the user judges.

### Piloting a turret its own way (2026-12-31, D27)
Look: `docs/design-review/piloting/*.jpg`. Turrets from ADMIN > ITEMS.
1. **Snowball Roller**, solo, E beside it: the camera goes behind the snowman (no first person, no crosshair). Bottom middle 1.5x with a bar, gold keys MOUSE STEER and CLICK BURST,
   dark E GET OFF. In a wave the ball turns with the mouse at once and grows; click in the thick of a crowd: it bursts in the same frame and the number rises. Burst with nobody
   there: a sad puff, the number falls.
2. **Giant Toaster:** hold, let go when the bread is golden: GOLDEN!, the toast lands on the ring. Too early: white and floppy. Too late: black and smoke. Golden after golden is quicker.
3. **Wobbly Tube Man:** mouse left and right. Back just after he slaps down: longer arms, quicker. Too hasty: a knot.
4. Hands off for 3 seconds: it fights by itself and the number goes back to 1.5x. Move: it is yours again. It never shows over 2.25x.
5. Get off with E, by dying, by selling the turret, by build mode and by the run ending: camera, mouse, walking and the wall under you are as before each time. Menus free the mouse;
   Space starts the wave in a break.
6. Phone (Device emulator) and gamepad: a thumb steers, the round gold button does the deed, GET OFF is where jump is; the walking stick and the button don't get in each other's way.
7. Two test clients: the other sees the ball roll smoothly, the bread and the swings, and the pilot beside the turret.
8. Jitter: do ball and camera move in the same frame, also with a slow connection (Network > Incoming Replication Lag 0.1)?
9. **Old and other new turrets** (no way of their own): E is first person exactly as before. The human cannonball too.
10. How it feels (weight of the ball, timing of the toast, kicks, sounds, buzz) is for the user to judge.

### Many turret shows at once (2026-12-31, D40)
Look: `docs/design-review/castle/turrets/many-shows.jpg`, `many-shows-24.jpg`, `many-shows-phone.jpg`. Studio window in front (else it stops at 15 fps), wave 90 with AUTO WAVE, from ADMIN > ITEMS: Baby
Volcano, Playtime, Haunted Organ, Star Bear, Moon Winch, Hornet Hive. Read RenderCPUFrameTime, PhysicsStepTimeMs, HeartbeatTimeMs (Stats) and TurretShowController (ScriptProfiler), not the frame time.
1. The same fight with `TurretShow.Budget.Desktop` 900 and 100: the difference is what a moved part costs. Set 900 to what fits into about 3 ms, write it into `STUDIO.md`.
2. The same in the phone emulator and on a real phone (500), and with Settings > Performance (400).
3. Turn round fast in a fight: shows at the edge of the picture must be there at once (else `Eye.Wider` 1.12 -> 1.25). Shadows stay on the lane.
4. The moon, the bear, the whale and the tower come one after another, never on the castle, never through turrets.
5. Four players' turrets (24): walk away and back. You shouldn't see a show change.

### Piloting: the first four Rares (2026-12-31, D27)
Look: `docs/design-review/piloting/fisherman-*.jpg`, `jack-*`, `hive-*`, `frog-*`. Steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. **The Fisherman:** hold with the ring on somebody: he hangs on the line. Swing him over the thick of them, let go: he lands on the others, wider the longer he hung. Nobody there: an old boot. A boss only
   gets tugged.
2. **Jack-in-the-Box:** draw circles (mouse, thumb, stick): the handle goes round, every note stings somebody. POP lets him out; more of the tune, a bigger Jack.
3. **Hornet Hive:** no button. Sweep the swarm over the lane: whoever it brushes gets a red bump and can't be stung again until it is gone.
4. **The Frog King:** click: the tongue takes up to three. After ten the button says JUMP: aim, click, and click again as he lands to bounce on, twice at most.
5. For the user to judge: how the circles feel on a phone, the timing of the bounce, all sounds.

### Piloting: the last seven Rares (2026-12-31, D27, D40)
Look: `docs/design-review/piloting/{flinger,junk,potato,disco,gnomes,paint,cannonball}-*.jpg`. For the test only: `GameConfig.NewTurrets = true` (and back).
1. **Human Cannonball first, in a test save:** fly, steer, 0 to 3 somersaults, belly flop, back on the bungee. Then in the air: press E, die (admin), sell or pick up the turret from a second player's screen, let the run end, open a
   menu, enter photo mode. Every time you must end on open ground or beside the turret, able to run, never inside a wall or anchored. A second player sees the same flight.
2. Gold near the landing spot comes to you, gold elsewhere doesn't.
3. Disco Ball and Gnomes with 100 ms of delay (Studio network settings): on the beat counts as on the beat, letting go at "!" is fair.
4. Each of the seven: mouse, thumb on a small phone, gamepad; nothing you need lies under a button; the gauge moves when you play well.
5. The sounds of the seven by ear (list in `piloting/NOTE.md`).

### Piloting the bear, the cursor and the black hole (2027-01-01, D27, D40; brief Part 65)
Look: `docs/design-review/piloting/` `star-bear-*`, `cursor-*`, `black-hole-*`, `globe-*`. In a wave of 30 or more, desktop, phone and gamepad; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Each: you understand it in a few seconds, the gauge goes from 1.5x to at most 2.25x, after 3 s of nothing it fights by itself, E gets you off beside it.
2. **Star Bear:** does turning the sky feel like a globe under your thumb? Do the stars stand out by day? Three good ones in a row: THE GREAT BEAR. For a player standing in front of the wall: does the sky cover too much?
3. **The Cursor:** pull a box, let go: DELETED! xN. The picture stands still while you pull. After three good ones FATAL ERROR! falls on the lane. An empty box: NOTHING SELECTED, nothing lost.
4. **Pocket Black Hole:** pull back, the dots show the way round the hole, let go. Can you read the dots and the moon? Three good ones: BIG BANG! A miss: IT ATE IT! or BYE BYE!, nothing lost.
5. **Snow Globe:** only some of those under it fall up. Does it still feel like shaking them?
6. **Banana Monkey:** surf through a thick crowd. Does it still feel like ploughing through them when only some fly? If not: `FlyEvery` in `Shared/Turrets/BananaMonkey` (now 0.3; lower = more fly).
7. **The robot and you:** ride any five turrets for a minute each and write down where the gauge stands: all damage numbers rest on a robot's hands.

### Piloting the whale, the copycat and the saucer (2027-01-01, D27, D40; brief Part 64)
Look: `docs/design-review/piloting/` `whale-*`, `copycat-*`, `saucer-*`. In a wave of 30 or more, desktop, phone and gamepad, once with a tall structure right behind you; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Each: you understand it in a few seconds, the gauge goes from 1.5x to at most 2.25x, after 3 s of nothing it fights by itself, E gets you off beside it.
2. **Land Whale:** under the lane you see their feet. LEAP, then FLOP: her whole length lands along the row, SPLASH! Too dark down there? Can you see through the ground from below? Does grass hide her shadow?
3. **Copycat:** point at a turret of yours (its name shows), PAINT: now you play that one's way. E once: choose again (REPAINT). E twice: off. Alone on the map you paint by hand.
4. **Copycat beside a Snow Globe:** its card says 0.75 and the damage it has dealt fits that. Flying into the globe the picture passes its own glass for a moment: does it bother you?
5. **Flying Saucer:** hold to beam, let go while you fly: the cow bowls along the row (MOO-SPLAT!) and trots back. Does it slide nicely or slip? On a phone: does the camera move too fast, does the dome cover the wave card?
6. **Banana Monkey** on a phone: turn your back on him, he stays clear of the gauge.

### Piloting the moon, the chess set, the toys, the camera and the boss (2027-01-01, D27, D40; brief Part 60)
Look: `docs/design-review/piloting/` `moon-*`, `chess-*`, `playtime-*`, `instant-replay-*`, `leash-*`. In a wave of 30 or more, desktop, phone and gamepad; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Each: you understand it in a few seconds, the gauge goes from 1.5x to at most 2.25x, after 3 s of nothing it fights by itself, E gets you off beside it.
2. **Moon Winch:** each bounce answers your press at once; three good ones: FULL MOON!, then OUCH! Is the moment easy to see?
3. **Chess Master:** a thumb picks the man you mean and drops him on the square you mean.
4. **Playtime:** you hear the footsteps in time to stop (1.35 s). JUST IN TIME!, BUSTED!; nothing is lost but the run.
5. **Instant Replay:** whoever stayed in the picture is run over again by himself; after three good takes THE END falls.
6. **Boss on a Leash:** throw, run, catch three times, the third at true size; miss one: SQUEAK!, nothing lost. Let go for 3 s: it runs home and fights by itself. Two different bosses. Quick, or slippery?
7. Any way (also the older ones) with a wall or a tower behind you: the camera rises over it without a jump and comes down again.
8. Giant Bathtub: the shower head is never in front of the crowd. Wanted Poster: the sheriff leaves the crowd free.

### Piloting the clock, the weather and the book (2027-01-01, D27, D40; brief Part 58)
Look: `docs/design-review/piloting/` `clock-*`, `weather-*`, `book-*`. In a wave of 30 or more, desktop, phone and gamepad; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Each: you understand it in a few seconds, the gauge goes from 1.5x to at most 2.25x, after 3 s of nothing it fights by itself, E gets you off beside it.
2. **Rewind Clock:** slide right, the long hand mows round; slide left, everybody it struck walks back and is struck again: ONCE MORE! Is the hand heavy, or only slow?
3. **Weather Jar:** hold for hail (puddles), tap: lightning runs through the puddles, KABOOM!; swipe: WHOOOSH!, they fly back and the cloud is full again. The swipe with a thumb: does it work every time, and never by accident?
4. **Pop-Up Book:** push the first letter: the others fall one after the other, then the shark, ship, knight, volcano, dino or wolf jumps out where you point. On a slow line (Studio's network settings, 200 ms) no letter stands up again.
5. Any turret with a button: click as fast as you can and let go: it never goes on by itself.
6. Listen: `ClockBack`, `ClockLay`, `ClockSwing`, `ClockTick`, `ClockTock`, `WeatherBreath`, `WeatherBolt`, `WeatherBoom`, `WeatherHail`, `WeatherCork`, `WeatherWind`, `BookPop`, `BookBoom`.

### Piloting the organ, the tornado and the dragon (2027-01-01, D27, D40; brief Part 51)
Look: `docs/design-review/piloting/` `haunted-organ-*`, `tornado-jar-*`, `dragon-egg-*`, `dragon-ride-*`. In a wave of 30 or more, desktop and phone; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Each: you understand it in a few seconds, the gauge goes from 1.5x to at most 2.25x, after 3 s of nothing it fights by itself, E gets you off beside it.
2. **Haunted Organ:** sweep over the seven keys: each plays at once and lights its pipe when monsters stand on it; seven lit, one sweep: GLISSANDO! Frame time while it plays (it moves up to 127 parts).
3. **Tornado Jar:** it swings out past your hand; a campfire, snow, logs or a cow lies on the far side of the crowd; three of them, then INTO THEM!, WHOOOSH! Does it feel heavy, or only slow?
4. **Dragon Egg:** you stand on the egg and lean against its kicks; 18 warm seconds in a wave make that wave count twice. ADMIN: play on until it hatches, get on again: you ride the dragon, hold goes low and breathes fire.
5. Your body on the egg and on the dragon's back, on your screen and a friend's. Get off in mid-flight: you stand beside the turret, not in the air.
6. Listen: `OrganNote`, `OrganReed`, `JarCow`, `JarTake`, `JarGust`, `DragonCrack`, `DragonSpit`, `DragonFire` over a whole breath.

### Piloting nine Mythics and Divines (2027-01-01, D27, D40; brief Part 49)
Look: `docs/design-review/piloting/` `wanted-*`, `genie-*`, `bathtub-*`, `lamp-*`, `train-*`, `grave-*`, `giant-*`, `globe-*`, `doors-*`. In a wave of 30 or more, desktop and phone; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Each of the nine: you understand it in a few seconds, a press answers at once, the gauge goes from 1.5x to at most 2.25x, after 3 s of nothing it fights by itself, E gets you off beside it.
2. **Wanted Poster:** the bandit's black hat can be found in a crowd of 60, day and night. **Genie Lamp:** how hard a thumb has to rub (`Pilot.Stroke`), the wish you took last can't be picked.
3. **Giant Bathtub:** the camera turning away and back is calm enough. **Shrink Lamp:** the ring and its number can be read.
4. **Ghost Train:** the rein feels like a rein, not like ice; a closed loop haunts everybody inside. **Grave Digger:** the green graves can be seen, the dead fight.
5. **Castle Giant:** both mouse buttons, A and D, both triggers and two thumbs; both at once after four blows claps. **Snow Globe:** let go early and they drop; five shakes, then bang.
6. **Two Doors:** the door in the sky can be seen in the real light; nobody stays gone when you get off in the middle of it.
7. The older ways again for their view: turret just over the gauge, crowd up to the top, nothing important under the gauge.

### Piloting the pinball, the cake and the dice (2026-12-31, D27, D40)
Look: `docs/design-review/piloting/pinball-*.jpg`, `cake-*`, `dice-*`, `chest-ripe.jpg`. In a wave of 30 or more, desktop and phone; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. **Pinball Cannon:** left and right click (A and D, L2 and R2, the two round buttons or either half of a phone) move that flipper at once. Five flips in a row give three balls, a lost ball is followed by the next.
   On a phone the left half also lies over the walking stick: getting off must give it back.
2. **Party Cake:** hold and sweep: one hat per monster, each a note higher. Let go: the rockets fly. The whole stack given away says MAKE A WISH!
3. **Dice Thrower:** hold, let go, then tap: the side the hand is on comes up and matches the card over the die; a six goes off at once.
4. **Hungry Chest:** three coins, wait until it trembles, bite. Wait longer and some climb out.
5. For the user to judge: three balls at once on a phone, the view from the chest's mouth, the new sounds.

### Piloting the cat, the volcano and the chest (2026-12-31, D27, D40)
Look: `docs/design-review/piloting/cat-*.jpg`, `volcano-*`, `chest-*`. In a wave of 30 or more; steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. Giant Cat: circle the dot, then hold it still in the crowd: she wiggles, pounces and lies on them. Along your own wall she never runs into it.
2. Baby Volcano: click fast: the cracks climb, the ring turns gold, it burps on the ring. Slow clicks only give hiccups. On a phone: fun or tiring?
3. Hungry Chest: throw three coins from far to near: monsters follow them in, the teeth turn gold, BITE, whoever lives is spat out. Point far to one side: the mouth comes up there. Is the view from the mouth
   comfortable for more than a minute?
4. A second player watches each; frame time with 60 to 110 moving parts; every new sound by ear.

### Piloting: the other Commons and Uncommons (2026-12-31, D27)
Look: `docs/design-review/piloting/goat-*.jpg`, `glove-*`, `trap-*`, `logs-*`, `popcorn-*`, `monkey-*`, `yoyo-*`, `coop-*`. Steps 4 to 8 of "Piloting a turret its own way" hold here too.
1. On each, in a fight, desktop and phone: one good move (the word comes up, the gauge rises), one bad one (funny, nothing lost), 3 seconds of nothing (it plays by itself at 1.5x), off with E.
2. **Mousetrap:** place one and look away from it: all other turrets keep moving.
3. **Log Roller** on a tower of two rooms and on the ground: the fourth log sends them off, from the tower much further.
4. For the user to judge: how it feels, the sounds, whether the Yo-Yo's circles are comfortable with a thumb.

### New turrets: group 3b, second half (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-3b-4.jpg`, `group-3b-5.jpg`, `group-3b-6.jpg`. On a wall about 8 studs up, HEALTH slider so high that a horde
lives for 20 seconds, by day and by night.
1. Cards: Moon Winch 142B DPS, Land Whale 293B, Flying Saucer 1.01T, Star Bear 1.98T (Cosmic), Playtime 17T (Infinite).
2. **Moon Winch:** the rabbit runs, the moon comes down on its chain and lands on them; at night it is bigger and gives light. It hides those behind it for about a second at most.
3. **Land Whale:** a hump runs under the lane, then it jumps out of the ground across it. Nothing is left in the ground, also on slopes.
4. **Flying Saucer:** beams up at most 9, drops them on the ground again (never into a wall); now and then a cow. Flyers too.
5. **Star Bear:** a bear is drawn between stars on a piece of night, steps down and walks the lane.
6. **Playtime:** the face over the horizon: does it look right against the real hills, fog and rifts from all four sides, or is it behind a hill? The hand with dinosaur, car, aeroplane
   and blocks; a boss gets poked. The crayon frame: only on the owner's screen, under the HUD, clear of a phone's notch, not with Performance on.
7. Stand in the lane under the whale, bear and moon: they turn to glass on your screen, the others see them solid.
8. From the wall behind each one, desktop and phone: you still see the crowd. Sell or move each in the middle of its show: nothing is left. Man each (E).
9. Frame time with all five against 300 monsters, desktop and phone, and with Performance on.
10. **Sounds were picked by name only:** the user judges.

### The switch from the old turrets to the new ones (2026-12-31, D40; brief Part 43)
Since the switch the DPS on the cards is the one in `castle/TURRET-BUILD.md`; the DPS numbers in the turret groups' entries below are from before it.
1. Before: a solo run with old turrets on the ground, on a roof and on a wall's side, a checkpoint (wave 25), then stop. Keep that save.
2. `GameConfig.NewTurrets = true`, join: no old turret in the bag, Index, museum, ADMIN > ITEMS, hotbar or on the board. The TURRETS button shows the Frog King, desktop and phone.
3. CONTINUE: where the old ones stood stand new ones of about the same odds; mutation and trait are kept.
4. Roll 100 times: only new turrets and structures. Every card has a DPS.
5. ADMIN > PROGRESS "set as new player", then play Grasslands from wave 1 with only your own rolls, once with AUTO WAVE and once with START: waves 1 to 9 take real shots but are won,
   the wave-10 boss is a fight, the run ends anywhere from wave 10 to about 60 (half by wave 30; by wave 18, and never past 25, if you buy nothing between waves). Save the play log (`tools/balance/playlog_extract.py`).
6. One Divine turret alone (Castle Giant), ADMIN > PLAY wave 99 and wave 100, on a roof: both cleared inside the clock.
7. Log Roller, Snowball Roller, Giant Yo-Yo, Giant Toaster, Chicken Coop and Rewind Clock on a room's roof with flyers over the middle of that roof: they get hit. A Spring Glove in front of a crowd: most punches
   land. One small monster left near a Giant Toaster: a slice goes straight at it.
8. Chess Master and Pop-Up Book on a roof with hornets or gnats over it (wave 65): the board and the book go up over the building; from the ground and from the wall it reads as meant.

### New turrets: group 3a, first half (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-3a.jpg`, `group-3a-2.jpg`, `group-3a-3.jpg`, `group-3a-4.jpg`. On a wall about 8 studs up, HEALTH slider so
high that a horde lives for 20 seconds.
1. Cards: Castle Giant 229M DPS, Two Doors 976M (Divine), Dragon Egg 5.96B, Weather Jar 35.5B (Celestial), Copycat 604B (Cosmic).
2. **Castle Giant:** it punches into the ground, a line of earth runs out and the fist comes up under them. Put a second one on the other side of the same tower: a face
   appears on the wall between them and now and then they clap. Sell one: the face goes. Two on different buildings: no face.
3. **Two Doors:** after placing it asks for a spot for the second door in the lane (mouse, finger, gamepad; X = it finds one itself). Monsters go in at one and fly out of the
   other with furniture; nobody lands in a wall or building, bosses never go in, nobody who has health left is gone. Move it, CONTINUE: the second door is still there.
4. **Dragon Egg:** ADMIN > TOOLS "Turrets +10 waves old" ages it: egg, hatched (from 5), out of the egg, flying (50). In the bag and back, and over a CONTINUE, it stays as old as it was.
   Flying it never covers the lane from the wall.
5. **Weather Jar:** click it: four buttons at least 44 px on a phone. Each weather shows its own cloud and the choice stays after a CONTINUE.
6. **Copycat:** beside a Giant Cat it becomes a painted one, beside a Giant Toaster a painted toaster; take that one away and it is itself again. Its card keeps its own DPS. Beside
   another Copycat: it paints. Man it (E) both ways.
7. A second player sees the same (doors, face, copy) and can't choose for you: in co-op they click your Weather Jar and nothing changes.
8. From the wall behind each one, desktop and phone: you still see the crowd. Sell or move each in the middle of its show: nothing is left lying about.
9. Frame time with all five against 300 monsters, desktop and phone (the giant moves up to 180 parts, Copycat 156).
10. **Sounds were picked by name only:** the user judges.

### New turrets: group 3b, first half (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-3b.jpg`, `group-3b-2.jpg`, `group-3b-3.jpg`. On a wall about 8 studs up, HEALTH slider so high that
a horde lives for 20 seconds. Do each once on flat ground and once where the lane is hilly.
1. Cards: Haunted Organ 2.02B DPS, Tornado Jar 3.2B (Divine), Chess Master 12.3B, Rewind Clock 22.8B, Pop-Up Book 83.2B (Celestial).
2. **Haunted Organ:** notes fly out as ghosts and glide through the crowd, over walls; faster the closer they come; every tune ends with a choir down the lane.
3. **Tornado Jar:** the tornado wanders among them, lifts at most 6 and drops them on the ground again (never into a wall or building), and goes home when nobody is left. With a
   Baby Volcano, Giant Bathtub, Snowball Roller or Log Roller beside it, it takes in the fire, water, snow and logs.
4. **Chess Master:** the board lies on the ground without flicker or holes in hills; the men move by the rules, walls stop rook and queen, every tenth move is checkmate.
5. **Rewind Clock:** the hands hit who stands in their way; on the hour those on the dial walk backwards (legs too), then on again. Bosses stay. Three clocks at once: the horde still
   reaches the walls (Grit).
6. **Pop-Up Book:** another page every wave: shark, pirate ship, knight, volcano, dinosaur, wolf. It is laid again when the crowd is somewhere else.
7. From the wall behind each one, desktop and phone: you still see the crowd. Player and other turrets on the board, dial or book: nothing sticks through them badly.
8. Sell or move each in the middle of its show: board, dial, book, tornado and ghosts are gone. Man each (E), roof, wall side, checkpoint and CONTINUE.
9. All five at once against 300 monsters: frame time against the same wave with five old turrets, desktop and phone, and with Settings > Performance.
10. **Sounds were picked by name only:** the user judges.

### New turrets: group 2a (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-2a.jpg`, `group-2a-2.jpg`, `group-2a-3.jpg`. On a wall about 8 studs up, HEALTH slider so
high that a horde lives for 20 seconds.
1. Cards: Junk Cannon 7.5K DPS, Hot Potato 16.8K, Human Cannonball 42.3K (Epic); Giant Cat 759K, Baby Volcano 1.3M, Hungry Chest 1.78M, Pinball Cannon 2.98M,
   Party Cake 4.73M (Legendary).
2. **Junk Cannon:** with a full bag it fires the items the bag deletes, in their rarity's colour; without, boots, pans and clocks.
3. **Hot Potato:** the monsters throw it to each other, the ticking gets faster, then a bang. A lone boss juggles it.
4. **Human Cannonball:** E beside it: you sit in the barrel; aim: a ring shows where you land; fire: you fly, slam and stand up with control back, and gold in reach
   comes to you. Aim at a roof, a wall, water, the map's edge and a hill: you always land on open ground, never stuck. You can't be hurt in the air. Die, sell the
   cannon or end the run mid-flight: you are never left hanging. Desktop, phone, gamepad; with 2 players the other one sees you fly.
5. **Giant Cat:** swats, dozes, jumps down on a crowd and goes back to its cushion; those under it that live walk on.
6. **Baby Volcano** (Volcano): pools stay and burn; every wave it stands its tag's DPS grows (about 1.5x after 8 waves); a CONTINUE keeps it.
7. **Hungry Chest:** monsters near it leave their way for the gold, not bosses; the jaws close; who still lives is spat out; the dead leave extra gold, at
   most a tenth of the wave's Coins (two chests of the same player share that tenth).
8. **Pinball Cannon:** the ball never stops during a wave, bounces off walls and bumpers. About 100 hits a second: frame time, and are the damage numbers too many?
9. **Party Cake:** one more candle and rocket for every wave stood, at most 20; the rockets play the birthday tune.
10. Hold a crowd with chest, cat and Disco Ball together at wave 60+: the horde still reaches the walls (Grit).
11. Man each (E), move, sell, wall side, roof, checkpoint and CONTINUE.
12. All eight at once against 300 monsters: frame time against the same wave with eight old turrets, desktop and phone.
13. **Sounds were picked by name only:** the user judges.

### New turrets: group 2b (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-2b.jpg` and `group-2b-2.jpg`. On a wall about 8 studs up, HEALTH slider so high that a horde lives
for 20 seconds (they are strong).
1. Cards: Dice Thrower 8.35M DPS, Wanted Poster 16.4M, Genie Lamp 26M, Giant Bathtub 32M, Shrink Lamp 66.3M, Grave Digger 116M (Mythic); Ghost Train 526M,
   Snow Globe 595M (Divine). Beside a Common they are clearly bigger and richer, the Divines most of all.
2. **Dice Thrower:** the die looks like the one you have equipped (change it: the next throw changes); the number on top = the explosions; a six throws again.
3. **Wanted Poster:** one monster a wave wears the star, never a boss; it runs, all hits on it count double, and it leaves about 10x the gold. At high noon
   he hits a dozen. Sell him while one is WANTED: the star goes and it walks at its old speed.
4. **Genie Lamp:** three waves in a row: fist, anvils, three golden copies of you (your own look). Each wish only for its wave.
5. **Giant Bathtub:** the wave carries monsters back, never into a wall or building; bosses stay standing. The duck rides along.
6. **Shrink Lamp:** tiny monsters keep their legs and proportions, walk with quick little steps and grow back to exactly their size, also when they are hit,
   die or the lamp is sold. Run over them: a squeak and a hit, once each. A boss only shrinks a little.
7. **Grave Digger:** every tenth monster that dies near him gets up as bones and fights until the wave ends; at most 8.
8. **Ghost Train:** it runs where you turned the tunnel; walls stop it; sell it while the train runs: nothing stays behind.
9. **Snow Globe:** monsters in the circle fall up and land again where they were; not one hangs in the air or ends in a wall; you can still see the fight through
   the glass, also standing inside it.
10. From the wall behind each one, desktop and phone: it doesn't hide the fight. Man each (E), move, sell, wall side, roof, checkpoint and CONTINUE.
11. All eight at once against 300 monsters: frame time against the same wave with eight old turrets, desktop and phone, and with Settings > Performance.
12. **Sounds were picked by name only:** the user judges.

### New turrets: group 1b (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-1b.jpg` and `group-1b-2.jpg`. On a wall about 8 studs up, Grasslands from wave 5.
1. Cards: Tube Man 58.6 DPS, Spring Glove 72.1, Giant Toaster 96.1, Giant Mousetrap 115 (Common); Log Roller 162, Popcorn Pot 199, Banana Monkey 206,
   Giant Yo-Yo 312 (Uncommon); Jack-in-the-Box 1.23K, Paint Popper 2.06K (Rare).
2. **Log Roller:** the same one on the ground, one floor up and three floors up (about 24 studs): the log goes further and faster and "damage
   dealt" over the same wave grows (about 0.86, 1.05 and 1.33 of its card). A log stops at a standing wall and never rolls through.
3. Tube Man: an arm goes over the edge and slaps the lane; the arm is one piece, also when he stands 24 studs up.
4. Spring Glove: the one it hits flies back into those behind it; a boss only takes the punch.
5. Toaster: two burning slices bounce through the crowd. Mousetrap: the trap leaps out, lies open, slams shut on who stands on it.
6. Popcorn: kernels lie at their feet, then pop. Monkey: who steps on the peel slips. Sell each in the middle: nothing stays lying around.
7. Yo-Yo: down the wall, out, spins, back in the hand; the string never goes through the wall.
8. Jack: the tune is in time with the notes; at the last note he shoots out and they run. Let go of the trigger (E): he pops early.
9. Paint Popper: each splat sits on the monster's head and walks with it; three of one colour near each other burst; he changes colour.
10. Man each (E) and point at the ground between two monsters: it still hits one. Wall side, roof, moving, selling, checkpoint and CONTINUE.
11. All ten at once against wave 30: frame time against the same wave with ten old turrets, desktop and phone.
12. **Sounds were picked by name only:** write down any that don't fit; the user judges.

### New turrets: group 1a (2026-12-31, D40)
From ADMIN > ITEMS. Look: `docs/design-review/castle/turrets/group-1a.jpg`. Each on a wall about 8 studs up, Grasslands from wave 5, unless it says else.
1. Cards and tags: Chicken Coop 366 DPS (Uncommon), The Fisherman 789 and Hornet Hive 3.2K (Rare), Garden Gnomes 11.7K, The Frog King 21.8K and
   The Monster Flinger 26K (Epic). Beside a player the Rare ones are clearly bigger than the coop, the Epics bigger again with gold corners.
2. Chicken Coop: hens hop down, run to monsters and peck; one that falls leaves an egg that goes off. At most 8 out. With two barracks standing
   no more soldiers and hens together than the soldiers' cap allows (a hen counts half; each coop may always have 2).
3. The Fisherman: hooks the biggest one, hoists it by its boots and drops it on the others; it lands where it falls, not where it was hooked,
   and walks on if it has health left. A boss is never lifted.
4. Hornet Hive: the swarm stings and comes home; it grows with every kill.
5. Garden Gnomes: look at them: they stand still and throw flowerpots. Turn away and back: they are somewhere else, among the monsters. You
   never see one walk. In a 2-player test one of you looking is enough.
6. The Frog King: eats one, spits it out where it stood if it still lives, gets fat, belly-flops on the crowd. Sell him while he has one in his
   mouth: it comes back.
7. The Monster Flinger: grabs one, whirls it round and bowls it through the others; no monster ends up in a wall or a building.
8. Snowball Roller again: small monsters are in the ball now (not also on the ground beside it) and fall out where it bursts.
9. HEALTH slider x50: none of them takes a whole monster at once. Damage dealt over a full wave (x10) fits the DPS: 0.75 to 1.4 of it.
10. Wall side, roof, manning (E), moving, selling, checkpoint and CONTINUE for each; the Frog King is as fat as before.

### Turrets on the sides and tops of structures (2026-12-31, castle build part A)
Items from ADMIN > ITEMS during a run: small = Pebble Shooter, middle = Hornet Swarm Hive, big = Omega Paradox Engine. All steps on desktop, then 2 to 6 and 9 on the phone emulator (finger drag from the hotbar, and tap then PLACE).
1. Start a solo run. Place a Stone Keep and a Clay Brick Wall.
2. Point the small turret at a side of the keep and move up and down: the ghost follows the height, shows its bracket and is green. Place it; then the middle one on another side, the big one on the back. Look closely: nothing clips at the wall or the bracket.
3. Point at the front door: red, "That would block the door". Next to a placed turret: red, "Too close to another turret".
4. One turret on the roof between the slots (no bracket), one on top of the brick wall (small platform, the battlements under it hide). Pick that one up: the battlements come back.
5. Point near a glowing slot: the ghost snaps into it.
6. Click a side turret: its range ring lies at its floor, blind spots shaded behind other structures only. Start a wave: it shoots past its own building.
7. Point the big turret at the small side turret: a swap; the big one hangs at the same height, or as near as it fits.
8. Press E beside or under a side turret, then get off: you land on the ground, not in the wall.
9. MOVE the keep: its turrets come along. MOVE it so that a side turret would sit in another room: red, "A turret on it would hit something there".
10. Place a Worldsmith Fortress with turrets high on a corner tower's side, on a low roof and on a tower's roof. Stack a wall over that tower: it drops to the deck and its side turret slides down with it.
11. TOOLS "Hit structure 30%" until a room falls: its turrets drop. TOOLS "Floating turrets" finds none.
12. Sell the keep: its turrets fall to the ground.
13. Reach a checkpoint, leave, CONTINUE: every side turret is back in place.
14. A wave of 300 monsters: frame time with and without 6 side turrets.
