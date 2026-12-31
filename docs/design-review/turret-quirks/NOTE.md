# Turret quirks, best placed, damage dealt: Studio check (2026-12-30/31)

FIXES lines (2026-12-19):
- "turrets should say their quriks, like splash damage, vs electric, stuff like that so they know why a lower dps turret
  is placed above a higher one"
- "also if the 3 best turrets are already in the field, it should say that"
- "wyhen u click a turret to see it's stats, remove the range stat and replace wiht total damage delt"

Brief Part 19, TESTING "Turret quirks and best placed" and "Damage dealt on the turret card".

## Quirk tags and best placed

| Step | Result |
|---|---|
| 2 | PASS. EQUIP BEST order (`r1-hotbar-desktop.jpg`): Jolly Cracker Cannon "SPLASH x4.3" 1.1K DPS first, then Spark Coil "CHAIN x3.4" 533 DPS, then Thorn Vine Launcher "SINGLE" 1.57K DPS. In a crowd that is 4.7K, then 1.8K, then 1.57K, so the turret with the lower DPS number sits first, as asked. Tooltip: "Ranked by its damage in a crowd: 1.1K DPS x4.3 = 4.67K" (`r1-hotbar-tooltip-desktop.jpg`). |
| 3 | PASS. The TURRETS panel cards carry the same pill on a row of their own, and the tooltip has the quirk lines (`r1-turrets-panel-desktop.jpg`, `r1-turrets-panel-tooltip-desktop.jpg`). |
| 4 | PASS. The B-tray tooltip has the quirk line (`r1-build-tray-tooltip-desktop.jpg`). |
| 5 | PASS. SELL UNUSED outlines the turrets outside the best 3 in the same order (`r1-sell-unused-desktop.jpg`). |
| 6 | PASS. With 3 placed: "Best 3 placed · Structures 0/3", and the glow stops (`r1-best-placed-line-desktop.jpg`). |
| 7 | PASS after a fix. Round 1: "YOUR BEST 3 ARE PLACED" also showed with an empty bag, where "NO TURRETS IN YOUR BAG" belongs. Fixed in f9b67ff: the empty-bag notice wins (`r1-notice-empty-bag-desktop.jpg`, round 2 `r2-notice-empty-bag-all-placed-desktop.jpg`). The trophy notice with turrets in the bag: `r1-notice-best-placed-desktop.jpg`. |
| 8 | PASS. A stronger turret given: it springs onto the bar with its arrow (`r1-upgrade-arrives-desktop.jpg`). Dragged onto the weakest placed one, they swap (`r1-swap-drag-desktop.jpg`, `r1-swapped-desktop.jpg`). |
| 9 | Hotbar pills on the phone read at the HUD scale (`r1-hotbar-phone.jpg`), and the notice fits above the roll bar (`r1-notice-best-placed-phone.jpg`). Round 1: in the TURRETS panel on a phone in landscape, the card's DPS row and PLACE were cut off at the panel's foot (`r1-turrets-panel-phone-cut.jpg`). Fixed in f9b67ff: the cards scale down to fit a short screen; round 2 shows four whole cards with pill, DPS and PLACE (`r2-turrets-panel-phone.jpg`). |

**Critique, round 2:**
- The pills tell the roles apart by colour (orange splash, violet chain, gold pierce, pink aura, grey single). The
  white factor reads at 7 px over the card art.
- The notices use the HUD's dark glass with a coloured edge and don't cover the roll bar.
- Left as is: on the hotbar, "SINGLE" is the quietest pill, so a single-target turret looks plain. That fits, because
  it has no quirk.

## Damage dealt on the turret card

| Step | Result |
|---|---|
| 1 | PASS. The Range row is gone: "24.8K dealt" with a trophy, counting up while the turret fires (`dealt-card-desktop.jpg`). |
| 2 | PASS. Card "44.7K dealt" = Run Stats 44.7K (`dealt-card-vs-run-stats-desktop.jpg`, phone `dealt-card-phone.jpg`). |
| 3 | PASS (2026-12-31). Prism Lancer picked up at 2,753,014. Placed again, its card started at 2,799,184, not 0 (the gap is what it dealt between my reading and the pick-up). Moved: 3,060,394 before, 3,183,784 after, still climbing. |
| 4 | Not captured: MCP screenshots don't draw handle adornments, so the range ring can't be seen in a capture. |
| 5 | The war bell's card is as before (`../no-regen/bell-card-70pct-desktop.jpg`). |
| 6 | The phone row reads at the HUD scale (`dealt-card-phone.jpg`). |

**Critique:** the "dealt" number takes the Range row's place and size, so the card's layout didn't move. The trophy
tells it apart from the damage per shot above it. Nothing changed after the first round.
