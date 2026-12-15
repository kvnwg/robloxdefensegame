# Falling stacks (2026-12-15)

User request: "when the bottom of a base falls, the things on top fall down. figure out a system where it doesn't trap the player though. also if the top thing is bigger than the bottom thing, make sure all structures holding it up are gone before it falls down".

## How it works
- **What holds a piece up:** every placed structure under its footprint whose top meets its floor (within `Placement.Fall.Tolerance`) and shares at least `MinOverlapArea` of footprint. A 16-stud Stone Keep across two 12-stud shacks stands on both.
- **When it falls:** only when the last of them is gone (destroyed, sold, picked up or moved). Before this, picking up the bottom piece sent everything on it back to the bag, and a destroyed bottom piece left the top one floating.
- **Where it lands:** straight down onto the highest structure below its footprint, or the ground (with a foundation on a slope). Whatever stood only on it falls after it, so a tower comes down storey by storey.
- **Mounted turrets** ride along and are mounted again on the landed piece. If their slot no longer fits, they go back to the owner's bag.
- **Fall damage:** `DamagePerStud` (2.5%) of max health per stud, at most `MaxDamageFrac` (50%). Only an already damaged piece breaks, with a toast ("Your X fell and broke! It is gone for good.").
- **Not trapping the player:** anyone inside the landing footprint (the whole model's bounds, ledges and trim included) is moved just outside its nearest free side, onto a spot with a floor and room to stand. If every side is blocked, they are put on its roof. A player standing inside the falling piece itself drops with it.
- **Server:** the piece is rebuilt at once where it lands (a new model with `FallDrop` / `FallAt`), so the client caches (tier effects, tags) see a normal new placement.
- **Client** (`PlaceAssemblyController`): instead of the assembly, a copy drops from the old height under `Gravity`, lands with the assembly's lock thud and place sound, a dip and spring back, and (yours) a haptic thump and a small camera shake. Dust and the tier flash wait for the landing.
- **Checkpoints** keep stacked pieces; on restore each finds its supports again and drops if none is left.

## Screenshots
- `01-keep-on-shack.jpg`: a Stone Keep (16 × 16) stacked across two Timber Shacks (12 × 12). The left shack was sold first and the Keep stayed up on the right one.
- `02-falling.jpg`: the right shack sold; the Keep drops 8 studs. The player was standing where it lands and is already outside its right side.
- `03-landing.jpg`, `04-landed.jpg`: the landing and the Keep on the ground (2,496 → 1,872 health after the 8-stud fall).
- `05-turret-platform-on-shack.jpg`, `06-platform-fell-turret-kept.jpg`: a Stilt Platform with a Pebble Shooter on its roof, stacked on a shack. Selling the shack drops the platform to the ground with the turret still on it; caps still read 1 turret / 1 structure. After the fall the damaged platform's tag takes the spot over the turret's (tag declutter).
- `07-phone-landed.jpg`: iPhone 17 Pro, the Keep on the ground after both shacks went; the player stands clear beside it.

## Critique
- Round 1 (recording): the player was moved out of the hitbox only, which is smaller than the art. They ended up on the Keep's wall ledge. Fixed by pushing out of the model's bounding box.
- Round 2: the player lands on the grass outside the Keep, and the drop reads as a fall (it hangs for a moment, then accelerates) rather than a slide. The landing dip is small and doesn't jitter.
- Checked in code: a tide, a leaving player or a sale removes pieces while looping over the placed list, and a fall adds a new entry. The settle of the pieces above is deferred to the end of the frame, so it never happens inside those loops.

## Turrets on a destroyed structure (2026-12-15)
User: "if the structure that a turret is on dies, the turret just lands onto the next thing underneath it".
Before, a destroyed structure took its mounted turrets with it. Now `PlacementService:DestroyAndDrop` records them before the structure goes and `DropTurret` puts each back where it lands: the nearest free roof slot of your structure under it, else the ground there (or the nearest free spot within 24 studs), else your bag. It uses the falling-stack drop animation and fall damage.

- `10-turret-on-platform-on-shack.jpg`: a Pebble Shooter on a Stilt Platform stacked on a Timber Shack.
- `11-platform-destroyed-turret-on-shack.jpg`: the platform is destroyed ("gone for good" toast); the turret landed on the shack's roof slot and lost 17% health (7 studs of drop).
- `12-shack-destroyed-turret-on-ground.jpg`: the shack is destroyed too; the turret landed on the ground where it stood (130/208 health) and still counts as placed (Turrets 1/3).
