# Collect All: Studio check (2026-12-17)

Ask: "add a collect all button that the palyer should be able to purchase. show it after every round on the top
right as one those animated icons. it should be 299 robux. that unlocks it permanetnly." (D31)

## What was checked (Grasslands, admin run, desktop 1450 × 772 and iPhone 17 Pro landscape)

- **The icon after a wave:** with gold left on the ground, it springs in at the top of the right column, under
  the Claim pill.
  - **Look:** teal tile, coin bag, the amount on a tilted tag, "Collect All" and the price line under it (TEST in
    Studio, where the pass id is 0).
  - **Phone:** it sits under Claim with "+1.61K" (`phone-icon-after-wave.jpg`).
- **Hides when the next wave starts:** it showed "+8.23K" in the break and was hidden 0.6 s after wave 21 began.
- **With the pass, a tap:** Coins 12,018 → 12,049, the +31 the tag showed; the icon hid once the ground was empty
  (`desktop-owned-tap-collected.jpg`).
- **Without the pass, a tap:** the TEST grant, then the gold came in at once.
  - **Desktop:** Coins 494 → 2,711 (+2,217, the tag read +2.22K); the server logged "collected 44 piles, 2217
    Coins"; 0 piles left (`desktop-buy-from-icon-collects-at-once.jpg`: the piles flying in from across the map).
  - **Phone:** Coins 470 → 2,085 (+1,615, the tag read +1.61K) (`phone-buy-from-icon-collects-at-once.jpg`).
- **Output:** clean.

## Bug found and fixed

- **The bug:** bought from the icon, the gold stayed on the ground. The toasts read "Test: pass granted", then
  "Slow down" (`bug-before-fix-slow-down-gold-stayed.jpg`).
- **Cause:** the server takes one `MonetizationRequest` per 0.3 s. The collect came right after the buy request,
  because the Studio TEST grant answers within that window.
- **Fix:** `CollectAllController` retries the collect after 0.35 s when the answer is "Slow down", up to 4 tries.
- **After the fix:** both buy-from-icon checks above collected at once, with no "Slow down".

## Critique

- **Round 1 (desktop):** the icon reads as one of the featured offer icons, and the amount tag is the brightest
  thing on it, which is right. It pushes the featured offer one slot down instead of covering it. The tag ends a few
  px inside the screen edge at 1450 px wide. Nothing to change.
- **Round 2 (phone):** at 60 × 68 px it stays a comfortable tap target. The "+1.61K" tag clears the settings gear
  above it. Nothing to change. (Toasts are meant to drop below it, `ToastAvoid`; in these captures the icon had
  already hidden when the toast came, so that wasn't seen.)

## Not checked

- A real purchase: needs the pass id after publishing, see "Needs the user".
- Co-op: it only moves your own gold.
- The coin-bag animation's timing and the whoosh sound: judge them by eye and ear.
