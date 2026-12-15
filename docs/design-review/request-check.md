# Request check (after the Volcano, before the next worlds)

User decision 2026-12-15: finish the Volcano, then pause world building and fix the open issues. World building resumes
after the user's usage resets (2026-12-16, 1 PM EST): Ocean Islands, Haunted Forest, Sky Realm.

Every request since 2026-12-14 is in the code (see CLAUDE.md D3a–D16 and Built so far). This pass plays each one in
Studio and fixes what doesn't work. Tick each line when it is seen working in a playtest.

**Result (2026-12-15): every line seen working in Studio.** Fixed on the way:
- Roll slot: the ticker showed the previous item's model, or an empty crystal (commit 8ff9c18).
- Tags over turrets mounted side by side piled up; they declutter now (`design-review/request-check/`).
- Field Repair still said "and trap".
- The item pool is back above 150.

Notes on how lines were checked:
- **By playtest through the game's remotes, with the numbers read back:** caps, swap, MOVE, stacking, doorways
  and ladders, platform pads, lantern boost, waves, hordes, Cash and Coins, the Run Shop.
- **By screenshot:** the HUD, menus, lobby, museum, train and Volcano door.
- **By code only, not re-filmed in this pass:**
  - The roll sounds (Audio ids and the calls in `RevealController`).
  - The assembly animation. The tags waited for its lock, so it ran.
  - "Destroyed is gone for good": `PlacementService` removes a destroyed thing with nothing returned to the bag.

## Rolling
- [x] Rolls are free, no ROLL button; Auto Roll runs, AUTO pauses it.
- [x] Bloom pop at the top centre; ticker with a crisp casino click before each result (not "a dying dog").
- [x] Luck badges as in the reference: clover, slide into the row, fly into the next item. The item never hides behind a badge.
- [x] A Luck multiplier really multiplies the next roll (chain Luck = product).
- [x] Whole-number odds everywhere ("1 in 4", not "1 in 4.24").
- [x] Casino sounds: ding on each result, jackpot ping on Luck, bells x5+, jingle x10+.
- [x] No way to get stuck watching rolls in the middle of the screen (FOCUS toggles off).

## Building
- [x] TURRETS / STRUCTURES buttons (no BAG / BUILD), item pictures on every card.
- [x] EQUIP BEST hotbar: drag a card onto the map; drop on a placed turret to swap.
- [x] Any number of the same turret up to the cap (3 + 1 per rebirth; structures 3 + 1 per 2 rebirths).
- [x] Destroyed turrets and structures are gone for good.
- [x] MOVE on a selected item. Stacking structures. Doorways and ladders between rooms.
- [x] Any turret on any platform (roof pads, centre pad).
- [x] Rarity + DPS tag above placed turrets; rarity shown wherever an item is.
- [x] Assembly animation with sounds, haptics and a small shake when placing.
- [x] Full bag auto-sells the weakest item. No traps anywhere.
- [x] Lanterns do something useful (turret range/damage boost in their light) and show it.

## Run
- [x] Waves wait for START WAVE; AUTO WAVE check box counts down.
- [x] Hordes 20x, 5x weaker, closer spawns at rifts, monsters keep their own space.
- [x] Monster damage x3; turrets fire 2x faster and hit 1.5x harder.
- [x] Cash per monster killed (boss bounty); Coins only for this run, spent in the RUN SHOP.
- [x] Rebirth steps: wave 50, clear world 1, 2, 4, 8.
- [x] No name over your head in solo runs.

## HUD and menus
- [x] Wave card top-left right of the Roblox buttons; roll slot at the very top centre.
- [x] No UPGRADES button on the bottom right (only the left rail).
- [x] Every menu in the theme (charcoal window, coloured header, red X).
- [x] Daily rewards never only Cash; Day 7 free rebirth; smooth single checkmark.
- [x] Loading screen, PLAY button and PLAY menu revamp; sounds and haptics on actions.

## Lobby
- [x] No party pads, PLAY button bottom centre. No light-blue arrows from the spawn.
- [x] Museum: dark gallery, Index closes when you leave. Train above the ground. Volcano door not blocked.

## Known gaps to fix
- [x] Item pool is 144 (81 turrets + 63 structures) after the traps went; the design goal is 150+.
  Now 151: seven new structures, and the lanterns got their own shapes (`design-review/item-pool/`).
