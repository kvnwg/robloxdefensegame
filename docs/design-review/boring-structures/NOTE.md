# Boring structures removed: Studio check (2026-12-31, brief Part 21, D39)

The user's yes: "yes do part 21 and delete the goblin test".

## What went into Studio
Only Part 21: the six scripts of commit 306f74a, each written in Studio and checked against git's 306f74a copy (length and adler32 equal):

| Script | Length | adler32 |
|---|---|---|
| Data.Structures | 28902 | 3703887031 |
| Data.Traps | 4859 | 3085956281 |
| Data.Gadgets | 9519 | 3234562887 |
| Services.ProfileTemplate | 4236 | 453333197 |
| Services.ProgressionService | 24752 | 1701521418 |
| Services.RunManager | 51395 | 278962358 |

Studio held the 306f74a^ copy of all six before, so nothing of Studio's own was overwritten. `src` RunManager is ahead of Studio by two castle commits (cba82a3, 87195b8, brief Parts 23/24); those were left out, as the brief asks. Parts 22 to 25 aren't synced.

## TESTING "Boring structures removed"
1. **ADMIN > ITEMS** (Search 187 items, Structures): "fence" lists Starcurrent Fence and Copper Coil Fence only (the lightning fences stay). Barrel, brazier, bowl, pad, crate, tent, snowman, sandbag and hay list nothing. "board" lists Boardwalk Pier, a platform that stays. Shot: `admin-search-fence-desktop.jpg` (the 3D view behind it is black: Studio's renderer stopped drawing earlier in the session, the UI still draws).
2. **Index:** Structures 9 / 99, Turrets 13 / 88. No text anywhere in the player's gui names one of the 19.
3. **Server catalog:** 187 items, 0 of Kind LaunchPad or Brazier, none of the 19 ids. The client's catalog says the same (99 structures).
4. **Rolls:** the 20 free rolls and wave 26 with Auto Roll: 22 results (Stone Keep, Wasp Nest Launcher, Copper Coil Fence, Watch Bell, ...), none of the 19.
5. **Old save:** ProfileTemplate edited for one Play with `RemovedItemsVersion = 1`, Barrel Barricade and Spring Board in the Index and in a Grasslands checkpoint's bag, a placed Tent Camp with a Pebble Shooter on its roof (Host 1, Roof1), rarest pull Tent Camp.
   - Output: `[ProgressionService] p1: removed items cleared from the save (5 entries)` (2 Index, 2 bag, 1 rarest pull).
   - CONTINUE: wave 25, no error or warning. Nothing placed (the tent is skipped), the bag holds the Thorn Ring and the Pebble Shooter from the tent's roof (plus two items rolled in the first seconds).
   - The template was put back and checked against git (4236, 453333197).

Output over the whole playtest: 0 errors and 0 "infinite yield" on server and client.

## Goblin Raider Test
`Workspace.Goblin Raider Test`: a plain R15 dummy (18 children: the body MeshParts, HumanoidRootPart, Humanoid, InitialPoses), no attributes, about 90 studs from the lobby's centre. No script names it. Deleted in Edit; nothing of that name is left in the place. Saved to the place file.
