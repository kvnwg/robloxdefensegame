# Request check (after the Volcano, before the next worlds)

User decision 2026-12-15: finish the Volcano, then pause world building and fix the open issues. World building resumes
after the user's usage resets (2026-12-16, 1 PM EST): Ocean Islands, Haunted Forest, Sky Realm.

Every request since 2026-12-14 is in the code (see CLAUDE.md D3a–D16 and Built so far). This pass plays each one in
Studio and fixes what doesn't work. Tick each line when it is seen working in a playtest.

## Rolling
- [ ] Rolls are free, no ROLL button; Auto Roll runs, AUTO pauses it.
- [ ] Bloom pop at the top centre; ticker with a crisp casino click before each result (not "a dying dog").
- [ ] Luck badges as in the reference: clover, slide into the row, fly into the next item. The item never hides behind a badge.
- [ ] A Luck multiplier really multiplies the next roll (chain Luck = product).
- [ ] Whole-number odds everywhere ("1 in 4", not "1 in 4.24").
- [ ] Casino sounds: ding on each result, jackpot ping on Luck, bells x5+, jingle x10+.
- [ ] No way to get stuck watching rolls in the middle of the screen (FOCUS toggles off).

## Building
- [ ] TURRETS / STRUCTURES buttons (no BAG / BUILD), item pictures on every card.
- [ ] EQUIP BEST hotbar: drag a card onto the map; drop on a placed turret to swap.
- [ ] Any number of the same turret up to the cap (3 + 1 per rebirth; structures 3 + 1 per 2 rebirths).
- [ ] Destroyed turrets and structures are gone for good.
- [ ] MOVE on a selected item. Stacking structures. Doorways and ladders between rooms.
- [ ] Any turret on any platform (roof pads, centre pad).
- [ ] Rarity + DPS tag above placed turrets; rarity shown wherever an item is.
- [ ] Assembly animation with sounds, haptics and a small shake when placing.
- [ ] Full bag auto-sells the weakest item. No traps anywhere.
- [ ] Lanterns do something useful (turret range/damage boost in their light) and show it.

## Run
- [ ] Waves wait for START WAVE; AUTO WAVE check box counts down.
- [ ] Hordes 20x, 5x weaker, closer spawns at rifts, monsters keep their own space.
- [ ] Monster damage x3; turrets fire 2x faster and hit 1.5x harder.
- [ ] Cash per monster killed (boss bounty); Coins only for this run, spent in the RUN SHOP.
- [ ] Rebirth steps: wave 50, clear world 1, 2, 4, 8.
- [ ] No name over your head in solo runs.

## HUD and menus
- [ ] Wave card top-left right of the Roblox buttons; roll slot at the very top centre.
- [ ] No UPGRADES button on the bottom right (only the left rail).
- [ ] Every menu in the theme (charcoal window, coloured header, red X).
- [ ] Daily rewards never only Cash; Day 7 free rebirth; smooth single checkmark.
- [ ] Loading screen, PLAY button and PLAY menu revamp; sounds and haptics on actions.

## Lobby
- [ ] No party pads, PLAY button bottom centre. No light-blue arrows from the spawn.
- [ ] Museum: dark gallery, Index closes when you leave. Train above the ground. Volcano door not blocked.

## Known gaps to fix
- [ ] Item pool is 144 (81 turrets + 63 structures) after the traps went; the design goal is 150+.
