# No structure regen: Studio check (2026-12-31)

FIXES line (2026-12-19): "remove regen on structures". Brief Part 19, TESTING "No structure regen".

| Step | Result |
|---|---|
| 1–2 | PASS. Hit structure 30% on an Infinite wall (Paradox Barrier, the hit lands on one of its rooms: 90%), a Divine brazier (70%) and a Cosmic war bell (70%): after 61 s each was exactly where it was (90.0%, 70.0%, 70.0%), between waves. The bell's card: 15.6B / 22.2B, lure 70, rings every 3.8 s, stops them 0.7 s, no regen line (`bell-card-70pct-desktop.jpg`). The Common wall with Ironclad: "Ironclad: +40% health", 177 / 252, no regen line (`fence-ironclad-card-desktop.jpg`). A Knights' Hold hit to 454,934: the same 15 s later. |
| 3 | PASS. Immortal structure: "Trait: +100% health" (`immortal-tooltip-desktop.jpg`). |
| 4 | Read in the data, not rolled: no Trait Rerolls on the profile. `Traits` Mending `AppliesTo = { "Turret", "Barracks" }`, so a structure reroll can't land it. |
| 5 | Not run (augment picks ten times). Living Walls is retired in `Data.Augments`. |
| 6 | PASS. A Common Pebble Shooter with Mending, hit down to 81/160 by monsters: then 83.0, 85.4, 87.8 ... 104.6 over 10 s, 2.4 a second = **1.5% of its health a second**. (A Legendary Lancer with Mending tops itself up too fast to see: 743K health.) |
| 7 | PASS. Knights' Hold soldiers hurt to 95%, 95% and 98%: back at 100% within about 4.5 s of standing idle. The barracks building itself doesn't heal. (Two Militia Camps were wrecked by the horde before their soldiers could stand idle, so the test used a sturdier barracks.) |
| 8 | Not run (needs an old checkpoint with Living Walls). |
| 9 | PASS. No errors. |

**A side effect for the user:** Swamp mud takes 0.4% of a structure's health a second (the sky-turrets check,
`../sky-turrets/NOTE.md`). Before 2026-12-19, regen offset part of that; now nothing does, so every Swamp structure is
gone about 4 minutes after it is placed. Structures on a platform lose health too, though the design says a platform
keeps them safe.
