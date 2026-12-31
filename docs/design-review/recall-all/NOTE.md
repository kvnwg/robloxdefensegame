# RECALL ALL, and turrets falling off sold or picked-up structures: Studio check (2026-12-30/31)

FIXES lines (2026-12-19):
- "also within the structures and turrets tab, there should be a butotn to recall all structures"
- "i just sold an item with turrets on top and the turrets just disappeared. as mentioned beofer they need ot just fall
  down"

Brief Part 19, TESTING "Recall all" and "Turrets fall off sold and picked-up structures".

## Recall all

| Step | Result |
|---|---|
| 1–2 | Setup: 3 turrets (one on a room's roof), 3 structures (one stacked 2 high) (`setup-stack-roof-turret.jpg`). |
| 3 | PASS. TURRETS panel: Sell selected / Sell unused / Recall all. The first tap turns it blue, "Confirm: recall 3" (`r1-confirm-recall-desktop.jpg`); the second gives green "Recalled 3" (`r1-recalled-3-desktop.jpg`), all 3 in the bag, "None placed", EQUIP BEST 0/3, Output `[RecallAll] ...`. |
| 5 | PASS. STRUCTURES: "Recalled 3". The stack came down top first, and the roof turret fell to the ground (y 2.9, TurretsPlaced 1). |
| 6 | PASS. One free slot: "Bag fits 1 of 3" (`r1-bag-fits-1-of-3-desktop.jpg`), and the most valuable one came back (Jolly Cracker Cannon) (`r1-recalled-1-of-3-desktop.jpg`). |
| 7 | PASS. Full bag: dimmed "Bag full" (`r1-bag-full-desktop.jpg`). |
| 8 | PASS. One tap and 4 s: back to "Recall all"; one tap and close: nothing recalled. |
| 9 | PASS. Twice, then twice again at once: "Slow down". |
| 10 | PASS. Recall while manning a turret: put down beside it and it comes back. (The camera stuck in first person was my capture tool holding the camera, not the game.) |
| 11 | Round 1: in portrait the header's "Bag 2/30 · Rerolls 0" ran over the title "Turrets 2" (`r1-phone-portrait-header-overlap.jpg`). Fixed in a712ea7: a narrow panel puts the bag line on its own. Round 2 (2026-12-31, iPhone portrait): "Structures 6" and "Bag 10/30 · Rerolls 0" read clearly, the X is clear of both, Sell selected has a row of its own, and Sell 3 unused / Recall all 1 sit below it (`r2-phone-portrait.jpg`). |
| 12 | Not done (co-op needs 2 clients). |

**Critique, round 2:**
- "Sell 3 unused" wraps to two lines in portrait; it still reads, and the coin keeps it from looking like a typo.
- The top HUD row in portrait is crowded: the Claim pill sits over the wave card. This was already so before this
  change; it is in the wave gamble note too.

**Lost turrets:** none. In every recall, bag + placed counts added up.

## Turrets fall off sold, picked-up and moved structures

| Step | Result |
|---|---|
| 1 | PASS. A room with 2 roof turrets sold: both dropped to the ground with the fall animation and a thud; neither went to the bag. |
| 2 | PASS. A room on a room, a turret on each; the bottom room sold: the top room fell to the ground with its turret still on it, and the bottom room's turret fell (`sell-bottom-of-stack.mp4`, `sell-bottom-of-stack-frames.jpg`). |
| 3 | PASS. A room picked up: the room went into the bag and its turret fell. |
| 4 | PASS. A room moved: its turrets moved with it. |
| 5 | PASS. Nothing was left in the air (seen from the side), and no pick-up sound played for the falling turrets. |

**For the user:** each fall costs damage like any fall (D9: up to 50% of max health, from full about 20%), and turrets
never heal unless they have Mending. One turret broke on its 4th fall in a row. Should falls caused by your own sell,
pick-up or recall do no damage?
