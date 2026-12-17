# Batch 2026-12-16 in Studio (PC session, 2026-12-17)

Results part by part, with the proof. Screenshots and logs are in this folder unless a part's own folder is named.

## Sync
- Studio exported (all 257 scripts) and compared with git: every Studio script matched a git revision except
  GameConfig, EnemyService and TurretService, whose only own lines (the strong-turrets fixes of 2026-12-16) are in
  `src/` already. So nothing in Studio was lost by the sync.
- All 105 changed and new scripts pushed at once (each compiled with `loadstring` first); `RunUpgrades`,
  `RunUpgradeService`, `RunShopPanel` and `Remotes.RunUpgradeRequest` deleted; 24 DEBUG buttons added to
  `StarterGui.DebugPanel.Buttons` (the panel is now 4 columns, 492 px, so all 43 fit); the 16 co-op hut signs in
  `ServerStorage.CoopShops` say ROLL STATION.
- Play: lobby and a Grasslands run start, Output clean (only the unpublished-place DataService line).
  `verify_export`: 292 scripts, 0 problems. Commit eb2558e.

## Part A: items land silently
- `part-a-sound-log.txt`: 34 rolls (the 20 First Round Buff rolls, then wave 1). 28 items landed with no sound at all;
  every Luck badge played the KACHING (`LuckLand`) with its chain chime; the bag-full delete was silent; the ticker
  clicked before every result (394 clicks).
- Waiting on the user's ear before both sound lines close.

## Part B: rolls show base odds
- Luck x1M (DEBUG). The roll slot showed Thornwood Wall "1 in 700K" (`part-b-slot-thornwood-1in700K-luck1M.jpg`),
  the same as its Index tile with the Luck toggle off (`part-b-index-thornwood-1in700K.jpg`); a Hexbolt Arbalest result
  showed "1 in 2M" (its own odds; Luck-adjusted it would be 1 in 2).
- DEBUG Pull 1M (Sky Citadel, base 1 in 550B, 1 in 1M for that Luck): the cutscene stamped "1 in 550B" with
  "with x1M Luck" under it, and the server message read "<player> rolled Sky Citadel (1 in 550B)!".
- One thing left as built, for the user: the build-up's suspense counter still climbs "1 in 2 ... 1 in 10,000+"
  before the stamp (`part-b-cutscene-buildup-counter.jpg`). It counts up to the cutscene's threshold for your
  Luck (it stops at 10,000+), not the item's odds.

## Part C: roll slot stays centred
- Still off now and then after the sync (about 1 in 5 screenshots with the Index open in a wave): the gem and model
  drawn centred on the slot's top-left corner, cut off at the top, while the odds and name stayed put.
- Cause: the slot's `Float` frame started with a top-left anchor; `UIKit.punch` re-anchored it on its centre and from
  then on fixed every per-frame bob write through a deferred Position handler, so a frame drawn between the two writes
  showed it half a slot up and left. Fix in `RevealController`: `Float` is built centre-anchored and bobs in centred
  terms, so there is no second write. Pushed into Studio (127,633 bytes, `loadstring` OK).
- TESTING "Roll slot stays centred" steps 1-7 at desktop and on the iPhone 17 Pro: every frame centred; a frame check
  counted 0 bad frames of 412 (desktop, Index open) and of 2,160 (phone). Screenshots and the write-up:
  `docs/design-review/roll-slot/` (NOTE.md).
